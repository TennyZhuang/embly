#!/bin/bash
set -euo pipefail
export LC_ALL=C BLOOD_CPU=native
mkdir -p tmp
rustc -Vv
blood --version
clang --version | sed -n '1p'
as --version | sed -n '1p'
(cd page && blood build page --release --opt 3 --emit staticlib --emit-header ../tmp/bl.h -o ../tmp/bl.a)
flags=(--edition 2021 -C opt-level=3 -C target-cpu=native -C panic=abort -C codegen-units=1)
for name in plain simd; do
    rustc "${flags[@]}" --crate-type=lib --emit=obj "$name.rs" -o "tmp/$name.o"
done
for name in scans classes; do
    as --64 "$name.S" -o "tmp/$name.o"
done
rustc "${flags[@]}" driver.rs -C link-arg=tmp/plain.o -C link-arg=tmp/simd.o -C link-arg=tmp/scans.o -C link-arg=tmp/classes.o -C link-arg=tmp/bl.a -o tmp/bench
objdump -d -Mintel --no-show-raw-insn tmp/bl.a tmp/plain.o tmp/simd.o tmp/scans.o tmp/classes.o > tmp/disassembly.txt
