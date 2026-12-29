; CAL YYYY-MM: month view and appointments, stored as text in AGENDA.TXT.
; Each line is "YYYY-MM-DD HH:MM text", so the alphabetical order is the order
; in time and the file can also be edited with ED.
; Every change is saved at once; a failed save leaves the previous file intact.
        include "minios.inc"
        org APP_BASE

LINE        equ 80
TEXT_LIMIT  equ APP_TOP-1

start:
        call OS_ARGS
        call two_digits
        jr c,usage
        ld (century),a
        call two_digits
        jr c,usage
        ld (year),a
        ld a,(hl)
        cp '-'
        jr nz,usage
        inc hl
        call two_digits
        jr c,usage
        dec a
        cp 12
        jr nc,usage
        inc a
        ld (month),a
        ld a,(hl)
        or a
        jr z,.range
        cp ' '
        jr nz,usage
.range:                         ; the Gregorian calendar starts in October 1582
        ld a,(century)
        cp 16
        jr c,usage
        call load
        ret c
        jr show
usage:
        ld hl,usage_text
        jp OS_PUTS

show:
        call month_view
        call month_list
command:
        ld hl,prompt_text
        call OS_PUTS
        ld hl,buffer
        ld b,LINE
        call OS_GETLINE
        jr c,command
        ld hl,buffer
        ld a,(hl)
        inc hl
        and $df
        jr z,command
        cp 'Q'
        ret z
        cp 'N'
        jr z,next_month
        cp 'P'
        jr z,previous_month
        cp 'A'
        jp z,add_entry
        cp 'D'
        jp z,delete_entry
        cp 'L'
        jr z,show
        ld hl,help_text
        call OS_PUTS
        jr command

next_month:
        ld hl,month
        inc (hl)
        ld a,(hl)
        cp 13
        jp c,show
        ld (hl),1
        ld hl,year
        inc (hl)
        ld a,(hl)
        cp 100
        jp c,show
        ld (hl),0
        ld hl,century
        inc (hl)
        ld a,(hl)
        cp 100
        jp c,show
        dec (hl)                ; stay on December 9999
        ld a,99
        ld (year),a
        ld a,12
        ld (month),a
        jp show

previous_month:
        ld hl,month
        dec (hl)
        jp nz,show
        ld (hl),12
        ld hl,year
        ld a,(hl)
        dec (hl)
        or a
        jp nz,show
        ld (hl),99
        ld hl,century
        dec (hl)
        ld a,(hl)
        cp 16
        jp nc,show
        inc (hl)                ; stay on January 1600
        xor a
        ld (year),a
        inc a
        ld (month),a
        jp show

; ---- calendar arithmetic ---------------------------------------------------

; A = number of days in the current month.
month_days:
        ld a,(month)
        cp 2
        jr z,.february
        ld hl,lengths-1
        ld e,a
        ld d,0
        add hl,de
        ld a,(hl)
        ret
.february:
        ld a,(year)
        or a
        jr nz,.common
        ld a,(century)          ; century years: only multiples of 400
.common:
        and 3
        ld a,29
        ret z
        dec a
        ret

; A = weekday of the first day of the month, 0 = Monday.
; Sakamoto: (y + y/4 - y/100 + y/400 + t[m] + d) mod 7, 0 = Sunday, where y is
; the previous year in January and February.
first_weekday:
        ld a,(century)
        ld b,a
        ld a,(year)
        ld c,a
        ld a,(month)
        cp 3
        jr nc,.year
        ld a,c
        dec c
        or a
        jr nz,.year
        ld c,99
        dec b
.year:                          ; B = century, C = year in the century
        ld h,0
        ld l,b
        ld d,h
        ld e,l
        add hl,hl               ; HL = B * 100 + C
        add hl,de
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,de
        add hl,hl
        add hl,hl
        ld e,c
        add hl,de
        ld d,h
        ld e,l
        srl d
        rr e
        srl d
        rr e
        add hl,de               ; + y / 4
        ld d,0
        ld e,b
        or a
        sbc hl,de               ; - y / 100
        srl e
        srl e
        add hl,de               ; + y / 400
        ld a,(month)
        push hl
        ld hl,offsets-1
        ld e,a
        add hl,de
        ld e,(hl)
        pop hl
        add hl,de               ; t[m] + 1 (first day) - 1 (Monday first)
        ld de,7
