#!/usr/bin/env bash
set -euo pipefail

# ANCHOR: quant_tradeoffs
# Chapter 10 Recipe: Quantization planning (`apr quantize --plan`) and format conversion.
# Usage: MODEL_SHARD=/path/to/model.gguf ./ch10_quant_tradeoffs.sh

MODEL_SHARD="${MODEL_SHARD:-/home/noah/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf}"

# 1. Estimate Q4_K quantization footprint without writing output
apr quantize "$MODEL_SHARD" --scheme q4k --plan

# 2. Inspect tensor inventory and binary header forensics
apr tensors "$MODEL_SHARD"
apr hex "$MODEL_SHARD"
# ANCHOR_END: quant_tradeoffs
