# Embly

I got a little carried away with `strip`. It took the first three letters off the name, too.

**Ass**embly. The launch is a joke. The programs, measurements and file sizes are real. [Post 1](embly.png) and [post 2](assembly.png) have [copy and alt text](posts.txt).

## Try a 502-byte heapsort

On x86-64 Linux, Bash, GNU binutils 2.46, sed, grep and GNU coreutils are sufficient to build the six assembly programs. To run **all** six, use a CPU with AVX2, BMI1/2 and AVX-512 F/BW/VL/VNNI. No CPU dispatch or software fallback is included.

```sh
bash link.sh tiny
wc -c tmp/asm/heapsort
head -c 8 /dev/zero | tmp/asm/heapsort | od -An -tu8
```

The example reads seed zero, generates 2,048 unsigned keys, sorts them and prints a position-weighted sum of 6009460642000644 via od. Each executable accepts exactly eight bytes on standard input, followed by EOF, and writes one eight-byte result. Both are little-endian unsigned integers. Wrong input length gives exit status 2. The binaries in tmp/asm have no shared library dependencies. File size excludes the stack and other memory used while running.

The one-command migration demo works on the included Rust source.

```sh
rustc -O --emit=asm main.rs
```

That produces main.s. The joke ends there. The code used for timing lives in the four asm.S files, written and tuned by hand after examining disassembly. There is no Embly compiler. Rust's generated assembly may use directives specific to its LLVM version. The demo output never enters the benchmark.

## Six workloads, four implementations

Each row measures **one complete seeded computation** within a common timing harness. CLI startup, standard input and standard output are excluded. Time is the median of 48 batch averages in microseconds per call. Bold values show the smallest observed median. These are measurements on one machine.

| Workload | Embly | Rust | Blood | Tuned Rust | Embly ELF |
|---|---:|---:|---:|---:|---:|
| Mandelbrot | **256.472** | 2,563.162 | 2,570.014 | 278.147 | 968 B |
| Collatz | **104.995** | 674.021 | 661.823 | 128.516 | 800 B |
| Matrix multiply | **3.935** | 10.018 | 9.324 | 4.187 | 960 B |
| Heapsort | **35.841** | 70.867 | 75.816 | 39.052 | 502 B |
| Ten queens | **36.670** | 69.911 | 70.457 | 39.844 | 991 B |
| Prime sieve | 4.889 | 8.118 | 8.134 | **4.854** | 582 B |

For each workload divide the baseline median by the assembly median, using unrounded times. Give all six ratios equal weight in the geometric mean. The two plain-source results are **3.1739× over Rust** and **3.1686× over Blood**. Both round to 3.17×. These numbers describe these implementations and inputs. They do not predict how much faster an application would run.

Giving Rust similar SIMD, register blocking, unrolling and branch removal brings the geometric mean down to **1.0882×**. The prime sieve is a near tie with tuned Rust slightly ahead. Plain Rust and Blood use idiomatic loops compiled with native release optimizations. No hand-vectorized Blood variant was measured. Benchmark selection and tuning were exploratory. All six tasks in this suite appear in the chart.

A [clean rebuild and second run](repeat/summary.txt) on the same host gave 3.1675× against Rust, 3.1689× against Blood and 1.0861× against tuned Rust. We kept both runs separate and retained every sample, including slow ones. The chart uses the [first run](results/summary.txt). All 24 executable hashes and the complete 31,248-entry answer ledger matched across builds.

### What changes in each program

- **Mandelbrot** samples 256 × 192 points in a seed-dependent window, starts at zero and sums the number of updates before escape or 100 iterations. This calculates the escape counts only. There is no image encoding. The scalar loops use binary64. A tile of four eight-lane vectors retains the same rounding points and stops counting each lane independently. No fused operations or interior shortcuts.
- **Collatz** counts individual steps to one for 10,000 consecutive starts beginning at 1 + seed mod 1,000. The largest possible start is 10,999. Five vectors advance 80 sequences at a time with masks. The two compilers also use a high-half multiply to reduce the seed.
- **Matrix multiply** generates two 64 × 64 matrices of 8-bit values held in 32-bit cells, multiplies them and weights every result by its one-based position. The original code broadcasts one left operand at a time. The assembly keeps four rows in flight and uses VPDPWSSD. Each 32-bit cell contributes one product and a zero high-word product. The first 16 LCG states seed 16 lanes advanced by the same recurrence. A consumed input tile holds the output for reduction.
- **Heapsort** generates 2,048 unsigned 32-bit keys with a 64-bit LCG, builds a max heap, extracts all elements and computes a position-sensitive sum. One-based heap indices make the child positions 2i and 2i+1. CMOV and ADC select the larger child using the same carry flag. The stop check remains a branch.
- **Ten queens** counts complete placements on a 10 × 10 board with one seed-selected square forbidden in row one. Both compilers emit BLSI and BLSR for the bit search. The hand-tuned version expands nine decision levels with no recursive calls. The last row has at most one legal choice.
- **Prime sieve** counts primes up to 32,768 + seed mod 32,768. It marks odd composites starting at each prime's square. The tuned code unrolls the marking loop and sums flag bytes with vector sums of absolute differences against zero. Only cleared padding is read.

