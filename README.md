# Qwen4 by Example

![Qwen4 by Example — Sovereign Rust Workflows with aprender 0.80.0](book/src/assets/hero.png)

Falsifiable, runnable `mdBook` handbook for running, verifying, quantizing, fine-tuning, and operating **Qwen4-35B-A3B** (hybrid `GDN` + `QSA` + `4-Stream HC` + `PLE` + `256/Top-8 MoE`) with [`paiml/aprender`](https://github.com/paiml/aprender) (`0.80.0`).

## Quality Enforcement (Sovereign Stack)

Every PR and commit is gated by:
- **`apr test` (`aprender-test` / `probador`)** — tensor & LLM regression harness
- **`pv` (`aprender-contracts-cli`)** — provable YAML contract verification (`contracts/qwen4-by-example-v1.yaml`)
- **`apr trace` (`aprender-profile` / `renacer`)** — inference and syscall trace verification
- **`pmat comply`** — continuous compliance and hygiene enforcement
- **`cargo llvm-cov --lib --fail-under-lines 100`** — 100% library line coverage
- **Self-testing zero-Python CI scripts** (`scripts/ci-*.sh --self-test`, `bash -n`, `shellcheck`, `bashrs lint`)

## Quick Start

```bash
cargo test --locked
cargo llvm-cov --lib --fail-under-lines 100
mdbook build book
```
