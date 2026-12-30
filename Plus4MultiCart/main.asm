; C16/Plus4 MultiCart
; Copyright (c) 2025 SukkoPera <software@sukkology.net>
; Thanks to siz, zzarko, cbmuser and ytm!
;
; SPDX-License-Identifier: GPL-3.0-or-later

; Support for Exomizer level-compressed payloads (Comment out if unwanted, do not set to 0)
EXO = 1

; Support for additional payloads in slot2, disabling this only makes sense if building a function ROM (Again, comment
; out). See Plus4MultiCartExtension for more info.
SLOT2 = 1

!addr {
    ; Our variables
    * = $d0
from_ptr: * = * + 2
to_ptr: * = * + 2
    ZPTMP = from_ptr
    ;~ TMP0: * = * = * + 1
    ;~ TMP1: * = * = * + 1
    TMP0 = from_ptr
    TMP1 = from_ptr + 1
payload_size: * = * + 2

    INPUT = $885a
    INPUT_BUFFER = $0200

    ; KERNAL & BASIC definitions
    CURBNK = $fb                        ; Current bank configuration to/from KERNAL
    BNKSEL = $fdd0                      ; Used to switch banks

    BNKVEC = $02fe                      ; Vector for function cart. users
    IRQVEC = $0314

    LONGJMP_DEST = $05f0                ; Long jump address for banking 'long' routine (longjmp)
    LONGJMP_A = $05f2                   ; A for/from routing being long-jumped to (fetarg)
    LONGJMP_X = $05f3                   ; X for/from routing being long-jumped to (fetxrg)
    LONGJMP_S = $05f4                   ; S(tatus) for/from routing being long-jumped to (fetsrg)
    
    fetptr = $be
    FETCHL = $fc7f

    INITCZ = $802e                      ; Init BASIC
    INITV = $8117                       ; Init BASIC vectors
    LNKPRG = $8818

    TOQM = $dc9b                        ; Turn off Insert/Reverse/Flash
    SRT = $fcf1                         ; JMP to IRQ routine for cartridge
    LONGJMP = $fcfa                     ; Call a subroutine in another bank
    CINT = $ff81                        ; Initialize screen editor
    IOINIT = $ff84                      ; Initialize I/O devices
    RAMTAS = $ff87                      ; RAM Test
    RESTOR = $ff8a                      ; Restore IRQ vectors to initial values
    BSOUT = $ffd2                       ; Send a byte to output channel (or print char)

    BASIC_PROGRAM_START = $2b           ; TXTTAB
    BASIC_VARIABLES_START = $2d         ; VARTAB
    BASIC_ARRAYS_START = $2f            ; ARYTAB
    BASIC_ARRAYS_END = $31              ; STREND
    SAVE_ADDRESS_END = $9d              ; EAL/EAH
    
    BASIC_RUN = $8bbe                   ; Should actually be $8bbc
    BASIC_NEWSTT = $8bdc

    FKEY_LENGTHS = $055f                ; KEYBUF, 8 bytes (one per Fkey) up to $0566
    FKEY_STRINGS = $0567                ; PKYBUF, 128 bytes up to $05e6

    CURRENT_DEVICE = $ae

    TED_CURSOR_POS_HI = $ff0c           ; 2 MSBs only
    TED_CURSOR_POS_LO = $ff0d

    KEYBOARD_BUFFER_SIZE = $ef          ; NDX
    KEYBOARD_STROBE = $fd30
    KEYBOARD_LATCH = $ff08

    TAPEBUF = $0332
    DEST = $1001
    TRAMPOLINE1_DEST = $05f5            ; Decimal 1525
    TRAMPOLINE2_DEST = $62a             ; Decimal 1578
    
    SLOT2_ENTRY_POINT = $8000
    SLOT2_SIGNATURE_OFFSET = $8006
    SLOT2_PAYLOAD_TABLE_OFFSET = $8020
}

TAPE_BUFFER_SIZE = 193

DEFAULT_DEVICE_NUMBER = 8

; Low ROM covers $8000-$bfff
* = $8000
coldstart_jmp:
    jmp coldstart                       ; Cold start
warmstart_jmp:
    jmp warmstart                       ; Warm start

cart_type:
    !byte $9                            ; If this is 1, the cart is started immediately, other values are stored at
                                        ; $05EC-$05EF and used for "delayed start" via banner
