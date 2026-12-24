# Chapter 03: Hybrid State (`GDN` + `QSA`) & Multi-Turn Chat

## What it shows

Unlike pure Transformer models whose inference state consists exclusively of a monotonically growing key-value (KV) cache across every layer, **Qwen4-35B-A3B** maintains a **heterogeneous hybrid state** partitioned across its forty layers. Thirty of the forty layers (`75%` of total depth) are **Gated DeltaNet (GDN)** recurrent layers whose per-layer state is a fixed-size associative memory matrix plus short depthwise convolution buffer. The remaining ten layers (`25%` of total depth, occurring at every fourth layer) are **Grouped-Query Self-Attention (QSA)** layers with `16` query heads and `2` key-value heads whose KV cache grows linearly with sequence length.

This architectural split has two immediate engineering consequences for multi-turn chat and long-context serving in `aprender-serve` (`realizar::qwen4_p1_state`):

1. **Bounded recurrent memory with selective KV growth**: Only `10` of `40` layers allocate per-token KV tensors, reducing KV cache growth by `4x` relative to an equivalent 40-layer pure-attention model while preserving exact token-level recall via the interleaved QSA layers.
2. **Strict state-isolation and reset invariants**: Between independent chat sessions, both the `30` GDN recurrent matrices and the `10` QSA KV caches must be zeroed/reset together. Resetting only the KV cache while leaving stale GDN recurrent state in place causes silent cross-session context leakage; conversely, advancing sequence position without updating both state families corrupts RoPE positions and recurrent decay gates.

In Track A, `examples/ch03_hybrid_state.rs` exercises `realizar::qwen4_p1_state` directly on CPU with zero downloaded weights, verifying state allocation, per-layer kind dispatch (`GDN` vs `QSA`), deterministic position advancement across turns, and clean full-state reset.

## Command

Run the offline hybrid-state verification example:

```bash
cargo run --locked --offline --example ch03_hybrid_state
```

Verified Rust source included from `examples/ch03_hybrid_state.rs`:

```rust
{{#include ../../../examples/ch03_hybrid_state.rs:hybrid_state}}
```

## Real output

Exact stdout locked by `tests/golden/ch03.stdout` and verified on every PR by `tests/golden.rs`:

```text
{{#include ../../../tests/golden/ch03.stdout}}
```

## Failure mode

- Mixing a `GDN` layer index into a `QSA` KV-cache update (or vice versa) violates the `3:1` layer-type invariant and fails immediately in `qwen4_p1_state`.
- Advancing a session beyond its configured sequence budget without resetting or evicting state triggers a bounds refusal rather than wrapping or overwriting adjacent memory.
- Dropping a reset between multi-turn conversations leaks GDN recurrent state into the next prompt even if the QSA KV cache is cleared.

## What this does NOT prove

This chapter proves the structural correctness, memory partitioning, and reset semantics of `realizar::qwen4_p1_state` on deterministic Track A fixtures. It does **not** prove long-context numerical recall quality on the full 35B weights, does **not** measure live multi-turn decode latency on the GB10 box (blocked, measured with `apr 0.80.0`, by [paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079) on CUDA and [paiml/aprender#9099](https://github.com/paiml/aprender/issues/9099) on CPU), and does **not** validate `1,048,576`-token KV allocation under physical RAM pressure.
