# Chapter 05: Fail-Closed Gates & Named Refusals

## What it shows

A core principle of the Sovereign AI stack is **Jidoka** (fail closed, never fail silent): whenever an inference or training runtime encounters a malformed configuration, an unsupported quantization or architecture combination, a missing required tensor, or an out-of-bounds context request, it MUST return a typed, named refusal rather than guessing defaults or emitting plausible-looking garbage.

In `aprender-serve` (`realizar::qwen4_exp`), Qwen4-35B-A3B model validation enforces strict structural gates before any compute kernel runs:

1. **Architecture & layout validation (`LAYOUT-001`)**: Every tensor name, shape, and quantization type in a `qwen4exp` checkpoint must match the canonical hybrid layout (`40` layers = `10 × (3 GDN + 1 QSA)`, `256` routed experts with `Top-8` selection, `4-Stream HC`, and `PLE` on HF layer 2). Unexpected tensor names or mismatched dimensions are rejected by name.
2. **Context & memory guardrails (`src/lib.rs`)**: The handbook's `check_context` helper refuses any prompt length exceeding the configured context budget with `QWEN4-CTX-REFUSED`, and `check_memory_budget` refuses hardware tiers whose available RAM cannot hold the target quantization footprint plus headroom.
3. **Real-world proof from the GB10 box**: Every executed `FAIL` outcome recorded in `evidence/receipts/gx10-0.80.0-real/` is a demonstration of fail-closed behavior, measured with `apr 0.80.0 (0c936fc7e)` — CUDA `apr run --gpu` exits `8` citing `#8079` rather than silently falling back to CPU, CPU `apr run --no-gpu` exits `5` naming `missing qwen4exp.ple.seed` (`#9099`), and single-shard `eval`/`serve`/`bench` exit `5`/`6` naming `missing required tensor per_layer_token_embd.weight` (`#9100`).

Track A (`examples/ch05_fail_closed_gates.rs`) exercises these fail-closed invariants deterministically on any laptop CPU with zero model downloads.

## Command

Run the Track A fail-closed gate suite offline:

```bash
cargo run --locked --offline --example ch05_fail_closed_gates
```

Verified Rust source included from `examples/ch05_fail_closed_gates.rs`:

```rust
{{#include ../../../examples/ch05_fail_closed_gates.rs:fail_closed_gates}}
```

## Real output

Exact stdout locked by `tests/golden/ch05.stdout` and verified on every commit by `tests/golden.rs`:

```text
{{#include ../../../tests/golden/ch05.stdout}}
```

## Failure mode

- Passing an invalid layer count, mismatched head geometry, or out-of-bounds context length returns an explicit `Err` variant naming the violated invariant instead of panicking or truncating silently.
- Weakening a refusal into a warning or silent fallback breaks both `examples/ch05_fail_closed_gates.rs` and `tests/golden.rs` (`FALSIFY-Q4BE-007`).
- Relying on shell pipes like `apr ... | tee log.txt` hides non-zero refusal exit codes unless `PIPESTATUS[0]` or direct redirection with `rc=$?` is used.

## What this does NOT prove

This chapter proves that the Track A library guards and `realizar::qwen4_exp` validation contracts reject invalid inputs deterministically with named error messages. It does **not** prove that every CLI subcommand is free of silent fallbacks, measured with `apr 0.80.0`, — indeed, Chapter 10 documents a real silent-fallback bug in `apr quantize --plan` ([paiml/aprender#9098](https://github.com/paiml/aprender/issues/9098)) discovered by our hardware receipt audit.
