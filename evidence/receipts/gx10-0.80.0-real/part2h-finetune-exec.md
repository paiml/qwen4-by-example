---
verdict: TIMEOUT
exit_code: 124
device: cpu (gx10-a5b5 UMA)
apr_bin: /home/noah/.cargo/bin/apr
apr_bin_sha256: 7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
apr_version: apr 0.80.0 (0c936fc7e)
host: gx10-a5b5
---

# Part 2(h-2): Live `apr finetune` QLoRA Execution Probe (`TIMEOUT`, `rc=124`)

- **Command**: `/home/noah/.cargo/bin/apr finetune "$Q4" --method qlora --data qlora-tiny.jsonl -o /home/noah/.cache/q4be-raw-v2/qlora-out --epochs 1`
- **Exit Code**: `124` (`verdict: TIMEOUT` under 60s smoke budget; `60.93 s` / `60,930 ms` wall time, `raw/finetune-exec.stats`)
- **Measured Truncated-Run UMA Lower Bounds (`raw/finetune-exec.stats`, `56` samples at 1 Hz)**:
  - Observed `smaps_rollup` RSS lower bound: `19.45 GiB` (`20,395,872 kB`)
  - Observed Anonymous RSS lower bound: `19.44 GiB` (`20,382,772 kB`)
  - Min Host `MemAvailable`: `94.52 GiB` (`99,115,980 kB`)
- **Observation**: Killed by `timeout 60s` while still loading the `22.04 GiB` shard-1 GGUF on CPU (`raw/finetune-exec.out`); live 35B QLoRA training is **not** completed at `apr 0.80.0`.
