#!/bin/bash
set -euo pipefail -C
cd "$(dirname "$0")"
if [[ $(taskset -cp $$) != *': 11' ]]; then exec taskset -c 11 bash run.sh; fi
export TMPDIR="$PWD"
asm="${ASM_DIR:-../pages}"
out=${OUT:-rerun}
mkdir "$out"
{ date -u; rustc -Vv; as --version; taskset -cp $$; cat /sys/devices/system/cpu/cpu11/cache/index*/size; sha256sum "$asm"/{classes,scans}.S stream.rs; } > "$out/meta.txt"
for arm in classes scans; do as --64 "$asm/$arm.S" -o "$out/$arm.o"; done
rustc --edition 2021 -C opt-level=3 -C target-cpu=native -C panic=abort stream.rs -C link-arg="$out/classes.o" -C link-arg="$out/scans.o" -o "$out/stream"
"$out/stream" > "$out/samples.csv"
python3 summarize.py "$out/samples.csv" > "$out/summary.txt"
cat "$out/summary.txt"
