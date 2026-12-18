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

- **Command**: `/home/noah/.cargo/bin/apr finetune "$Q4" --method qlora --data qlora-tiny.jsonl -o /home/noah/.cache/q4be-part2/qlora-out --epochs 1`
- **Exit Code**: `124` (`verdict: TIMEOUT` under 60s smoke budget; `63.05 s` wall time)
- **Observation**: Killed by `timeout 60s` while still loading the `22.04 GiB` shard-1 GGUF on CPU; live 35B QLoRA training is **not** completed at `apr 0.80.0`.
