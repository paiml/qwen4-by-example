# Chapter 03: Hybrid Request State (`GDN` + `QSA`) & Chat

## 1. Goal & Prerequisites

Qwen4-35B-A3B alternates three **Gated DeltaNet (`GDN`)** recurrent layers with one **Quadratic Self-Attention (`QSA`)** layer (`30 GDN + 10 QSA`). Each request therefore carries fixed-size recurrent/conv1d state for `GDN` layers alongside an append-only KV cache for `QSA` layers and a 4-stream **Hyper-Connections (`HC`)** residual buffer.

## 2. Track A — Zero-Weight Laptop Walkthrough

```bash
cargo run --locked --offline --example ch03_hybrid_state
```

## 3. Verified Code (`examples/ch03_hybrid_state.rs`)

```rust
{{#include ../../../examples/ch03_hybrid_state.rs:hybrid_state}}
```

## 4. Expected Output (`tests/golden/ch03.stdout`)

```text
{{#include ../../../tests/golden/ch03.stdout}}
```

## 5. Interactive Chat (`apr chat` & `apr run --chat`)

For single-turn scripted prompts use `apr run <file> "prompt" --chat --temperature 0.0`. For interactive terminal sessions with live top-k probability inspection:

```bash
apr chat Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf \
  --temperature 0.7 --top-p 0.9 --max-tokens 512 --inspect
```

## 6. Failure Modes & Refusals

- Calling `state.gdn_mut(3)` on a `QSA` layer (or `qsa_mut(0)` on a `GDN` layer) fails closed with `StateError::LayerKindMismatch`.
- Advancing beyond `max_ctx` fails closed instead of overwriting KV slots.