cart_signature:
    !text "CBM"

;-----------------------------------------------------------------------------------------------------------------------
; TRAMPOLINE
;-----------------------------------------------------------------------------------------------------------------------
; This is used to start the cart when SYS XXXX (as per banner) is run from BASIC
; Note that this code is fully relocatable.
;
; This code was contributed by ytm, thanks a lot!
;-----------------------------------------------------------------------------------------------------------------------
trampoline:
    lda #0                              ; This is crucial, not sure why...
    sta LONGJMP_S
    lda #<warmstart_jmp
    sta LONGJMP_DEST
    lda #>warmstart_jmp
    sta LONGJMP_DEST + 1
    lda CURBNK                          ; Current bank
trampoline_tgt_bank = * + 1
    ldx #5                              ; Target bank: Assume function ROMs, this is patched when code is installed as trampoline 2
    jmp LONGJMP
trampoline_end:

trampoline_size = trampoline_end - trampoline

;-----------------------------------------------------------------------------------------------------------------------
; CARTRIDGE INITIALIZATION (COLD)
;-----------------------------------------------------------------------------------------------------------------------
; This code installs the banner message and code, so that our program can be run by pressing F1/F2+RETURN in BASIC.
; If the ROM is running as the Function ROM, the banner will be installed on F1, otherwise on F2. So this code doesn't
; handle 2 cartridges at the same time very well. Indeed, the C16 only has a single cartridge slot but you never know...
;
; Again, the code here was contributed by ytm, thanks a lot!
;-----------------------------------------------------------------------------------------------------------------------
KROW_NKEYS: ; 0-9
    !byte $ef, $7f, $7f, $fd, $fd, $fb, $fb, $f7, $f7, $ef
KCOL_NKEYS:
    !byte $f7, $fe, $f7, $fe, $f7, $fe, $f7, $fe, $f7, $fe

coldstart:
.check_hotkey:
    ; Check for startup hotkeys
    lda #$fd                            ; Check for Shift/Caps Lock
    jsr read_keyboard
    and #$80
    bne +
    jmp warmstart                       ; C= pressed, warm-start the payload straight away!

    ; Number keys: Select bit
+   ldx #9
-   lda KROW_NKEYS, x
    jsr read_keyboard
    cmp KCOL_NKEYS, x
    beq .nkey_pressed
    dex
    bpl -
    jmp .normal_coldstart

.nkey_pressed:
    ; We have the pressed number in X
    txa
    bne +
    lda #10                             ; '0' starts entry #10
+   jmp copy_start

.normal_coldstart:
+   ldy #0
    sty TMP0
    lda CURBNK
    and #$03
    cmp #1                              ; Are we running from FN LO?
    beq +                               ; Yes
    iny
    lda FKEY_LENGTHS
    sta TMP0                            ; TMP0 = 0 if ROM is FN LO, length of definition for the F1 key otherwise
+   sty TMP1                            ; TMP1 = 0 if ROM is FN LO, 1 otherwise

.check_space:
    ; Make space in the Function key definition table for the new command
    ldx TMP1
    lda #banner_size
    cmp FKEY_LENGTHS,x                  ; Check length of F1 definition if ROM is FN LO, F2 otherwise
    beq .space_good                     ; There is exactly as much space as needed
    bcc .space_too_much                 ; There is TOO MUCH space

    ; There is not enough space, shift existing strings FORWARD
    ldy #(127 - 1)                      ; Max size of FKEY_STRINGS - 1
-   lda FKEY_STRINGS,y
    sta FKEY_STRINGS + 1,y
    dey
    cpy TMP0
    bne -

    lda FKEY_STRINGS,y
    sta FKEY_STRINGS + 1,y
    inc FKEY_LENGTHS,x
    jmp .check_space

.space_too_much:
    ; Shift existing strings BACKWARDS
    ldy TMP0
-   lda FKEY_STRINGS + 1,y
    sta FKEY_STRINGS,y
    iny
    bpl -
    dec FKEY_LENGTHS,x
    jmp .check_space

.space_good:
    ; Space is good, proceed copying the banner
    ldx TMP0
    ldy #0
-   lda sys_cmd,y
    beq +
    sta FKEY_STRINGS,x
    inx
    iny
    jmp -

