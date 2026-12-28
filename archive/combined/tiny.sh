#!/usr/bin/env bash
# Rebuild only the assembly CLI using GNU binutils. No Rust or Blood required.
set -euo pipefail
export LC_ALL=C
mkdir -p tmp/tiny-obj
sed 's/PREFIX_/asm_/' start.S | as --64 -o tmp/tiny-obj/start.o
for part in arrays classics fractal matrix; do
    as --64 "$part/asm.S" -o "tmp/tiny-obj/$part.o"
done
ld -m elf_x86_64 -z noexecstack -z noseparate-code --build-id=none --gc-sections \
   -o tmp/tiny-obj/cli tmp/tiny-obj/{start,arrays,classics,fractal,matrix}.o
strip --strip-all -o tmp/project-a tmp/tiny-obj/cli
wc -c tmp/project-a
sha256sum tmp/project-a
