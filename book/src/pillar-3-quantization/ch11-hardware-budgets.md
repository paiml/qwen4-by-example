# Chapter 11: Inference Hardware Tiers & Honest Memory Budgets

## 1. Goal & Prerequisites

Demonstrate honest, fail-closed hardware capacity planning across `gx10` (128 GB UMA), Jetson Orin Nano (8 GB), and browser WASM (4 GB). Full Qwen4-35B-A3B (`33 GB` `UD-Q4_K_M`, of which `21.76 GB` is the `Q8_0` PLE table) fits cleanly on `gx10` and fails closed with `BUDGET-EXCEEDED` on 8 GB / 4 GB tiers; only the synthetic Qwen4 fixture fits inside WASM/CI.

## 2. Track A — Zero-Weight Laptop Walkthrough

```bash
cargo run --locked --offline --example ch11_hardware_budgets
```

## 3. Verified Code (`examples/ch11_hardware_budgets.rs`)

```rust
{{#include ../../../examples/ch11_hardware_budgets.rs:hardware_budgets}}
```

## 4. Expected Output (`tests/golden/ch11.stdout`)

```text
{{#include ../../../tests/golden/ch11.stdout}}
```

## 5. Failure Modes & Refusals

- Constrained tiers (`8 GB` Jetson, `4 GB` WASM) fail closed with `BUDGET-EXCEEDED` rather than triggering OOM kills.
