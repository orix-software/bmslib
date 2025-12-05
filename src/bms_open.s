.export bms_open
.import bms_bank_save_state
.import bms_bank_restore_state
.import bms_switch_to_bank

.include "SDK_memory.mac"
.include "bms.inc"
.include "telestrat.inc"



.proc bms_open
    ;;@brief Open a bank from bms struct. Return NULL if not found or pointer to bms struct if successful
    ;;@inputA low byte of the bms struct pointer
    ;;@inputX high byte of the bms struct pointer
    ;;@modifyMEM_libzp
    ;;@modifyMEM_libzp+2
    ;;@modifyMEM_libzp+4
    ;;@modifyMEM_libzp+5
    ;;@```asm
    ;;@` lda #<str_name
    ;;@` ldx #>str_name
    ;;@` jsr bms_open
    ;;@` rts
    ;;@`str_name:
    ;;@` .asciiz "bms2"
    ;;@```
    ;;@explain Here

    ; Looking for $05 type  at offset $fff0
    bms_ptr := RES

    sta     RES
    stx     RES + 1

    lda     #$04 ; Bank
    sta     TR1

    lda     #$00 ; Set
    sta     TR2

    jsr     bms_bank_save_state

    ; Set the bank number
@search_into_next_bank:
    jsr     switch_to_next_bank
    cmp     #$00
    beq     @not_found

    lda    $fff0
    cmp    #$05
    bne    @search_into_next_bank

    ; At this step, we found the type of the bank, let's find the signature
    lda     BANK_SIGNATURE_PTR_OFFSET
    sta     TR3
    lda     BANK_SIGNATURE_PTR_OFFSET + 1
    sta     TR4

    ldy     #$00
@loop_compare_signature:
    lda     (RES),y
    beq     @seems_to_be_found
    cmp     (TR3),y
    bne     @search_into_next_bank
    iny
    bne     @loop_compare_signature

@seems_to_be_found:
    lda     (TR3),y
    bne     @loop_compare_signature

    ldy     #$00

@store_loop:
    lda     $c000 + BMS_OFFSET_STRUCT_STORE_INTO_BANK,y
    sta     (bms_ptr),y
    iny
    cpy     #.sizeof(bms_struct)
    bne     @store_loop

    jsr     bms_bank_restore_state

    ; Found the bank, restore state
    malloc #.sizeof(bms_struct) ; Allocate memory for the bms_struct structure (xmalloc uses TR6 & TR7)

    cmp     #$00
    bne     @not_null
    cpy     #$00
    bne     @not_null
    ldx     #$00
    ; return null (X is for C)
    rts

@not_null:
    sta     bms_ptr     ; Store the pointer to the allocated memory in tmp_ptr
    sty     bms_ptr + 1 ; Store the pointer to the allocated memory in tmp_ptr+1

    ; Let's fill the structure


nop


    lda     bms_ptr
    ldx     bms_ptr + 1

    rts

@not_found:
    jsr     bms_bank_restore_state
    lda     #$00
    ldx     #$00
    rts


switch_to_next_bank:


    lda     TR2
    sta     $343

    lda     TR1
    cmp     #$00
    bne     @no_inc_set

    inc     TR2
    lda     #$04
    sta     TR1

    lda     TR2
    cmp     #$07
    beq     @all_parsed

@no_inc_set:
    sta     $321
    dec     TR1

    lda     $342
    ora     #%00100000 ; Set the bank as writable
    sta     $342 ; Store the writable flag in the bank register

    lda     #$01
    rts

@all_parsed:
    lda     #$00
    rts

.endproc
