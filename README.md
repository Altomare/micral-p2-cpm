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
