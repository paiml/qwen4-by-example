# Chapter 12: LoRA & QLoRA Planning (`entrenar_lora` + `apr finetune --plan`)

## What it shows

Fine-tuning a `35.9B`-parameter sparse hybrid model requires calculating adapter parameter counts, optimizer state memory, and activation footprints **before** allocating a single gigabyte of GPU or UMA RAM. In the Sovereign AI stack, `aprender-train-lora` (`entrenar_lora::qwen4_lora`) and `aprender-train` (`entrenar::lora::qwen4_targets`) provide deterministic, closed-form LoRA/QLoRA planners that respect Qwen4-35B-A3B's exact `30 GDN + 10 QSA` hybrid layer structure.

Unlike uniform dense transformers where every layer exposes identical `q_proj`/`k_proj`/`v_proj`/`o_proj` matrices, Qwen4-35B-A3B attaches low-rank adapters selectively across its `GDN` recurrent projections, `QSA` attention projections, and optional MoE router/expert projections. Computing `Qwen4AdapterSize::trainable_params` explicitly separates:

1. **Base frozen weights**: ~`17.50 GB` in 4-bit QLoRA representation for a 35B model.
2. **Trainable LoRA adapter weights**: `419.4M` parameters (`1.20%` of 35B at `rank=256`, `alpha=64.0`), occupying `0.84 GB` in FP16/BF16.
3. **Optimizer states (AdamW 8-bit / paged FP32)**: `3.36 GB` for momentum and variance buffers on trainable parameters only.
4. **Activations & gradient checkpointing**: `13.42 GB`, yielding a total planned memory budget of **`35.12 GB`** (`32.71 GiB`, ~`27.4%` of `128.0 GB` nominal UMA / `27.3%` of the GB10 box's `119.63 GiB` usable `MemTotal`).

Track A (`examples/ch12_lora_planning.rs`) computes these adapter counts offline in milliseconds, while Track B verifies the exact `apr finetune --plan` static planner CLI output on the GB10 box (`verdict: PASS`, `exit_code: 0`, `1.03 s` wall time, `3.14 MiB` RSS, `evidence/receipts/gx10-0.80.0-real/part2h-finetune-plan.md`).

## Command

Run the Track A LoRA planner offline:

```bash
cargo run --locked --offline --example ch12_lora_planning
```

Verified Rust source included from `examples/ch12_lora_planning.rs`:

```rust
{{#include ../../../examples/ch12_lora_planning.rs:lora_planning}}
```

## Real output

Track A golden output (`tests/golden/ch12.stdout`):

```text
{{#include ../../../tests/golden/ch12.stdout}}
```

Track B GB10-box `apr finetune --plan --method qlora --model-size 35B --vram 128` receipt (`evidence/receipts/gx10-0.80.0/finetune-plan-35b-qlora-128g.txt`):

```text
{{#include ../../../evidence/receipts/gx10-0.80.0/finetune-plan-35b-qlora-128g.txt:1:24}}
```

## Failure mode

- Requesting a LoRA rank `r = 0` or negative/non-positive `lora_alpha` is rejected immediately by `entrenar_lora::qwen4_lora` and `apr finetune`.
- Supplying a `--vram` budget smaller than the planned `35.12 GB` QLoRA requirement causes `apr finetune --plan` to report an explicit fit failure rather than starting a doomed training run.
- Confusing nominal `128.0 GB` VRAM with the GB10 box's actual `119.63 GiB` usable `MemTotal` can hide ~`8.4 GiB` of kernel/OS overhead.

## What this does NOT prove

This chapter proves closed-form QLoRA parameter math in `entrenar_lora` and verifies `apr finetune --plan` static planner execution (`1.03 s`, `rc=0`) on the GB10 box. It does **not** prove convergence of live gradient descent or completed epoch training on the 35B weights (live non-plan `apr finetune` timed out at `60 s` during single-shard load; see Chapter 14 and `part2h-finetune-exec.md`).
