# Chapter 01: Architecture, Crate Map & 60-Second Quickstart

## 1. Goal & Prerequisites

Verify the canonical **Qwen4-35B-A3B** hybrid architecture (`40L = 10 × (3 GDN + 1 QSA)`, `4-Stream HC`, `256/Top-8 MoE`, `PLE` on HF layer 2) and run a deterministic, zero-weight seeded Qwen4 fixture on any laptop CPU in under two seconds.

### Crate-to-Library Name Map (`aprender =0.80.0`)

| Cargo Package (`Cargo.toml`) | Rust `use` Name / Binary | Role |
|---|---|---|
| `aprender` (`--features cli`) | `apr` (CLI binary) | Inference, inspection, QA, serving, fine-tuning, tracing |
| `aprender-serve` | `realizar` | `qwen4_exp`, `qwen4_p1_state`, `qwen4_parity`, `qwen4_cpu_model` |
| `aprender-train` | `entrenar` | `transformer::qwen4_fixture`, `qwen4_hybrid`, `qwen4_receipt`, `lora::qwen4_targets` |
| `aprender-train-lora` | `entrenar_lora` | `qwen4_lora` memory budget planner & backward kernels |
| `aprender-contracts-cli` | `pv` (CLI binary) | Provable YAML contract validation |

```mermaid
flowchart LR
    In["Input + PLE (HF Layer 2)"] --> GDN["3x GDN Recurrent"]
    GDN --> QSA["1x QSA Attention (16Q/2KV)"]
    QSA --> MoE["Sparse MoE (256 Experts, Top-8 + Shared)"]
    MoE --> Out["Logits (248,320 vocab)"]
```

## 2. Track A — Zero-Weight Laptop Walkthrough

Run offline with zero model downloads:

```bash
cargo run --locked --offline --example ch01_architecture_tour
```

## 3. Verified Code (`examples/ch01_architecture_tour.rs`)

```rust
{{#include ../../../examples/ch01_architecture_tour.rs:architecture_tour}}
```

## 4. Expected Output (`tests/golden/ch01.stdout`)

```text
{{#include ../../../tests/golden/ch01.stdout}}
```

## 5. Failure Modes & Refusals

- Passing `ctx > 32_768` to the handbook's `check_context` fixture guard (`src/lib.rs`) fails closed with `QWEN4-CTX-REFUSED`. Note the distinction: `max_context = 32_768` is the handbook's conservative Track A laptop/fixture context ceiling, whereas the actual `Qwen4-35B-A3B` GGUF metadata declares `"qwen4exp.context_length": "1048576"` (`1,048,576` tokens, verified verbatim in `evidence/receipts/gx10-0.80.0/inspect-ud-q4km-shard1.json`).
- Any `aprender-*` dependency not pinned to `=0.80.0` is rejected by `scripts/ci-check-deps.sh`.
