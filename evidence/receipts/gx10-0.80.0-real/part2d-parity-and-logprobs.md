---
verdict: NOT_RUN
exit_code: 5
device: cpu (gx10-a5b5)
apr_bin: /home/noah/.cargo/bin/apr
apr_bin_sha256: 7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
apr_version: apr 0.80.0 (0c936fc7e)
host: gx10-a5b5
issue_url: https://github.com/paiml/aprender/issues/9099
---

# Part 2(d): Full-Vocab Logit Parity vs `llama.cpp@0a59041a37` Oracle

- **Command Probed**: `/home/noah/.cargo/bin/apr run --no-gpu --logprobs 10 --json -n 2 --temperature 0 /home/noah/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf "What is 2+2?"`
- **Exit Code**: `5`
- **Verbatim Output**:
  ```text
  error: Validation failed: Qwen4 CPU load failed: missing qwen4exp.ple.seed
  ```
- **Why `NOT_RUN`**:
  1. `apr 0.80.0` `Qwen4CpuRunner` fails at model load with `missing qwen4exp.ple.seed` ([paiml/aprender#9099](https://github.com/paiml/aprender/issues/9099)).
  2. Even after loader fix, `apr run --logprobs <K>` caps at `K <= 20` and exposes no full-vocabulary (`248,320 × f32`) logit dump flag for direct comparison against `/home/noah/models/qwen4-35b-a3b/oracle-0a59041a37/{q8_0,ud-q4km}/tok{32,512,2048}/last_logits.f32`.
  3. Per P0-6 policy, full-vocab cosine similarity is **never** approximated from top-10 TSV files.
