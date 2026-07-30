#!/bin/bash

# z80dasm -l -t -g 0 -a cpm/bios.bin > bios2.asm

while true; do
    inotifywait -qq -e close_write bios.asm
    echo -n "Checking..."
    # z80asm bios.asm -o bios_rebuild.bin
    pasmo --alocal bios.asm bios_rebuild.bin /tmp/bios_rebuild.sys
    echo "done"

    if [ -f bios_rebuild.bin ]; then
        if ! diff -q bios_rebuild.bin cpm/bios.bin; then
            echo "ERROR!"
            xxd cpm/bios.bin > /tmp/a.hex
            xxd bios_rebuild.bin > /tmp/b.hex
            # git diff -U0  --no-index --no-prefix --word-diff=plain --word-diff --word-diff-regex=. /tmp/a.hex /tmp/b.hex
            diff /tmp/a.hex /tmp/b.hex | head -10
        else
            cp bios.asm bios_lastgood.asm
        fi
    fi
done
