\ CAL.FTH: month view and appointments, the Forth edition of cal.asm.
\ Run it from the MiniOS shell:  FORTH CAL.FTH 2026-12
\ AGENDA.TXT holds one "YYYY-MM-DD HH:MM text" line per appointment, so the
\ alphabetical order is the order in time. Both editions share the file.

80 CONSTANT WIDTH
VARIABLE YEAR
VARIABLE MONTH
VARIABLE TEXT-END                       \ first free byte after the agenda
VARIABLE LIMIT                          \ first byte the agenda may not use
VARIABLE P                              \ next character of the command
CREATE LINE   WIDTH 1+ ALLOT
CREATE ENTRY  WIDTH 16 + ALLOT
CREATE PREFIX 8 ALLOT                   \ "YYYY-MM-" of the month shown
CREATE MARKS  32 ALLOT                  \ days with appointments

: TEXT ( -- addr )  HERE ;              \ the agenda starts after the program
: FILE ( -- z )  Z" AGENDA.TXT" ;

\ ---- reading the command line ----

: PEEK ( -- char )  P @ C@ ;
: SKIP ( -- )  1 P +! ;
: BLANKS ( -- )  BEGIN PEEK BL = WHILE SKIP REPEAT ;
: DIGIT ( char -- n )                   \ -1 when it is not a digit
  [CHAR] 0 -  DUP 0 10 WITHIN 0= IF DROP -1 THEN ;
: TWO ( -- n )                          \ exactly two digits, or -1
  PEEK DIGIT DUP 0< IF EXIT THEN  SKIP
  PEEK DIGIT DUP 0< IF NIP EXIT THEN  SKIP
  SWAP 10 * + ;
: NUMBER ( -- n )                       \ 0 when missing or malformed
  BLANKS 0
  BEGIN PEEK DIGIT DUP 0< 0= WHILE  SWAP 10 * + 999 MIN  SKIP  REPEAT DROP
  PEEK 0=  PEEK BL =  OR 0= IF DROP 0 THEN ;

\ ---- calendar arithmetic ----

CREATE LENGTHS 31 C, 28 C, 31 C, 30 C, 31 C, 30 C, 31 C, 31 C, 30 C, 31 C, 30 C, 31 C,
CREATE OFFSETS  0 C,  3 C,  2 C,  5 C,  0 C,  3 C,  5 C,  1 C,  4 C,  6 C,  2 C,  4 C,

: OF-MONTH ( table -- n )  MONTH @ 1- + C@ ;
: LEAP? ( -- flag )
  YEAR @ 4 MOD 0=  YEAR @ 100 MOD 0<> AND  YEAR @ 400 MOD 0= OR ;
: DAYS ( -- n )  LENGTHS OF-MONTH  MONTH @ 2 = LEAP? AND IF 1+ THEN ;
: FIRST ( -- weekday )                  \ of day 1, 0 = Monday (Sakamoto)
  YEAR @  MONTH @ 3 < IF 1- THEN
  DUP 4 / OVER +  OVER 100 / -  SWAP 400 / +  OFFSETS OF-MONTH +  7 MOD ;

: NEXT-MONTH ( -- )
  YEAR @ 9999 =  MONTH @ 12 = AND IF EXIT THEN
  MONTH @ 12 = IF 1 YEAR +!  1 ELSE MONTH @ 1+ THEN MONTH ! ;
: PREVIOUS-MONTH ( -- )
  YEAR @ 1600 =  MONTH @ 1 = AND IF EXIT THEN
  MONTH @ 1 = IF -1 YEAR +!  12 ELSE MONTH @ 1- THEN MONTH ! ;

\ ---- agenda lines ----

: PUT-TWO ( n addr -- )                 \ two digits in memory
  OVER 10 / [CHAR] 0 + OVER C!  SWAP 10 MOD [CHAR] 0 + SWAP 1+ C! ;
