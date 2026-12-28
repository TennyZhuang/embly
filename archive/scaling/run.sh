#!/bin/bash
set -euo pipefail
out=${2:-new}
mkdir "$out"
args=()
for length in 512 1024 2048 4096;do
    for name in classes scans control;do
        o="$out/$name-$length.o"
        sed "s/4096/$length/g; s/asm_/b${length}_/g" "$name.S" | as --64 -o "$o" -
        args+=(-C link-arg="$o")
    done
done
rustc --edition 2021 -O -C target-cpu=native driver.rs "${args[@]}" -o "$out/probe"
taskset -c "${1:-10}" "$out/probe" > "$out/times.csv"
python3 report.py "$out/times.csv" | tee "$out/summary.txt"
