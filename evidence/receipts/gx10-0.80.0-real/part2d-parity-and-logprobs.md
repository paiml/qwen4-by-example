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

# Part 2(d): `apr run --no-gpu --logprobs 10 --json` Failure (`rc=5`)

- **Command**: `/home/noah/.cargo/bin/apr run --no-gpu --logprobs 10 --json -n 2 --temperature 0 /home/noah/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf "What is 2+2?"`
- **Exit Code**: `5` (`verdict: FAIL`)
- **Verbatim Output**:
  ```text
  error: Validation failed: Qwen4 CPU load failed: missing qwen4exp.ple.seed
  ```
- **Additional Parity Scope Note**: Even after `#9099` is resolved, `--logprobs <K>` caps at `K <= 20` and exposes no full-vocabulary (`248,320 × f32`) logit dump flag for direct comparison against `oracle-0a59041a37/{q8_0,ud-q4km}/tok{32,512,2048}/last_logits.f32`.
- **Tracked Issue**: [paiml/aprender#9099](https://github.com/paiml/aprender/issues/9099)