.modulo:
        or a
        sbc hl,de
        jr nc,.modulo
        add hl,de
        ld a,l
        ret

lengths: db 31,28,31,30,31,30,31,31,30,31,30,31
offsets: db 0,3,2,5,0,3,5,1,4,6,2,4

; ---- screen ----------------------------------------------------------------

month_view:
        call mark_days
        call newline
        ld a,(month)
        ld b,a
        ld hl,month_names
.name:
        dec b
        jr z,.title
.skip:
        ld a,(hl)
        inc hl
        or a
        jr nz,.skip
        jr .name
.title:
        call OS_PUTS
        ld a,' '
        call OS_PUTC
        ld a,(century)
        call put_two
        ld a,(year)
        call put_two
        ld hl,week_text
        call OS_PUTS
        call first_weekday
        ld c,a                  ; column of the next day
        or a
        jr z,.days
        ld b,a
.blank:
        ld hl,blank_text
        push bc
        call OS_PUTS
        pop bc
        djnz .blank
.days:
        call month_days
        ld b,a
        ld e,1
.day:
        ld a,e
        push bc
        push de
        call put_padded
        pop de
        push de
        ld hl,marks
        ld d,0
        add hl,de
        ld a,(hl)
        call OS_PUTC            ; a star when the day has appointments
        pop de
        pop bc
        inc e
        inc c
        ld a,c
        cp 7
        jr nz,.next
        ld c,0
        ld a,b
        dec a
        jr z,.next              ; the last line end is printed below
        push bc
        push de
        call newline
        pop de
        pop bc
.next:
        djnz .day
        call newline
        jp newline

; List this month's entries with the number used by D.
month_list:
        ld hl,text
        ld c,0
.next:
        call next_in_month
        jr c,.end
        inc c
        push hl
        push bc
        ld l,c
        ld h,0
        call OS_PUTDEC
        ld a,')'
        call OS_PUTC
        ld a,' '
        call OS_PUTC
        pop bc
        pop hl
        ld de,8                 ; the year and month are in the title
        add hl,de
.byte:
        ld a,(hl)
        inc hl
        cp 10
        jr z,.line
        cp 32
        jr c,.byte
        call OS_PUTC
        jr .byte
.line:
        push hl
        push bc
        call newline
        pop bc
        pop hl
        ld a,c
        inc a
        jr nz,.next             ; numbers end at 255
.end:
        ld a,c
        or a
        ret nz
        ld hl,none_text
        jp OS_PUTS

mark_days:
        ld hl,marks
        ld b,32
.clear:
        ld (hl),' '
        inc hl
        djnz .clear
        call build_prefix
        ld hl,text
.next:
        call next_in_month
        ret c
        push hl
        ld de,8
        add hl,de
        call two_digits
        jr c,.skip
        cp 32
        jr nc,.skip
        ld e,a
        ld d,0
        ld hl,marks
        add hl,de
        ld (hl),'*'
.skip:
        pop hl
        call skip_line
        jr .next

put_two:                        ; A = 0-99 as two digits
        call split
        push af
        ld a,b
        call OS_PUTC
        pop af
        jp OS_PUTC
put_padded:                     ; A = 0-99 in three columns
        call split
        push af
        push bc
        ld a,' '
        call OS_PUTC
        pop bc
        ld a,b
        cp '0'
        jr nz,.tens
        ld a,' '
.tens:
        call OS_PUTC
        pop af
        jp OS_PUTC
split:                          ; A -> B = tens digit, A = units digit
        ld b,'0'-1
.ten:
        inc b
        sub 10
        jr nc,.ten
        add a,10+'0'
        ret

newline:
        ld hl,newline_text
        jp OS_PUTS

; ---- lines -----------------------------------------------------------------

; Text "YYYY-MM-" for the current month.
build_prefix:
        ld hl,prefix
        ld a,(century)
        call .two
        ld a,(year)
        call .two
        ld (hl),'-'
        inc hl
        ld a,(month)
        call .two
        ld (hl),'-'
        ret
