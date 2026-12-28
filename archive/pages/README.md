# Project A

A is for **assembly**. The Rust migration tool ships with Rust.

```sh
rustc -O --emit=asm main.rs
```

The graph is a joke about picking microbenchmarks. The measurements are real. Its headline comes from one very specific case, scanning 4,096 bytes of valid mixed-case ASCII hex in hot cache. The fastest implementation here is handwritten x86-64 SIMD. The Rust and Blood columns use ordinary source code with native optimizations enabled.

| Hex validator | Median ns / page | Time relative to assembly |
|---|---:|---:|
| x86-64 assembly | 16.81 | 1.00× |
| Rust iterator using is_ascii_hexdigit | 3,201.60 | 190.43× |
| Blood loop | 2,055.85 | 122.28× |
| Rust with an explicit SIMD lookup | 26.41 | 1.57× |

The first two ratios say far more about the implementation than the language. On an invalid first byte the median times were 1.59 ns for assembly, 1.79 ns for the Rust iterator and **1.25 ns for Blood**. These tiny timings include calls and loop overhead. Rust with explicit intrinsics also edged out the assembly on full scans of digits, ASCII and NUL-free data. It uses similar algorithms with different schedules and early-exit choices. The remaining gap cannot be attributed entirely to the compiler.

## Reproduce

Read [all measurements](results/summary.txt), including the early-exit cases and the ASCII test omitted from the six-row image. To reproduce the numbers from the captures, only Python 3 is needed.

```sh
sha256sum -c SHA256SUMS
python3 summarize.py results
```

To collect new measurements you need 64-bit Linux, a processor with AVX2, BMI1 and AVX-512 F/BW/VL/VNNI/VBMI, a native linker, GNU binutils, taskset, Python 3, Rust and Blood with Clang. Use a matching machine. The assembly has no fallback.

- Captured on AMD Ryzen 7 PRO 8700GE, Linux 7.0.0-43-generic, pinned to logical CPU 10. Normal boost, shared host, no frequency lock.
- [Rust 1.100.1](https://www.rust-lang.org/tools/install) with LLVM 23.1.5, opt-level 3, target-cpu native, panic abort. The same flags build the Rust SIMD control.
- [Blood 0.0.25](https://github.com/anomalyco/blood/releases/tag/v0.0.25) with Clang 21.1.8, release, opt 3, BLOOD_CPU=native. Linux x86-64 release archive SHA-256 `0c5e90877eda2a174500dbe02f37b35b0c5e771a7e60919b3eb42cb517fd7e84`. Keep the toolchain's std-store next to its executable. Put blood and clang on PATH.
- GNU as 2.46, Intel syntax, System V ABI. Each source is compiled separately. No cross-language LTO. [Toolchain output](results/build.txt).

```sh
bash run.sh
# Or specify a logical CPU allowed on your machine and a fresh output directory.
bash run.sh 10 another-run
```

This writes captures to a new directory. The supplied results stay intact. The build also writes the compiler output to `tmp/disassembly.txt`. For a quick look at the headline case, search for `<rust_hex>`, `batch_hex`, `<simd_hex>` and `<asm_hex>`.

## What was measured

One Rust driver links the assembly, portable Rust, Blood and explicit Rust SIMD implementations. All see the same seeded buffers. The driver validates every routine against a separate reference, including uniform pages, random pages, substitutions at every position, all byte values at one position and unaligned addresses. Timed runs include result accumulation and check the returned sums after timing. No input generation, compilation, file I/O or startup time is charged.

Each pass scans eight 64-byte-aligned pages of 4 KiB, a 32 KiB working set. Blood's exported routine receives the eight pages through one call and scans them individually to amortize foreign-call overhead. The other routines are called once per page. Each timed sample covers 2,048 passes, or 16,384 page visits. Each implementation gets a warm-up sample. Four orders balance positions and preceding implementations, repeated six times per seed. Two seeds give 48 samples per implementation per case. The timer is Rust's Instant. No samples were trimmed. The graph divides the two median times before rounding. Its bar scale starts at 1× and doubles at each log step.

The chart highlights six full-scan wins against both ordinary baselines. All seven full scans and four first-byte cases are in the CSVs. The seventh full scan, ASCII validation, was effectively tied with Blood. The input generator and exact call schedule are in [driver.rs](driver.rs).

| Case | Full-scan input and output |
|---|---|
| Hex | All characters are in 0–9, A–F or a–f. Return true. |
| Digits | All characters are in 0–9. Return true. |
| Newlines | Count LF bytes in letters with occasional LF. |
| Whitespace | Count bytes 9 through 13 inclusive and 32. |
| Sum | Add all unsigned byte values. |
| ASCII | Every byte is below 128. Return true. |
| NUL | No zero byte. Return the sentinel 4,096. |

The first-byte cases replace byte zero on every page with 255 for hex, digits and ASCII, or zero for NUL. The NUL result must be the first matching offset. The full-scan inputs reward wide reductions. Other distributions and CPUs can change the ranking.

## What the optimizer did

The handwritten routines are in [classes.S](classes.S) and [scans.S](scans.S). We inspected the output of [ordinary Rust](plain.rs), [Blood](page/scan.blood) and [Rust intrinsics](simd.rs) and tried different unroll factors and accumulator counts before collecting the two final captures.

- **Hex**. Both ordinary validators test one byte at a time. The 22 allowed ASCII bytes occupy distinct slots modulo 64. Use each byte's low six bits for a VPERMB table lookup, then compare the entire byte with the expected value. Unused slots never map to themselves. The first vector can reject early. On the full path, issue four loads together as in the Rust SIMD output, then combine mismatches using four independent VPTERNLOGD chains.
- **Digits**. Rust's scalar range check biases bytes by −48. Apply it in parallel and reduce unsigned maxima. A maximum of 9 or less proves every byte was a digit.
- **LF and whitespace**. Count in byte lanes and widen only at the end. Even with all bytes matching, a reduced LF lane receives at most 128 hits. Whitespace uses a low-nibble table with full-byte comparisons.
- **Sum**. VNNI multiplies the unsigned input bytes by signed ones and accumulates into eight independent vectors. The maximum sum is 1,044,480.
- **ASCII**. Both compilers used ternary OR reductions. Shorten the tail with a sign-bit mask and test the first vector separately.
- **NUL**. Use Blood's first-vector mask test and trailing-zero count for quick matches. For the common miss on this input, reduce byte minima. Rescan in order only when the minimum indicates that a zero exists.

These are deliberately specialized 4 KiB routines. Never call them on a shorter buffer.

## Replication and artwork

The primary [raw captures](results/) produced the chart. A [clean rebuild](reproduction/) on the same host generated matching benchmark machine code and repeated the test with the same two seeds. Its hex ratios were 190.28× against Rust, 122.15× against Blood and 1.57× against Rust intrinsics. This repeat is separate from the chart's 48 samples. It tests local repeatability with the same inputs.

The [launch graphic](project-a.png) and [reveal](assembly.png) use data from the first run. The cheetah is an original generated illustration. All words, numbers, lines and bars are drawn programmatically. To regenerate both charts on Linux with Node 24, npm and Python 3, run the following from the project directory. The resulting SVG and PNG files stay in the art directory.

```sh
cd art
npm ci --ignore-scripts
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
.venv/bin/python fonts.py
python3 -B data.py > data.json
node chart.cjs
```
