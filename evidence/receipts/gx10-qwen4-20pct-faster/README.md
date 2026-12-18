# `gx10-gb10-128g` Pillar 2 (CLI Verbs) & Pillar 3 (QLoRA) Receipts

Host: `gx10-gb10-128g` (`Linux 6.17.0-1014-nvidia aarch64`, NVIDIA GB10 `sm_121a`, 119.63 GiB usable UMA)
apr=apr 0.80.0 (aprender main + PRs #9110-#9142)

## Included Sanitized Receipts

- `q4-verb-01b-02a-gx10-receipt.json` — Header-only `apr inspect` / `apr tensors` (PRs `#9111`, `#9123`)
- `q4-verb-02c-gx10-receipt.json` — Header-only `apr validate` & Rayon mmap `apr validate --checksum` (PRs `#9119`, `#9135`)
- `q4-verb-03-quantize-gx10-receipt.json` — 1-pass streaming Rayon `apr convert --quantize q4k` (PRs `#9118`, `#9142`)
- `q4-qlora-competitor-baseline-gx10.json` — `PyTorch 2.12.1 + PEFT 0.19.1 + bitsandbytes 0.49.2` NF4 baseline
- `q4-qlora-head2head-v2-gx10.json` — Interleaved ABAB `Qwen4QloraTensorCoreLayer` vs `bitsandbytes` (PRs `#9128`–`#9141`)
- `q4-gb10-ptx-parity-receipt.json` — GB10 `sm_121a` PTX kernel parity suite

Note: Pillar 1 live full-model Qwen4-35B-A3B inference / serving (`#8079`) remains `NOT_RUN` in this bundle pending Pillar 1 GPU runner integration and `gx10` SSH recovery.
