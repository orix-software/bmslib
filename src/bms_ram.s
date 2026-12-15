.include "telestrat.inc"
.include "bms.inc"

; Access to the RAM banks, usable when bmslib runs from a ROM (bank)
;
; A RAM bank is mapped in $C000-$FFFF, where the code of a ROM runs : bmslib must never execute
; its own code while a RAM bank is switched. Every bank access is done by a stub copied in main RAM
; (after the bms_struct, see BMS_STRUCT_ALLOC_SIZE) :
;   - bms_ram_init   : install the stub
;   - bms_ram_select : set the bank ($321) and the set ($343) to switch
;   - bms_ram_copy   : copy 1 to 256 bytes between main RAM and the bank (php/sei, registers restored)
;   - bms_ram_call   : jsr into the bank (bms_execute)
; Data read or written with bms_ram_copy must be in main RAM ($0000-$BFFF) : constants stored in a ROM
; must be moved into the staging buffer first (bms_ram_staging).

.export bms_ram_init
.export bms_ram_select
.export bms_ram_copy
.export bms_ram_call
.export bms_ram_staging

.define OPCODE_LDA_ABS_Y $B9
.define OPCODE_STA_ABS_Y $99
.define OPCODE_JSR       $20
.define OPCODE_NOP       $EA

.proc bms_ram_init
    ;;@brief (internal) Install the bank access stub after the bms struct
    ;;@inputA low byte of the bms struct pointer (allocated with BMS_STRUCT_ALLOC_SIZE)
    ;;@inputX high byte of the bms struct pointer
    ;;@modifyMEM_libzp+6
    ;;@modifyMEM_libzp+7
    clc
    adc     #.sizeof(bms_struct)
    sta     bms_ram_ptr
    txa
    adc     #$00
    sta     bms_ram_ptr + 1

    ldy     #BMS_RAM_STUB_SIZE - 1
@L1:
    lda     stub,y
    sta     (bms_ram_ptr),y
    dey
    bpl     @L1
    rts
.endproc

.proc bms_ram_select
    ;;@brief (internal) Set the bank to switch for next bms_ram_copy/bms_ram_call
    ;;@inputA value of $321 register (bank)
    ;;@inputX value of $343 register (set)
    ldy     #stub_bank - stub + 1
    sta     (bms_ram_ptr),y
    txa
    ldy     #stub_set - stub + 1
    sta     (bms_ram_ptr),y
    rts
.endproc

.proc bms_ram_staging
    ;;@brief (internal) Set bms_ram_src (X=0) or bms_ram_dst (X=2) to the staging buffer + A
    ;;@inputA offset in the staging buffer
    ;;@inputX 0 : bms_ram_src, 2 : bms_ram_dst
    clc
    adc     #BMS_RAM_STUB_SIZE ; No carry : < 256
    adc     bms_ram_ptr
    sta     bms_ram_src,x
    lda     bms_ram_ptr + 1
    adc     #$00
    sta     bms_ram_src + 1,x
    rts
.endproc

.proc bms_ram_copy
    ;;@brief (internal) Copy X bytes (0 means 256) from bms_ram_src to bms_ram_dst, with the selected bank switched
    ;;@inputX number of bytes to copy (0 = 256)
    ;;@inputMEM_libzp+8 bms_ram_src (2 bytes)
    ;;@inputMEM_libzp+10 bms_ram_dst (2 bytes)
    txa
    ldy     #stub_count - stub + 1
    sta     (bms_ram_ptr),y

    ldy     #stub_src - stub
    lda     #OPCODE_LDA_ABS_Y
    sta     (bms_ram_ptr),y
    iny
    lda     bms_ram_src
    sta     (bms_ram_ptr),y
    iny
    lda     bms_ram_src + 1
    sta     (bms_ram_ptr),y

    iny     ; stub_dst
    lda     #OPCODE_STA_ABS_Y
    sta     (bms_ram_ptr),y
    iny
    lda     bms_ram_dst
    sta     (bms_ram_ptr),y
    iny
    lda     bms_ram_dst + 1
    sta     (bms_ram_ptr),y

    jmp     (bms_ram_ptr) ; The stub returns to the caller
.endproc

.proc bms_ram_call
    ;;@brief (internal) jsr bms_ram_src with the selected bank switched
    ;;@inputMEM_libzp+8 bms_ram_src : address to call (2 bytes)
    lda     #$01 ; Executed once
    ldy     #stub_count - stub + 1
    sta     (bms_ram_ptr),y

    ldy     #stub_src - stub
    lda     #OPCODE_JSR
    sta     (bms_ram_ptr),y
    iny
    lda     bms_ram_src
    sta     (bms_ram_ptr),y
    iny
    lda     bms_ram_src + 1
    sta     (bms_ram_ptr),y

    iny     ; stub_dst
    lda     #OPCODE_NOP
    sta     (bms_ram_ptr),y
    iny
    sta     (bms_ram_ptr),y
    iny
    sta     (bms_ram_ptr),y

    jmp     (bms_ram_ptr) ; The stub returns to the caller
.endproc

; Template of the stub, copied in main RAM. It must stay relocatable : relative branches only
stub:
    php
    sei
    lda     $321
    pha
    lda     $342
    pha
    lda     $343
    pha
stub_bank:
    lda     #$00 ; Patched : bank
    sta     $321
    lda     $342
    ora     #%00100000 ; RAM bank, writable
    sta     $342
stub_set:
    lda     #$00 ; Patched : set
    sta     $343
stub_count:
    ldx     #$00 ; Patched : number of bytes (0 = 256)
    ldy     #$00
stub_loop:
stub_src:
    lda     $FFFF,y ; Patched : lda abs,y or jsr abs
stub_dst:
    sta     $FFFF,y ; Patched : sta abs,y or nop nop nop
    iny
    dex
    bne     stub_loop

    pla
    sta     $343
    pla
    sta     $342
    pla
    sta     $321
    plp
    rts
stub_end:

.assert stub_end - stub = BMS_RAM_STUB_SIZE, error, "BMS_RAM_STUB_SIZE does not match the stub size"
.assert stub_dst - stub_src = 3, error, "stub_dst must follow stub_src"
