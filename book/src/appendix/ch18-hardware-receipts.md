# Appendix: Qwen4-35B-A3B Hardware Receipts (GB10 box, measured with `apr 0.80.0`)

## What it shows

This appendix is the **single source of truth** for every hardware measurement, capability verdict, and upstream defect link cited anywhere in `paiml/qwen4-by-example`. The live summary table, provenance header, SHA-256 manifests, and oracle logit excerpt below are pulled directly via `mdBook` `{{#include}}` directives from the committed, integrity-checked receipt bundles under `evidence/receipts/`, and `scripts/ci-check-claims.sh` diffs `README.md`'s summary table directly against `measured-summary-table.md` so no hand-copied table cell can drift:

1. **`evidence/receipts/gx10-0.80.0/`** (immutable legacy bundle): initial GB10-box inspection JSON, shard sizes, QLoRA plan, `quantize --plan` defect receipt ([paiml/aprender#9098](https://github.com/paiml/aprender/issues/9098)), and `llama.cpp@0a59041a37` P0-A oracle top-10 logit TSVs + full `.f32` SHA-256 manifest. Every non-README data file is enforced byte-identical to `origin/main` by `scripts/ci-check-receipts.sh`, apart from the redactions listed in `evidence/receipts/REDACTIONS`.
2. **`evidence/receipts/gx10-0.80.0-real/`** (live Phase 0 + Part 2 bundle): structured verdict receipts (`verdict`, `exit_code`, `device`, `apr_bin_sha256`, and `issue_url` for every `FAIL`/`NOT_RUN`) executed on a GB10 box (`119.63 GiB` usable `MemTotal`) using pinned `~/.cargo/bin/apr` (`apr 0.80.0 (0c936fc7e)`, provenance receipt `phase0-capability-matrix.md` `sha256=6fe2e546cb1fb8e07bc133578a4fb8b0185d4c9fa505ce6c1546efc5568f3bb2`) inside `systemd-run --user --scope` with atomic 1 Hz `/proc/<pid>/smaps_rollup` and `/proc/meminfo` `MemAvailable` sampling.

### Claim-to-Receipt Audit Policy

Every quantitative hardware claim in this handbook obeys four auditable invariants enforced continuously by `scripts/ci-check-receipts.sh` and `scripts/ci-check-claims.sh`:

- **Single-source summary table**: The live summary table below is included directly via `{{#include}}` from `evidence/receipts/gx10-0.80.0-real/measured-summary-table.md` (hashed in `SHA256SUMS`), and `scripts/ci-check-claims.sh` diffs `README.md`'s table against it on every PR.
- **Strict bijection & immutability**: Every file in every receipt directory under `evidence/receipts/` must appear in `SHA256SUMS`, and every non-README data file in `evidence/receipts/gx10-0.80.0/` must remain byte-for-byte identical to `origin/main`, apart from the redactions listed in `evidence/receipts/REDACTIONS`.
- **Honest `FAIL` / `TIMEOUT` tracking**: When `apr 0.80.0 (0c936fc7e)`, the binary measured with, refuses a verb or hits a multi-shard or metadata loader defect, the receipt records `verdict: FAIL` (for executed non-zero exits) or `verdict: TIMEOUT` (for `exit_code: 124`), the exact exit code captured via `rc=$?` or `PIPESTATUS[0]`, and the tracked `paiml/aprender` GitHub issue (`#8079`, `#9098`, `#9099`, `#9100`).
- **Usable UMA honesty**: All memory headroom numbers are measured against the GB10 box's actual kernel `MemTotal` of `125,442,992 kB` (`119.63 GiB`) rather than the nominal `128 GiB` sticker figure.
- **Licensed evaluation inputs**: All smoke-check prompts and datasets (`evidence/prompts/prompts-5.txt`, `perplexity-slice.txt`, `qlora-tiny.jsonl`) are original MIT/CC0-1.0 PAIML Engineering text with recorded SHA-256 digests in `evidence/prompts/README.md`.

## Command

Verify both receipt bundles (bijection, `origin/main` immutability, strict `^apr=apr 0.80.0 ` anchor, and verdict schema) locally or in CI:

```bash
scripts/ci-check-receipts.sh --self-test
scripts/ci-check-receipts.sh
scripts/ci-check-cited-hashes.sh --self-test
scripts/ci-check-cited-hashes.sh
scripts/ci-check-claims.sh --self-test
scripts/ci-check-claims.sh
```

## Real output

### Live GB10-box Measured & `FAIL` / `TIMEOUT` Summary (`evidence/receipts/gx10-0.80.0-real/measured-summary-table.md`)

{{#include ../../../evidence/receipts/gx10-0.80.0-real/measured-summary-table.md:gx10_measured_table}}

### Legacy Bundle Provenance (`evidence/receipts/gx10-0.80.0/README.md`)

```markdown
{{#include ../../../evidence/receipts/gx10-0.80.0/README.md}}
```

### Committed Receipt Digest Manifests (`SHA256SUMS`)

`evidence/receipts/gx10-0.80.0/SHA256SUMS`:

```text
{{#include ../../../evidence/receipts/gx10-0.80.0/SHA256SUMS}}
```

`evidence/receipts/gx10-0.80.0-real/SHA256SUMS`:

```text
{{#include ../../../evidence/receipts/gx10-0.80.0-real/SHA256SUMS}}
```

`evidence/receipts/gx10-qwen4-20pct-faster/SHA256SUMS` (Pillar 2 CLI Verbs & Pillar 3 QLoRA GB10-box PASS receipts; Pillar 1 full-model inference / serving remains `NOT_RUN` pending `#8079`):

```text
{{#include ../../../evidence/receipts/gx10-qwen4-20pct-faster/SHA256SUMS}}
```

`evidence/receipts/embedded-wasm-simd128/SHA256SUMS` (Embedded `wasm32-unknown-unknown` `+simd128` Qwen quantized GEMV + Qwen4 GDN + live **Jetson Orin Nano Super** `tegrastats` `VDD_IN` power telemetry receipts on Node.js v22.13.1 V8):

```text
{{#include ../../../evidence/receipts/embedded-wasm-simd128/SHA256SUMS}}
```

`evidence/receipts/multi-hardware-parity/SHA256SUMS` (Multi-Hardware Parity receipts across NVIDIA RTX 4090 CUDA Graph, Hybrid GPU/CPU baselines, Apple M4 WGPU-Metal, AMD RDNA1 W5700X & RDNA3 RX 7700S laptop, ROCm `NOT_RUN`, and Intel Xeon AVX-512):

```text
{{#include ../../../evidence/receipts/multi-hardware-parity/SHA256SUMS}}
```

### P0-A Top-10 Logit Reference (`Q8_0`, `tok32`, `llama.cpp@0a59041a37`)

```tsv
{{#include ../../../evidence/receipts/gx10-0.80.0/oracle-0a59041a37/top10_logits_q8_0_tok32.tsv}}
```

## Failure mode

- Any manual edit to a legacy data file in `evidence/receipts/gx10-0.80.0/` fails `scripts/ci-check-receipts.sh` against `origin/main`, even if `SHA256SUMS` is updated.
- Any `FAIL` or `NOT_RUN` receipt under `evidence/receipts/` lacking a valid `https://github.com/...` `issue_url` or exact pinned `apr_bin_sha256` fails `scripts/ci-check-receipts.sh`.
- Removing the `{{#include}}` link to `measured-summary-table.md` from this chapter fails `scripts/ci-check-claims.sh`.

## What this does NOT prove

This appendix proves **internal consistency** (unsigned in-repo `SHA256SUMS` digest matching, strict bijection, and `origin/main` immutability for legacy data files) and verbatim reproduction of raw GB10-box sampler logs and CLI outputs at `apr 0.80.0 (0c936fc7e)`. Unsigned in-repo hashes do **not** establish third-party cryptographic provenance, and this appendix does **not** prove CUDA execution (`#8079`), live CPU text generation (`#9099`), multi-shard `eval`/`serve`/`bench` (`#9100`), or completed `Q8_0 -> Q4K` conversion (`#9098`), all of which are explicitly marked `FAIL` or `TIMEOUT`.
