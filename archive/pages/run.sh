#!/bin/bash
set -euo pipefail
cpu=${1:-$(python3 -c 'import os;print(min(os.sched_getaffinity(0)))')}
out=${2:-rerun}
mkdir "$out"
grep -qm1 avx512vbmi /proc/cpuinfo && grep -qm1 avx512_vnni /proc/cpuinfo || { echo "Needs AVX-512 VBMI + VNNI"; exit 1; }
bash build.sh >"$out/build.txt"
for seed in 913 3542; do
    taskset -c "$cpu" tmp/bench 24 2048 "$seed" >"$out/$seed.csv"
done
python3 summarize.py "$out" | tee "$out/summary.txt"
