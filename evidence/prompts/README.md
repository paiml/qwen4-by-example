# Prompt & Evaluation Corpus Provenance (`evidence/prompts/`)

All files in this directory are original technical text authored specifically for `paiml/qwen4-by-example` by PAIML Engineering and released under the repository's `MIT` license (dual-available as `CC0-1.0` public domain dedication). Zero third-party copyrighted corpora are included.

| File | Bytes | License | Source | Purpose | SHA-256 |
|---|---|---|---|---|---|
| `prompts-5.txt` | `329` | `MIT` / `CC0-1.0` | Original (PAIML Engineering) | 5 deterministic greedy smoke prompts (`--temperature 0`) | `79dd4e9c5111a28279d0476d2602e028459b25ac855fcc5a0286abf35d3e0d4d` |
| `perplexity-slice.txt` | `3,678` | `MIT` / `CC0-1.0` | Original (PAIML Engineering) | **Smoke-check slice only** (~3.7 KB); NOT a benchmark quality claim (e.g., not WikiText-2) | `264127f89f91732ded9c3c815041f3e0658f31e1baf540625ac939b6c42774ed` |
| `qlora-tiny.jsonl` | `1,513` | `MIT` / `CC0-1.0` | Original (PAIML Engineering) | 8-row QLoRA smoke dataset for `apr finetune` | `5097c2d107e61482ee5dad07468a11b09c5337be9c3dc98e9153fe6f73edc322` |

> **Smoke-Check Scope**: `perplexity-slice.txt` is a small (~3.7 KB) deterministic smoke-check input used to verify whether `apr eval` runs end-to-end without error. Any perplexity number produced on it is a smoke-check sanity signal, never a published benchmark score.

**Redacted** (2026-12-24): row 4 of `qlora-tiny.jsonl` names the machine `gb10-host` (same byte length). The digests are in `../receipts/REDACTIONS`.
