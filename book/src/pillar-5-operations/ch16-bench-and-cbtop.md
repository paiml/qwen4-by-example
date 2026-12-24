# Chapter 16: Throughput Benchmarking (`apr bench`) & Real Profiling (`cbtop`)

## What it shows

Honest performance engineering forbids derived, simulated, or single-run cherry-picked throughput numbers. Under the Sovereign Stack profiling mandate, any throughput benchmark (`apr bench`, spec gate `H12`) or BrickProfiler trace (`cbtop`) must record:

1. **Exact hardware and binary identity**: host (a GB10 box), kernel, `MemTotal` (`119.63 GiB`), `apr` binary absolute path (`~/.cargo/bin/apr`), version (measured with `apr 0.80.0 (0c936fc7e)`), and `apr_bin_sha256` recorded in `evidence/receipts/gx10-0.80.0-real/phase0-capability-matrix.md` (`6fe2e546cb1fb8e07bc133578a4fb8b0185d4c9fa505ce6c1546efc5568f3bb2`).
2. **Cache state & distribution**: cold vs warm page cache, per-run timeout (`300 s`), and `min` / `median` / `max` latency percentiles (`--percentiles 50,95,99`).
3. **Real per-brick timings only**: `cbtop --headless` requires `--model-path` and errors out rather than falling back to simulated metrics.

During Phase 0 and Part 2 live verification on the GB10 box (`evidence/receipts/gx10-0.80.0-real/part2g-bench.md`), `apr bench` against the 2-shard `Qwen4-35B-A3B` `UD-Q4_K_M` checkpoint failed closed (`verdict: FAIL`, `exit_code: 5` on CPU `--no-gpu`; `rc=124` at 30s probe on default GPU):

- `apr bench --no-gpu` detected MoE (`expert_count=256, top-k=8`) and invoked single-shard `load_qwen4exp_gguf` (`crates/aprender-serve/src/gguf/qwen4exp_load.rs:1170`).
- Because `per_layer_token_embd.weight` resides in shard 2 (`00002-of-00002.gguf`), `apr bench` exited cleanly with `rc=5`: `Validation failed: Failed to create MoE model: Operation 'load_qwen4exp_gguf' not supported: missing required tensor per_layer_token_embd.weight`.
- Tracked upstream in [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100) (and CUDA forward in [paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079)).

## Command

Verified Track B benchmarking and profiling recipe (`scripts/recipes/ch16_bench_and_cbtop.sh`):

```bash
{{#include ../../../scripts/recipes/ch16_bench_and_cbtop.sh:bench_and_cbtop}}
```

Exact Phase 0 / Part 2 GB10-box probe command:

```bash
~/.cargo/bin/apr bench ~/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf \
  --no-gpu --warmup 0 --iterations 1 --max-tokens 4
```

## Real output

Verbatim GB10-box failure receipt (`verdict: FAIL`, `exit_code: 5`, `evidence/receipts/gx10-0.80.0-real/part2g-bench.md`):

```text
=== APR Benchmark ===
  Model: <HOME-DIR>/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf
  Warmup iterations: 0
  Measurement iterations: 1
  Max tokens: 4
Format: GGUF
CUDA: Disabled via --no-gpu (CPU mode)
Bench mode: MoE detected (expert_count=256, top-k=8) — routing through forward_qwen3_moe
Loading MoE GGUF model...
error: Validation failed: Failed to create MoE model: Operation 'load_qwen4exp_gguf' not supported: missing required tensor per_layer_token_embd.weight
```

## Failure mode

- Running `apr bench --no-gpu` on shard 1 of 2-shard `Qwen4-35B-A3B`, measured with `apr 0.80.0`, fails closed with `rc=5` ([paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100)).
- Running `apr bench` without `--no-gpu` has no CUDA `qwen4exp` forward pass, measured with `apr 0.80.0` ([paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079)).
- Reporting estimated or derived `tok/s` numbers when `apr bench` did not complete is rejected by `scripts/ci-check-claims.sh`.

## What this does NOT prove

This chapter proves that `apr bench` fails closed on incomplete single-shard `qwen4exp` inputs and documents the measurement protocol (timeouts, percentiles, `smaps_rollup`, `PIPESTATUS[0]`). It does **not** report a measured `tok/s` decode or prefill throughput for `Qwen4-35B-A3B` on the GB10 box, measured with `apr 0.80.0`, because both CPU (`#9099`, `#9100`) and CUDA (`#8079`) execution currently record `FAIL`.