+   ldy #0                              ; Don't clear X!
-   lda cart_name,y
    beq +
    sta FKEY_STRINGS,x
    inx
    iny
    jmp -

    ; Patch the banner if running from cartridge slot
+   ldy TMP0
    ldx TMP1
    beq +                               ; Skip if ROM is FN LO
    lda #'7'                            ; Trampoline for F2 will be setup at 1578 (53 bytes down), so patch the Fkey
    sta FKEY_STRINGS + 5,y              ; definition: this is so that a plugged cart will not override the Function ROMs
    lda #'8'                            ; Too bad these must be hardcoded :(
    sta FKEY_STRINGS + 6,y              ; 5/6 are the lengths of "SYS15", Y contains the length of the definition for F1

    ; Set up banner on Fx
+   lda #banner_size
    sta FKEY_LENGTHS,x

    ; Copy the trampoline
    ldy TMP1                             ; F1
    beq +
    ldy #(TRAMPOLINE2_DEST - TRAMPOLINE1_DEST)  ; Add 53 bytes for F2 trampoline
+   ldx #0
-   lda trampoline,x
    sta TRAMPOLINE1_DEST,y
    iny
    inx
    cpx #trampoline_size
    bcc -

    ; Patch the target bank in the trampoline code for F2 trampoline
    lda TMP1
    beq +
    lda CURBNK
    sta TRAMPOLINE2_DEST + trampoline_tgt_bank - trampoline

    ; Finally print the banner!
+   lda CURBNK
    and #$03
    tax
    sta BNKSEL,x                        ; Replace high part of ROM with KERNAL, message is in low ROM so it will still be accessible
    lda #' '                            ; Start with a space to align with "BASIC..."
    jsr BSOUT
    ldx #0                              ; Then do the cart name
-   lda cart_name,x
    beq +
    jsr BSOUT
    inx
    bne -
+   ldx #0                              ; Finally add "on key Fx"
-   lda on_key_fx,x
    beq +
    jsr BSOUT
    inx
    bne -
+
    ; Banner stops short of the actual Fkey number, so add it
    clc
    lda TMP1
    adc #'1'
    jsr BSOUT
    lda #$0d
    jsr BSOUT

    ;~ lda  $ae ; default device disk #8
    ;~ bne  +
    ;~ lda  #8
    ;~ sta  $ae
+   rts

;-----------------------------------------------------------------------------------------------------------------------
; CARTRIDGE INITIALIZATION (WARM)
;-----------------------------------------------------------------------------------------------------------------------
; Execution starts here, but what we do is to prepare the cartridge environment and resort to the KERNAL for actually
; starting the "real" code.
;
; Most of the code here comes from https://github.com/cbmuser/gamecart_plus-4
;-----------------------------------------------------------------------------------------------------------------------
warmstart:
    sei

init_for_real:
    lda CURBNK                          ; Contains startup bank
    pha
    and #$03
    tax                                 ; Bank in the low part of the ROM + KERNAL
    sta BNKSEL,x

    jsr IOINIT                          ; Initialize I/O devices
    jsr RAMTAS                          ; RAM Test
    pla
    sta CURBNK                          ; Tell KERNAL IRQ handler which bank to restore (Note this must be done *here*)

    jsr RESTOR                          ; Restore IRQ vectors to initial values
    jsr CINT                            ; Initialize screen editor
    jsr TOQM                            ; Prevent the screen from blinking in green characters!

    ; Not sure why, but the procedure to start a cartridge is to set the SRT routine as a IRQ handler and tell it
    ; where the cart code starts, so let's comply!
    lda #<cart_start
    sta BNKVEC
    lda #>cart_start
    sta BNKVEC + 1
    lda #<SRT
    sta IRQVEC
    lda #>SRT
    sta IRQVEC + 1
    cli                                 ; Restore interrupts and let the KERNAL handler do the job

    ; Infinite loop, IRQ will let the code jump elsewhere
    jmp *
    
;-----------------------------------------------------------------------------------------------------------------------
read_keyboard:
;-----------------------------------------------------------------------------------------------------------------------
    sta KEYBOARD_STROBE
    lda #$ff                            ; Avoid interference from joysticks
    sta KEYBOARD_LATCH
    lda KEYBOARD_LATCH
    rts


