#!/usr/bin/env bash
set -euo pipefail

# ANCHOR: pull_inspect_run
# Chapter 02 Recipe: Pull, inspect, and run Qwen4-35B-A3B with `apr` (the version in `APR_VERSION`).
# Track B (Hardware Receipt-Backed on a GB10 box, 128 GB UMA).
# Usage: MODEL_SHARD=/path/to/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf ./ch02_pull_inspect_run.sh

MODEL_SHARD="${MODEL_SHARD:-$HOME/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf}"

# 1. Verify pinned CLI version
apr --version

# 2. Inspect GGUF metadata (measured with apr 0.80.0: it materializes ~2x shard size in anonymous RAM on the GB10 box)
apr inspect "$MODEL_SHARD" --json

# 3. One question, greedy, on CPU. The chat format is typed by hand: the pinned release passes the
#    text to this model unchanged and does not apply the model's own chat template.
PROMPT=$'<|im_start|>system\nReasoning effort is set to off.<|im_end|>\n<|im_start|>user\nExplain Gated DeltaNet in two sentences.<|im_end|>\n<|im_start|>assistant\n<think></think>'
apr run --no-gpu "$MODEL_SHARD" "$PROMPT" \
    --max-tokens 64 \
    --temperature 0.0 \
    --offline
# ANCHOR_END: pull_inspect_run
