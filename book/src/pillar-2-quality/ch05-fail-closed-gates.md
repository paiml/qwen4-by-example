# Chapter 05: Release QA Gates & Fail-Closed Refusals

## 1. Goal & Prerequisites

Enforce fail-closed tensor classification and Multi-Token Prediction (`MTP`) refusal gates in Rust (`realizar::qwen4_exp`), paired with `apr qa` for release verification.

## 2. Track A — Zero-Weight Laptop Walkthrough

```bash
cargo run --locked --offline --example ch05_fail_closed_gates
```

## 3. Verified Code (`examples/ch05_fail_closed_gates.rs`)

```rust
{{#include ../../../examples/ch05_fail_closed_gates.rs:fail_closed_gates}}
```

## 4. Expected Output (`tests/golden/ch05.stdout`)

```text
{{#include ../../../tests/golden/ch05.stdout}}
```

## 5. Track B — Release QA Gate (`apr qa`)

```bash
apr qa Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf --assert-tps 10.0 --json
```

## 6. Failure Modes & Refusals

- Checkpoints containing unimplemented `mtp.*` head tensors fail closed with `QWEN4EXP-MTP-REFUSED` rather than silently dropping layers.
