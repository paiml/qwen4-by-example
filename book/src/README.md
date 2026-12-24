# Qwen4 by Example

![Qwen4 by Example — Sovereign Rust Workflows with aprender](assets/hero.png)

**Sovereign Rust Workflows for Qwen4-35B-A3B with [`paiml/aprender`](https://github.com/paiml/aprender) (`{{#include ../../APR_VERSION}}`).**

> Every Rust example in this book is compiled, executed, and verified in hermetic CI (`cargo test --locked --offline` + `100%` library coverage + `pv` contracts + `pmat comply`). Every hardware number is included directly from committed GB10-box (`NVIDIA GB10`, 128 GB UMA) receipts.

## Sovereign Stack Quality Gates

This repository enforces quality continuously using the Sovereign Stack:

- **`apr test` (`aprender-test` / `probador`)** — tensor & LLM regression harness
- **`pv` (`aprender-contracts-cli`)** — provable YAML contract verification (`contracts/qwen4-by-example-v1.yaml`)
- **`apr trace` (`aprender-profile` / `renacer`)** — inference and syscall trace verification
- **`pmat comply`** — continuous compliance and hygiene enforcement
- **`cargo llvm-cov --lib --fail-under-lines 100`** — 100% line coverage on crate library code
