---
verdict: NOT_RUN
exit_code: 5
device: cpu + cuda (gx10-a5b5)
apr_bin: /home/noah/.cargo/bin/apr
apr_bin_sha256: 7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
apr_version: apr 0.80.0 (0c936fc7e)
host: gx10-a5b5
issue_url: https://github.com/paiml/aprender/issues/9100
---

# Part 2(e–g): `apr eval`, `apr serve run`, and `apr bench` on 2-Shard `Qwen4-35B-A3B`

All three verbs call single-shard `load_qwen4exp_gguf` (`crates/aprender-serve/src/gguf/qwen4exp_load.rs:1170`) without multi-shard discovery, failing closed because `per_layer_token_embd.weight` resides in shard 2 (`00002-of-00002.gguf`).

## 1. `apr eval` (`rc=5`)

- **Command**: `/home/noah/.cargo/bin/apr eval "$Q4" --dataset custom --text "The capital of France is Paris." --max-tokens 16 --device cpu`
- **Verbatim Error**:
  ```text
  error: Validation failed: Failed to parse GGUF: Operation 'load_qwen4exp_gguf' not supported: missing required tensor per_layer_token_embd.weight
  ```
  (Note: passing `--device cuda` emits a warning that perplexity evaluation is CPU-only and falls through to the same CPU loader.)

## 2. `apr serve run` (`rc=6`)

- **Commands**: `/home/noah/.cargo/bin/apr serve run "$Q4" --no-gpu --port 18082` (and `--gpu --port 18081`)
- **Verbatim Error**:
  ```text
  GGUF loaded: 911 tensors, 70 metadata entries
  Building quantized inference model...
  error: Model load failed: Failed to build quantized model: Operation 'load_qwen4exp_gguf' not supported: missing required tensor per_layer_token_embd.weight
  ```

## 3. `apr bench` (`rc=5`)

- **Command**: `/home/noah/.cargo/bin/apr bench "$Q4" --no-gpu --warmup 0 --iterations 1 --max-tokens 4`
- **Verbatim Error**:
  ```text
  Bench mode: MoE detected (expert_count=256, top-k=8) — routing through forward_qwen3_moe
  Loading MoE GGUF model...
  error: Validation failed: Failed to create MoE model: Operation 'load_qwen4exp_gguf' not supported: missing required tensor per_layer_token_embd.weight
  ```

- **Tracked Issue**: [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100)
