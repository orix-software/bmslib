---

## bms_set_name

***Description***

Set bank signature


***Modify***

* Accumulator * Y Register * Y Register * RESFor twil_set_bank_signature operation
* RESBfor twil_set_bank_signature operation

***Input***

* Accumulator : low byte of the bms struct pointer
* X Register : high byte of the bms struct pointer
* libzp : Bank backup
 jsr bms_set_name
 rts
bms_string_signature:
.asciiz "My Bank Signature"
```

