---
verdict: NOT_RUN
exit_code: 8
device: cuda + cpu (gx10-a5b5)
apr_bin: /home/noah/.cargo/bin/apr
apr_bin_sha256: 7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
apr_version: apr 0.80.0 (0c936fc7e)
host: gx10-a5b5
issue_url: https://github.com/paiml/aprender/issues/8079
---

# Part 2(b–c): `apr run` (CUDA `--gpu` & CPU `--no-gpu` 5-Prompt Smoke / Throughput)

## CUDA Path (`--gpu`) — `NOT_RUN` (`rc=8`)

- **Command**: `/home/noah/.cargo/bin/apr run --gpu -n 4 --temperature 0 /home/noah/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf "What is 2+2?"`
- **Exit Code**: `8`
- **Verbatim Output**:
  ```text
  === APR Run ===

  Source: /home/noah/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf
  error: Inference failed: No CUDA forward for architecture 'qwen4exp' yet (#8079); re-run without --gpu to use Qwen4CpuRunner on CPU.
  ```
- **Tracked Issue**: [paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079)

## CPU Path (`--no-gpu`, `Qwen4CpuRunner`) — `NOT_RUN` (`rc=5`)

- **Commands**:
  - `/home/noah/.cargo/bin/apr run --no-gpu -n 4 --temperature 0 /home/noah/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf "What is 2+2?"`
  - `/home/noah/.cargo/bin/apr run --no-gpu -n 4 --temperature 0 /home/noah/models/qwen4-35b-a3b/Q8_0/Qwen4-35B-A3B-Q8_0-00001-of-00002.gguf "What is 2+2?"`
- **Exit Code**: `5` (both `UD-Q4_K_M` and `Q8_0`)
- **Verbatim Output**:
  ```text
  === APR Run ===

  Source: /home/noah/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf
  error: Validation failed: Qwen4 CPU load failed: missing qwen4exp.ple.seed
  ```
- **Root Cause**: `crates/aprender-serve/src/qwen4_cpu_runner.rs:45` at `0c936fc7e` hard-requires metadata key `qwen4exp.ple.seed`, which is absent from real `Qwen4-35B-A3B` GGUF shards (`inspect-ud-q4km-shard1.json`).
- **Tracked Issue**: [paiml/aprender#9099](https://github.com/paiml/aprender/issues/9099)
- **Consequence**: 5-prompt smoke (`evidence/prompts/prompts-5.txt`) and cold/warm CPU decode throughput (`tok/s`) cannot be measured at pinned `apr 0.80.0` and are honestly recorded as `NOT_RUN`.
