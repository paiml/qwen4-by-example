#!/usr/bin/env bash
set -euo pipefail

# ANCHOR: eval_and_trace
# Chapter 06 Recipe: Perplexity evaluation (`apr eval`) and layer tracing (`apr trace` / `renacer`).
# Usage: MODEL_SHARD=/path/to/model.gguf ./ch06_eval_and_trace.sh

MODEL_SHARD="${MODEL_SHARD:-$HOME/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf}"
SUBCMD_PPL="eval"

# 1. Perplexity gate on wikitext-2 corpus
apr "$SUBCMD_PPL" "$MODEL_SHARD" \
    --dataset wikitext-2 \
    --max-tokens 512 \
    --threshold 20.0

# 2. Layer-by-layer JSON trace (aprender-profile / renacer lineage)
apr trace "$MODEL_SHARD" \
    --layer blk.0 \
    --verbose \
    --json

# 3. Chrome tracing timeline export (layer trace + ComputeBrick profile). Chat format typed by hand, see chapter 2.
PROMPT=$'<|im_start|>system\nReasoning effort is set to off.<|im_end|>\n<|im_start|>user\nWhat is 2+2?<|im_end|>\n<|im_start|>assistant\n<think></think>'
apr run "$MODEL_SHARD" "$PROMPT" \
    --max-tokens 16 \
    --trace \
    --trace-level chrome \
    --trace-output /tmp/qwen4-trace.json
# ANCHOR_END: eval_and_trace
