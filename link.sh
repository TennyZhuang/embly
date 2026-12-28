#!/usr/bin/env bash
# The tiny option builds only the standalone assembly programs.
set -euo pipefail
export LC_ALL=C
mkdir -p tmp
libs=()
if [[ ${1:-all} == tiny ]]; then
    for part in arrays classics fractal matrix; do
        as --64 "$part/asm.S" -o "tmp/a_$part.o"
    done
else
    rustc --edition 2021 -C opt-level=3 -C target-cpu=native -C panic=abort --crate-type=staticlib panic.rs -o tmp/panic.a
    libs=(-dynamic-linker /lib64/ld-linux-x86-64.so.2 --as-needed tmp/panic.a -lc -lm -ldl -lpthread)
fi
link() {
  local prefix=$1
  shift
  mkdir -p "tmp/$prefix"
  for task in sieve heapsort queens collatz matrix mandel; do
    local f="tmp/$prefix/$task"
    sed "s/KERNEL/${prefix}_$task/" start.S | as --64 -o "$f.entry.o"
    # Try a self-contained link first for every implementation, even in
    # the presence of unused references from other discarded kernels.
    local cmd=(ld -m elf_x86_64 --defsym __dso_handle=0 -z noexecstack
       -z noseparate-code --build-id=none --gc-sections
       -o "$f.full" "$f.entry.o" "$@")
    # A raw _start has no TLS initializer. Keep the loader for TLS users.
    if ! "${cmd[@]}" 2>"$f.deps" || readelf -l "$f.full" | grep -w TLS > "$f.tls"; then
        if [[ ${#libs[@]} == 0 ]]; then cat "$f.deps" >&2; exit 1; fi
        "${cmd[@]}" "${libs[@]}"
    fi
    # Exactly one kernel entry per executable.
    test "$(nm --defined-only "$f.full" | grep -Ec ' T (asm|rust|bl|tuned)_(sieve|heapsort|queens|collatz|matrix|mandel)$')" -eq 1
    strip --strip-all -o "$f.strip" "$f.full"
    strip --strip-section-headers -o "$f" "$f.full"
    stat -c '%n %s' "$f" "$f.strip"
  done
}
link asm tmp/a_{arrays,classics,fractal,matrix}.o
if [[ ${1:-all} != tiny ]]; then
    link rust tmp/rs_{arrays,classics,fractal,matrix}.o
    link bl tmp/bl.a
    link tuned tmp/tuned_{arrays,classics,fractal,matrix}.o
fi
