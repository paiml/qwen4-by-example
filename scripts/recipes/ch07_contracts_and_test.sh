#!/usr/bin/env bash
set -euo pipefail

# ANCHOR: contracts_and_test
# Chapter 07 Recipe: Provable YAML contracts (`pv`) + tensor regression (`apr test` / `probador`).
# Usage: ./ch07_contracts_and_test.sh [model.apr] [golden_dir]

MODEL_APR="${1:-}"
GOLDEN_DIR="${2:-./tests/golden}"

# 1. Validate repository provable contract (aprender-contracts-cli)
pv validate contracts/qwen4-by-example-v1.yaml

# 2. Optional model-level contract & tensor regression gates when an .apr file is supplied
if [ -n "$MODEL_APR" ] && [ -f "$MODEL_APR" ]; then
    apr validate "$MODEL_APR"
    apr lint "$MODEL_APR"
    apr test tensor "$MODEL_APR" --golden "$GOLDEN_DIR" --assert
fi
# ANCHOR_END: contracts_and_test
