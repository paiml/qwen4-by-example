# Chapter 09: Formats (GGUF, SafeTensors, `.apr`) & Multi-Shard Discovery

## What it shows

Large sparse Mixture-of-Experts models like **Qwen4-35B-A3B** (`35.9B` parameters) are routinely distributed as **numbered multi-shard GGUF files** (`*-00001-of-00002.gguf` and `*-00002-of-00002.gguf`) so individual files stay below registry upload ceilings and can be streamed or verified independently. In `Qwen4-35B-A3B`, this split carries a critical architectural consequence: shard 1 holds the `911` trunk, attention, recurrent GDN, and MoE router/expert tensors, while shard 2 holds the Per-Layer Embedding table (`per_layer_token_embd.weight`) and its scale tensor (`per_layer_token_embd.scale`).

In `aprender-serve` (`realizar::gguf::shard_discovery` and `qwen4exp_load`), multi-shard discovery parses the `-XXXXX-of-YYYYY.gguf` naming convention, enumerates every sibling shard in the set, verifies that all `YYYYY` shards exist with matching architecture metadata, and validates the combined tensor inventory against the `LAYOUT-001` contract.

Our Phase 0 and Part 2 live receipts on the GB10 box demonstrate why multi-shard discovery must be wired into **every** CLI entry point, not only the library parser: measured with `apr 0.80.0 (0c936fc7e)`, `apr eval`, `apr serve run`, and `apr bench` call single-shard `load_qwen4exp_gguf` (`crates/aprender-serve/src/gguf/qwen4exp_load.rs:1170`), causing all three verbs to fail closed with `missing required tensor per_layer_token_embd.weight` ([paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100)).

Comparing GGUF, SafeTensors, and `.apr` side by side clarifies when each format belongs in a Sovereign AI pipeline: SafeTensors is the canonical weight-interchange format for full-precision or BF16 training checkpoints with zero executable pickle payloads; multi-shard GGUF is the standard quantized distribution format for 4-bit and 8-bit inference checkpoints (`UD-Q4_K_M` at `33 GB`, `Q8_0` at `56 GB`); and `.apr` is `aprender`'s native format carrying embedded tokenizer metadata, contract fingerprints, and quality-score provenance headers. Track A (`examples/ch09_formats_and_shards.rs`) verifies multi-shard discovery and `PLE` tensor contract rules offline on CPU with zero downloaded weights.

## Command

Run the Track A format and multi-shard discovery example offline:

```bash
cargo run --locked --offline --example ch09_formats_and_shards
```

Verified Rust source included from `examples/ch09_formats_and_shards.rs`:

```rust
{{#include ../../../examples/ch09_formats_and_shards.rs:formats_and_shards}}
```

## Real output

Track A golden output (`tests/golden/ch09.stdout`):

```text
{{#include ../../../tests/golden/ch09.stdout}}
```

Track B GB10-box Per-Layer Embedding tensor row from `evidence/receipts/gx10-0.80.0/oracle-0a59041a37/ple-tensor-row.tsv`:

```tsv
{{#include ../../../evidence/receipts/gx10-0.80.0/oracle-0a59041a37/ple-tensor-row.tsv}}
```

## Failure mode

- Omitting shard 2 (`00002-of-00002.gguf`) from a 2-shard `qwen4exp` set causes `LAYOUT-001` validation to fail closed naming `per_layer_token_embd.weight`.
- Measured with `apr 0.80.0`, `apr eval` (`rc=5`), `apr serve run` (`rc=6`), and `apr bench` (`rc=5`) hit this exact refusal even when shard 2 is present on disk because they invoke single-shard `load_qwen4exp_gguf` ([paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100)).
- Corrupting any shard file breaks its SHA-256 entry in `evidence/receipts/gx10-0.80.0/oracle-0a59041a37/gguf-sha256.txt`.

## What this does NOT prove

This chapter proves library-level multi-shard discovery and `PLE` tensor contract rules in the `aprender-serve` release pinned in `APR_VERSION` and documents the shard-2 placement of `per_layer_token_embd.weight` on the GB10 box. It does **not** prove end-to-end multi-shard `.apr` conversion or multi-shard CLI inference (blocked, measured with `apr 0.80.0`, by [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100) and [paiml/aprender#9099](https://github.com/paiml/aprender/issues/9099)).
