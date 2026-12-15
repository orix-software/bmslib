.include "telestrat.inc"
.include "bms.inc"

.export bms_read_write
.export bms_switch_to_bank

.import bms_ram_init
.import bms_ram_select
.import bms_ram_copy


; bms_read_write(bms_instance, 5, str_hello, mode);
.proc bms_read_write
    ;;@brief read or Write bytes (TR0 and TR1 contains the data copied from bank)
    ;;@inputA contains the low ptr to the bms structure
    ;;@inputX contains the high ptr byte to the bms structure
    ;;@inputY mode
    ;;@inputMEM TR0  low byte of the data pointer
    ;;@inputMEM TR1  high byte of the data pointer
    ;;@inputMEM TR2  length_to_write (low)
    ;;@inputMEM TR3  length_to_write (high)
    ;;@modifyMEM_RES
    ;;@modifyMEM_TR4
    ;;@modifyMEM_TR5
    ;;@modifyMEM_TR6
    ;;@modifyMEM_TR7
    ;;@modifyMEM_libzp
    ;;@modifyMEM_libzp+1
    ;;@modifyMEM_libzp+2
    ;;@modifyMEM_libzp+3
    ;;@modifyMEM_libzp+4
    ;;@modifyMEM_libzp+5
    ;;@modifyMEM_libzp+6
    ;;@modifyMEM_libzp+7
    ;;@modifyMEM_libzp+8
    ;;@modifyMEM_libzp+9
    ;;@modifyMEM_libzp+10
    ;;@modifyMEM_libzp+11
    ;;@returnsA low byte of the length read or written
    ;;@returnsX high byte of the length read or written
    ;;@note Can be called from a ROM. Data (TR0/TR1) must be in main RAM ($0000-$BFFF), not in a ROM
    ;;@
    ;;@```asm
    ;;@` ; Store size
    ;;@` lda #<5
    ;;@` sta TR2
    ;;@` lda #>5
    ;;@` sta TR3
    ;;@` ldx #>5
    ;;@` ; Store ptr
    ;;@` lda #<str
    ;;@` sta TR0
    ;;@` lda #>str
    ;;@` sta TR1
    ;;@` ldy #BMS_WRITE_MODE
    ;;@` lda bms_ptr
    ;;@` ldx bms_ptr + 1
    ;;@` jsr bms_read_write
    ;;@` rts
    ;;@`str:
    ;;@` .asciiz "hello"
    ;;@```


    ; Y is the mode
    ; RES := ptr struct

    ; TR0 & TR1 := ptr data
    ; TR2 & TR3 := size

    bms_ptr                          := RES  ; 2 bytes

    length_to_write                  := TR2  ; and TR3 2 bytes
    chunk                            := TR4  ; One byte : bytes copied by the stub (0 means 256)
    mode                             := TR5  ; 1 byte
    current_bank_to_check            := TR6  ; One byte
    high_offset                      := TR7  ; One byte


    bms_data_ptr                     := libzp ; 2 bytes
    bms_ptr_for_switch               := libzp + 2  ; 2 byte
    virtual_offset                   := libzp + 4; 2 bytes
    remaining                        := libzp + 4; 2 bytes (virtual_offset is no longer used when the copy starts)

    ; The RAM bank is never switched by this code : the copy is done by the stub installed in main RAM
    ; (see bms_ram.s), so bms_read_write can be called from a ROM. Data must be in main RAM ($0000-$BFFF)

    sta     bms_ptr
    stx     bms_ptr + 1
    sty     mode

    lda     TR0 ; Data pointer
    sta     bms_data_ptr

    lda     TR1
    sta     bms_data_ptr + 1

    ; Compute set and bank

    jsr     bms_compute_bank_set

    ; Set the offset
    lda     virtual_offset + 1
    clc
    adc     #>$c000
    sta     bms_ptr_for_switch + 1

    lda     virtual_offset
    clc
    adc     #<$c000
    sta     bms_ptr_for_switch

    lda     length_to_write
    sta     remaining
    lda     length_to_write + 1
    sta     remaining + 1

    ; Install the stub and select the bank
    lda     bms_ptr
    ldx     bms_ptr + 1
    jsr     bms_ram_init

    ldy     #bms_struct::current_set
    lda     (bms_ptr),y
    tax
    ldy     #bms_struct::current_bank_register
    lda     (bms_ptr),y
    jsr     bms_ram_select

@L2:
    ; chunk := min(remaining, 256)
    lda     remaining + 1
    beq     @last_chunk
    dec     remaining + 1
    lda     #$00 ; 256 bytes
    beq     @copy

@last_chunk:
    lda     remaining
    beq     @exit
    ldx     #$00
    stx     remaining

@copy:
    sta     chunk

    lda     mode
    beq     @write

    ; Read : bank -> data
    lda     bms_ptr_for_switch
    sta     bms_ram_src
    lda     bms_ptr_for_switch + 1
    sta     bms_ram_src + 1
    lda     bms_data_ptr
    sta     bms_ram_dst
    lda     bms_data_ptr + 1
    sta     bms_ram_dst + 1
    jmp     @do_copy

