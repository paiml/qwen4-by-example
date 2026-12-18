#!/usr/bin/env bash
set -euo pipefail

# ANCHOR: ci_gates
# Chapter 17 Recipe: Sovereign Stack local & CI gate runner (zero-Python).
# Runs every self-testing gate, 100% library coverage, pv contract, and pmat comply.

# 1. Shell syntax + shellcheck + bashrs lint
find scripts -type f -name '*.sh' -exec bash -n {} +
find scripts -type f -name '*.sh' -exec shellcheck {} +
find scripts -type f -name '*.sh' -exec bashrs lint --level error {} +

# 2. Self-testing anti-vacuous repo checkers
scripts/ci-check-deps.sh --self-test
scripts/ci-check-deps.sh
scripts/ci-check-includes.sh --self-test
scripts/ci-check-includes.sh
scripts/ci-check-cli-verbs.sh --self-test
scripts/ci-check-receipts.sh --self-test
scripts/ci-check-receipts.sh

# 3. Sovereign Stack gates: pv, pmat comply, 100% coverage, mdBook
pv validate contracts/qwen4-by-example-v1.yaml
pmat comply check --checks CB-060,CB-302,CB-1204,CB-1324,CB-2131,CB-2132,CB-2133,CB-2135,CB-2136,CB-2145
cargo llvm-cov --locked --offline --lib --fail-under-lines 100
mdbook build book
# ANCHOR_END: ci_gates
