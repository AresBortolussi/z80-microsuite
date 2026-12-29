# Z80 Micro Suite

Programmi in assembly Z80 per [Z80 MiniOS](https://github.com/AresBortolussi/z80-minios), il sistema operativo per un computer Z80 progettato da zero.

| Programma | Stato |
|---|---|
| `CAL`, calendario e appuntamenti | Funzionante, provato in emulazione. |
| [`ED`](https://github.com/AresBortolussi/z80-minios/blob/main/apps/ed.asm), editor a righe | Funzionante, distribuito con MiniOS. |
| Posta locale | Da progettare. |

```text
os> CAL 2026-12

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

## Uso di CAL

La macchina non ha un orologio, quindi il mese si scrive all'avvio: `CAL 2026-12`. Vanno bene i mesi da gennaio 1600 a dicembre 9999.

| Comando | Effetto |
|---|---|
| `A giorno HH:MM testo` | Aggiunge un appuntamento al mese mostrato. |
| `D numero` | Elimina l'appuntamento con quel numero. |
| `N`, `P` | Mese successivo, mese precedente. |
| `L` | Mostra di nuovo il mese. |
| `Q` | Esce. |

Gli appuntamenti stanno in `AGENDA.TXT`, una riga ciascuno, nella forma `AAAA-MM-GG HH:MM testo`. Il file si può modificare con `ED` o copiare sul computer. Ogni modifica viene salvata subito; se il salvataggio non riesce, resta il file precedente. L'agenda deve stare in memoria, quindi arriva a circa 16 KiB.

## Compilazione e prova

Servono Make, Python 3, SjASMPlus 1.24.1 e il repository di MiniOS nella cartella accanto.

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

I test eseguono `CAL` sul kernel vero nell'emulatore. Confrontano i mesi con il calendario di Python e l'agenda con un modello, e provano scritture fallite, file danneggiati e memoria piena. La scheda fisica deve ancora essere collaudata: schema e guida sono nel [progetto hardware](https://github.com/AresBortolussi/z80-minios/blob/main/HARDWARE.md).
