.export bms_open

.import bms_ram_init
.import bms_ram_select
.import bms_ram_copy
.import bms_ram_staging

.include "SDK_memory.mac"
.include "bms.inc"
.include "telestrat.inc"

.define BMS_OPEN_FIRST_BANK $04 ; Banks 4 to 1 are checked
.define BMS_OPEN_LAST_SET   $07 ; Sets 0 to 6 are checked

.proc bms_open
    ;;@brief Open a bank from bms struct. Return NULL if not found or pointer to bms struct if successful
    ;;@inputA low byte of the name pointer
    ;;@inputX high byte of the name pointer
    ;;@modifyMEM_RES
    ;;@modifyMEM_RESB
    ;;@modifyMEM_TR1
    ;;@modifyMEM_TR2
    ;;@modifyMEM_TR7 (xmalloc)
    ;;@modifyMEM_libzp+6 to libzp+11 (bank access stub)
    ;;@returnsA low byte of the bms struct pointer (or $00)
    ;;@returnsX high byte of the bms struct pointer (or $00)
    ;;@note Can be called from a ROM. The name can be stored in a ROM
    ;;@```asm
    ;;@` lda #<str_name
    ;;@` ldx #>str_name
    ;;@` jsr bms_open
    ;;@` rts
    ;;@`str_name:
    ;;@` .asciiz "bms2"
    ;;@```

    ; Looking for BANK_TYPE_MODULE_BMS type at offset $fff0 and the signature
    ; The RAM banks are never switched by this code (it disappears if it runs from a ROM) :
    ; the bank header and the signature are copied into the staging buffer with the stub (see bms_ram.s)

    name_ptr     := RES  ; 2 bytes
    bms_ptr      := RESB ; 2 bytes
    current_bank := TR1  ; 1 byte
    current_set  := TR2  ; 1 byte

    ; Save the name pointer during the kernel call
    pha
    txa
    pha

    malloc  #BMS_STRUCT_ALLOC_SIZE ; Allocate memory for the bms_struct structure and the stub (xmalloc uses TR7)
    sta     bms_ptr
    sty     bms_ptr + 1

    pla
    sta     name_ptr + 1
    pla
    sta     name_ptr

    lda     bms_ptr
    ora     bms_ptr + 1
    bne     @not_null
    tax
    ; return null (X is for C)
    rts

@not_null:
    lda     bms_ptr
    ldx     bms_ptr + 1
    jsr     bms_ram_init

    lda     #$00 ; Set
    sta     current_set

@search_into_next_set:
    lda     #BMS_OPEN_FIRST_BANK
    sta     current_bank

@search_into_next_bank:
    lda     current_bank
    ldx     current_set
    jsr     bms_ram_select

    ; Copy $FFF0-$FFF9 of the bank into the staging buffer (type and signature pointer)
    lda     #<$fff0
    sta     bms_ram_src
    lda     #>$fff0
    sta     bms_ram_src + 1
    lda     #$00
    ldx     #$02 ; bms_ram_dst := staging buffer
    jsr     bms_ram_staging
    ldx     #BANK_SIGNATURE_PTR_OFFSET + 2 - $fff0
    jsr     bms_ram_copy

    ldy     #BMS_RAM_STUB_SIZE
    lda     (bms_ram_ptr),y
    cmp     #BANK_TYPE_MODULE_BMS
    bne     @next_bank

    ; At this step, we found the type of the bank, let's get the signature
    ldy     #BMS_RAM_STUB_SIZE + BANK_SIGNATURE_PTR_OFFSET - $fff0
    lda     (bms_ram_ptr),y
    sta     bms_ram_src
    iny
    lda     (bms_ram_ptr),y
    sta     bms_ram_src + 1
    ldx     #BMS_SIGNATURE_MAX_LENGTH + 1
    jsr     bms_ram_copy

    lda     #$00 ; bms_ram_src := staging buffer (signature)
    tax
    jsr     bms_ram_staging

    ldy     #$00
@loop_compare_signature:
    lda     (name_ptr),y
    cmp     (bms_ram_src),y
    bne     @next_bank
    cmp     #$00
    beq     @found
    iny
    cpy     #BMS_SIGNATURE_MAX_LENGTH + 1
    bne     @loop_compare_signature

@next_bank:
    dec     current_bank
    bne     @search_into_next_bank

    inc     current_set
    lda     current_set
    cmp     #BMS_OPEN_LAST_SET
    bne     @search_into_next_set

    ; Not found
    mfree   (bms_ptr)
    lda     #$00
    ldx     #$00
    rts

@found:
    ; Copy the bms_struct stored into the bank
    lda     #<($c000 + BMS_OFFSET_STRUCT_STORE_INTO_BANK)
    sta     bms_ram_src
    lda     #>($c000 + BMS_OFFSET_STRUCT_STORE_INTO_BANK)
    sta     bms_ram_src + 1
    lda     bms_ptr
    sta     bms_ram_dst
    lda     bms_ptr + 1
    sta     bms_ram_dst + 1
    ldx     #.sizeof(bms_struct)
    jsr     bms_ram_copy

    lda     bms_ptr
    ldx     bms_ptr + 1
    rts
.endproc
