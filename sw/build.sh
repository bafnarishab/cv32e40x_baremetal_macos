#!/bin/bash
set -e

echo "Compiling..."

riscv64-elf-gcc \
  -march=rv32im \
  -mabi=ilp32 \
  -nostdlib \
  -T linker.ld \
  startup.S main.c \
  -o program.elf

echo "Creating binary..."

riscv64-elf-objcopy \
  -O binary \
  program.elf \
  program.bin

echo "Creating hex..."

xxd -e -g4 program.bin \
| cut -d' ' -f2-5 \
| tr ' ' '\n' \
| sed '/^$/d' \
> program.hex

echo "Generated $(wc -l < program.hex) instructions."

cp program.hex ../sim/

echo "Copied program.hex to sim/"
echo "Done."