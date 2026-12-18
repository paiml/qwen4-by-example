# Qwen4 by Example

![Qwen4 by Example — Sovereign Rust Workflows with aprender 0.80.0](book/src/assets/hero.png)

Falsifiable, runnable `mdBook` handbook for running, verifying, quantizing, fine-tuning, and operating **Qwen4-35B-A3B** (hybrid `GDN` + `QSA` + `4-Stream HC` + `PLE` + `256/Top-8 MoE`) with [`paiml/aprender`](https://github.com/paiml/aprender) (`=0.80.0`).

- **Live Handbook**: [https://paiml.github.io/qwen4-by-example/](https://paiml.github.io/qwen4-by-example/)
- **Pinned CLI Binary**: `apr 0.80.0 (0c936fc7e)` (`sha256=7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1`)

## Measured on `gx10-a5b5` (CPU / UMA — CUDA `FAIL` `#8079`)

Host: `gx10-a5b5` (`Linux 6.17.0-1014-nvidia aarch64`, `NVIDIA GB10`, `119.63 GiB` usable `MemTotal` / `125,442,992 kB` vs `128 GiB` nominal UMA). All receipts and raw 1 Hz `smaps_rollup` logs verified by `scripts/ci-check-receipts.sh` (`evidence/receipts/gx10-0.80.0-real/SHA256SUMS`) and diffed against `measured-summary-table.md` by `scripts/ci-check-claims.sh`.

<!-- ANCHOR: gx10_measured_table -->
| Verb / Workload | Device | Verdict | Exit Code | Wall Time | Peak / Observed RSS | Min `MemAvailable` | Receipt / Issue |
|---|---|---|---:|---:|---:|---:|---|
| `apr inspect "$Q4" --json` | CPU (`gx10` UMA) | `PASS` | `0` | `83.33 s` | `43.91 GiB` (`43.89 GiB` anon) | `37.97 GiB` | `part2a-inspect-tensors-uma.md` |
| `apr tensors "$Q4" --limit 20 --json` | CPU (`gx10` UMA) | `PASS` | `0` | `112.52 s` | `41.52 GiB` (`41.52 GiB` anon) | `27.08 GiB` | `part2a-inspect-tensors-uma.md` |
| `apr finetune --plan --method qlora --model-size 35B --vram 128` | CPU (static planner) | `PASS` | `0` | `1.03 s` | `3.14 MiB` (`1.03 MiB` anon) | `68.00 GiB` | `part2h-finetune-plan.md` |
| `apr finetune --method qlora --data qlora-tiny.jsonl` (60s) | CPU (`gx10` UMA) | `TIMEOUT` | `124` | `60.93 s` | `>= 19.45 GiB` (truncated) | `94.52 GiB` | `part2h-finetune-exec.md` |
| `apr quantize --plan --scheme q4k` | CPU (planner bug) | `PASS` | `0` | `1.04 s` | `16.84 MiB` (`5.04 MiB` anon) | `113.63 GiB` | [aprender#9098](https://github.com/paiml/aprender/issues/9098) |
| `apr quantize "$Q8" --scheme q4k` (180s) | CPU (`gx10` UMA) | `TIMEOUT` | `124` | `183.34 s` | `>= 19.46 GiB` (truncated) | `48.59 GiB` | `part2i-quantize-exec-q8.md` |
| `apr run --gpu` (`UD-Q4_K_M`) | CUDA (`GB10`) | `FAIL` | `8` | `1.07 s` | `16.76 MiB` (`5.03 MiB` anon) | `114.33 GiB` | [aprender#8079](https://github.com/paiml/aprender/issues/8079) |
| `apr run --no-gpu` (`UD-Q4_K_M`, `Q8_0`, `--logprobs`) | CPU (`Qwen4CpuRunner`) | `FAIL` | `5` | `1.07 s` | `59.55 MiB` (`41.96 MiB` anon) | `114.28 GiB` | [aprender#9099](https://github.com/paiml/aprender/issues/9099) |
| `apr eval` (`UD-Q4_K_M` 2-shard) | CPU | `FAIL` | `5` | `68.28 s` | `22.01 GiB` (`5.04 MiB` anon) | `113.35 GiB` | [aprender#9100](https://github.com/paiml/aprender/issues/9100) |
| `apr serve run` (`UD-Q4_K_M` 2-shard) | CPU / CUDA | `FAIL` | `6` | `6.38 s` | `21.96 GiB` (`5.54 MiB` anon) | `114.28 GiB` | [aprender#9100](https://github.com/paiml/aprender/issues/9100) |
| `apr bench --no-gpu` (`UD-Q4_K_M` 2-shard) | CPU | `FAIL` | `5` | `14.45 s` | `44.18 GiB` (`44.17 GiB` anon) | `70.11 GiB` | [aprender#9100](https://github.com/paiml/aprender/issues/9100) |
<!-- ANCHOR_END: gx10_measured_table -->

## Quality Enforcement (Sovereign Stack)

Every PR and commit is gated by:
- **`tests/golden.rs`** — prebuilt example execution, dynamic bijection with `tests/golden/*.stdout`, and 1-byte tempdir falsifier (`FALSIFY-Q4BE-007`)
- **`pv validate` + `pv lint`** — provable YAML contract verification (`contracts/qwen4-by-example-v1.yaml`)
- **`pmat comply`** — continuous compliance and hygiene enforcement
- **`cargo llvm-cov --lib --fail-under-lines 100`** — 100% library line coverage
- **`cargo deny check`** — supply-chain, license, and advisory audit
- **Self-testing zero-Python CI scripts** (`scripts/ci-check-*.sh --self-test` + real runs, `bash -n`, `shellcheck -S error`, `bashrs lint --level error`)

## Quick Start

```bash
cargo build --locked --examples
cargo test --locked
cargo llvm-cov --lib --fail-under-lines 100
mdbook build book
```
