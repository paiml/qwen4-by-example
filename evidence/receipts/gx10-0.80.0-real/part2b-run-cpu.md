---
verdict: FAIL
exit_code: 5
device: cpu (gx10-a5b5 Qwen4CpuRunner)
apr_bin: /home/noah/.cargo/bin/apr
apr_bin_sha256: 7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
apr_version: apr 0.80.0 (0c936fc7e)
host: gx10-a5b5
issue_url: https://github.com/paiml/aprender/issues/9099
---

# Part 2(b–c) CPU: `apr run --no-gpu` Load Failure (`rc=5`)

- **Commands**:
  - `/home/noah/.cargo/bin/apr run --no-gpu -n 4 --temperature 0 /home/noah/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf "What is 2+2?"`
  - `/home/noah/.cargo/bin/apr run --no-gpu -n 4 --temperature 0 /home/noah/models/qwen4-35b-a3b/Q8_0/Qwen4-35B-A3B-Q8_0-00001-of-00002.gguf "What is 2+2?"`
- **Exit Code**: `5` on both `UD-Q4_K_M` and `Q8_0` (`verdict: FAIL`)
- **Verbatim Output**:
  ```text
  === APR Run ===

  Source: /home/noah/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf
  error: Validation failed: Qwen4 CPU load failed: missing qwen4exp.ple.seed
  ```
- **Root Cause**: `crates/aprender-serve/src/qwen4_cpu_runner.rs:45` at `0c936fc7e` hard-requires `qwen4exp.ple.seed`, which is absent from real `Qwen4-35B-A3B` GGUF shards.
- **Tracked Issue**: [paiml/aprender#9099](https://github.com/paiml/aprender/issues/9099)
