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

# 3. Deterministic greedy single-turn inference (offline, zero network)
# Note: measured with apr 0.80.0, CUDA exits 8 (#8079) and CPU exits 5 (#9099: missing qwen4exp.ple.seed).
apr run --no-gpu "$MODEL_SHARD" "Explain Gated DeltaNet in two sentences." \
    --max-tokens 64 \
    --chat \
    --temperature 0.0 \
    --offline
# ANCHOR_END: pull_inspect_run
