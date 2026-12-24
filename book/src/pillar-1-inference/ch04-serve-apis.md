# Chapter 04: Serving OpenAI-Compatible APIs (`apr serve run`)

## What it shows

This chapter documents the HTTP serving architecture of `apr serve run` (OpenAI-compatible `/v1/chat/completions`, `/health`, and Prometheus `/metrics` endpoints) and records the exact live probe outcome on the GB10 box, measured with `apr 0.80.0 (0c936fc7e)`.

In production deployments, `apr serve run` binds a local or LAN TCP listener (`--host 127.0.0.1 --port 8080`), memory-maps the target GGUF checkpoint, validates all required architecture tensors before opening the HTTP listener, and exposes readiness via `/health` so load balancers and CI smoke harnesses never send traffic to a partially loaded model.

During Phase 0 and Part 2 live verification on the GB10 box against the staged 2-shard `Qwen4-35B-A3B` `UD-Q4_K_M` checkpoint (`evidence/receipts/gx10-0.80.0-real/part2f-serve-run.md`), both `--gpu` and `--no-gpu` invocations of `apr serve run` failed closed during model construction (`verdict: FAIL`, `rc=6`):

- `apr serve run` mmap-loaded shard 1 (`911 tensors, 70 metadata entries`).
- When building the quantized inference model, measured with `apr 0.80.0`, `apr` invoked single-shard `load_qwen4exp_gguf` (`crates/aprender-serve/src/gguf/qwen4exp_load.rs:1170`) without multi-shard discovery.
- Because `per_layer_token_embd.weight` resides in shard 2 (`00002-of-00002.gguf`), model construction exited cleanly with `rc=6`: `Failed to build quantized model: Operation 'load_qwen4exp_gguf' not supported: missing required tensor per_layer_token_embd.weight`.
- Tracked upstream in [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100) (and CUDA forward itself remains tracked in [paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079)).

## Command

Verified Track B serving recipe (`scripts/recipes/ch04_serve_apis.sh`):

```bash
{{#include ../../../scripts/recipes/ch04_serve_apis.sh:serve_apis}}
```

Exact Phase 0 / Part 2 GB10-box probe commands (both CPU and GPU modes):

```bash
~/.cargo/bin/apr serve run ~/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf --no-gpu --port 18082
~/.cargo/bin/apr serve run ~/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf --gpu --port 18081
```

## Real output

Verbatim GB10-box failure receipt (`verdict: FAIL`, `exit_code: 6`, `evidence/receipts/gx10-0.80.0-real/part2f-serve-run.md`):

```text
=== APR Serve ===
Model: <HOME-DIR>/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf
Binding: 127.0.0.1:18082
Detected format: GGUF
Loading GGUF model (mmap)...
GGUF loaded: 911 tensors, 70 metadata entries
Building quantized inference model...
error: Model load failed: Failed to build quantized model: Operation 'load_qwen4exp_gguf' not supported: missing required tensor per_layer_token_embd.weight
```

## Failure mode

- Opening shard 1 of a 2-shard `qwen4exp` GGUF, measured with `apr 0.80.0`, fails closed with `rc=6` (`missing required tensor per_layer_token_embd.weight`, [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100)) rather than starting an HTTP server that emits corrupt logits.
- Requesting `--gpu` on `qwen4exp` has no CUDA forward pass, measured with `apr 0.80.0` ([paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079)).
- Binding a port already in use or polling `/health` before model load completes fails fast with a non-zero exit code.

## What this does NOT prove

This chapter proves that `apr serve run` validates the `qwen4exp` tensor contract before binding traffic and fails closed with an actionable missing-tensor diagnostic (`rc=6`) on split shards, measured with `apr 0.80.0`. It does **not** prove live HTTP `/v1/chat/completions` streaming, SSE latency, or concurrent request throughput on `Qwen4-35B-A3B`, all of which currently `FAIL` pending [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100) and [paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079).
