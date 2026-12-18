# Chapter 06: Perplexity Evaluation & Layer Tracing (`apr eval`, `apr trace`)

## 1. Goal & Prerequisites

Measure perplexity (`apr eval`) against a strict upper-bound threshold and capture per-layer activation/syscall traces (`apr trace`, `aprender-profile` / `renacer` lineage) including `chrome://tracing` timeline exports.

## 2. Verified Recipe (`scripts/recipes/ch06_eval_and_trace.sh`)

```bash
{{#include ../../../scripts/recipes/ch06_eval_and_trace.sh:eval_and_trace}}
```

## 3. Failure Modes & Refusals

- `apr eval` exits non-zero whenever perplexity exceeds `--threshold` (default `20.0`).
- `apr trace --layer blk.0 --json` exposes per-layer NaN/Inf and variance anomalies before deployment.
