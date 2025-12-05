.export bms_bank_restore_state
.include "telestrat.inc"

.proc bms_bank_restore_state
    ;;@brief restore the state of the bank
    ;;@modifyMEM_RESB
    ;;@modifyMEM_TR0

    ldx     HRS1
    stx     $321

    ldx     HRS1 + 1
    stx     $343

    ldx     TR0
    stx     HRS2

    cli
    rts
.endproc
