# Chapter 08: Cross-Backend & Oracle Parity Receipts

## 1. Goal & Prerequisites

Verify numerical parity across quantizations (`Q8_0`, `UD-Q4_K_M`) and backends (`CPU` vs `CUDA`) using `realizar::qwen4_parity` thresholds and `gx10` P0-A oracle top-10 logit receipts.

## 2. Track A — Zero-Weight Laptop Walkthrough

```bash
cargo run --locked --offline --example ch08_parity_receipts
```

## 3. Verified Code (`examples/ch08_parity_receipts.rs`)

```rust
{{#include ../../../examples/ch08_parity_receipts.rs:parity_receipts}}
```

## 4. Expected Output (`tests/golden/ch08.stdout`)

```text
{{#include ../../../tests/golden/ch08.stdout}}
```

> **Gate Thresholds vs. Live Measurements**: The values `q8_0_min_cosine=0.9990` (`QWEN4_Q8_0_VS_ORACLE.min_cosine`) and `q4_k_m_min_cosine=0.9900` (`QWEN4_Q4_K_M_VS_ORACLE.min_cosine`) printed above are **compile-time parity gate thresholds** defined in `realizar::qwen4_parity`, **not** live measured cosine scores on the 35B weights.

## 5. Track B — `gx10` Top-10 Logit Reference (`UD-Q4_K_M`, `tok32`)

Included directly from `evidence/receipts/gx10-0.80.0/oracle-0a59041a37/top10_logits_ud-q4km_tok32.tsv` (captured via `llama-qwen4-oracle` built from local `gx10` `llama.cpp@0a59041a37`, 143 commits ahead of upstream `74e7f44650`). Full-vocabulary `.f32` logit dumps (`993,280 B` = `248,320 × 4B`) reside only on `gx10-a5b5`; top-10 TSVs are never used to compute full-vocab cosine similarity.

```tsv
{{#include ../../../evidence/receipts/gx10-0.80.0/oracle-0a59041a37/top10_logits_ud-q4km_tok32.tsv}}
```

And run live cross-backend parity on hardware with:

```bash
apr parity Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf --per-op --assert --threshold 0.98
```

## 6. Failure Modes & Refusals

- `apr parity --per-op --assert` names the exact first diverging layer/op when cosine similarity drops below `--threshold`.
