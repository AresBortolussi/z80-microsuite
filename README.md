# Z80 Micro Suite

Programmi in Forth e in assembly per [Z80 MiniOS](https://github.com/AresBortolussi/z80-minios), il sistema operativo per un computer Z80 progettato da zero.

> **In English:** a calendar with appointments for Z80 MiniOS, written twice: in Forth and in assembly. Both editions share the same file and pass the same tests.

| Programma | Stato |
|---|---|
| [`CAL.FTH`](forth/cal.fth), calendario e appuntamenti in Forth | Funzionante, provato in emulazione. |
| [`CAL`](apps/cal.asm), lo stesso programma in assembly | Funzionante, provato in emulazione. |
| [`ED`](https://github.com/AresBortolussi/z80-minios/blob/main/apps/ed.asm), editor a righe | Funzionante, distribuito con MiniOS. |
| Posta locale | Da progettare. |

```text
os> FORTH CAL.FTH 2026-12

December 2026
 Mo  Tu  We  Th  Fr  Sa  Su
      1   2   3   4   5*  6
  7   8   9  10  11  12  13
 14  15  16  17  18  19  20
 21  22  23  24* 25  26  27
 28  29  30  31

1) 05 09:30 Dentist
2) 24 20:00 Dinner
cal>
```

## Due edizioni, un solo comportamento

| | Forth | Assembly |
|---|---|---|
| Sorgente | circa 180 righe | circa 820 righe |
| Avvio | `FORTH CAL.FTH 2026-12` | `CAL 2026-12` |
| Tempo di avvio a 1,8432 MHz, in emulazione | circa 7 secondi: compila il sorgente | immediato |
| Spazio per l'agenda | circa 9 KiB | circa 16 KiB |

Le due edizioni usano lo stesso `AGENDA.TXT` e devono superare gli stessi test.

## Uso del calendario

La macchina non ha un orologio, quindi il mese si scrive all'avvio. Vanno bene i mesi da gennaio 1600 a dicembre 9999.

| Comando | Effetto |
|---|---|
| `A giorno HH:MM testo` | Aggiunge un appuntamento al mese mostrato. |
| `D numero` | Elimina l'appuntamento con quel numero. |
| `N`, `P` | Mese successivo, mese precedente. |
| `L` | Mostra di nuovo il mese. |
| `Q` | Esce. |

Gli appuntamenti stanno in `AGENDA.TXT`, una riga ciascuno, nella forma `AAAA-MM-GG HH:MM testo`. Il file si può modificare con `ED` o copiare sul computer. Ogni modifica viene salvata subito; se il salvataggio non riesce, resta il file precedente. L'agenda deve stare in memoria.

## Compilazione e prova

Servono Make, Python 3, SjASMPlus 1.24.1 e MiniOS 1.1 o successivo nella cartella accanto.

```sh
git clone https://github.com/AresBortolussi/z80-minios
git clone https://github.com/AresBortolussi/z80-microsuite
cd z80-microsuite
python3 -m venv .venv
.venv/bin/python -m pip install -r ../z80-minios/requirements.txt
make test PYTHON="$PWD/.venv/bin/python"
```

`make image` crea `build/cf.img` con MiniOS e i programmi. Per usarla nell'emulatore, dalla cartella di MiniOS:

```sh
../z80-microsuite/.venv/bin/python tools/emulator.py --disk ../z80-microsuite/build/cf.img
```

I test eseguono entrambe le edizioni sul kernel vero nell'emulatore. Confrontano i mesi con il calendario di Python e l'agenda con un modello, e provano scritture fallite, file danneggiati e memoria piena. La scheda fisica deve ancora essere collaudata: schema e guida sono nel [progetto hardware](https://github.com/AresBortolussi/z80-minios/blob/main/HARDWARE.md).
