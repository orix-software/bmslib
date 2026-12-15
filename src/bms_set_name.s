
.export bms_set_name

.include "telestrat.inc"
.include "bms.inc"

.import bms_ram_init
.import bms_ram_select
.import bms_ram_copy
.import bms_ram_staging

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
    ;;@modifyMEM_TR1
    ;;@modifyMEM_libzp+6 to libzp+11 (bank access stub)
    ;;@note Can be called from a ROM. The name can be stored in a ROM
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

    ; The bank is never switched by this code (see bms_ram.s) : the name is copied into the
    ; staging buffer (in main RAM), then copied into the bank by the stub
    jsr     bms_ram_init ; A & X : bms struct

    lda     #$00
    ldx     #$02 ; bms_ram_dst := staging buffer
    jsr     bms_ram_staging

    ldy     #$00
@L1:
    lda     (TR1),y
    beq     @out
    sta     (bms_ram_dst),y
    iny
    cpy     #BMS_SIGNATURE_MAX_LENGTH
    bne     @L1
    lda     #$00
@out:
    sta     (bms_ram_dst),y ; Store 0 terminator
    iny
    sty     TR1 ; Length (with 0 terminator)

    lda     bms_ram_dst ; bms_ram_src := staging buffer
    sta     bms_ram_src
    lda     bms_ram_dst + 1
    sta     bms_ram_src + 1

    lda     #<($c000 + BMS_OFFSET_SIGNATURE)
    sta     bms_ram_dst
    lda     #>($c000 + BMS_OFFSET_SIGNATURE)
    sta     bms_ram_dst + 1

    ldy     #bms_struct::current_set
    lda     (bms_ptr),y
    tax
    ldy     #bms_struct::current_bank_register
    lda     (bms_ptr),y
    jsr     bms_ram_select

    ldx     TR1
    jmp     bms_ram_copy
.endproc
