---
verdict: FAIL
exit_code: 5
device: cpu (gb10-host)
apr_bin: <HOME-DIR>/.cargo/bin/apr
apr_bin_sha256: 7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
apr_version: apr 0.80.0 (0c936fc7e)
host: gb10-host
issue_url: https://github.com/paiml/aprender/issues/9100
---

# Part 2(g): `apr bench --no-gpu` Single-Shard Load Failure (`rc=5`)

- **Command**: `<HOME-DIR>/.cargo/bin/apr bench <HOME-DIR>/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf --no-gpu --warmup 0 --iterations 1 --max-tokens 4`
- **Exit Code**: `5` (`verdict: FAIL`)
- **Verbatim Error**:
  ```text
  Bench mode: MoE detected (expert_count=256, top-k=8) — routing through forward_qwen3_moe
  Loading MoE GGUF model...
  error: Validation failed: Failed to create MoE model: Operation 'load_qwen4exp_gguf' not supported: missing required tensor per_layer_token_embd.weight
  ```
- **Tracked Issue**: [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100)
