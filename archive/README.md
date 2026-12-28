# Earlier experiments

The [current Embly launch](../README.md) uses six separate executables. These earlier experiments explain how the workloads, size claims and graphics changed. Each set of measurements belongs to its own build.

## 1. Scanning 4 KiB pages

The [original Project A draft](pages/README.md) used small repeated scans. Its [first image](pages/project-a.png) and [reveal](pages/assembly.png) compare ordinary loops with hand-vectorized routines. The largest apparent lead came from a page of entirely valid hex. The [full results](pages/results/summary.txt) include the counterexamples. These ratios do not appear in the Embly chart.

Three checks explain the cluster of similar times.

- [Disassembly audit](validation/README.md) traced all 4,096 input bytes and verified the timed call sites. [Saved output](validation/audit.txt).
- [Varying length](scaling/first/summary.txt) kept a 32 KiB hot set. The load-only control took 13.679 ns at 4 KiB, close to the byte sum at 14.012 ns. The sum took 4.387 ns at 1 KiB. See the [repeat](scaling/repeat/summary.txt). Run `bash run.sh 10 new-run` inside scaling to select CPU 10 and a new output directory.
- [Varying working set](working-set/README.md) kept each scan at 4 KiB. The sum rose to 98.29 ns per page when scanning 64 MiB sequentially. The [raw observations](working-set/results/samples.csv) contain all 18 rounds.

The [hex CLI experiment](hex-cli/) contrasts library startup with a common Linux entry point. The [build log](hex-cli/build.log) records the 992-byte assembly binary and a 792-byte plain Rust binary using the same bare entry point. From that directory run `bash build.sh` followed by `python3 verify.py`. The [saved check](hex-cli/verify.log) covers seven configurations.

## 2. One executable with six computations

The [combined draft](combined/project-a.png) includes six kernels in a single 4,064-byte assembly CLI. It reads a seed and writes six results. See the [reveal](combined/assembly.png), [copy](combined/posts.txt), [measurements](combined/results/summary.txt), [repeat](combined/repeat/summary.txt) and [verification code](combined/check_cli.py). From combined, `bash tiny.sh` builds the assembly CLI and `bash run.sh 10 new-run` runs the full comparison using the toolchains listed in the [current methods](../BENCHMARKS.md).

## 3. Individual binaries

The [current programs](../link.sh) use one input and one output per file. The code layout and some instruction choices changed for size. Measurements and two fresh builds for this version are at the repository root. The earlier charts are retained only for comparison.
