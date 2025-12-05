.export _bms_set_name
.import bms_set_name

.include "telestrat.inc"
.include "bms.inc"

.import popax

.proc _bms_set_name
    ;;@proto void bms_set_name(bms *bms, const char *name);
    ;;@brief Set bank signature (name, max : 8 chars + null)
    ;;@param bms (bms *) bms struct
    ;;@param name (const char *) name string
    ; A & X contains the ptr to the bms structure

    sta     TR1      ; Name ptr low  RESB and TR0 are used in bms_bank_save_state (called by bms_set_name)
    stx     TR2      ; Name ptr high

    jsr     popax
    ; A & X contains
    jmp     bms_set_name
.endproc
