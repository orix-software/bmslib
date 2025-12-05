
.export bms_set_name

.include "telestrat.inc"
.include "bms.inc"

.import bms_bank_save_state
.import bms_bank_restore_state
.import bms_switch_to_bank

.proc bms_set_name
    ;;@brief Set bank signature
    ;;@modifyA
    ;;@modifyY
    ;;@modifyY
    ;;@modifyMEM_RES For twil_set_bank_signature operation
    ;;@modifyMEM_RESB for twil_set_bank_signature operation
    ;;@inputA low byte of the bms struct pointer
    ;;@inputX high byte of the bms struct pointer
    ;;@inputMEM TR1  low byte of the name string pointer
    ;;@inputMEM TR2  high byte of the name string pointer
    ;;@inputMEM_libzp Bank backup
    ;;@```ca65
    ;;@   lda       #<bms_string_signature
    ;;@   sta       TR1
    ;;@   lda       #>bms_string_signature
    ;;@   sta       TR2
    ;;@`  jsr       bms_set_name
    ;;@`  rts
    ;;@`bms_string_signature:
    ;;@`.asciiz "My Bank Signature"
    ;;@```

    bms_ptr := RES ; 2 bytes

    sta     bms_ptr
    stx     bms_ptr + 1

    jsr     bms_bank_save_state

    jsr     bms_switch_to_bank

    ldy     #$00


@L1:
    lda     (TR1),y
    beq     @out
    sta     $c000 + BMS_OFFSET_SIGNATURE,y
    iny
    cpy     #$08
    bne     @L1
    lda     #$00
@out:
    sta     $c000 + BMS_OFFSET_SIGNATURE,y ; Store 0 terminator in rom_signature

    jmp     bms_bank_restore_state
.endproc
