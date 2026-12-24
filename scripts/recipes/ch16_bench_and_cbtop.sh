#!/usr/bin/env bash
set -euo pipefail

# ANCHOR: bench_and_cbtop
# Chapter 16 Recipe: Benchmarking (`apr bench`, `apr test llm bench`) and `cbtop` profiling.
# Track B (Hardware Receipt-Backed on a GB10 box; `--simulated` is strictly CLI plumbing smoke only).
# Usage: MODEL_SHARD=/path/to/model.gguf ./ch16_bench_and_cbtop.sh

MODEL_SHARD="${MODEL_SHARD:-$HOME/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf}"

# 1. Throughput & p50/p95/p99 latency benchmark
apr bench "$MODEL_SHARD" --warmup 3 --iterations 5 --percentiles 50,95,99

# 2. Granular Roofline profile (JSON)
apr profile "$MODEL_SHARD" --granular --format json

# 3. Real ComputeBrick profiling (`cbtop` headless CI gate — real BrickProfiler timings, NO --simulated)
apr cbtop --model-path "$MODEL_SHARD" --headless --json --ci --throughput 10.0 --brick-score 80
# ANCHOR_END: bench_and_cbtop
