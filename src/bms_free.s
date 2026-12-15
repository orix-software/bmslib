.export bms_free

.include "telestrat.inc"
.include "bms.inc"

.include "SDK_memory.mac"

.import bms_ram_init
.import bms_ram_select
.import bms_ram_copy
.import bms_ram_staging

.proc bms_free
    ;;@brief Free bms struct and liberate banks
    ;;@inputA low byte of the bms struct pointer
    ;;@inputX high byte of the bms struct pointer
    ;;@modifyMEM_libzp
    ;;@modifyMEM_libzp+2
    ;;@modifyMEM_libzp+4
    ;;@modifyMEM_libzp+5
    ;;@modifyMEM_libzp+6 to libzp+11 (bank access stub)
    ;;@note Can be called from a ROM
    ;;@```asm
    ;;@` lda bms_ptr
    ;;@` ldx bms_ptr + 1
    ;;@` jsr bms_free
    ;;@` rts
    ;;@```
    ;;@explain Here



    bms_ptr  := libzp ; 2 bytes
    bms_tmp1 := libzp + 2 ; 1 byte
    bms_tmp2 := libzp + 3 ; 1 byte
    bms_tmp3 := libzp + 4 ; 1 byte

    ; A and X contains the ptr to the bms structure
    sta     bms_ptr
    stx     bms_ptr + 1

    jsr     bms_ram_init ; A & X : bms struct

    ; Staging buffer : "Free" string followed by the bank type ($00)
    ldx     #$00
    ldy     #BMS_RAM_STUB_SIZE
@copy_str:
    lda     bms_str_free,x
    sta     (bms_ram_ptr),y
    iny
    inx
    cpx     #bms_str_free_end - bms_str_free
    bne     @copy_str

    ; Get the number of bank
    ldy     #bms_struct::number_of_banks ; A is the offset of the number of banks in the bms_struct structure
    lda     (bms_ptr),y
    sta     bms_tmp2 ; Store the number of banks in bms_tmp1

    lda     #$00 ; Initialize the bank id to 0
    sta     bms_tmp3 ; Store the bank id in bms_tmp1

@loop:
    lda     #bms_struct::bankid ; Y is the offset of the bank id in the bms_struct structure
    clc
    adc     bms_tmp3
    tay

    lda     (bms_ptr),y ; Load the bank id from the bms_struct structure
    tax

    lda     #KERNEL_FREE_BANK    ; Mode : allocate bank
    BRK_TELEMON XBANK            ; Call free bank

    lda     #bms_struct::bank_register
    clc
    adc     bms_tmp3
    tay
    lda     (bms_ptr),y


    jsr     clear_bank

    inc     bms_tmp3
    dec     bms_tmp2
    bne     @loop

    lda     #$00
    rts

clear_bank:
    ; A : $321 register of the bank
    ; The bank is never switched by this code (see bms_ram.s)
    pha
    lda     #bms_struct::set
    clc
    adc     bms_tmp3
    tay
    lda     (bms_ptr),y
    tax
    pla
    jsr     bms_ram_select

    ; Bank type : $00 (free)
    lda     #bms_bank_type_free - bms_str_free ; bms_ram_src := staging buffer + bank type
    ldx     #$00
    jsr     bms_ram_staging
    lda     #<$fff0
    sta     bms_ram_dst
    lda     #>$fff0
    sta     bms_ram_dst + 1
    ldx     #$01
    jsr     bms_ram_copy

    lda     #$00 ; bms_ram_src := staging buffer ("Free")
    tax
    jsr     bms_ram_staging
    lda     #<($c000 + BMS_MAX_SIZE_PER_BANK)
    sta     bms_ram_dst
    lda     #>($c000 + BMS_MAX_SIZE_PER_BANK)
    sta     bms_ram_dst + 1
    ldx     #bms_bank_type_free - bms_str_free
    jmp     bms_ram_copy

bms_str_free:
    .asciiz "Free"
bms_bank_type_free:
    .byte   $00 ; Bank type (free)
bms_str_free_end:

.endproc
