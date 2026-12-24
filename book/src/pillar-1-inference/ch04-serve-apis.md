# Chapter 04: Serving OpenAI-Compatible APIs (`apr serve run`)

## What it shows

This chapter documents the HTTP serving architecture of `apr serve run` (OpenAI-compatible `/v1/chat/completions`, `/health`, and Prometheus `/metrics` endpoints) and records the exact live probe outcome on the GB10 box, measured with `apr 0.80.0 (0c936fc7e)`.

In production deployments, `apr serve run` binds a local or LAN TCP listener (`--host 127.0.0.1 --port 8080`), memory-maps the target GGUF checkpoint, validates all required architecture tensors before opening the HTTP listener, and exposes readiness via `/health` so load balancers and CI smoke harnesses never send traffic to a partially loaded model.

During Phase 0 and Part 2 live verification on the GB10 box against the staged 2-shard `Qwen4-35B-A3B` `UD-Q4_K_M` checkpoint (`evidence/receipts/gx10-0.80.0-real/part2f-serve-run.md`), both `--gpu` and `--no-gpu` invocations of `apr serve run`, measured with `apr 0.80.0`, failed during model construction (`verdict: FAIL`, `rc=6`). The server of the release in `APR_VERSION` is **not measured yet** on this model. The older run went like this:

- `apr serve run` mmap-loaded shard 1 (`911 tensors, 70 metadata entries`).
- When building the quantized inference model, measured with `apr 0.80.0`, `apr` invoked single-shard `load_qwen4exp_gguf` (`crates/aprender-serve/src/gguf/qwen4exp_load.rs:1170`) without multi-shard discovery.
- Because `per_layer_token_embd.weight` resides in shard 2 (`00002-of-00002.gguf`), model construction exited cleanly with `rc=6`: `Failed to build quantized model: Operation 'load_qwen4exp_gguf' not supported: missing required tensor per_layer_token_embd.weight`.
- Tracked upstream in [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100), since closed, with the fix already part of the release in `APR_VERSION` (and CUDA forward itself remains tracked in [paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079)).

## Command

Track B serving recipe (`scripts/recipes/ch04_serve_apis.sh`):

```bash
{{#include ../../../scripts/recipes/ch04_serve_apis.sh:serve_apis}}
```

The probe commands the `apr 0.80.0` receipt ran (both CPU and GPU modes):

```bash
~/.cargo/bin/apr serve run ~/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf --no-gpu --port 18082
~/.cargo/bin/apr serve run ~/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf --gpu --port 18081
```

## Real output

**Not measured yet** on the release in `APR_VERSION`. The server's output appears here when a real run of it lies under `evidence/`.

What the older release printed is kept in its receipt, `evidence/receipts/gx10-0.80.0-real/part2f-serve-run.md` (`apr 0.80.0`, `verdict: FAIL`, `exit_code: 6`). It is not what the release you install does.

## Failure mode

Not measured yet on the release in `APR_VERSION`. Measured with `apr 0.80.0`:

- Opening shard 1 of a 2-shard `qwen4exp` GGUF stopped with `rc=6` (`missing required tensor per_layer_token_embd.weight`, [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100)) before an HTTP server started.
- `--gpu` on `qwen4exp` had no CUDA forward pass ([paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079)).

## What this does NOT prove

This chapter proves nothing about serving this model with the release you install: no run of it is on this page yet. The older receipt shows that `apr 0.80.0` checked the `qwen4exp` tensor contract before binding the port and stopped with a named missing-tensor error (`rc=6`) on split shards. Live `/v1/chat/completions` streaming, latency and concurrent request throughput on `Qwen4-35B-A3B` are not measured.
