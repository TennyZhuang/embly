# Rebuilding from GitHub

After the first two runs, a clean clone of commit `eca4a3dc7a4889a29ddc25c077155f3cfe4ab5ac` was built and run on the same host and logical CPU. The [build log](checkout/build.txt), [CLI checks](checkout/cli.json), [timings](checkout/timing.csv), [answer ledger](checkout/answers.csv) and [summary](checkout/summary.txt) are included here. This check is separate from the two runs delivered with the launch copy. No samples were removed or pooled across runs.

| Geometric mean speedup | First run, shown in chart | Second build | GitHub checkout |
|---|---:|---:|---:|
| Compared with Rust | 3.1739× | 3.1675× | 3.0457× |
| Compared with Blood | 3.1686× | 3.1689× | 3.0490× |
| Compared with tuned Rust | 1.0882× | 1.0861× | 1.0853× |

Matrix multiplication accounts for most of the shift. In the first run, one matrix computation took 3.935 µs in assembly, 10.018 µs in Rust and 9.324 µs in Blood. In the checkout run, the same programs took 3.839 µs, 7.770 µs and 7.319 µs. The timing data alone cannot identify the cause. The tests ran on a shared host with normal CPU boost.

Every build produced the same 24 CLI file hashes, the same 31,248 answer rows and an identical timing executable. Its SHA-256 was `0e29ab499b8fcfd6ce620db283b47820ab8a621d996e53552727e3b518e1ace6`. The six binutils-only builds matched those linked in the full build. Redrawing the two images from the recorded data produced byte-identical PNGs.

To check this third capture from the repository root, run `python3 summarize.py validation/checkout`. To verify all stored tables, run `python3 verify.py`. The zip option packages just the original six-program edition.
