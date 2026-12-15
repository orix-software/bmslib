.define BMS_VERSION_2025_4 $00
.define BMS_VERSION_2026_2 $01 ; bmslib can be called from a ROM (bank) since this version
.define BMS_VERSION_2026_4 $02

.define BANK_TYPE_MODULE_BMS 16 + 4


.define FLAG_PROT_READ_ONLY  $00 ; On peut lire le contenu de la zone mémoire.
.define FLAG_PROT_WRITE      $01 ;
.define FLAG_PROT_READ_WRITE $02 ;  La banque est persistante, elle ne sera pas libérée à la fin de l'exécution du programme.

.define XBANK                            $01
.define KERNEL_RAM_BANK_APPLICATION_TYPE $01
.define KERNEL_ALLOCATE_BANK $01
.define KERNEL_FREE_BANK     $02

; Warning low byte must be equal to 00 always, because we check against zero offset to compute set and bank, others values add bugs
.define BMS_MAX_SIZE_PER_BANK $3F00 ; 16K - 32 bytes for the bank header and signature and others bytes reserved fir bms 

.define BMS_OFFSET_STRUCT_STORE_INTO_BANK $3F00 ; Offset of the bms_struct in the bank

.define BMS_OFFSET_SIGNATURE  $3FE0 ; Offset of the signature in the bank
.define BMS_SIGNATURE_MAX_LENGTH 8 ; Max length of the signature (name), without the null terminator

.define BANK_SIGNATURE_PTR_OFFSET $fff8 ; Offset of the bank signature pointer in the bank header

BMS_VERSION:
    .asciiz "2026.4"


.define BMS_SEEK_CUR        0
;.define BMS_SEEK_END        1 ; Not managed yet
.define BMS_SEEK_SET        2


; Not managed yet
.ifdef BMS_EXTENDED
.define BMS_LENGTH_BOUNDARIES 4 ; Length of the boundaries in bytes (16 bits each)
.define BMS_MAX_BANKS         1
.else
.define BMS_LENGTH_BOUNDARIES 2 ; Length of the boundaries in bytes (16 bits each)
.define BMS_MAX_BANKS         1
.endif

.define BMS_BANK_HEADER_SIZE 32 ; Size of the bank header in bytes

.define BMS_EOK                       $00
.define BMS_EBANK_FULL                $01
.define BMS_CAN_NOT_RUN_INTO_BANK     $02
.define BMS_LENGTH_REQUESTED_TOO_LONG $03

.define BMS_WRITE_MODE  $00 ; Write mode
.define BMS_READ_MODE   $01 ; Read mode

.struct bms_struct
    lboundaries         .res BMS_MAX_BANKS * BMS_LENGTH_BOUNDARIES ; Lower boundaries of the banks (16 bits each)
    hboundaries         .res BMS_MAX_BANKS * BMS_LENGTH_BOUNDARIES ; Higher boundaries of the banks (16 bits each)
    current_bank_register .res 1
    current_set          .res 1
    set                 .res BMS_MAX_BANKS
    bank_register       .res BMS_MAX_BANKS ; $321 register
    bankid              .res BMS_MAX_BANKS
    number_of_banks     .res 1 ; Number of banks used
    fp_offset           .res 2
    length              .res 1 ; Length
    version             .res 10
.endstruct

.if     .sizeof(bms_struct) > 255
  .error  "bms_struct size is greater than 255. It's impossible because code does not handle a struct greater than 255"
.endif


libzp := $D0

; Bank access from a ROM
; ----------------------
; When a RAM bank is switched in $C000-$FFFF, the code of the caller disappears if the caller
; runs from a ROM (bank). So every access to a RAM bank is done by a small stub copied into main
; RAM, just after the bms_struct (the struct is allocated with BMS_STRUCT_ALLOC_SIZE bytes).
; The RAM area is : stub (BMS_RAM_STUB_SIZE bytes) followed by a staging buffer (BMS_RAM_STAGING_SIZE bytes)
; used to move constants (stored in ROM) to/from the RAM bank.
; Only .sizeof(bms_struct) bytes are stored into the bank, the RAM area is never stored.

BMS_RAM_STUB_SIZE     = 60
BMS_RAM_STAGING_SIZE  = 16
BMS_RAM_AREA_SIZE     = BMS_RAM_STUB_SIZE + BMS_RAM_STAGING_SIZE
BMS_STRUCT_ALLOC_SIZE = .sizeof(bms_struct) + BMS_RAM_AREA_SIZE

bms_ram_ptr := libzp + 6  ; 2 bytes : ptr to the RAM area (stub + staging)
bms_ram_src := libzp + 8  ; 2 bytes : source address of the copy (or target of bms_ram_call)
bms_ram_dst := libzp + 10 ; 2 bytes : destination address of the copy (must be bms_ram_src + 2)

.if BMS_STRUCT_ALLOC_SIZE > 255
  .error "bms_struct + bms RAM area must be less than 256 bytes"
.endif

