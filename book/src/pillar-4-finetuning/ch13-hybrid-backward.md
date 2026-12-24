# Chapter 13: Hybrid `GDN` + `QSA` Backward Pass (`entrenar::qwen4_hybrid`)

## What it shows

Training or fine-tuning a hybrid architecture like **Qwen4-35B-A3B** requires distinct analytical backward passes for its two sequence-mixing families. In a standard Transformer, every layer backpropagates through scaled dot-product attention (`QSA`). In Qwen4-35B-A3B, three out of every four layers are **Gated DeltaNet (GDN)** linear-recurrent layers whose forward pass updates a matrix-valued state `S_t = alpha_t * S_{t-1} + beta_t * (v_t - S_{t-1} k_t) k_t^T`, while every fourth layer is a `QSA` attention block.

Backpropagating through `GDN` requires reverse-time recurrence over the hidden state transitions (accumulating gradients with respect to keys `k_t`, queries `q_t`, values `v_t`, decay gates `alpha_t`, and update rates `beta_t`), whereas backpropagating through `QSA` computes standard softmax-attention Jacobians over the causal mask. If either backward kernel has a sign error, missing gate derivative, or mismatched reduction axis, training either diverges immediately (`NaN`/`Inf` loss) or silently plateaus.

In `aprender-train` (`entrenar::qwen4_hybrid`), every hybrid forward/backward block is verified against **finite-difference numerical gradients** on small deterministic Track A fixtures. Because `GDN` layers compress sequence history into a fixed-size state matrix while `QSA` layers retain full causal attention maps, activation checkpointing boundaries must align with the `4`-layer hybrid block (`3 GDN + 1 QSA`) so recomputation during the backward pass preserves bit-exact intermediate states without redundant full-sequence materialization. Track A (`examples/ch13_hybrid_backward.rs`) runs a forward + backward step across the hybrid `GDN + QSA` stack on CPU with zero model downloads, asserting finite loss, non-zero parameter gradients, and exact numerical stability locked in `tests/golden/ch13.stdout`.

## Command

Run the Track A hybrid backward-pass verification offline:

```bash
cargo run --locked --offline --example ch13_hybrid_backward
```

Verified Rust source included from `examples/ch13_hybrid_backward.rs`:

```rust
{{#include ../../../examples/ch13_hybrid_backward.rs:hybrid_backward}}
```

## Real output

Exact stdout locked by `tests/golden/ch13.stdout` and verified on every PR by `tests/golden.rs`:

```text
{{#include ../../../tests/golden/ch13.stdout}}
```

## Failure mode

- Introducing `NaN` or `Inf` inputs into the hybrid backward pass triggers finite-gradient assertions immediately rather than propagating corrupted weights into the optimizer step.
- Swapping the `3:1` `GDN`/`QSA` layer dispatch order produces gradient shape mismatches and fails `ch13_hybrid_backward` and `tests/golden.rs` (`FALSIFY-Q4BE-007`).
- Dropping gradient scaling on the decay gate `alpha_t` causes finite-difference gradient check failures.

## What this does NOT prove

This chapter proves the analytical correctness and numerical finiteness of `entrenar::qwen4_hybrid` forward and backward kernels on small, zero-weight-download Track A fixtures in FP32 on CPU. It does **not** prove multi-epoch loss convergence, CUDA backward kernel throughput on `NVIDIA GB10`, or full-scale 35B QLoRA training on the GB10 box.
