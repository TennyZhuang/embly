# Embly

[Launch copy and alt text](posts.txt) · [Benchmark methods](BENCHMARKS.md) · [First run](results/summary.txt) · [Repeat](repeat/summary.txt) · [Clean checkout](validation/README.md) · [Earlier experiments](archive/README.md)

[![Embly launch graphic. Six Linux executables from 502 to 991 bytes, 3.17× geometric mean speedup over optimized plain Rust and Blood.](embly.png)](embly.png)

<details>
<summary><strong>Read the second post</strong></summary>

[![Assembly reveal. The optimizer is me, with GPT 6.3 astra in the footnote. The lead falls to 1.09× against hand-tuned Rust.](assembly.png)](assembly.png)

</details>

## The experiment

Embly is a two-post joke about launching a systems language. The programs are real, hand-written x86-64 assembly. The first chart compares them to optimized plain Rust and Blood. The second gives Rust the same kinds of tuning. The geometric mean speedup drops from 3.17× to 1.09×. Tuned Rust edges ahead on the prime sieve.

| Program | Embly file | Assembly | Rust | Blood |
|---|---:|---|---|---|
| Heapsort | 502 B | [source](arrays/asm.S) | [plain](arrays/rust.rs) · [tuned](arrays/tuned.rs) | [source](page/arrays.blood) |
| Prime sieve | 582 B | [source](arrays/asm.S) | [plain](arrays/rust.rs) · [tuned](arrays/tuned.rs) | [source](page/arrays.blood) |
| Collatz | 800 B | [source](classics/asm.S) | [plain](classics/rust.rs) · [tuned](classics/tuned.rs) | [source](page/classics.blood) |
| Matrix multiply | 960 B | [source](matrix/asm.S) | [plain](matrix/rust.rs) · [tuned](matrix/tuned.rs) | [source](page/matrix.blood) |
| Mandelbrot | 968 B | [source](fractal/asm.S) | [plain](fractal/rust.rs) · [tuned](fractal/tuned.rs) | [source](page/fractal.blood) |
| Ten queens | 991 B | [source](classics/asm.S) | [plain](classics/rust.rs) · [tuned](classics/tuned.rs) | [source](page/classics.blood) |

Each row is a separate, runnable Linux executable including headers and [input and output](start.S). GNU strip removes optional section headers. With ordinary symbol stripping the range is 712–1,256 bytes. Plain Rust produces smaller files in three cases. [Full size comparison](BENCHMARKS.md#executable-sizes).

## Check the numbers

Run this from the repository root with Python 3.10 or later. No compiler or network access is needed.

```sh
python3 verify.py
```

This checks recorded file hashes, replays the calculations for all three measurements and the archived experiments, and checks the chart data. To make a zip of the current edition without the earlier drafts, use `python3 verify.py --zip embly.zip`.

## Build the six programs

On x86-64 Linux with Bash, GNU binutils 2.46 and standard command-line tools, try the 502-byte heapsort.

```sh
bash link.sh tiny
head -c 8 /dev/zero | tmp/asm/heapsort | od -An -tu8
```

For seed zero the sorted keys have a weighted sum of `6009460642000644`. All six programs use an eight-byte little-endian seed and return an eight-byte result. The full suite needs BMI1/2, AVX2 and AVX-512 F/BW/VL/VNNI. See [toolchain and benchmark instructions](BENCHMARKS.md#reproduce) for a fresh run and [graphics](BENCHMARKS.md#graphics) to redraw both charts. The graphic uses the first run. A [further test from a clean GitHub checkout](validation/README.md) measured 3.05× against both plain baselines and 1.09× against tuned Rust, with identical executables and answers.

## Files for the posts

1. [Launch PNG](embly.png) and the first section of [posts.txt](posts.txt).
2. [Reveal PNG](assembly.png) and the second section, including the asterisk credit.

The chart source, cheetah artwork, generation prompt, pinned JavaScript packages and font conversion script are in [art](art/). Earlier designs and their results are in [archive](archive/README.md).
