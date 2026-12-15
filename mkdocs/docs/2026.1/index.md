# BMS : bank management system (2025.3)

## Usage in c language

* [void *bms_create(size_t length, unsigned char flags);](_bms_create.md)
* [unsigned char bms_free(bms *bms);](_bms_free.md)
* [unsigned int bms_seek(bms *bms, unsigned int offset, unsigned char whence);](_bms_seek.md)
* [unsigned int bms_read_write(bms *bms, unsigned int length, void *data, unsigned char mode);](_bms_read_write.md)
* [unsigned char bms_error();](_bms_error.md)
* [unsigned char bms_version();](_bms_version.md)
* [void bms_set_name(bms *bms, const char *name);](_bms_set_name.md)
* [bms *bms_open(char *name);](_bms_open.md)
* [void bms_execute(bms *bms, unsigned int offset);](_bms_execute.md)

## Usage in assembly language

* [bms_create](bms_create.md)
* [bms_free](bms_free.md)
* [bms_seek](bms_seek.md)
* [bms_read_write](bms_read_write.md)
* [bms_error](bms_error.md)
* [bms_version](bms_version.md)
* [bms_set_name](bms_set_name.md)
* [bms_open(char *name);](bms_open.md)
* [bms_execute(bms *bms, unsigned int offset);](bms_execute.md)

## Examples

* [create and free](example_create_free.md)
* [open and set](example_open_set.md)

