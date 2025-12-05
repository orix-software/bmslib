
.include "telestrat.inc"

.include "bms.inc"

.export bms_execute

.import bms_bank_save_state
.import bms_bank_restore_state

.proc bms_execute
    ;;@brief Execute the BMS offset in the banked memory, eg : $00 means $c000
    ;;@modifyMEM_RES offset
    ;;@inputA bms (bms *) bms struct low
    ;;@inputx bms (bms *) bms struct high

    bms_ptr := RESB ; 2 bytes



    sta     RESB
    stx     RESB + 1

    lda     RES
    clc
    adc     #<$C000
    sta     RES

    lda     RES + 1
    clc
    adc     #>$C000
    sta     RES + 1


    jsr     bms_bank_save_state

    ldy     #bms_struct::bank_register
    lda     (bms_ptr),y
    sta     $321          ; Set bank register

    lda     $342
    ora     #%00100000 ; Set the bank as writable
    sta     $342 ; Store the writable flag in the bank register


    ldy     #bms_struct::set
    lda     (bms_ptr),y
    sta     $343          ; Set bank register

    ; call    here
    jsr     execute

    jsr     bms_bank_restore_state
    rts

execute:
    jmp     (RES)
.endproc


