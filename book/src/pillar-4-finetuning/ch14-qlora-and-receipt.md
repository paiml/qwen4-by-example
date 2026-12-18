# Chapter 14: QLoRA Planning, Merging & Device-Honesty Receipts

## 1. Goal & Prerequisites

Verify fine-tuning device-honesty receipts (`entrenar::transformer::qwen4_receipt::evaluate_receipt_gates`) so a CUDA run cannot silently fall back to CPU matmuls while claiming GPU acceptance, and review the `apr finetune --merge` adapter merge workflow.

## 2. Track A — Zero-Weight Laptop Walkthrough

```bash
cargo run --locked --offline --example ch14_qlora_and_receipt
```

## 3. Verified Code (`examples/ch14_qlora_and_receipt.rs`)

```rust
{{#include ../../../examples/ch14_qlora_and_receipt.rs:qlora_receipt}}
```

## 4. Expected Output (`tests/golden/ch14.stdout`)

```text
{{#include ../../../tests/golden/ch14.stdout}}
```

## 5. Adapter Merge CLI (`apr finetune --merge`)

```bash
apr finetune Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf \
  --merge --adapter ./adapter-dir -o ./qwen4-merged.apr
```

## 6. Failure Modes & Refusals

- A CUDA receipt with `cuda_matmul_disabled = true`, non-finite loss, or zero nonzero-gradient params fails closed with exit code `3`.
