# Chapter 17: Sovereign CI Gates for LLM Repositories

## 1. Goal & Prerequisites

Run the complete, zero-Python Sovereign Stack verification pipeline enforced on every PR in `paiml/qwen4-by-example`:
- **Self-testing bash+awk checkers** (`--self-test` + anti-vacuity + `bash -n` + `shellcheck` + `bashrs lint`)
- **Provable contracts** (`pv validate contracts/qwen4-by-example-v1.yaml`)
- **Compliance** (`pmat comply check`)
- **100% library line coverage** (`cargo llvm-cov --locked --offline --lib --fail-under-lines 100`)
- **Verified mdBook build** (`mdbook build book`)

## 2. Verified Recipe (`scripts/recipes/ch17_ci_gates.sh`)

```bash
{{#include ../../../scripts/recipes/ch17_ci_gates.sh:ci_gates}}
```

## 3. Failure Modes & Refusals

- Finding zero files to check in any `scripts/ci-*.sh` script is treated as a hard failure (anti-vacuity), never a green pass.
- Any `aprender-*` dependency drifting off exact `=0.80.0` fails `scripts/ci-check-deps.sh`.
