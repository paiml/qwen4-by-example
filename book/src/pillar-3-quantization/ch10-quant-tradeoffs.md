# Chapter 10: Quantization Planning & `UD-Q4_K_M` vs `Q8_0`

## What it shows

Selecting a quantization level for **Qwen4-35B-A3B** trades disk and UMA memory footprint against numerical fidelity. On the GB10 box, two full 2-shard quantized distributions are staged and verified by SHA-256 (`evidence/receipts/gx10-0.80.0/oracle-0a59041a37/gguf-sha256.txt`):

- **`Q8_0` (2 shards, `56 GB` total)**: `38,232,743,776 B` (`35.61 GiB`) shard 1 + `21,760,487,616 B` (`20.27 GiB`) shard 2. High-fidelity 8-bit baseline (`QWEN4_Q8_0_VS_ORACLE.min_cosine = 0.9990`).
- **`UD-Q4_K_M` (2 shards, `33 GB` total)**: `23,664,328,800 B` (`22.04 GiB`) shard 1 + `11,520,258,240 B` (`10.73 GiB`) shard 2. Unsloth dynamic 4-bit mixed quantization saving ~`41%` footprint relative to `Q8_0` (`QWEN4_Q4_K_M_VS_ORACLE.min_cosine = 0.9900`).

Both distributions fit inside the GB10 box's `119.63 GiB` usable `MemTotal` (`125,442,992 kB`). However, live Part 2 probing of `apr quantize`, measured with `apr 0.80.0 (0c936fc7e)`, revealed both a **planning estimator bug** and a **single-shard full-load memory ceiling**. Whether the release in `APR_VERSION` still shows either one is **not measured yet**:

1. **`apr quantize --plan` F32-fallback defect ([paiml/aprender#9098](https://github.com/paiml/aprender/issues/9098))**: On both `UD-Q4_K_M` shard 1 (`22.04 GiB`) and `Q8_0` shard 1 (`35.61 GiB`), `--plan --scheme q4k` exited `0` but reported an invalid `7.11x` reduction (`3.10 GiB` / `5.01 GiB`).
2. **Live `apr quantize "$Q8" --scheme q4k` execution (`evidence/receipts/gx10-0.80.0-real/part2i-quantize-exec-q8.md`)**: Recorded as `verdict: TIMEOUT` (`exit_code: 124`, 180s timeout, `183.34 s` wall time). During the 180s truncated run, `apr quantize` reached `>= 19.46 GiB` RSS / anonymous as a **lower bound from a truncated run** (`min_mem_avail = 48.59 GiB`, `raw/quantize-exec-q8.stats`).

## Command

Track B quantization planning recipe (`scripts/recipes/ch10_quant_tradeoffs.sh`):

```bash
{{#include ../../../scripts/recipes/ch10_quant_tradeoffs.sh:quant_tradeoffs}}
```

## Real output

The planner and the converter of the release in `APR_VERSION` are **not measured yet**, so no output of theirs is shown.

The shard files themselves, as listed on the GB10 box (`evidence/receipts/gx10-0.80.0/host-and-shards.txt`):

```text
{{#include ../../../evidence/receipts/gx10-0.80.0/host-and-shards.txt}}
```

The `apr quantize` memory profile and planner details measured with `apr 0.80.0` are in `evidence/receipts/gx10-0.80.0-real/part2i-quantize-plan.md` and `part2i-quantize-exec-q8.md`.

## Failure mode

- Not measured yet on the release in `APR_VERSION`.
- **Known defect, measured with `apr 0.80.0` ([paiml/aprender#9098](https://github.com/paiml/aprender/issues/9098)) — `apr quantize --plan` F32-fallback Five-Whys**:
  1. **Why did `quantize-plan-ud-q4km.txt` estimate `3.10 GiB` (`7.11x` reduction) on an already-quantized `22.04 GiB` `UD-Q4_K_M` shard 1?** Because `estimate_sizes` (`crates/apr-cli/src/commands/quantize.rs:99-106`) silently fell back to `estimate_memory` (`quantize.rs:62-74`).
  2. **Why did `estimate_memory` compute `7.11x`?** Because it assumes the input file is unquantized F32 (`32.0` bits/param) and divides by the Q4K target (`4.5` bits/param): `32.0 / 4.5 = 7.111x`.
  3. **Why did `estimate_sizes` fall back on `UD-Q4_K_M` shard 1?** Because it opens the single shard without rejecting already-quantized or split-shard inputs, and falls back to the F32 ratio whenever per-tensor source bitwidth estimation fails.
  4. **Why is re-quantizing `UD-Q4_K_M -> Q4K` invalid anyway?** Re-quantizing a 4-bit mixed-quant shard into 4-bit Q4K cannot yield a `7.11x` reduction and degrades quality; valid quantization targets higher-precision sources (`BF16` or `Q8_0` -> `Q4K`).
  5. **Handbook policy**: The original `evidence/receipts/gx10-0.80.0/quantize-plan-ud-q4km.txt` is preserved verbatim and immutable as a defect receipt, and its `3.10 GiB / 7.11x` figure is **never** cited as a valid compression plan.

## What this does NOT prove

This chapter proves the exact disk footprints of `Q8_0` (`56 GB`) and `UD-Q4_K_M` (`33 GB`) on the GB10 box, documents the truncated-run lower bound (`>= 19.46 GiB` RSS at 180s timeout) of `apr quantize` on `Q8_0` shard 1, and traces the root cause, in the `0.80.0` source, of [paiml/aprender#9098](https://github.com/paiml/aprender/issues/9098). It does **not** produce a completed end-to-end `Q8_0 -> Q4K` `.apr` conversion, measured with `apr 0.80.0` (`TIMEOUT`).
