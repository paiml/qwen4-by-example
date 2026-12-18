---
verdict: PASS
exit_code: 0
device: gx10-a5b5 (119.63 GiB usable UMA)
apr_bin: /home/noah/.cargo/bin/apr
apr_bin_sha256: 7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
apr_version: apr 0.80.0 (0c936fc7e)
host: gx10-a5b5
---

# Measured Hardware Summary (`gx10-a5b5`, `apr 0.80.0`)

<!-- ANCHOR: gx10_measured_table -->
| Verb / Workload | Device | Verdict | Exit Code | Wall Time | Peak Anon RSS | Min `MemAvailable` | Receipt / Issue |
|---|---|---|---:|---:|---:|---:|---|
| `apr inspect "$Q4" --json` | CPU (`gx10` UMA) | `PASS` | `0` | `89.75 s` | `43.27 GiB` | `67.88 GiB` | `part2a-inspect-tensors-uma.md` |
| `apr tensors "$Q4" --limit 20 --json` | CPU (`gx10` UMA) | `PASS` | `0` | `86.99 s` | `43.64 GiB` | `65.10 GiB` | `part2a-inspect-tensors-uma.md` |
| `apr finetune --plan --method qlora --model-size 35B --vram 128` | CPU (`gx10` UMA) | `PASS` | `0` | `1.05 s` | `< 0.1 GiB` | `108.60 GiB` | `part2h-finetune-qlora.md` |
| `apr run --gpu` (`UD-Q4_K_M`) | CUDA (`GB10`) | `NOT_RUN` | `8` | — | — | — | [aprender#8079](https://github.com/paiml/aprender/issues/8079) |
| `apr run --no-gpu` (`UD-Q4_K_M`, `Q8_0`, `--logprobs`) | CPU (`Qwen4CpuRunner`) | `NOT_RUN` | `5` | — | — | — | [aprender#9099](https://github.com/paiml/aprender/issues/9099) |
| `apr eval` (`UD-Q4_K_M` 2-shard) | CPU | `NOT_RUN` | `5` | — | — | — | [aprender#9100](https://github.com/paiml/aprender/issues/9100) |
| `apr serve run` (`UD-Q4_K_M` 2-shard) | CPU / CUDA | `NOT_RUN` | `6` | — | — | — | [aprender#9100](https://github.com/paiml/aprender/issues/9100) |
| `apr bench --no-gpu` (`UD-Q4_K_M` 2-shard) | CPU | `NOT_RUN` | `5` | — | — | — | [aprender#9100](https://github.com/paiml/aprender/issues/9100) |
| `apr quantize --plan` / `Q8_0 -> Q4K` (180s probe) | CPU (`gx10` UMA) | `NOT_RUN` | `124` | `181.84 s` | `68.69 GiB` | `42.58 GiB` | [aprender#9098](https://github.com/paiml/aprender/issues/9098) |
<!-- ANCHOR_END: gx10_measured_table -->
