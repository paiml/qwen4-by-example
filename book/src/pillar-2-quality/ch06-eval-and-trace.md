# Chapter 06: Perplexity Evaluation (`apr eval`) & Tracing (`apr trace`)

## What it shows

This chapter covers model quality evaluation via `apr eval` (perplexity against custom or standard corpora, spec gate `H13: PPL <= 20`) and layer-by-layer inference tracing via `apr trace` / `apr run --trace` (`APR-TRACE-001`), alongside the exact live GB10-box receipt, measured with `apr 0.80.0 (0c936fc7e)`.

When evaluating a quantized LLM checkpoint, two methodological rules prevent misleading quality claims:

1. **Distinguish smoke checks from benchmark perplexity**: This repository commits an original, MIT/CC0-1.0 licensed ~3.7 KB text slice (`evidence/prompts/perplexity-slice.txt`, `3,678 bytes`, `sha256=264127f89f91732ded9c3c815041f3e0658f31e1baf540625ac939b6c42774ed`) strictly as a deterministic **smoke-check input** to verify end-to-end execution of `apr eval --dataset custom`. A 3.7 KB slice is never a substitute for a full WikiText-2 or domain-specific benchmark evaluation.
2. **Verify device dispatch honesty**: Measured with `apr 0.80.0`, passing `--device cuda` to `apr eval` explicitly prints `⚠ --device cuda requested, but perplexity evaluation is CPU-only — running on cpu (--device applies to --task humaneval/mbpp)`. Always record the actual execution device rather than the requested flag.

During Phase 0 and Part 2 live verification on the GB10 box (`evidence/receipts/gx10-0.80.0-real/part2e-eval.md`), `apr eval` on `UD-Q4_K_M` shard 1 failed closed (`verdict: FAIL`, `exit_code: 5`) because `apr eval` calls single-shard `load_qwen4exp_gguf` (`crates/aprender-serve/src/gguf/qwen4exp_load.rs:1170`) without loading shard 2 where `per_layer_token_embd.weight` resides. Tracked in [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100).

## Command

Verified Track B evaluation and tracing recipe (`scripts/recipes/ch06_eval_and_trace.sh`):

```bash
{{#include ../../../scripts/recipes/ch06_eval_and_trace.sh:eval_and_trace}}
```

Exact Phase 0 / Part 2 GB10-box probe command:

```bash
~/.cargo/bin/apr eval ~/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf \
  --dataset custom --text "The capital of France is Paris." --max-tokens 16 --device cpu
```

## Real output

Verbatim GB10-box failure receipt (`verdict: FAIL`, `exit_code: 5`, `evidence/receipts/gx10-0.80.0-real/part2e-eval.md`):

```text
=== APR Evaluation ===
  Model: <HOME-DIR>/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf
  Dataset: Custom
  Max tokens: 16
  PPL threshold: 20
  Device: cpu
Loading GGUF model (realizar)...
error: Validation failed: Failed to parse GGUF: Operation 'load_qwen4exp_gguf' not supported: missing required tensor per_layer_token_embd.weight
```

## Failure mode

- Passing shard 1 of a 2-shard `Qwen4-35B-A3B` GGUF to `apr eval`, measured with `apr 0.80.0`, fails closed with `rc=5` (`missing required tensor per_layer_token_embd.weight`, [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100)).
- Requesting `--device cuda` for perplexity evaluation emits a CPU-only warning and does not run CUDA kernels.
- Running `apr run --trace` on `qwen4exp` is similarly blocked, measured with `0.80.0`, by `#8079` (CUDA) and `#9099` (CPU `missing qwen4exp.ple.seed`).

## What this does NOT prove

This chapter proves that `apr eval` enforces the `qwen4exp` tensor completeness check before computing perplexity and documents the exact licensed smoke-check corpus (`evidence/prompts/perplexity-slice.txt`). It does **not** report a measured perplexity score or Chrome trace on `Qwen4-35B-A3B`, measured with `apr 0.80.0`, because multi-shard `qwen4exp` loading in `apr eval` currently records `FAIL` (`rc=5`) pending [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100).
