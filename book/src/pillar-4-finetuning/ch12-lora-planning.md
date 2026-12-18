# Chapter 12: LoRA Target Presets & Memory Budget Planning

## 1. Goal & Prerequisites

Plan Qwen4-35B-A3B LoRA/QLoRA fine-tuning before touching GPU memory using `entrenar::lora::qwen4_targets` (`qwen4-attn-shared` preset vs 256 routed experts) and `entrenar_lora::qwen4_lora::plan_qwen4_lora_budget_lower_bound`.

## 2. Track A — Zero-Weight Laptop Walkthrough

```bash
cargo run --locked --offline --example ch12_lora_planning
```

## 3. Verified Code (`examples/ch12_lora_planning.rs`)

```rust
{{#include ../../../examples/ch12_lora_planning.rs:lora_planning}}
```

## 4. Expected Output (`tests/golden/ch12.stdout`)

```text
{{#include ../../../tests/golden/ch12.stdout}}
```

## 5. Track B — `gx10` `apr finetune --plan` Receipt (`apr 0.80.0`)

Included verbatim from `evidence/receipts/gx10-0.80.0/finetune-plan-35b-qlora-128g.txt`:

```text
{{#include ../../../evidence/receipts/gx10-0.80.0/finetune-plan-35b-qlora-128g.txt:1:24}}
```

## 6. Failure Modes & Refusals

- Passing `rank == 0`, `seq_len == 0`, or a budget exceeding `ceiling_bytes` returns `Err(Qwen4LoraError::*)`.
