# Chapter 13: Hybrid Block Forward & Backward (`LoRA` Linear Kernels)

## 1. Goal & Prerequisites

Verify forward and backward passes through frozen-base + low-rank adapter layers (`lora_linear_forward`, `lora_linear_backward`) in `aprender-train-lora` (`entrenar_lora::qwen4_lora`), confirming zero gradients on frozen weights and finite adapter gradients.

## 2. Track A — Zero-Weight Laptop Walkthrough

```bash
cargo run --locked --offline --example ch13_hybrid_backward
```

## 3. Verified Code (`examples/ch13_hybrid_backward.rs`)

```rust
{{#include ../../../examples/ch13_hybrid_backward.rs:hybrid_backward}}
```

## 4. Expected Output (`tests/golden/ch13.stdout`)

```text
{{#include ../../../tests/golden/ch13.stdout}}
```

## 5. Failure Modes & Refusals

- Shape mismatches between `x`, `w`, `a`, `b`, or `dy` fail closed with `Qwen4LoraError::ShapeMismatch`.
