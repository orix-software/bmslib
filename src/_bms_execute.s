.export _bms_execute
.include "telestrat.inc"

.import bms_execute
.import popax

.proc _bms_execute
    ;;@proto void bms_execute(bms *bms, unsigned int offset);
    ;;@param offset offset to execute ($00 means $c000)
    ;;@param bms (bms *) bms struct

    sta     RES
    stx     RES + 1
    jsr     popax

    jmp     bms_execute

.endproc
