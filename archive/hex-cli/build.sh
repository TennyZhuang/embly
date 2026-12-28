#!/bin/bash
set -euo pipefail
export LC_ALL=C BLOOD_CPU=native
mkdir -p out
dir="$PWD"
rustc -Vv; blood --version
clang --version | sed -n 1p; ld --version | sed -n 1p
# Omit the unreferenced whitespace table and whitespace routine only.
sed -e '/^\.Lws:/,/^\.text$/{ /^\.text$/!d; }' -e '/^begin space/,/^ end space/d' classes.S >out/hex.S
as --64 -o out/hex.o out/hex.S
as --64 -o out/start.o start.S
flags=(--edition 2021 -C codegen-units=1 -C target-cpu=native -C panic=abort)
for src in plain simd; do
    rustc "${flags[@]}" -C opt-level=3 --emit=obj --crate-type=lib "$src.rs" -o out/$src.o
done
# Same syscall adapter, conventional ELF files, one read+execute load mapping.
for spec in 'asm hex asm_hex' 'rust-bare plain rust_hex' 'rust-simd-bare simd simd_hex'; do
    read -r name obj sym <<< "$spec"
    ld -static --gc-sections --build-id=none -z noexecstack -z noseparate-code --defsym="validate=$sym" out/start.o "out/$obj.o" -o "out/$name"
done
for opt in 3 z; do
    if [[ $opt == z ]]; then bflags=(--lto full); rflags=(-C lto=fat); else bflags=();rflags=();fi
    rustc "${flags[@]}" -C opt-level="$opt" "${rflags[@]}" std.rs -o out/rust-$opt
    (cd blood; blood build --release --opt "$opt" "${bflags[@]}" -o ../out/blood-"$opt")
done
for name in asm rust-3 blood-3 rust-z blood-z rust-bare rust-simd-bare;do
    strip --strip-all -o "out/$name.elf" "out/$name"
    stat -c '%s %n' "out/$name.elf"
done
