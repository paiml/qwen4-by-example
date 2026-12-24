# Chapter 14: QLoRA Training Step & Training Receipt (`entrenar::qwen4_receipt`)

## What it shows

A Sovereign AI fine-tuning run is incomplete without a **cryptographically verifiable training receipt** that records the base model identity, dataset provenance, LoRA hyperparameters (`rank`, `alpha`, target modules), step count, initial/final loss, and finite-gradient verification status. In `aprender-train` (`entrenar::qwen4_receipt`), training receipts are typed Rust structs serialized deterministically so downstream QA gates and auditors can verify what was trained without trusting ad-hoc terminal scrollback.

This chapter pairs Track A's deterministic `entrenar::qwen4_receipt` verification with Track B's honest GB10-box execution probes (`evidence/receipts/gx10-0.80.0-real/part2h-finetune-plan.md` and `part2h-finetune-exec.md`) using the committed, MIT/CC0-1.0 licensed 8-row smoke dataset `evidence/prompts/qlora-tiny.jsonl` (`1,513 B`, `sha256=5097c2d107e61482ee5dad07468a11b09c5337be9c3dc98e9153fe6f73edc322`):

- **`apr finetune --plan --method qlora --model-size 35B --vram 128` (`PASS`, `rc=0`, static planner arithmetic)**: completes in `1.03 s` (`1,030 ms`, `3.14 MiB` RSS, `raw/finetune-plan.stats`), reporting `rank=256`, `alpha=64.0`, `419.4M` trainable parameters (`1.20%`), and `35.12 GB` (`32.71 GiB`) planned memory.
- **Live non-plan `apr finetune "$Q4" --method qlora --data qlora-tiny.jsonl -o ... --epochs 1` (`TIMEOUT`, `rc=124` at 60s budget)**: ran for `60.93 s` (`raw/finetune-exec.stats`, `>= 19.45 GiB` truncated-run RSS lower bound) inside `systemd-run --user --scope` while still loading the `22.04 GiB` shard-1 GGUF on CPU (`part2h-finetune-exec.md`). Live 35B weight training is therefore **not** claimed as completed (measured with `apr 0.80.0`).

Separating deterministic receipt serialization (Track A) from live hardware execution bounds (Track B) ensures that adapter provenance checks run on every PR in milliseconds while hardware limitations on `35B` full-shard loading remain documented with exact wall-clock and anonymous RSS telemetry rather than hidden behind optimistic estimates.

## Command

Run the Track A QLoRA training receipt example offline:

```bash
cargo run --locked --offline --example ch14_qlora_and_receipt
```

Verified Rust source included from `examples/ch14_qlora_and_receipt.rs`:

```rust
{{#include ../../../examples/ch14_qlora_and_receipt.rs:qlora_receipt}}
```

## Real output

Track A golden output (`tests/golden/ch14.stdout`):

```text
{{#include ../../../tests/golden/ch14.stdout}}
```

Full live GB10-box `apr finetune --plan` (`PASS`, `1.03 s`) and non-plan execution probe (`TIMEOUT`, `rc=124`) are committed in `evidence/receipts/gx10-0.80.0-real/part2h-finetune-plan.md` and `part2h-finetune-exec.md`.

## Failure mode

- Omitting required provenance fields (model identifier, step count, or finite loss check) fails receipt validation in `entrenar::qwen4_receipt`.
- Running non-plan `apr finetune` on a `22.04 GiB` single shard under a `60 s` smoke budget exits `124` (timeout during full-shard CPU load).
- Passing unverified or unlicensed third-party datasets violates `evidence/prompts/README.md` provenance rules.

## What this does NOT prove

This chapter proves deterministic receipt schema generation in `entrenar::qwen4_receipt` (Track A) and verifies `apr finetune --plan` (`1.05 s`) plus bounded resource accounting of the non-plan loader probe on the GB10 box. It does **not** prove a completed end-to-end 35B QLoRA adapter checkpoint or downstream accuracy lift on `Qwen4-35B-A3B`.