.two:
        call split
        ld (hl),b
        inc hl
        ld (hl),a
        inc hl
        ret

; HL = start of a line. Returns the first line from there that belongs to the
; month, or carry at the end of the text. BC is preserved.
next_in_month:
        ld de,(text_end)
        or a
        sbc hl,de
        add hl,de
        scf
        ret z
        push hl
        push bc
        ld de,prefix
        ld b,8
.compare:
        ld a,(de)
        cp (hl)
        jr nz,.differs
        inc hl
        inc de
        djnz .compare
        pop bc
        pop hl
        or a
        ret
.differs:
        pop bc
        pop hl
        call skip_line
        jr next_in_month

skip_line:
        ld a,(hl)
        inc hl
        cp 10
        jr nz,skip_line
        ret

; Two decimal digits at HL. A = value; carry when they are not digits.
two_digits:
        call .digit
        ret c
        ld b,a
        add a,a
        add a,a
        add a,b
        add a,a
        ld b,a
        call .digit
        ret c
        add a,b
        ret
.digit:
        ld a,(hl)
        sub '0'
        ret c
        cp 10
        ccf
        ret c
        inc hl
        ret

skip_spaces:
        ld a,(hl)
        cp ' '
        ret nz
        inc hl
        jr skip_spaces

; One or two digits at HL, ended by a space or zero. A = value, never zero.
small_number:
        call skip_spaces
        ld c,0
        ld b,3
.digit:
        ld a,(hl)
        sub '0'
        jr c,.end
        cp 10
        jr nc,.bad
        dec b
        jr z,.check             ; a third digit: only up to 255
.add:
        ld d,a
        ld a,c
        add a,a
        jr c,.bad
        add a,a
        jr c,.bad
        add a,c
        jr c,.bad
        add a,a
        jr c,.bad
        add a,d
        jr c,.bad
        ld c,a
        inc hl
        jr .digit
.check:
        inc b
        ld e,a
        ld a,c
        cp 26
        jr nc,.bad
        ld a,e
        jr .add
.end:
        ld a,(hl)
        or a
        jr z,.value
        cp ' '
        jr nz,.bad
.value:
        ld a,c
        or a
        ret nz
.bad:
        scf
        ret

; ---- changes ---------------------------------------------------------------

; A day HH:MM text
add_entry:
        call small_number
        jp c,bad_entry
        ld c,a
        push hl
        call month_days
        pop hl
        cp c
        jp c,bad_entry
        ld a,c
        push hl
        call split
        ld hl,entry+8
        ld (hl),b
        inc hl
        ld (hl),a
        inc hl
        ld (hl),' '
        ld hl,prefix
        ld de,entry
        ld bc,8
        ldir
        pop hl
        call skip_spaces
        push hl
        call two_digits
        jr c,.bad
        cp 24
        jr nc,.bad
        ld a,(hl)
        cp ':'
        jr nz,.bad
        inc hl
        call two_digits
        jr c,.bad
        cp 60
        jr nc,.bad
        ld a,(hl)
        cp ' '
        jr nz,.bad
        call skip_spaces
        or a
        jr z,.bad               ; an appointment needs a description
        pop hl
        ld de,entry+11
        ld b,0
.copy:
        ld a,(hl)
        or a
        jr z,.copied
        ld (de),a
        inc hl
        inc de
        jr .copy
.copied:
        ld a,10
        ld (de),a
        inc de
        ld hl,entry
        ex de,hl
        or a
        sbc hl,de
        ld b,h
        ld c,l                  ; BC = length with the line end
        ld hl,(text_end)
        add hl,bc
        ld de,TEXT_LIMIT+1
        or a
        sbc hl,de
        jp nc,agenda_full
        push bc
        call position           ; HL = where the entry belongs
        pop bc
        push hl
        push bc
        ex de,hl
        ld hl,(text_end)
        push hl
        or a
        sbc hl,de
        ex (sp),hl              ; HL = end, stack = bytes to move
        ld d,h
        ld e,l
        add hl,bc
        ld (text_end),hl
        ex de,hl
        pop bc
        ld a,b
        or c
        jr z,.gap
        dec hl
        dec de
        lddr
.gap:
        pop bc
        pop de
        ld hl,entry
        ldir
        jr save
