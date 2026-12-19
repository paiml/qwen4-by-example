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
- `q4-inference-head2head-gx10.json` (`40bb51c6fc15ea1d0b8493ed7b1c715cfe9f431e3f0de9f41a900831154804ff`) — Pillar 1 live 40-layer GB10 `sm_121a` CUDA decode head-to-head vs `llama.cpp` at measured `blk.40` MTP `alpha = 0.8000` (`Q8_0` `1.21x` / `67.98` vs `55.96`, `UD-Q4_K_M` `1.209x` / `69.83` vs `57.77`; prefill TTFT `pp512`/`pp2048`/`pp8192` in-progress pending dedicated prefill receipt)
- `q4-qlora-cli-main-gx10-receipt.json` (`97e5499544a112ab50630dddd839e2069561ea3046bc01811bb69b3ed053ad07`) — Pillar 3 live `origin/main` (`e44a54166e`) `apr finetune --qlora --steps 50 --max-seq-len 512 --rank 16 --learning-rate 1e-3 --json` (`backend: "cuda"`, `loss 0.4521 -> 0.3604`, `frozen_base_bit_exact: true`, `0.2784s`)

Note: Prefill TTFT (`pp512`/`pp2048`/`pp8192`) head-to-head and full-model `apr serve` streaming receipts remain in-progress (`#8079`).
