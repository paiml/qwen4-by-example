# Chapter 01: Architecture, Crate Map & 60-Second Quickstart

## What it shows

This chapter establishes the architectural contract of **Qwen4-35B-A3B** (`general.architecture = qwen4exp`, `35,896,231,808` total parameters, `general.license = apache-2.0`) and maps every Rust crate in the pinned `aprender` workspace to its concrete role in the handbook. Qwen4-35B-A3B is not a homogeneous dense transformer: its forty core transformer layers are partitioned into ten repeating four-layer blocks, where each block executes three **Gated DeltaNet (GDN)** recurrent sequence-mixing layers followed by one **Grouped-Query Self-Attention (QSA)** layer (`16` query heads, `2` key-value heads). Note that `inspect-ud-q4km-shard1.json` reports `"qwen4exp.block_count": "41"` because the GGUF checkpoint appends one Multi-Token Prediction (`nextn_predict_layers = 1`, `blk.40.nextn.*`) head on top of the `40` core backbone layers (`30 GDN + 10 QSA`) modeled in `src/lib.rs`. Across the entire depth, the residual stream is routed through a **4-Stream Hyper-Connection (HC)** network, every feed-forward block is a sparse **Mixture-of-Experts (MoE)** layer with `256` routed experts (`Top-8` active per token) plus a shared expert branch, and Hugging Face layer 2 injects a **Per-Layer Embedding (PLE)** n-gram lookup table (`per_layer_token_embd.weight`) with `vocab_size = 248,320`.
The pinned release is
{{#include ../../../APR_VERSION}}
(the file `APR_VERSION`).

Because downloading `33–56 GB` of quantized GGUF weight shards should never be a prerequisite for verifying the structural invariants of the stack, this handbook separates **Track A** (zero-weight deterministic laptop CPU examples backed by `aprender-serve` and `aprender-train` fixtures) from **Track B** (live GB10-box hardware receipts measured with `apr 0.80.0 (0c936fc7e)`). Every Track A example executes offline in milliseconds and is verified byte-for-byte against `tests/golden/*.stdout` by `tests/golden.rs`.

### Crate-to-Library Name Map

| Cargo Package (`Cargo.toml`) | Rust `use` Name / Binary | Role |
|---|---|---|
| `aprender` (`--features cli`) | `apr` (CLI binary) | Inference, inspection, QA, serving, fine-tuning, tracing |
| `aprender-serve` | `realizar` | `qwen4_exp`, `qwen4_p1_state`, `qwen4_parity`, `qwen4_cpu_model` |
| `aprender-train` | `entrenar` | `transformer::qwen4_fixture`, `qwen4_hybrid`, `qwen4_receipt`, `lora::qwen4_targets` |
| `aprender-train-lora` | `entrenar_lora` | `qwen4_lora` memory budget planner & backward kernels |
| `aprender-contracts-cli` | `pv` (CLI binary) | Provable YAML contract validation & linting |

```mermaid
flowchart LR
    In["Input + PLE (HF Layer 2)"] --> GDN["3x GDN Recurrent"]
    GDN --> QSA["1x QSA Attention (16Q/2KV)"]
    QSA --> MoE["Sparse MoE (256 Experts, Top-8 + Shared)"]
    MoE --> Out["Logits (248,320 vocab)"]
```

## Command

Run the Track A architecture tour completely offline with zero model downloads:

```bash
cargo run --locked --offline --example ch01_architecture_tour
```

Source included verbatim from `examples/ch01_architecture_tour.rs`:

```rust
{{#include ../../../examples/ch01_architecture_tour.rs:architecture_tour}}
```

## Real output

Exact stdout verified on every commit by `tests/golden.rs` (`tests/golden/ch01.stdout`):

```text
{{#include ../../../tests/golden/ch01.stdout}}
```

## Failure mode

- Passing `ctx > 32_768` to the handbook's `check_context` fixture guard (`src/lib.rs`) fails closed with `QWEN4-CTX-REFUSED`. Note the critical distinction: `max_context = 32_768` is the handbook's conservative Track A laptop/fixture context ceiling, whereas the actual `Qwen4-35B-A3B` GGUF metadata declares `"qwen4exp.context_length": "1048576"` (`1,048,576` tokens, verified verbatim in `evidence/receipts/gx10-0.80.0/inspect-ud-q4km-shard1.json`).
- Any `aprender-*` dependency in `Cargo.toml` not pinned to the version in `APR_VERSION` is rejected by `scripts/ci-check-deps.sh`.
- Any drift between `examples/ch01_architecture_tour.rs` stdout and `tests/golden/ch01.stdout` fails `cargo test --locked --test golden` (`FALSIFY-Q4BE-007`).

## What this does NOT prove

This chapter proves only the structural layer topology (`30 GDN + 10 QSA = 40L` core plus `1` MTP head), crate API wiring, and offline deterministic fixture execution at the release pinned in `APR_VERSION`. It does **not** load the 35B GGUF weights, does **not** prove GPU/CUDA forward-pass execution (`FAIL` with `rc=8`, measured with `apr 0.80.0`, [paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079)), and does **not** measure real token generation latency or end-to-end perplexity on the GB10 box.
