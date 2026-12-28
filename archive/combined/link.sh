#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
rustc --edition 2021 -C opt-level=3 -C target-cpu=native -C panic=abort --crate-type=staticlib panic.rs -o tmp/panic.a
link() {
  local prefix=$1
  shift
  sed "s/PREFIX_/${prefix}_/" start.S | as --64 -o "tmp/entry_$prefix.o"
  # Same dependencies offered to all. Remove unused libraries and sections.
  ld -m elf_x86_64 --defsym __dso_handle=0 -z noexecstack -z noseparate-code --build-id=none --gc-sections \
     -dynamic-linker /lib64/ld-linux-x86-64.so.2 --as-needed \
     -o "tmp/$prefix.full" "tmp/entry_$prefix.o" "$@" tmp/panic.a -lc -lm -ldl -lpthread
  strip --strip-all -o "tmp/$prefix" "tmp/$prefix.full"
  stat -c '%n %s' "tmp/$prefix"
  size "tmp/$prefix"
  readelf -d "tmp/$prefix" | sed -n '/NEEDED/p'
}
link asm tmp/a_*.o
link rust tmp/rs_*.o
link bl tmp/bl.a
link tuned tmp/tuned_*.o
