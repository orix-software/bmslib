# Examples

## sample

Try to find "bms" bank, copy an assembly code, and execute it



```c
    #include <stdio.h>
    #include <conio.h>
    #include <unistd.h>
    #include <bms.h>

    int convert_bms_error_into_string(unsigned char errorcode) {
        printf("Error : ");
        switch (errorcode) {

            case  BMS_EOK:
            puts("EOK");
                /* code */
            break;

            case BMS_EBANK_FULL:
                puts("BMS_EBANK_FULL");
                /* code */
                break;

            case BMS_CAN_NOT_RUN_INTO_BANK:
                puts("BMS_CAN_NOT_RUN_INTO_BANK");
                /* code */
                break;

            case BMS_LENGTH_REQUESTED_TOO_LONG:
                puts("BMS_LENGTH_REQUESTED_TOO_LONG");
                /* code */
                break;

            default:
                printf("Error code unknown");
                break;
        }
    }


    int main() {
        bms *bms_instance;
        bms *bms_instance_test_open;
        int i;
        off_t length = 640000; // Example length

        unsigned char assemb[] = {0xa9, 0x41, 0x8d, 0x80, 0xbb, 0x60};

        bms_instance = bms_open("BMS");
        if (bms_instance_test_open == NULL)
        {
            printf("Error impossible to attach OK\n");
        }
        else
        {
            printf("Attached  : BMS\n");
        }



        // Copy assemb which contains (displays A at the first linbe)
        // lda #$41
        // sta $bb80
        // rts
        bms_seek(bms_instance, 0, BMS_SEEK_SET);
        bms_read_write(bms_instance, 6, assemb, BMS_WRITE_MODE);
        bms_execute(bms_instance, 0);




        return 0;
    }

```
