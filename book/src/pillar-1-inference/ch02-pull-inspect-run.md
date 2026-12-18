# Chapter 02: Pulling, Inspecting & Running Models

## 1. Goal & Prerequisites

Inspect a multi-shard Qwen4-35B-A3B GGUF checkpoint without loading weights into RAM and execute deterministic offline inference with `apr 0.80.0`.

- **Track A (Laptop)**: `apr --version` and `apr inspect --help` verify CLI installation without downloading 33+ GB of weights.
- **Track B (`gx10`, Receipt-Backed)**: Executed on `gx10-a5b5` (`NVIDIA GB10`, 128 GB UMA) against `Qwen4-35B-A3B` (`UD-Q4_K_M`, 2 shards = 33 GB, license `apache-2.0`).

## 2. Verified Recipe (`scripts/recipes/ch02_pull_inspect_run.sh`)

```bash
{{#include ../../../scripts/recipes/ch02_pull_inspect_run.sh:pull_inspect_run}}
```

## 3. Track B Hardware Receipt (`gx10-a5b5`, `apr 0.80.0`)

Verbatim `apr inspect` header metadata captured on `gx10-a5b5` (`evidence/receipts/gx10-0.80.0/inspect-ud-q4km-shard1.json`):

```json
{{#include ../../../evidence/receipts/gx10-0.80.0/inspect-ud-q4km-shard1.json:1:24}}
```

## 4. Failure Modes & Refusals

- `apr run --offline` refuses any implicit HuggingFace network fetch (Sovereign AI compliance).
- Missing or corrupted shard files fail header validation before tensor allocation.
