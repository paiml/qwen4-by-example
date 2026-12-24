# Chapter 06: Perplexity Evaluation (`apr eval`) & Tracing (`apr trace`)

## What it shows

This chapter covers model quality evaluation via `apr eval` (perplexity against custom or standard corpora, spec gate `H13: PPL <= 20`) and layer-by-layer inference tracing via `apr trace` / `apr run --trace` (`APR-TRACE-001`), alongside the exact live GB10-box receipt, measured with `apr 0.80.0 (0c936fc7e)`.

When evaluating a quantized LLM checkpoint, two methodological rules prevent misleading quality claims:

1. **Distinguish smoke checks from benchmark perplexity**: This repository commits an original, MIT/CC0-1.0 licensed ~3.7 KB text slice (`evidence/prompts/perplexity-slice.txt`, `3,678 bytes`, `sha256=264127f89f91732ded9c3c815041f3e0658f31e1baf540625ac939b6c42774ed`) strictly as a deterministic **smoke-check input** to verify end-to-end execution of `apr eval --dataset custom`. A 3.7 KB slice is never a substitute for a full WikiText-2 or domain-specific benchmark evaluation.
2. **Verify device dispatch honesty**: Measured with `apr 0.80.0`, passing `--device cuda` to `apr eval` explicitly printed `⚠ --device cuda requested, but perplexity evaluation is CPU-only — running on cpu (--device applies to --task humaneval/mbpp)`. Always record the actual execution device rather than the requested flag.

During Phase 0 and Part 2 live verification on the GB10 box (`evidence/receipts/gx10-0.80.0-real/part2e-eval.md`), `apr eval`, measured with `apr 0.80.0`, failed on `UD-Q4_K_M` shard 1 (`verdict: FAIL`, `exit_code: 5`) because it called single-shard `load_qwen4exp_gguf` (`crates/aprender-serve/src/gguf/qwen4exp_load.rs:1170`) without loading shard 2 where `per_layer_token_embd.weight` resides. Tracked in [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100); that one and `#9099` below are since closed, with both fixes already part of the release in `APR_VERSION`.

## Command

Track B evaluation and tracing recipe (`scripts/recipes/ch06_eval_and_trace.sh`). As in chapter 2, the chat format of its `apr run` step is typed by hand:

```bash
{{#include ../../../scripts/recipes/ch06_eval_and_trace.sh:eval_and_trace}}
```

The probe command the `apr 0.80.0` receipt ran:

```bash
~/.cargo/bin/apr eval ~/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf \
  --dataset custom --text "The capital of France is Paris." --max-tokens 16 --device cpu
```

## Real output

**Not measured yet** on the release in `APR_VERSION`: neither a perplexity score nor a trace. Both appear here when a real run lies under `evidence/`.

What the older release printed for the evaluation is kept in `evidence/receipts/gx10-0.80.0-real/part2e-eval.md` (`apr 0.80.0`, `verdict: FAIL`, `exit_code: 5`). It is not what the release you install does.

## Failure mode

Not measured yet on the release in `APR_VERSION`. Measured with `apr 0.80.0`:

- `apr eval` on shard 1 of a 2-shard `Qwen4-35B-A3B` GGUF stopped with `rc=5` (`missing required tensor per_layer_token_embd.weight`, [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100)).
- `--device cuda` for perplexity evaluation printed a CPU-only warning and ran no CUDA kernels.
- `apr run --trace` on `qwen4exp` was blocked by `#8079` (CUDA) and `#9099` (CPU `missing qwen4exp.ple.seed`).

## What this does NOT prove

This chapter proves nothing about the quality of this model under the release you install, and it shows no trace of it: no run is on this page yet. It does document the licensed smoke-check corpus (`evidence/prompts/perplexity-slice.txt`), and the older receipt shows that `apr 0.80.0` checked for missing `qwen4exp` tensors before computing perplexity ([paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100)).