;-----------------------------------------------------------------------------------------------------------------------
; PROGRAM START
;-----------------------------------------------------------------------------------------------------------------------
; OK, this is where our "real" code finally starts!
;-----------------------------------------------------------------------------------------------------------------------
cart_start:
    lda #0                              ; Selector menu
    
    ; We get to this point both for the cart warm start (which will jump above and load A with 0) and by a LONGJMP from
    ; the selector menu, in which case A will be preloaded with the number of the selected payload
copy_start:
    !addr payload_start = payload_table + 2
    !addr payload_end = payload_table + 4
    !addr payload_flags = payload_table + 6

    ; First of all copy the startup code to the tape buffer, we assume the code fits the buffer
.copy_startup_code:
    pha
    lda #<tapebuf_code_start
    sta from_ptr
    lda #>tapebuf_code_start
    sta from_ptr + 1
    ldy #tapebuf_code_end - tapebuf_code_start
-   lda (from_ptr),y
    sta TAPEBUF,y
    dey
    bpl -

    pla                                 ; Bring back selected payload number
    
copy_start_shortcut:
    asl                                 ; * 8 => Turn selected program ID into offset into payload_table
    asl
    asl
    tax                                 ; Offset will stay into X for all of the code below
    
    ; Calculate payload size, this will be useful later in order to set some BASIC internal variables
    sec
    lda payload_end, x
    sbc payload_start, x
    sta payload_size
    lda payload_end + 1, x
    sbc payload_start + 1, x
    sta payload_size + 1
    
    ; Prepare to copy the payload to the destination address
!ifdef EXO {
    lda payload_flags, x
    and #(1 << 0)                       ; Bit 0 says whether the payload is compressed (1) or not (0)
    bne .load_compressed
}

.load_uncompressed:
    lda payload_start, x
    sta from_ptr
    lda payload_start + 1, x
    sta from_ptr + 1
    lda #<DEST
    sta to_ptr
    lda #>DEST
    sta to_ptr + 1

    ; Do the copy (could probably be optimized)
copy_begin:
--  ldy #0
-   lda (from_ptr),y
    sta (to_ptr),y
    iny
    bne -
    lda from_ptr + 1
    cmp payload_end + 1, x            ; Payload end high byte
    beq copy_done
    inc from_ptr + 1
    inc to_ptr + 1
    jmp --

copy_done:
    ; Payload copy is complete, but we need to correct the bank number in a few places in the selector menu (Payload #0)
    cpx #0
    bne +
    lda CURBNK
    sta patch_bank_num1
    sta patch_bank_num2
    sta patch_bank_num3
    
    ; Go!
+   jmp payload_startup

!ifdef EXO {
    ; For compressed payloads, we rely on exomizer's exodecrunch.asm module
.load_compressed:
    lda payload_start, x
    sta exod_next_byte
    lda payload_start + 1, x
    sta exod_next_byte + 1
    jsr exod_decrunch                   ; This will call exod_get_crunched_byte (in RAM) every time it needs a byte
    jmp payload_startup
}

tapebuf_code_start:
!pseudopc TAPEBUF {
;-----------------------------------------------------------------------------------------------------------------------
payload_startup:
;-----------------------------------------------------------------------------------------------------------------------
; This subroutine starts a payload that has been copied to memory
;-----------------------------------------------------------------------------------------------------------------------
    ; Clear the cart startup vector
    sei
    lda #$00
    sta BNKVEC
    sta BNKVEC + 1

    ; Bank out the cart ROM and bank in BASIC
    ; This is why this function must be copied to RAM and run from there :)
    sta BNKSEL               ; BASIC + KERNAL
    sta CURBNK              ; A is still 0

    ; Initialize BASIC by hand
    jsr RESTOR              ; Restore IRQ vectors to initial values (again, in order to switch to standard IRQ handler)
    jsr INITV               ; Init BASIC vector
    jsr INITCZ              ; Init BASIC RAM
    jsr LNKPRG              ; Rechain program lines (recalculate lines links)

    ; Setup some BASIC locations
    ; This part is crucial for BASIC programs, not so much for ASM program that just run by a single SYS statement and
    ; do not use variables
    lda #<DEST
    sta BASIC_PROGRAM_START
    lda #>DEST
    sta BASIC_PROGRAM_START + 1

    clc
    lda BASIC_PROGRAM_START
    adc payload_size
    sta BASIC_VARIABLES_START
    sta BASIC_ARRAYS_START
    sta BASIC_ARRAYS_END
    sta SAVE_ADDRESS_END

    lda BASIC_PROGRAM_START + 1
    adc payload_size + 1
    sta BASIC_VARIABLES_START + 1
    sta BASIC_ARRAYS_START + 1
    sta BASIC_ARRAYS_END + 1
    sta SAVE_ADDRESS_END + 1

    ;~ ; Reset stack pointer
    ;~ ldx #$ff
    ;~ txs

    ;~ ; Clear keyboard buffer
    ;~ lda #$00
    ;~ sta KEYBOARD_BUFFER_SIZE
    
    ; Restore the default device number
    lda #DEFAULT_DEVICE_NUMBER
    sta CURRENT_DEVICE
    
    ; Hide cursor
    lda #$03
    sta TED_CURSOR_POS_HI
    lda #$ff
    sta TED_CURSOR_POS_LO

    ; Perform RUN
    cli
    jsr BASIC_RUN
    jmp BASIC_NEWSTT
    
!ifdef EXO {
;-----------------------------------------------------------------------------------------------------------------------
exod_get_crunched_byte:
;-----------------------------------------------------------------------------------------------------------------------
; This subroutine provides the next byte to be decompressed. It will be called as many times as the number of compressed
; input bytes. It MUST preserve X and Y and must not modify the state of the carry nor the overflow flag.
; This has to be in RAM since it relies on self-modifying code in order to be bleedin' faaaaast!
;-----------------------------------------------------------------------------------------------------------------------
    ;~ php                              ; Preserve flags

exod_next_byte = * + 1
    !addr dummy = $1234                 ; Placeholder address to be modified
    
    lda dummy
    
    inc exod_next_byte
    bne @done
    inc exod_next_byte + 1
    
@done:
    ;~ plp
    
    rts
}
}
tapebuf_code_end:

