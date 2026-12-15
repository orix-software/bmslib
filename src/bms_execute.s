.include "telestrat.inc"

.include "bms.inc"

.export bms_execute

.import bms_ram_init
.import bms_ram_select
.import bms_ram_call

.proc bms_execute
    ;;@brief Execute the BMS offset in the banked memory, eg : $00 means $c000
    ;;@modifyMEM_RES offset
    ;;@modifyMEM_RESB
    ;;@modifyMEM_libzp+6 to libzp+11 (bank access stub)
    ;;@inputA bms (bms *) bms struct low
    ;;@inputx bms (bms *) bms struct high
    ;;@note Can be called from a ROM : the bank is switched by a stub in main RAM. IRQ are disabled during the call (restored after)

    bms_ptr := RESB ; 2 bytes

    sta     RESB
    stx     RESB + 1

    lda     RES
    clc
    adc     #<$C000
    sta     bms_ram_src

    lda     RES + 1
    adc     #>$C000
    sta     bms_ram_src + 1

    lda     bms_ptr
    ldx     bms_ptr + 1
    jsr     bms_ram_init

    ldy     #bms_struct::set
    lda     (bms_ptr),y
    tax
    ldy     #bms_struct::bank_register
    lda     (bms_ptr),y
    jsr     bms_ram_select

    ; Switch the bank, jsr bms_ram_src, and restore the bank
    jmp     bms_ram_call
.endproc