: BUILD-PREFIX ( -- )
  YEAR @ 100 / PREFIX PUT-TWO  YEAR @ 100 MOD PREFIX 2 + PUT-TWO
  [CHAR] - PREFIX 4 + C!  MONTH @ PREFIX 5 + PUT-TWO  [CHAR] - PREFIX 7 + C! ;
: LINE-LENGTH ( addr -- n )             \ with the line end
  DUP TEXT-END @ OVER - 10 SCAN DROP SWAP - 1+ ;
: SKIP-LINE ( addr -- addr' )  DUP LINE-LENGTH + ;
: IN-MONTH ( addr -- addr' | 0 )        \ first line of the month from addr
  BEGIN DUP TEXT-END @ U< WHILE
    DUP 8 PREFIX 8 COMPARE 0= IF EXIT THEN  SKIP-LINE
  REPEAT DROP 0 ;

\ ---- screen ----

: NAME ( month -- addr n )              \ names padded to nine characters
  DUP 7 < IF S" January  February March    April    May      June     "
  ELSE 6 - S" July     August   SeptemberOctober  November December " THEN
  DROP SWAP 1- 9 * +  9 OVER OVER BL SCAN NIP - ;
: MARK ( addr -- )                      \ star the day of a line
  8 + P !  TWO DUP 0 32 WITHIN IF MARKS + [CHAR] * SWAP C! ELSE DROP THEN ;
: MARK-DAYS ( -- )
  MARKS 32 BL FILL  TEXT
  BEGIN IN-MONTH DUP WHILE  DUP MARK  SKIP-LINE  REPEAT DROP ;
: GRID ( -- )
  FIRST DUP 4 * SPACES
  DAYS 1+ 1 DO
    I 3 .R  I MARKS + C@ EMIT
    1+ DUP 7 =  I DAYS <> AND IF DROP 0 CR THEN
  LOOP DROP CR CR ;
: MONTH-VIEW ( -- )
  BUILD-PREFIX MARK-DAYS
  CR MONTH @ NAME TYPE SPACE YEAR @ 0 .R CR
  ."  Mo  Tu  We  Th  Fr  Sa  Su" CR GRID ;
: MONTH-LIST ( -- )
  0 TEXT
  BEGIN IN-MONTH DUP WHILE
    SWAP 1+ DUP 0 .R ." ) " SWAP
    DUP 8 + OVER LINE-LENGTH 9 - TYPE CR  SKIP-LINE
  REPEAT DROP
  0= IF ." No appointments" CR THEN ;
: SHOW ( -- )  MONTH-VIEW MONTH-LIST ;

\ ---- the file ----

: UNREADABLE ( -- 0 )  ." AGENDA.TXT cannot be read" CR 0 ;
: LOAD ( -- flag )                      \ a missing file is an empty agenda
  TEXT TEXT-END !
  FILE FOPEN  DUP 3 = IF DROP -1 EXIT THEN  IF UNREADABLE EXIT THEN
  TEXT  LIMIT @ TEXT - 1-  FREAD IF DROP UNREADABLE EXIT THEN
  TEXT + TEXT-END !
  ENTRY 1 FREAD IF DROP UNREADABLE EXIT THEN
  IF ." AGENDA.TXT is too large" CR 0 EXIT THEN
  TEXT-END @ TEXT = IF -1 EXIT THEN
  TEXT-END @ 1- C@ 10 <> IF 10 TEXT-END @ C!  1 TEXT-END +! THEN  -1 ;
: SAVE ( -- ior )
  FILE FCREATE ?DUP IF EXIT THEN
  TEXT  TEXT-END @ TEXT -  FWRITE ?DUP IF EXIT THEN  FCLOSE ;
: SAVE-AND-SHOW ( -- )
  SAVE ?DUP IF
    ." Not saved, error " . CR  LOAD 0= IF BYE THEN
  THEN SHOW ;

\ ---- changes ----

: PARSE-ENTRY ( -- flag )               \ "day HH:MM text" into ENTRY
  NUMBER DUP 1 DAYS 1+ WITHIN 0= IF DROP 0 EXIT THEN
  PREFIX ENTRY 8 MOVE  ENTRY 8 + PUT-TWO  BL ENTRY 10 + C!
  BLANKS P @                            \ where the time starts
  TWO 0 24 WITHIN 0= IF DROP 0 EXIT THEN
  PEEK [CHAR] : <> IF DROP 0 EXIT THEN  SKIP
  TWO 0 60 WITHIN 0= IF DROP 0 EXIT THEN
  PEEK BL <> IF DROP 0 EXIT THEN
  BLANKS PEEK 0= IF DROP 0 EXIT THEN
  DUP WIDTH 0 SCAN DROP OVER -          \ length of "HH:MM text"
  DUP >R  ENTRY 11 + SWAP MOVE
  10 ENTRY 11 + R@ + C!  R> 12 + ;      \ flag = length with the line end
: POSITION ( n -- n addr )              \ first line that sorts after ENTRY
  TEXT
  BEGIN DUP TEXT-END @ U< WHILE
    2DUP DUP LINE-LENGTH ROT ENTRY SWAP COMPARE 0> IF EXIT THEN  SKIP-LINE
  REPEAT ;
: ADD ( -- )
  PARSE-ENTRY DUP 0= IF DROP ." Use: A day HH:MM text" CR EXIT THEN
  DUP TEXT-END @ + LIMIT @ U< 0= IF DROP ." Agenda full" CR EXIT THEN
  POSITION >R
  R@  OVER R@ +  TEXT-END @ R@ -  MOVE  \ open a gap
  ENTRY R> ROT  DUP TEXT-END +!  MOVE   \ and fill it
  SAVE-AND-SHOW ;
: NTH ( n -- addr | 0 )                 \ n-th line of the month
  TEXT
  BEGIN IN-MONTH DUP WHILE
    SWAP 1- DUP 0= IF DROP EXIT THEN  SWAP SKIP-LINE
  REPEAT NIP ;
: DELETE ( -- )
  NUMBER NTH DUP 0= IF DROP ." No such appointment" CR EXIT THEN
  DUP SKIP-LINE  TEXT-END @ OVER - >R
  2DUP SWAP R@ MOVE  DROP R> + TEXT-END !
  SAVE-AND-SHOW ;

\ ---- commands ----

: HELP ( -- )
  ." A day HH:MM text | D number | N next | P previous | L list | Q quit" CR ;
: COMMAND ( -- )
  ." cal> " LINE WIDTH ACCEPT 1 < IF EXIT THEN
  LINE P !  PEEK 223 AND  SKIP          \ 223 clears the lower-case bit
  DUP [CHAR] Q = IF BYE THEN
  DUP [CHAR] N = IF DROP NEXT-MONTH SHOW EXIT THEN
  DUP [CHAR] P = IF DROP PREVIOUS-MONTH SHOW EXIT THEN
  DUP [CHAR] L = IF DROP SHOW EXIT THEN
  DUP [CHAR] A = IF DROP ADD EXIT THEN
  DUP [CHAR] D = IF DROP DELETE EXIT THEN
  BL <> IF HELP THEN ;
: MONTH-ARGUMENT ( -- flag )            \ "YYYY-MM", from 1600-01
  ARGS P !  BLANKS
  TWO 100 * TWO + YEAR !
  PEEK [CHAR] - <> IF 0 EXIT THEN  SKIP
  TWO DUP MONTH !  1 13 WITHIN
  PEEK 0= PEEK BL = OR AND  YEAR @ 1600 10000 WITHIN AND ;
: CAL ( -- )
  MONTH-ARGUMENT 0= IF ." Usage: FORTH CAL.FTH YYYY-MM, from 1600-01" CR BYE THEN
  HERE UNUSED + 64 - LIMIT !
  LOAD 0= IF BYE THEN
  SHOW  BEGIN COMMAND AGAIN ;

CAL
