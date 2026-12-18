---
verdict: PASS
exit_code: 0
device: cpu (gx10-a5b5 UMA)
apr_bin: /home/noah/.cargo/bin/apr
apr_bin_sha256: 7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
apr_version: apr 0.80.0 (0c936fc7e)
host: gx10-a5b5
---

# Part 2(h): `apr finetune` QLoRA Plan & Execution Probe (`gx10-a5b5`)

## 1. QLoRA Plan (`--plan`) — `PASS` (`rc=0`)

- **Command**: `/home/noah/.cargo/bin/apr finetune "$Q4" --plan --method qlora --model-size 35B --vram 128`
- **Exit Code**: `0`
- **Wall Time**: `1.05 s` (`1,049 ms`)
- **Output Summary**:
  - `Method`: `QLoRA`, `Rank`: `256`, `Alpha`: `64.0`
  - `Trainable params`: `419.4M (1.20%)`
  - `Memory required`: `35.12 GB` (`17.50 GB` base + `0.84 GB` adapter + `3.36 GB` optimizer + `13.42 GB` activations; `27%` of `128.0 GB` nominal UMA / `29.4%` of `119.63 GiB` usable `MemTotal`)
  - Verdict: `✓ Configuration fits in 128.0 GB VRAM`

## 2. Live QLoRA Execution Probe (Non-Plan, 60s Budget) — `TIMEOUT` (`rc=124`)

- **Command**: `/home/noah/.cargo/bin/apr finetune "$Q4" --method qlora --data qlora-tiny.jsonl -o /home/noah/.cache/q4be-part2/qlora-out --epochs 1`
- **Exit Code**: `124` (`63.05 s` wall time under 60s timeout)
- **Peak Anonymous RSS**: `17.08 GiB` (`17,914,376 kB`, 52 samples at 1 Hz; `min_mem_avail = 88.68 GiB`)
- **Observation**: Full-shard CPU loading of the 22.04 GiB shard-1 GGUF had not finished within the 60s smoke budget; live multi-shard QLoRA training on `35B` weights is not claimed as completed in this handbook.