.bad:
        pop hl
bad_entry:
        ld hl,format_text
        jp message
agenda_full:
        ld hl,full_text
message:
        call OS_PUTS
        jp command

; HL = first line that sorts after the new entry, or the end of the text.
position:
        ld hl,text
.line:
        ld de,(text_end)
        or a
        sbc hl,de
        add hl,de
        ret z
        push hl
        ld de,entry
.compare:
        ld a,(de)
        cp (hl)
        jr nz,.decided
        cp 10
        jr z,.after             ; identical lines: keep both
        inc hl
        inc de
        jr .compare
.decided:
        jr c,.found             ; the entry sorts first
.after:
        pop hl
        call skip_line
        jr .line
.found:
        pop hl
        ret

; D number
delete_entry:
        call small_number
        jr c,.missing
        ld b,a
        ld hl,text
.find:
        call next_in_month
        jr c,.missing
        dec b
        jr z,.found
        call skip_line
        jr .find
.missing:
        ld hl,missing_text
        jp message
.found:
        ld d,h
        ld e,l
        call skip_line
        push hl                 ; move the rest of the text over the line
        push de
        ex de,hl
        ld hl,(text_end)
        or a
        sbc hl,de
        ld b,h
        ld c,l
        pop de
        pop hl
        ld a,b
        or c
        jr z,.moved
        ldir
.moved:
        ld (text_end),de

save:
        ld hl,file
        call OS_CREATE
        jr c,.failed
        ld hl,(text_end)
        ld de,text
        or a
        sbc hl,de
        ld b,h
        ld c,l
        ex de,hl
        call OS_WRITE
        jr c,.failed
        call OS_CLOSE
        jp nc,show
.failed:
        ld l,a
        ld h,0
        push hl
        ld hl,failed_text
        call OS_PUTS
        pop hl
        call OS_PUTDEC
        call newline
        call load               ; show again what the card really holds
        jp nc,show
        ret

; Read AGENDA.TXT. A missing file is an empty agenda. Carry: message printed.
load:
        ld hl,text
        ld (text_end),hl
        ld hl,file
        call OS_OPEN
        jr nc,.read
        cp E_NOTFOUND
        ret z
.unreadable:
        ld hl,unreadable_text
.stop:
        call OS_PUTS
        scf
        ret
.read:
        ld hl,text
        ld bc,TEXT_LIMIT-text
        call OS_READ
        jr c,.unreadable
        ld hl,text
        add hl,bc
        ld (text_end),hl
        ld a,b
        or c
        ret z
        push hl
        ld hl,entry             ; anything left does not fit
        ld bc,1
        call OS_READ
        pop hl
        jr c,.unreadable
        ld a,b
        or c
        jr nz,.large
        dec hl
        ld a,(hl)
        cp 10
        ret z
        inc hl                  ; complete a last line without line end
        ld (hl),10              ; TEXT_LIMIT leaves room for it
        inc hl
        ld (text_end),hl
        or a
        ret
.large:
        ld hl,large_text
        jr .stop

usage_text:      db "Usage: CAL YYYY-MM, from 1600-01",13,10,0
prompt_text:     db "cal> ",0
help_text:       db "A day HH:MM text | D number | N next | P previous | L list | Q quit",13,10,0
week_text:       db 13,10," Mo  Tu  We  Th  Fr  Sa  Su",13,10,0
blank_text:      db "    ",0
none_text:       db "No appointments",13,10,0
format_text:     db "Use: A day HH:MM text",13,10,0
missing_text:    db "No such appointment",13,10,0
full_text:       db "Agenda full",13,10,0
failed_text:     db "Not saved, error ",0
unreadable_text: db "AGENDA.TXT cannot be read",13,10,0
large_text:      db "AGENDA.TXT is too large",13,10,0
newline_text:    db 13,10,0
month_names:     db "January",0,"February",0,"March",0,"April",0,"May",0,"June",0
                 db "July",0,"August",0,"September",0,"October",0,"November",0,"December",0
file:            db "AGENDA.TXT",0

century:  db 0
year:     db 0
month:    db 0
text_end: dw 0
prefix:   ds 8
marks:    ds 32
buffer:   ds LINE+1
entry:    ds LINE+16
text:
