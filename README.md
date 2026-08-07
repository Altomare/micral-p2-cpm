# CP/M for the Bull Micral P2

This repository contains a bootable CP/M image with BASIC for the Bull Micral P2,
a French luggable computer from the early 80s.

## Contents

* `cpm/`: extracted BIOS, BDOS AND CCP
* `disk/`: bootable disk image in .IMD format (Dave Dunfield's ImageDisk)
* `extracted/`: files extracted from that disk
* `bios.asm`: partly commented BIOS disassembly
* `doit.sh`: small script to make sure my disassembly doesn't stray from the original bin
* `diskdefs`: disk definitions for cpmtools

## Boot process

### Boot ROM

The monitor ROM initializes every peripheral, runs a few hardware tests before
allowing the user to either run basic commands (memory monitor, loopback
terminal etc.) or boot from a floppy disk.

The floppy boot involves checking the first sector for some disk metadata including
memory configuration, before parsing the next sector for blocks which will be copied
to memory or executed.

In our case, the blocks tell the boot monitor to copy the BIOS into RAM, then
copy a trampoline bit of code that un-maps the boot ROM and jumps to the BIOS
entry point at 0xE41E.

See https://www.github.com:fstark/micral-p2 for boot ROM analysis.

### BIOS

The BIOS code at 0xE41E does minor peripheral initialization, clears screen,
prints a CP/M & Bull copyright notice and jumps to 0xE600+3, which is WBOOT (warm boot).

WBOOT copies the BDOS and CCP to 0xD000, sets up a few routines in page zero and jumps to the CCP.

## Memory map

After boot
```
0x0000 - 0x00FF: Zero page, used by OS
0x0100 - 0xCFFF: TPA
0xD000 - 0xD4FF: CCP
0xD500 - 0xE600: BDOS
0xE600 - 0xFFFF: BIOS
```

0xE41E - 0xE5FF contains the cold boot code, but might be overwritten by BDOS?
I'm not sure as there is still a jump to 0xE41E in the function table.
The only way to know is to check what WBOOT copies to memory

## Hardware

* Z80B CPU at 5 MHz
* FD1797 Floppy controller
* SAA5070 for I/O and more
* KR3600 keyboard controller
* SAA5120 + SAA5150 video chips (no datasheet)
* SCN2661A UART
* 64k DRAM
* 4k SRAM for video

## I/O ports

Taken from the boot ROM analysis:
```
PORT_VIDEO_ROW:     equ	000h            ; SAA5120 row address
PORT_VIDEO_CHAR:    equ	001h            ; SAA5120 character data (bit 6 = write strobe)
PORT_VIDEO_ATTR:    equ	002h            ; SAA5120 attribute data
PORT_SCROLL:        equ	003h            ; SAA5120 scroll register
PORT_SCROLL_ALT:    equ	004h            ; SAA5120 scroll register (alternate)
PORT_TIMER:         equ	007h            ; CTC timer reload
PORT_FDC_CMD:       equ	010h            ; FD1797 command (W) / status (R)
PORT_FDC_TRACK:     equ	011h            ; FD1797 track register
PORT_FDC_SECTOR:    equ	012h            ; FD1797 sector register
PORT_FDC_DATA:      equ	013h            ; FD1797 data register
PORT_SYS_CTRL:      equ	020h            ; System control (LED/drive/bank)
PORT_KBD_DATA:      equ	030h            ; KR3600 keyboard data (7-bit)
PORT_UART_DATA:     equ	050h            ; 2661 UART data
PORT_UART_STATUS:   equ	051h            ; 2661 UART status
PORT_UART_MODE:     equ	052h            ; 2661 UART mode
PORT_UART_CMD:      equ	053h            ; 2661 UART command
PORT_LUCY_REG:      equ	060h            ; SAA5070 LUCY register select
PORT_LUCY_DATA:     equ	070h            ; SAA5070 LUCY register data
```

I assume the timer is managed by the SAA5120+SAA5150 combo, but it's hard to say
for sure without datasheets.

## Disk contents

The disk has a corrupted superblock, with a few bad entries:
```
[...]
00003140: 0044 4454 2020 2020 2043 4810 7fff ffc8 cfff ce40 1100 0000 0000 0000 0000 0000  .DDT     CH........@............
00003160: 0021 20a2 090e 27e7 e410 d3d3 1fff ffcf f31f f27f f21f f23f f21f f0ff f09f f140  .! ...'................?.......@
00003180: 0008 4828 8243 89f9 f904 c101 040b fffe 0603 fe30 00b4 00a3 ffff ffff ffff ffff  ..H(.C.............0............
000031a0: fffe 7060 1079 0044 9ea0 393c 5300 0000 072f 0000 0000 0000 0000 0000 0000 0000  ..p`.y.D..9<S..../..............
000031c0: 0000 7888 b640 c45c 8808 1090 54cf ffff fe71 ffff ffff ffff ffff ffff ffff ffff  ..x..@.\....T....q..............
000031e0: ffff e700 2834 8524 fcfc f9c9 e098 0000 0021 8bff ffff ffff ffff ffff ffff ffff  ....(4.$.........!..............
00003200: 0050 4552 4945 5231 2042 4153 0000 0002 2f00 0000 0000 0000 0000 0000 0000 0000  .PERIER1 BAS..../...............
[...]
```

I have yet to check unallocated sectors for unmapped files or remnants of system utils.
