# Z80 Micro Suite

I programmi per [Z80 MiniOS](https://github.com/AresBortolussi/z80-minios), il sistema operativo del computer Z80 che sto progettando.

Per ora c'è un calendario con gli appuntamenti, scritto due volte: [in Forth](forth/cal.fth) e [in assembly](apps/cal.asm). L'editor [`ED`](https://github.com/AresBortolussi/z80-minios/blob/main/apps/ed.asm) è già dentro MiniOS. La prossima idea è una posta locale, ancora tutta da progettare.

*In English: programs for Z80 MiniOS. So far there's a calendar with appointments, written once in Forth and once in assembly.*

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

## Perché due volte

Volevo vedere quanto costa scriverlo in Forth. Il sorgente è molto più corto, ma il programma si fa aspettare e lascia meno posto all'agenda. Tutti e due leggono lo stesso `AGENDA.TXT` e passano gli stessi test.

| | Forth | Assembly |
|---|---|---|
| Sorgente | circa 180 righe | circa 820 righe |
| Avvio | `FORTH CAL.FTH 2026-12` | `CAL 2026-12` |
| Tempo di avvio a 1,8432 MHz, in emulazione | circa 7 secondi: compila il sorgente | immediato |
| Spazio per l'agenda | circa 9 KiB | circa 16 KiB |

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

I test fanno girare tutti e due i programmi nell'emulatore. Confrontano i mesi con il calendario di Python e provano che cosa succede quando il salvataggio non riesce, il file è rovinato o la memoria finisce. Sulla scheda vera non li ho ancora provati, perché [devo montarla](https://github.com/AresBortolussi/z80-minios/blob/main/HARDWARE.md).

## Com'è nata

È l'ultimo pezzo di un progetto cominciato intorno al 2019: [la storia è in MiniOS](https://github.com/AresBortolussi/z80-minios#com%C3%A8-nato). Il calendario è di dicembre 2026, scritto con l'aiuto dell'AI.

## Licenza

Il codice è qui per essere letto. Per usarlo, copiarlo o partire da qui per altro, [chiedimi prima](LICENSE).