@write:
    ; Write : data -> bank
    lda     bms_data_ptr
    sta     bms_ram_src
    lda     bms_data_ptr + 1
    sta     bms_ram_src + 1
    lda     bms_ptr_for_switch
    sta     bms_ram_dst
    lda     bms_ptr_for_switch + 1
    sta     bms_ram_dst + 1

@do_copy:
    ldx     chunk
    jsr     bms_ram_copy

    ; Move pointers and file offset
    ldx     #bms_ptr_for_switch
    jsr     @add_chunk
    ldx     #bms_data_ptr
    jsr     @add_chunk

    ldy     #bms_struct::fp_offset
    lda     chunk
    beq     @fp_add_page
    clc
    adc     (bms_ptr),y
    sta     (bms_ptr),y
    bcc     @L2
    iny
    lda     (bms_ptr),y
    adc     #$00 ; C = 1
    sta     (bms_ptr),y
    jmp     @L2

@fp_add_page:
    iny
    lda     (bms_ptr),y
    clc
    adc     #$01
    sta     (bms_ptr),y
    jmp     @L2

@exit:
    ; Returns the length read or written
    lda     length_to_write
    ldx     length_to_write + 1
    rts

@add_chunk:
    ; X : zero page address of the 16 bits pointer to move of chunk bytes (0 means 256)
    lda     chunk
    beq     @add_page
    clc
    adc     $00,x
    sta     $00,x
    bcc     @add_done
@add_page:
    inc     $01,x
@add_done:
    rts


bms_compute_bank_set:
    ;;@brief compute bank and set depending of the offset (bms_ptr must be set), and set current bank set
    ;;@modifyMEM_RESB
    ;;@modifyMEM_TR0
    ;;@modifyMEM_libzp
    ;;@modifyMEM_libzp+9

    lda     #$00 ; First slot (bank)
    sta     current_bank_to_check

    ; ldy     #bms_struct::fp_offset + 1 ; High
    ; lda     (bms_ptr),y ; Get High offset
    ; sta     virtual_offset + 1 ; store high voffset

    ldy     #bms_struct::fp_offset ; High
    lda     (bms_ptr),y ; Get High offset
    sta     virtual_offset ; store high voffset

@L1:
    ldy     #bms_struct::fp_offset + 1 ; High
    lda     (bms_ptr),y ; Get High offset
    sta     virtual_offset + 1 ; store high voffset
    sta     high_offset ; and store

    lda     #bms_struct::hboundaries ; get high boundary first slot
    clc
    adc     current_bank_to_check
    tay
    lda     (bms_ptr),y  ; Get High boundary
    cmp     high_offset
    bcc     @found_bank ; If high_offset is less than the high boundary, we found the bank
    beq     @found_bank
    ; Not found, check next bank (increment current_bank_to_check)
    lda     virtual_offset + 1
    sec
    sbc     #>BMS_MAX_SIZE_PER_BANK
    sta     virtual_offset + 1 ; store high voffset
    inc     current_bank_to_check
    bne     @L1


@found_bank:
    ldy     #bms_struct::fp_offset ; low
    lda     (bms_ptr),y ; Get Low offset
  ;  sta     virtual_offset + 1 ; store low voffset
    beq     @exit
    inc     current_bank_to_check

@exit:
    lda     #bms_struct::set
    clc
    adc     current_bank_to_check
    tay
    lda     (bms_ptr),y ; get set
    ldy     #bms_struct::current_set
  ;  sta     (bms_ptr),y  ; commented to avoid issues, the compute is false here when multiple banks are used


    lda     #bms_struct::bank_register
    clc
    adc     current_bank_to_check
    tay
    lda     (bms_ptr),y ; get set
    ldy     #bms_struct::current_bank_register
  ;  sta     (bms_ptr),y ; commented to avoid issues, the compute is false here when multiple banks are used

    ldx     #$00
    ; Compute number of  bank to parse
    ldy     #bms_struct::fp_offset + 1 ; High
    lda     (bms_ptr),y ; Get High offset
@L4:
    cmp     #>BMS_MAX_SIZE_PER_BANK
    bcc     @no_others_bank
    ; greater
    sec
    sbc     #>BMS_MAX_SIZE_PER_BANK
    inx
    jmp     @L4

@no_others_bank:
    ; sta     number_of_bytes_to_r_w_last_bank + 1
    ; ldy     #bms_struct::fp_offset
    ; lda     (bms_ptr),y ; Get High offset
    ; sta     number_of_bytes_to_r_w_last_bank
    ; stx     number_of_bank_to_check

    rts

.endproc

.proc bms_switch_to_bank
    ;;@brief Switch to bank in bms structure (Warning : can not be called from a ROM, the ROM disappears)
    ;;@inputA low byte of bms structure pointer
    ;;@inputX high byte of bms structure pointer
    ;;@inputY bank number to switch
    ;;@modifyMEM_RES
    ;;@modifyMEM_libzp
    ;;@modifyMEM_libzp+1

    bms_ptr := RES ; 2 bytes

    ; Set the bank number
    ldy     #bms_struct::current_bank_register
    lda     (bms_ptr),y
    sta     $321

    lda     $342
    ora     #%00100000 ; Set the bank as writable
    sta     $342 ; Store the writable flag in the bank register


    ldy     #bms_struct::current_set ; Y is the offset of the bank id in the bms_struct structure
    lda     (bms_ptr),y
    sta     $343


    rts
.endproc
