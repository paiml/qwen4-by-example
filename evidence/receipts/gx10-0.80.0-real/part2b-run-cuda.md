---
verdict: FAIL
exit_code: 8
device: cuda (gx10-a5b5 GB10)
apr_bin: /home/noah/.cargo/bin/apr
apr_bin_sha256: 7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
apr_version: apr 0.80.0 (0c936fc7e)
host: gx10-a5b5
issue_url: https://github.com/paiml/aprender/issues/8079
---

# Part 2(b) CUDA: `apr run --gpu` Refusal (`rc=8`)

- **Command**: `/home/noah/.cargo/bin/apr run --gpu -n 4 --temperature 0 /home/noah/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf "What is 2+2?"`
- **Exit Code**: `8` (`verdict: FAIL` — executed and hard-refused)
- **Verbatim Output**:
  ```text
  === APR Run ===

  Source: /home/noah/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf
  error: Inference failed: No CUDA forward for architecture 'qwen4exp' yet (#8079); re-run without --gpu to use Qwen4CpuRunner on CPU.
  ```
- **Tracked Issue**: [paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079)
