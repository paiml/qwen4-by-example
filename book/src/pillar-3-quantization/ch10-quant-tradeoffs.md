# Chapter 10: Quantization Planning & `UD-Q4_K_M` vs `Q8_0`

## 1. Goal & Prerequisites

Compare `Q8_0` (`56 GB` across 2 shards) vs `UD-Q4_K_M` (`33 GB` across 2 shards) on `gx10-a5b5`, and run header-only quantization planning via `apr quantize --plan`.

## 2. Verified Recipe (`scripts/recipes/ch10_quant_tradeoffs.sh`)

```bash
{{#include ../../../scripts/recipes/ch10_quant_tradeoffs.sh:quant_tradeoffs}}
```

## 3. Track B — `gx10` Shard Footprints (`apr 0.80.0`)

Included verbatim from `evidence/receipts/gx10-0.80.0/host-and-shards.txt`:

```text
{{#include ../../../evidence/receipts/gx10-0.80.0/host-and-shards.txt}}
```

## 4. Failure Modes & Refusals

- Attempting `apr quantize` without `-o <out>` or `--plan` fails loudly rather than overwriting the source checkpoint.
