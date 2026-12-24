# Chapter 17: Hermetic CI Gates & Self-Testing Quality Scripts

## What it shows

Every claim, code snippet, golden output, hardware receipt, and rendered `mdBook` chapter in `paiml/qwen4-by-example` is enforced automatically by two strictly isolated GitHub Actions workflows with all Actions pinned to 40-character commit SHAs and the `mdBook v0.5.2` tarball verified by SHA-256 (`MDBOOK_SHA256` in `.github/workflows/ci.yml`):

1. **`.github/workflows/ci.yml`** (`permissions: contents: read` ONLY — zero `pages: write`, zero `id-token: write`, zero `concurrency: pages` leaked to PRs):
   - **`rust-and-coverage`**: `cargo fetch --locked`, `cargo deny check`, `cargo fmt --all -- --check`, `cargo clippy --locked --offline --all-targets -- -D warnings`, `cargo build --locked --offline --examples`, `cargo test --locked --offline` (including `tests/golden.rs` bijection + 1-byte tempdir falsifier), and `cargo llvm-cov --locked --offline --lib --fail-under-lines 100`.
   - **`shell-and-book`** (`fetch-depth: 0` so `origin/main` immutability checks run): `bash -n`, `shellcheck -S error`, all seven self-testing zero-Python checkers (`ci-check-deps.sh`, `ci-check-includes.sh`, `ci-check-cli-verbs.sh`, `ci-check-receipts.sh`, `ci-check-cited-hashes.sh`, `ci-check-chapters.sh`, `ci-check-claims.sh`), and `mdbook build book`.
   - **`sovereign-stack-gates`**: `cargo deny check advisories`, `pv validate` + `pv lint` on `contracts/qwen4-by-example-v1.yaml`, `pmat comply check`, and `bashrs lint --level error`.
   - **`gate`**: required roll-up status check gating merge to `main`.
2. **`.github/workflows/deploy-pages.yml`** (`push: branches: [main]` + `workflow_dispatch` ONLY): rebuilds `mdBook` cleanly without ever checking out PR code, writes `build-commit.txt`, and scopes `pages: write` + `id-token: write` strictly to the `deploy` job.

Every CI checker script obeys the **Self-Testing & Anti-Vacuity Rule**: before checking the real repo, `--self-test` proves the script turns RED on known-bad synthetic inputs (tampered hashes, unlisted files, edited+rehashed legacy receipts vs `origin/main`, missing headings, under-400-word chapters, fabricated CUDA `tok/s` claims, and empty directories).

## Command

Verified CI gate recipe (`scripts/recipes/ch17_ci_gates.sh`):

```bash
{{#include ../../../scripts/recipes/ch17_ci_gates.sh:ci_gates}}
```

Run the full self-testing checker suite locally:

```bash
for s in scripts/ci-check-*.sh; do "$s" --self-test; done
scripts/ci-check-deps.sh
scripts/ci-check-includes.sh
scripts/ci-check-receipts.sh
scripts/ci-check-cited-hashes.sh
scripts/ci-check-chapters.sh
scripts/ci-check-claims.sh
```

## Real output

Each checker emits a deterministic `SELF-TEST PASS` followed by a quantified `PASS` summary on the repository:

```text
SELF-TEST PASS: ci-check-deps.sh
SELF-TEST PASS: ci-check-includes.sh
SELF-TEST PASS: ci-check-cli-verbs.sh
SELF-TEST PASS: ci-check-receipts.sh
SELF-TEST PASS: ci-check-chapters.sh
SELF-TEST PASS: ci-check-claims.sh
PASS: verified 2 hardware receipt bundle(s) in evidence/receipts
```

## Failure mode

- Mutating a single byte of any existing `evidence/receipts/gx10-0.80.0/` data file — even if `SHA256SUMS` is recomputed — fails `scripts/ci-check-receipts.sh` against `origin/main`.
- Adding an unlisted file to any receipt directory fails bijection in `scripts/ci-check-receipts.sh`.
- Dropping any chapter below `400` words or omitting one of the 5 required sections fails `scripts/ci-check-chapters.sh`.
- Citing `3.10 GiB / 7.11x` ([paiml/aprender#9098](https://github.com/paiml/aprender/issues/9098)) as a valid compression plan or fabricating live CUDA `tok/s` fails `scripts/ci-check-claims.sh`.

## What this does NOT prove

This chapter proves hermetic static, unit, coverage, golden-stdout, contract, and receipt-integrity enforcement in GitHub Actions `ubuntu-latest` CI. It does **not** run live `35B` GGUF inference on GitHub-hosted runners (which lack both the `33–56 GB` shards and `NVIDIA GB10` hardware); live hardware truth is anchored exclusively by SHA-256 verified Track B receipts from the GB10 box.
