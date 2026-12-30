; C16/Plus4 MultiCart Extension
; Copyright (c) 2025-2026 SukkoPera <software@sukkology.net>
; Thanks to siz, zzarko, cbmuser and ytm!
;
; SPDX-License-Identifier: GPL-3.0-or-later
;
; To be used together with Plus4MultiCart!

!addr {
    ; Our variables
    * = $d0
from_ptr: * = * + 2
to_ptr: * = * + 2
payload_size: * = * + 2

    ; These MUST match the values from Plus4MultiCart!
    payload_startup = $0332             ; AKA TAPEBUF
    exod_get_crunched_byte = $382
    exod_next_byte = $383
    DEST = $1001
}

; This one as well!
tapebuf_code_len = 92

; Support for Exomizer level-compressed payloads (Comment out if unwanted, do not set to 0)
EXO = 1

;-----------------------------------------------------------------------------------------------------------------------
; EXTENSION CARTRIDGE HEADER
;-----------------------------------------------------------------------------------------------------------------------
	* = $8000
start_jmp:
    jmp activate_payload
future_extension:
	!byte $00, $00, $00
cart_signature:
    !text "MCRT"
    
;-----------------------------------------------------------------------------------------------------------------------
; PAYLOAD DATA
;-----------------------------------------------------------------------------------------------------------------------
; This is at a fixed position in the extension ROM, so that the main ROM can find it
;-----------------------------------------------------------------------------------------------------------------------
	* = $8020
payload_data_start:
	+contents

;-----------------------------------------------------------------------------------------------------------------------
; CODE THAT COPIES A PAYLOAD TO RAM AND JUMPS TO IT
;-----------------------------------------------------------------------------------------------------------------------
; This is pretty much the same code as copy_start in the main ROM, but note that we don't copy the payload startup code
; to the tape buffer, we rather rely on the fact that it was already copied there to start the selector menu and it was
; left untouched since then.
;-----------------------------------------------------------------------------------------------------------------------
activate_payload:
    !addr payload_start = payload_table + 2
    !addr payload_end = payload_table + 4
    !addr payload_flags = payload_table + 6

	; We enter with payload number in A, 0-based
    asl									; * 8 => Turn selected program ID into offset into payload_table
    asl
    asl
    tax
    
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
    and #(1 << 0)						; Bit 0 says whether the payload is compressed (1) or not (0)
    bne .load_compressed
    
.load_uncompressed:
}
    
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
    ; Payload copy is complete, go!
+   jmp payload_startup

!ifdef EXO {
	; For compressed payloads, we rely on exomizer's exodecrunch.asm module
.load_compressed:
    lda payload_start, x
    sta exod_next_byte
    lda payload_start + 1, x
    sta exod_next_byte + 1
    jsr exod_decrunch					; This will call exod_get_crunched_byte (in RAM) every time it needs a byte
    jmp payload_startup
}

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

        exod_decrunch_table = payload_startup + tapebuf_code_len
    }

    MAX_SEQUENCE_LENGTH_256 = 1
    !src "exodecrunch.asm"
}

;-----------------------------------------------------------------------------------------------------------------------
; END PADDING
;-----------------------------------------------------------------------------------------------------------------------
empty_spaces:               ; What are we living for?
    !fill $ffff - * + 1, $ea
