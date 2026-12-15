.export _bms_open
.import bms_open

.include "telestrat.inc"
.include "bms.inc"

.proc _bms_open
    ;;@proto bms *bms_open(char *name);
    ;;@brief Search and open a BMS by its name. If found, allocate and initialize a bms structure, else return NULL
    ;;@param name : name signature to search
    ;;@return (bms *) pointer to the bms structure or NULL if error
    ; A contains number_of_banks
    ; X contains banks_per_set

    jmp     bms_open

.endproc
