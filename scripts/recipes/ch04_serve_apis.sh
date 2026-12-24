#!/usr/bin/env bash
set -euo pipefail

# ANCHOR: serve_apis
# Chapter 04 Recipe: Capacity plan and serve OpenAI + Ollama APIs with `apr` (the version in `APR_VERSION`).
# Usage: MODEL_SHARD=/path/to/model.gguf ./ch04_serve_apis.sh

MODEL_SHARD="${MODEL_SHARD:-$HOME/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf}"
PORT="${PORT:-8080}"

# 1. Pre-flight capacity plan (header-only inspection)
apr serve plan "$MODEL_SHARD" --gpu --batch-size 1 --seq-len 4096 --format json

# 2. Inspect supported accelerators compiled into this apr binary
apr serve run --list-devices

# 3. Launch OpenAI (/v1/chat/completions) + Ollama (/api/chat, /api/generate) server
apr serve run "$MODEL_SHARD" \
    --host 127.0.0.1 \
    --port "$PORT" \
    --gpu-layers auto \
    --batch
# ANCHOR_END: serve_apis
