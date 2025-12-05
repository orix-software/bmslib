.export bms_bank_save_state

.include "telestrat.inc"

.proc bms_bank_save_state
    ;;@brief save the state of the bank
    ;;@modifyMEM_HRS1
    ;;@modifyMEM_HRS2

    sei
    ; Save
    ldx     $321
    stx     HRS1

    ldx     $343
    stx     HRS1 + 1

    ldx     $342
    stx     HRS2

    rts
.endproc