tapebuf_code_len = tapebuf_code_end - tapebuf_code_start
!if (tapebuf_code_len > TAPE_BUFFER_SIZE) {
    !error "Tape buffer code too large"
}


;-----------------------------------------------------------------------------------------------------------------------
; Payload selection menu
;-----------------------------------------------------------------------------------------------------------------------
; This is basically payload 0
;-----------------------------------------------------------------------------------------------------------------------

payload00_start:
!pseudopc DEST {
    ; BASIC Bootstrap code
    ;~ * = $1001
    !word nextln, 2025                   ; second word is line number
    !byte $9e                            ; SYS
    !pet "4109"                          ; Address (in string format)
    !byte 0                              ; End of instruction
nextln:
    !byte 0, 0                           ; End of BASIC program

    * = 4109
show_menu:
!zone show_menu {
    sei                                 ; Disable interrupts since we'll be banking out the BASIC ROM
    
    ; Reset a few things in case of multiple re-runs
!ifdef SLOT2 {
    lda #0
    sta .slot2first_entry
}

    ;~ ldx CURBNK
    ;~ sta BNKSEL, x
    lda #<cart_name
    ldy #>cart_name
    jsr .printzs
    ;~ sta BNKSEL                           ; Back to slot 0
    lda #'\r'
    jsr BSOUT
    lda #'\r'
    jsr BSOUT
    
    lda #1                              ; Start from slot 1, skipping menu entry
    
    ; Print slot number
--  pha
    cmp #10
    bcs +                               ; >= 10?
    
    ; < 10, print a space and then the digit
    pha                                 ; Units digit to stack
    lda #' '                            ; Align units
    jsr BSOUT
    jmp .print_units_digit
    
    ; If >= 10 we print the tens digit, then the units digit
+   pla
    pha
    ldx #0
    sec
-   inx                                 ; Count how many times we can subtract 10
    sbc #10
    cmp #10
    bcs -                               ; > 10?
    pha                                 ; No, we have remainder of division by 10, i.e. unit digit, push on stack
    txa
    clc
    adc #'0'                            ; Tens digit
    jsr BSOUT
    
    ; Get here with the unit digit on the stack
.print_units_digit:
    pla
    clc
    adc #'0'
    jsr BSOUT
    
    lda #' '
    jsr BSOUT
    
.load_tbl:
    pla
    pha
    jsr .load_tbl_entry
    
    lda .tblentry, x
    ldy .tblentry + 1, x
    jsr .printzs
    lda #'\r'
    jsr BSOUT
    
    ; Check if the next entry is the last one
    pla                                 ; A=Slot number
    pha
    tax
    inx
    txa
    jsr .load_tbl_entry
    lda .tblentry + 1
    beq .listdone                       ; We just did the last entry
    
    pla                                 ; Pop out number of current entry
    clc
    adc #1                              ; Increment
    bne --                              ; And loop for next entry
    
.listdone:
!ifdef SLOT2 {
    lda .slot2first_entry               ; Have we done the entries from the local slot or also those from slot 2?
    bne .reallydone
        
    ; Check if we have slot 2 extension
.slot2check:
    lda #<SLOT2_SIGNATURE_OFFSET
    sta fetptr                          ; Target address lo
    lda #>SLOT2_SIGNATURE_OFFSET
    sta fetptr + 1                      ; Hi

    ldy #3                              ; Offset from address
-   lda #0                              ; Our bank
    ldx #$0f                            ; Target bank: Slot 2 lo + hi
    jsr FETCHL
    cmp .slot2signature, y
    bne .reallydone
    dey
    bpl -

    ; Signature found, we have the extension in slot 2
.slot2found:
    ; Patch some functions so that they fetch data from slot 2
    lda #$0f                            ; Slot 2 lo + hi
    sta patch_bank_num2
    sta patch_bank_num3
    
    ; Keep printing
    pla
    clc
    adc #1
    sta .slot2first_entry               ; Next entry will be the first of slot 2
    jmp --
}

.reallydone:
    pla                                 ; The last printed entry corresponds to the number of total entries
    sta .n_entries_total
    cli
    
    ; Print prompt for number, wait for input, parse it and act accordingly
    lda #'\r'
    jsr BSOUT
.prompt:
    lda #'?'
    jsr BSOUT
    lda #' '
    jsr BSOUT
    
    jsr INPUT
    lda INPUT_BUFFER
    jsr .str_to_int
    bcs .prompt
    beq .exit
    cmp .n_entries_total
    beq .activate_payload               ; = n_entries_total is good
    bcs .prompt                         ; > n_entries_total is not
                                        ; < n_entries_total is also good and it just falls through
                                        
.activate_payload:
    ; We get here with payload number (1 - n_entries_total) in A
!ifdef SLOT2 {
    ldx .slot2first_entry               ; Do we have slot 2 entries? (Use X to preserve A)
    beq .activate_from_curslot          ; No!
    cmp .slot2first_entry               ; Yes, check if chosen entry >= first slot 2 entry
    bcs .activate_from_slot2
}

.activate_from_curslot:
    sta LONGJMP_A    
    sei                                 ; The payload copy will have to run with interrupts disabled just like when it's called at cart startup
    php
    pla                                 ; Current CPU status is now in A, including disable interrupts flag
    sta LONGJMP_S
    lda #<copy_start_shortcut
    sta LONGJMP_DEST
    lda #>copy_start_shortcut
    sta LONGJMP_DEST + 1
    lda CURBNK                          ; Current bank (will be 0) - This can even be removed since we'll never return
patch_bank_num1 = * + 1
    ldx #$0                             ; Target bank, patched in
    jmp LONGJMP

!ifdef SLOT2 {
.activate_from_slot2:
    sec
    sbc .slot2first_entry               ; Slot 2 payload is 0-based
    sta LONGJMP_A
    sei
    php
    pla                                 ; Current CPU status is now in A, including disable interrupts flag
    sta LONGJMP_S
    lda #<SLOT2_ENTRY_POINT
    sta LONGJMP_DEST
    lda #>SLOT2_ENTRY_POINT
    sta LONGJMP_DEST + 1
    lda CURBNK                          ; Current bank (will be 0)
    ldx #$0f                            ; Target bank
    jmp LONGJMP
}

.exit:
    rts

!ifdef SLOT2 {
.slot2signature: !pet "mcrt"
.slot2first_entry: !byte 0
}
.n_entries_total: !byte 0
.tblentry: !fill 8

;-----------------------------------------------------------------------------------------------------------------------
.str_to_int:
;-----------------------------------------------------------------------------------------------------------------------
; Convert string in INPUT_BUFFER to 8-bit integer value
; OUT: A=Integer value
;-----------------------------------------------------------------------------------------------------------------------
    ldy #0                              ; Y holds temporary result
    ldx #0
--  lda INPUT_BUFFER,x                  ; Get next char in buffer
    beq +

    ; Current char to stack
    sec
    sbc #'0'                            ; ASCII -> Int
    sta .adc_op2
    
    ; Multiply current result by 10
    sty .adc_op1
    tya
    ldy #9                              ; * 10 => Sum 9 times
    clc
.adc_op1 = * + 1
-   adc #0                              ; #0 => Placeholder, self-modifying
    bcs +                               ; Bail out with carry set if number is too big
    dey
    bne -
    
    ; Add current digit
.adc_op2 = * + 1
    adc #0                              ; #0 => Placeholder, self-modifying
    bcs +                               ; Bail out with carry set
    tay                                 ; Result back to Y
    
    ; Next char
    inx
    jmp --
    
    ; Done, move results to A
+   tya
    rts

;-----------------------------------------------------------------------------------------------------------------------
.load_tbl_entry:
;-----------------------------------------------------------------------------------------------------------------------
!ifdef SLOT2 {
    ldy .slot2first_entry
    beq @from_curslot                   ; Working on entries from current slot?

@from_slot2:
    sec
    sbc .slot2first_entry
    asl                                 ; Turn slot number to offset into table (8 bytes per entry)
    asl
    asl
    clc
    adc #<SLOT2_PAYLOAD_TABLE_OFFSET
    sta fetptr
    lda #>SLOT2_PAYLOAD_TABLE_OFFSET
    adc #0
    sta fetptr + 1
    jmp @load
}
@from_curslot:
    asl
    asl
    asl
    clc
    adc #<payload_table
    sta fetptr
    lda #>payload_table
    adc #0
    sta fetptr + 1
    
@load:
    ldy #7

-   lda #0
patch_bank_num2 = * + 1
    ldx #$0                             ; Correct bank number patched in
    jsr FETCHL
    sta .tblentry, y
    dey
    bpl -
    
    rts
    
;-----------------------------------------------------------------------------------------------------------------------    
.printzs:
;-----------------------------------------------------------------------------------------------------------------------
; Print zero-terminated string
; Should be replaceable with $8ffa but that seems to require the BASIC ROM
; IN: A=String address (Low), Y=String address (High)
;-----------------------------------------------------------------------------------------------------------------------
    sta fetptr
    sty fetptr + 1
    ldy #0
    
-   lda #0
patch_bank_num3 = * + 1
    ldx #$0                             ; Correct bank number patched in
    jsr FETCHL
    beq +
    jsr BSOUT
    iny
    jmp -
+   rts

}
}   ; !pseudopc DEST
payload00_end:

