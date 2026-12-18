---
verdict: FAIL
exit_code: 6
device: cpu + cuda (gx10-a5b5)
apr_bin: /home/noah/.cargo/bin/apr
apr_bin_sha256: 7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
apr_version: apr 0.80.0 (0c936fc7e)
host: gx10-a5b5
issue_url: https://github.com/paiml/aprender/issues/9100
---

# Part 2(f): `apr serve run` Single-Shard Load Failure (`rc=6`)

- **Commands**: `/home/noah/.cargo/bin/apr serve run "$Q4" --no-gpu --port 18082` (and `--gpu --port 18081`)
- **Exit Code**: `6` (`verdict: FAIL`)
- **Verbatim Error**:
  ```text
  GGUF loaded: 911 tensors, 70 metadata entries
  Building quantized inference model...
  error: Model load failed: Failed to build quantized model: Operation 'load_qwen4exp_gguf' not supported: missing required tensor per_layer_token_embd.weight
  ```
- **Tracked Issue**: [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100)
