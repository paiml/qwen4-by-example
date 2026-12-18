# Chapter 09: Format Ecosystem (`GGUF`, `APR` & `SafeTensors`)

## 1. Goal & Prerequisites

Understand how Qwen4-35B-A3B maps across `SafeTensors`, split-shard `GGUF` (`Qwen4SplitReader`), and native `APR` (`apr convert`, `apr import`, `apr export`), including the 1-based HuggingFace (`ple_layer_ids: [2]`) vs 0-based GGUF (`blk.1.ple_*`) indexing convention.

## 2. Track A — Zero-Weight Laptop Walkthrough

```bash
cargo run --locked --offline --example ch09_formats_and_shards
```

## 3. Verified Code (`examples/ch09_formats_and_shards.rs`)

```rust
{{#include ../../../examples/ch09_formats_and_shards.rs:formats_and_shards}}
```

## 4. Expected Output (`tests/golden/ch09.stdout`)

```text
{{#include ../../../tests/golden/ch09.stdout}}
```

## 5. Track B — `gx10` PLE Tensor Row Receipt

Included verbatim from `evidence/receipts/gx10-0.80.0/oracle-0a59041a37/ple-tensor-row.tsv`:

```tsv
{{#include ../../../evidence/receipts/gx10-0.80.0/oracle-0a59041a37/ple-tensor-row.tsv}}
```

## 6. Failure Modes & Refusals

- Mixing 1-based HF layer IDs with 0-based GGUF `blk.<n>` names misaligns the PLE residual injection and fails parity immediately.