### Executable sizes

Each program uses the same [Linux entry point](start.S), with only the function symbol changed. [The link commands](link.sh) keeps a single entry and one kernel, discards unreferenced sections and omits the build ID. Each implementation first gets a chance to link without libraries. If it needs library symbols or an ELF thread-local storage initializer, the script provides the dynamic loader and libraries. Rust uses a minimal panic handler for bounds checks. Blood uses its export wrappers and their runtime support. The resulting binaries are non-PIE with a non-executable stack.

| Complete Linux ELF in bytes | Embly | Rust | Blood | Tuned Rust |
|---|---:|---:|---:|---:|
| Mandelbrot | 968 | 860 | 4,104 | 1,132 |
| Collatz | 800 | 412 | 4,104 | 1,028 |
| Matrix multiply | 960 | 4,096 | 8,208 | 4,096 |
| Heapsort | 502 | 12,288 | 90,168 | 12,288 |
| Ten queens | 991 | 604 | 4,104 | 1,180 |
| Prime sieve | 582 | 12,288 | 86,072 | 4,096 |

All four columns use **GNU strip --strip-section-headers**. This removes symbols and optional section headers while keeping the ELF and program headers that Linux loads. With ordinary strip --strip-all the assembly programs range from **712 to 1,256 bytes**. The under-1-KB claim depends on removing section headers. Plain Rust is smaller for Mandelbrot, Collatz and ten queens. No packing or compression is used. Totals include loader metadata, alignment and any linked runtime code in the file. Shared libraries on disk are excluded. See [measurements](results/cli.json) for file sizes, ordinary stripped sizes, .text bytes, dependencies, checksums and test vectors.

### Reproduce

From the extracted folder, use Python 3.10+ to verify the captures without the compiler toolchains.

```sh
sha256sum -c SHA256SUMS
python3 summarize.py results
python3 summarize.py repeat
```

To collect new measurements, put the tools below on PATH and run the following. Choose a free logical CPU in your affinity mask. The output directory must be new.

```sh
bash run.sh 10 new-run
```

- AMD Ryzen 7 PRO 8700GE, Linux x86-64, logical CPU 10, shared host with normal boost. No frequency lock. See [build output](results/build.txt).
- Rust 1.100.1, LLVM 23.1.5, opt-level 3, target-cpu native, panic abort, one codegen unit. Same flags for the Rust control with intrinsics.
- [Blood 0.0.25](https://github.com/anomalyco/blood/releases/tag/v0.0.25), Clang 21.1.8, release, opt 3, BLOOD_CPU=native. Keep the matching std-store next to the executable. The Linux x86-64 release archive used here had SHA-256 0c5e90877eda2a174500dbe02f37b35b0c5e771a7e60919b3eb42cb517fd7e84.
- GNU binutils 2.46 with support for strip --strip-section-headers, glibc development files, a cc linker driver, taskset and Python 3. Native host features are required. The build saves disassembly in tmp/disassembly.txt.

[The driver](driver.rs) calls separately compiled functions through the same ABI. Two warmup rounds precede two randomized blocks of all 24 execution orders. A batch has 256 sieve, 40 sort, 28 queens, 5 Collatz, 320 matrix or 2 Mandelbrot calls. Each arm gets the same changing seed sequence and the same output buffer. Seeds are drawn outside timing. The code that generates keys and matrices runs inside timing. The driver compares every return value, checks for unexpected zeros and reads Blood's trap status after its batch. [The offline check](summarize.py) verifies the batch sizes, seed sequences, answer digests, execution orders and time records. Each [answer row](results/answers.csv) is shared by all four implementations after checking for equality.

[A separate CLI test](check_cli.py) runs each of the 24 stripped executables with 36 seeds, six invalid input lengths and a fragmented input. Four seeds including zero and the maximum u64 are checked against [independent Python calculations](reference.py). The outputs are scalar counts or weighted checksums. Agreement on them is weaker than a proof for every input or a comparison of every intermediate pixel or matrix element.

### Graphics

The cheetah is an original generated illustration. The typography, numbers and bars are drawn programmatically. To rebuild both charts with Node 24, npm and Python 3, run the following from the extracted directory.

```sh
cd art
npm ci --ignore-scripts
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
.venv/bin/python fonts.py
python3 -B data.py
node chart.cjs
```

The renderer writes PNGs, SVGs and reduced previews inside art/. To check against the published pair, run `cmp embly.png ../embly.png` and `cmp assembly.png ../assembly.png` from art/. Only copy new PNGs to the repository root if deliberately updating the release images. Recheck posts.txt and the recorded hashes when changing data or artwork.
