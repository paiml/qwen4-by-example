---
verdict: NOT_RUN
exit_code: 124
device: cpu (gx10-a5b5 UMA)
apr_bin: /home/noah/.cargo/bin/apr
apr_bin_sha256: 7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
apr_version: apr 0.80.0 (0c936fc7e)
host: gx10-a5b5
issue_url: https://github.com/paiml/aprender/issues/9098
---

# Part 2(i): `apr quantize` (`Q8_0 -> Q4K`) Plan & Execution Probe (`gx10-a5b5`)

## 1. `--plan` Estimator Defect ([paiml/aprender#9098](https://github.com/paiml/aprender/issues/9098))

- On both `UD-Q4_K_M` shard 1 (`22.04 GiB`) and `Q8_0` shard 1 (`35.61 GiB`), `apr quantize --plan --scheme q4k` exits `0` but reports `Reduction: 7.11x` (`3.10 GiB` / `5.01 GiB`) because `estimate_sizes` (`crates/apr-cli/src/commands/quantize.rs:99-106`) silently falls back to `estimate_memory` (`quantize.rs:62-74`), assuming an unquantized F32 input (`32.0 / 4.5 = 7.111x`).

## 2. Live `Q8_0 -> Q4K` Conversion Probe (180s Budget) — `TIMEOUT` (`rc=124`)

- **Command**: `/home/noah/.cargo/bin/apr quantize "$Q8" --scheme q4k -o /home/noah/.cache/q4be-part2/q8-to-q4k.apr`
- **Exit Code**: `124` (`181.84 s` wall time under 180s timeout; partial output removed)
- **Measured UMA Footprint**:
  - Peak `smaps_rollup` RSS: `68.55 GiB` (`71,880,252 kB`)
  - Peak Anonymous RSS: `68.69 GiB` (`72,026,624 kB`)
  - Min Host `MemAvailable`: `42.58 GiB` (`44,650,004 kB` out of `119.63 GiB` `MemTotal`)
  - Samples: `139` (1 Hz)
- **Honest Status**: `NOT_RUN` (did not complete within 180s smoke budget, and `apr quantize` only accepts single-shard input rather than merging the 2-shard `Q8_0` split).
