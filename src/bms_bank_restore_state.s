.export bms_bank_restore_state
.include "telestrat.inc"

.proc bms_bank_restore_state
    ;;@brief restore the state of the bank
    ;;@note Can not be used from a ROM if a RAM bank is switched (the ROM disappears) : bmslib uses a stub in main RAM (bms_ram.s)

    ldx     HRS1
    stx     $321

    ldx     HRS1 + 1
    stx     $343

    ldx     HRS2
    stx     $342

    cli
    rts
.endproc
