"""Run CAL.COM on the real MiniOS kernel in the emulator."""

import calendar
import os
from pathlib import Path
import random
import re
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
MINIOS = Path(os.environ.get('MINIOS', ROOT.parent / 'z80-minios'))
sys.path[:0] = [str(MINIOS / 'tests'), str(MINIOS / 'tools')]

import test_minios as minios

PROGRAM = (ROOT / 'build/cal.com').read_bytes()
PROMPT = b'cal> '


class Cal:
    def __init__(self, month, agenda=None, card=None, sectors=2048):
        files = {'CAL.COM': PROGRAM}
        if agenda is not None:
            files['AGENDA.TXT'] = agenda
        image = minios.blank(sectors, files)
        self.machine = minios.Machine(card=card(image) if card else minios.Card(image))
        self.screen = self.machine.type(f'CAL {month}\r', until=PROMPT).decode()

    def __call__(self, line):
        return self.machine.type(line + '\r', until=PROMPT).decode()

    @property
    def agenda(self):
        return self.machine.volume.read('AGENDA.TXT')


def grid(screen):
    """Weeks of the printed month, as lists of seven day numbers (0 = blank)."""
    body = screen[screen.index('Su\r\n') + 4:].split('\r\n\r\n')[0]
    weeks = []
    for line in body.split('\r\n'):
        cells = [line[i:i + 4].strip(' *') for i in range(0, 28, 4)]
        weeks.append([int(cell or 0) for cell in cells])
    return weeks


class Calendar(unittest.TestCase):
    def test_months_match_python(self):
        months = [(1600, 1), (1600, 2), (1700, 2), (1900, 2), (2000, 2), (2024, 2), (2026, 12),
                  (2027, 1), (2100, 2), (2100, 3), (2399, 12), (2400, 2), (9999, 12)]
        generator = random.Random(1)
        months += [(generator.randrange(1600, 10000), generator.randrange(1, 13)) for _ in range(60)]
        for year, month in months:
            with self.subTest(year=year, month=month):
                screen = Cal(f'{year:04}-{month:02}').screen
                self.assertIn(f'{calendar.month_name[month]} {year:04}', screen)
                self.assertEqual(grid(screen), calendar.monthcalendar(year, month))

    def test_moving_between_months(self):
        cal = Cal('2026-12')
        self.assertIn('January 2027', cal('N'))
        self.assertIn('December 2026', cal('P'))
        self.assertIn('January 2000', Cal('1999-12')('n'))
        self.assertIn('December 1999', Cal('2000-01')('p'))
        self.assertIn('December 9999', Cal('9999-12')('N'))
        self.assertIn('January 1600', Cal('1600-01')('P'))

    def test_usage(self):
        machine = minios.Machine(minios.blank(files={'CAL.COM': PROGRAM}))
        for argument in ('', '2026', '2026-13', '2026-00', '1599-12', '2026-1', '2026/12', '2026-123'):
            self.assertIn('Usage', machine.run(f'CAL {argument}'), argument)


class Agenda(unittest.TestCase):
    def test_entries_are_sorted_marked_and_saved(self):
        cal = Cal('2026-12', b'2026-11-30 10:00 Before\n2027-01-01 00:00 After\n')
        self.assertIn('No appointments', cal.screen)
        cal('A 24 20:00 Dinner')
        cal('a 5 09:30 Dentist')
        screen = cal('A 24 08:00 Shopping')
        self.assertEqual(re.findall(r'(\d+)\*', screen), ['5', '24'])
        self.assertIn('1) 05 09:30 Dentist\r\n2) 24 08:00 Shopping\r\n3) 24 20:00 Dinner\r\n', screen)
        self.assertEqual(cal.agenda, b'2026-11-30 10:00 Before\n2026-12-05 09:30 Dentist\n'
                         b'2026-12-24 08:00 Shopping\n2026-12-24 20:00 Dinner\n2027-01-01 00:00 After\n')
        cal('D 2')
        self.assertNotIn(b'Shopping', cal.agenda)
        self.assertIn('No such appointment', cal('D 3'))
        self.assertIn('No such appointment', cal('D 0'))
        self.assertIn('No such appointment', cal('D'))
        self.assertEqual(cal.machine.volume.problems(), [])

    def test_invalid_entries_change_nothing(self):
        cal = Cal('2026-02', b'2026-02-01 10:00 One\n')
        before = cal.agenda
        for line in ('A', 'A 29 10:00 x', 'A 0 10:00 x', 'A 1 24:00 x', 'A 1 10:60 x', 'A 1 1000 x',
                     'A 1 10:00', 'A 1 10:00  ', 'A x 10:00 x', 'A 256 10:00 x', 'A 999 10:00 x'):
            self.assertIn('Use: A day', cal(line), line)
        self.assertEqual(cal.agenda, before)
        self.assertIn('N next', cal('?'))

    def test_file_without_final_line_end_and_foreign_lines(self):
        cal = Cal('2026-02', b'my notes\n\n2026-02-03 10:00 One')
        cal('A 4 10:00 Two')
        self.assertIn(b'my notes\n\n', cal.agenda)
        self.assertIn(b'2026-02-03 10:00 One\n', cal.agenda)
        self.assertIn(b'2026-02-04 10:00 Two\n', cal.agenda)

    def test_random_changes_match_a_sorted_list(self):
        generator = random.Random(7)
        cal, model = Cal('2026-03'), []
        for step in range(60):
            if model and generator.random() < 0.35:
                index = generator.randrange(len(model))
                cal(f'D {index + 1}')
                model.pop(index)
            else:
                day, hour, minute = generator.randint(1, 31), generator.randrange(24), generator.randrange(60)
                text = f'{hour:02}:{minute:02} item {step}'
                cal(f'A {day} {text}')
                model = sorted([*model, f'2026-03-{day:02} {text}\n'])
            self.assertEqual(cal.agenda.decode(), ''.join(model))

    def test_full_and_oversized_agendas(self):
        line = b'2026-03-01 10:00 ' + b'x' * 46 + b'\n'
        room = 0xe800 - 1 - 0xa000 - len(PROGRAM)
        agenda = line * (room // 64)
        cal = Cal('2026-04', agenda)
        self.assertIn('Agenda full', cal('A 1 10:00 ' + 'y' * 60))
        self.assertEqual(cal.agenda, agenda)
        machine = minios.Machine(minios.blank(files={'CAL.COM': PROGRAM, 'AGENDA.TXT': agenda + line * 2}))
        self.assertIn('too large', machine.run('CAL 2026-04'))

    def test_failed_save_reloads_the_saved_agenda(self):
        cal = Cal('2026-02', b'2026-02-03 10:00 One\n', card=lambda image: minios.Card(image, bad_write=0))
        screen = cal('A 4 10:00 Two')
        self.assertIn('Not saved, error 2', screen)
        self.assertNotIn('Two', screen.split('Not saved')[1])
        self.assertEqual(cal.agenda, b'2026-02-03 10:00 One\n')

    def test_damaged_agenda_is_not_replaced(self):
        image = minios.blank(files={'CAL.COM': PROGRAM, 'AGENDA.TXT': b'2026-02-03 10:00 One\n'})
        image[minios.Volume(image).files['AGENDA.TXT'].first * 512] ^= 1
        self.assertIn('cannot be read', minios.Machine(image).run('CAL 2026-02'))


if __name__ == '__main__':
    unittest.main()
