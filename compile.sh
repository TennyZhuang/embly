#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C BLOOD_CPU=native
mkdir -p tmp
rustc -Vv
blood --version
clang --version | sed -n '1p'
as --version | sed -n '1p'
ld --version | sed -n '1p'
(cd page && blood build page --release --opt 3 --emit staticlib --emit-header ../tmp/bl.h -o ../tmp/bl.a)
flags=(--edition 2021 -C opt-level=3 -C target-cpu=native -C panic=abort -C codegen-units=1)
for name in arrays classics fractal matrix; do
    rustc "${flags[@]}" --crate-type=lib --emit=obj --crate-name "rs_$name" "$name/rust.rs" -o "tmp/rs_$name.o"
    as --64 "$name/asm.S" -o "tmp/a_$name.o"
done
links=()
for name in arrays classics fractal matrix; do
    rustc "${flags[@]}" --crate-type=lib --emit=obj --crate-name "tuned_$name" "$name/tuned.rs" -o "tmp/tuned_$name.o"
    links+=(-C link-arg="tmp/rs_$name.o" -C link-arg="tmp/a_$name.o" -C link-arg="tmp/tuned_$name.o")
done
rustc "${flags[@]}" driver.rs "${links[@]}" -C link-arg=tmp/bl.a -o tmp/bench
objdump -d -Mintel --no-show-raw-insn tmp/bl.a tmp/rs_*.o tmp/a_*.o tmp/tuned_*.o > tmp/disassembly.txt
bash link.sh
