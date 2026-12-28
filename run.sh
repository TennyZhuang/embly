#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
cpu=${1:-$(python3 -c 'import os; print(min(os.sched_getaffinity(0)))')}
out=${2:-"measure-$(date -u +%Y%m%dT%H%M%SZ)"}
for f in bmi1 bmi2 avx2 avx512f avx512bw avx512vl avx512_vnni; do
  grep -qw "$f" /proc/cpuinfo || { echo "Missing CPU flag $f"; exit 1; }
done
mkdir "$out"
{
  uname -srmo
  awk -F': ' '/model name/ {print $2; exit}' /proc/cpuinfo
  echo "Logical CPU $cpu"
  bash compile.sh
} | tee "$out/build.txt"
python3 -B check_cli.py > "$out/cli.json"
taskset -c "$cpu" tmp/bench "$out/answers.csv" > "$out/timing.csv"
python3 summarize.py "$out" | tee "$out/summary.txt"
