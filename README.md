# Qwen4 by Example

![Qwen4 by Example — Sovereign Rust Workflows with aprender 0.80.0](book/src/assets/hero.png)

Falsifiable, runnable `mdBook` handbook for running, verifying, quantizing, fine-tuning, and operating **Qwen4-35B-A3B** (hybrid `GDN` + `QSA` + `4-Stream HC` + `PLE` + `256/Top-8 MoE`) with [`paiml/aprender`](https://github.com/paiml/aprender) (`=0.80.0`).

- **Live Handbook**: [https://paiml.github.io/qwen4-by-example/](https://paiml.github.io/qwen4-by-example/)
- **Pinned CLI Binary**: `apr 0.80.0 (0c936fc7e)` (`sha256=7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1`)

## Measured on `gx10-a5b5` (CPU / UMA — CUDA `NOT_RUN` `#8079`)

Host: `gx10-a5b5` (`Linux 6.17.0-1014-nvidia aarch64`, `NVIDIA GB10`, `119.63 GiB` usable `MemTotal` / `125,442,992 kB` vs `128 GiB` nominal UMA). All receipts verified by `scripts/ci-check-receipts.sh` (`evidence/receipts/gx10-0.80.0-real/SHA256SUMS`).

| Verb / Workload | Device | Verdict | Exit Code | Wall Time | Peak Anon RSS | Min `MemAvailable` | Receipt / Tracked Issue |
|---|---|---|---:|---:|---:|---:|---|
| `apr inspect "$Q4" --json` | CPU (`gx10` UMA) | `PASS` | `0` | `89.75 s` | `43.27 GiB` | `67.88 GiB` | [`part2a-inspect-tensors-uma.md`](evidence/receipts/gx10-0.80.0-real/part2a-inspect-tensors-uma.md) |
| `apr tensors "$Q4" --limit 20 --json` | CPU (`gx10` UMA) | `PASS` | `0` | `86.99 s` | `43.64 GiB` | `65.10 GiB` | [`part2a-inspect-tensors-uma.md`](evidence/receipts/gx10-0.80.0-real/part2a-inspect-tensors-uma.md) |
| `apr finetune --plan --method qlora --model-size 35B --vram 128` | CPU (`gx10` UMA) | `PASS` | `0` | `1.05 s` | `< 0.1 GiB` | `108.60 GiB` | [`part2h-finetune-qlora.md`](evidence/receipts/gx10-0.80.0-real/part2h-finetune-qlora.md) |
| `apr run --gpu` (`UD-Q4_K_M`) | CUDA (`GB10`) | `NOT_RUN` | `8` | — | — | — | [paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079) |
| `apr run --no-gpu` (`UD-Q4_K_M`, `Q8_0`, `--logprobs`) | CPU (`Qwen4CpuRunner`) | `NOT_RUN` | `5` | — | — | — | [paiml/aprender#9099](https://github.com/paiml/aprender/issues/9099) |
| `apr eval` (`UD-Q4_K_M` 2-shard) | CPU | `NOT_RUN` | `5` | — | — | — | [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100) |
| `apr serve run` (`UD-Q4_K_M` 2-shard) | CPU / CUDA | `NOT_RUN` | `6` | — | — | — | [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100) |
| `apr bench --no-gpu` (`UD-Q4_K_M` 2-shard) | CPU | `NOT_RUN` | `5` | — | — | — | [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100) |
| `apr quantize --plan` / `Q8_0 -> Q4K` (180s probe) | CPU (`gx10` UMA) | `NOT_RUN` | `124` | `181.84 s` | `68.69 GiB` | `42.58 GiB` | [paiml/aprender#9098](https://github.com/paiml/aprender/issues/9098) |

## Quality Enforcement (Sovereign Stack)

Every PR and commit is gated by:
- **`tests/golden.rs`** — prebuilt example execution, dynamic bijection with `tests/golden/*.stdout`, and 1-byte tempdir falsifier (`FALSIFY-Q4BE-007`)
- **`pv validate` + `pv lint`** — provable YAML contract verification (`contracts/qwen4-by-example-v1.yaml`)
- **`pmat comply`** — continuous compliance and hygiene enforcement
- **`cargo llvm-cov --lib --fail-under-lines 100`** — 100% library line coverage
- **`cargo deny check`** — supply-chain, license, and advisory audit
- **Self-testing zero-Python CI scripts** (`scripts/ci-check-*.sh --self-test`, `bash -n`, `shellcheck -S error`, `bashrs lint --level error`)

## Quick Start

```bash
cargo build --locked --examples
cargo test --locked
cargo llvm-cov --lib --fail-under-lines 100
mdbook build book
```
