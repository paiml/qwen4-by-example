#!/usr/bin/env bash
set -euo pipefail

# ANCHOR: pull_inspect_run
# Chapter 02 Recipe: Pull, inspect, and run Qwen4-35B-A3B with `apr 0.80.0`.
# Track B (Hardware Receipt-Backed on gx10 GB10 128 GB UMA).
# Usage: MODEL_SHARD=/path/to/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf ./ch02_pull_inspect_run.sh

MODEL_SHARD="${MODEL_SHARD:-/home/noah/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf}"

# 1. Verify pinned CLI version
apr --version

# 2. Inspect GGUF header metadata without loading weights into RAM
apr inspect "$MODEL_SHARD" --json

# 3. Deterministic greedy single-turn inference (offline, zero network)
apr run "$MODEL_SHARD" "Explain Gated DeltaNet in two sentences." \
    --max-tokens 64 \
    --chat \
    --temperature 0.0 \
    --offline
# ANCHOR_END: pull_inspect_run