payload00_size = payload00_end - payload00_start


;-----------------------------------------------------------------------------------------------------------------------
; DATA
;-----------------------------------------------------------------------------------------------------------------------
SYS_CMD = "SYS1525:"
sys_cmd:
    !text SYS_CMD, $00
on_key_fx:
    !text " ON KEY F", $00
banner_size = len(SYS_CMD) + cart_name_len

;-----------------------------------------------------------------------------------------------------------------------
; INCLUDES
;-----------------------------------------------------------------------------------------------------------------------
!ifdef EXO {
    !addr {
        exod_zp_len_lo = $e0
        exod_zp_len_hi = exod_zp_len_lo + 1
        exod_zp_src_lo  = $e2
        exod_zp_src_hi  = exod_zp_src_lo + 1
        exod_zp_bits_hi = $e4
        exod_zp_ro_state = $e5
        exod_zp_bitbuf  = $e6
        exod_zp_dest_lo = $e7
        exod_zp_dest_hi = exod_zp_dest_lo + 1

        exod_decrunch_table = TAPEBUF + tapebuf_code_len
    }

    MAX_SEQUENCE_LENGTH_256 = 1
    !src "exodecrunch.asm"
}

;-----------------------------------------------------------------------------------------------------------------------
; PAYLOAD DATA
;-----------------------------------------------------------------------------------------------------------------------
!align 255, 0
payload_data_start:
    +contents

;-----------------------------------------------------------------------------------------------------------------------
; END PADDING
;-----------------------------------------------------------------------------------------------------------------------
empty_spaces:               ; What are we living for?
    ;~ !fill $c000 - *, $ea
    !fill $ffff - * + 1, $ea
