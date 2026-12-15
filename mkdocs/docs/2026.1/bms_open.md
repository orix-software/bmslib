---

## bms_open

***Description***

Open a bank from bms struct. Return NULL if not found or pointer to bms struct if successful

***Input***

* Accumulator : low byte of the bms struct pointer
* X Register : high byte of the bms struct pointer


***Modify***

* libzp
* libzp+2
* libzp+4
* libzp+5

***Example***

```asm
 lda #<str_name
 ldx #>str_name
 jsr bms_open
 rts
str_name:
 .asciiz "bms2"
```
Here

