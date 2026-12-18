# Appendix: Qwen4-35B-A3B Hardware Receipts (`gx10`, `apr 0.80.0`)

## 1. Provenance & Verification

Every hardware figure cited in this handbook is backed by committed, SHA-256 verified receipts in `evidence/receipts/gx10-0.80.0/`, checked on every PR by `scripts/ci-check-receipts.sh`.

```markdown
{{#include ../../../evidence/receipts/gx10-0.80.0/README.md}}
```

## 2. Committed Receipt Digest Manifest (`SHA256SUMS`)

```text
{{#include ../../../evidence/receipts/gx10-0.80.0/SHA256SUMS}}
```

## 3. P0-A Top-10 Logit Reference (`Q8_0`, `tok32`)

```tsv
{{#include ../../../evidence/receipts/gx10-0.80.0/oracle-0a59041a37/top10_logits_q8_0_tok32.tsv}}
```
