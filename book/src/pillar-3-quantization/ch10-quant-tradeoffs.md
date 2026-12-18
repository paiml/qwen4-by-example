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

## 4. Failure Modes, Refusals & `apr 0.80.0` Estimator Five-Whys

- Attempting `apr quantize` without `-o <out>` or `--plan` fails loudly rather than overwriting the source checkpoint.
- **Known `apr 0.80.0` defect ([paiml/aprender#9098](https://github.com/paiml/aprender/issues/9098)) — `apr quantize --plan` F32-fallback**:
  1. **Why did `quantize-plan-ud-q4km.txt` estimate `3.10 GiB` (`7.11x` reduction) on an already-quantized `22.04 GiB` `UD-Q4_K_M` shard 1?** Because `estimate_sizes` (`crates/apr-cli/src/commands/quantize.rs:99-106`) silently fell back to `estimate_memory` (`quantize.rs:62-74`).
  2. **Why did `estimate_memory` compute `7.11x`?** Because it assumes the input file is unquantized F32 (`32.0` bits/param) and divides by the Q4K target (`4.5` bits/param): `32.0 / 4.5 = 7.111x`.
  3. **Why did `estimate_sizes` fall back on `UD-Q4_K_M` shard 1?** Because it inspects the single shard without rejecting already-quantized or split-shard inputs, and falls back to the F32 ratio whenever per-tensor source bitwidth estimation fails or is unavailable.
  4. **Why is re-quantizing `UD-Q4_K_M -> Q4K` invalid anyway?** Re-quantizing a 4-bit mixed-quant shard into 4-bit Q4K cannot yield a `7.11x` size reduction and degrades quality; valid quantization targets higher-precision sources (e.g., `Q8_0` or `BF16` -> `Q4K`).
  5. **Policy in this handbook**: The original `evidence/receipts/gx10-0.80.0/quantize-plan-ud-q4km.txt` is preserved verbatim and immutable as a defect receipt, and its `3.10 GiB / 7.11x` figure is **never** cited as a valid compression plan. Tracked in [paiml/aprender#9098](https://github.com/paiml/aprender/issues/9098).
