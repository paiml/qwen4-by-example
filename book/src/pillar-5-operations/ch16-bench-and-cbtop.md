# Chapter 16: Throughput Benchmarking (`apr bench`) & Real Profiling (`cbtop`)

## What it shows

Honest performance engineering forbids derived, simulated, or single-run cherry-picked throughput numbers. Under the Sovereign Stack profiling mandate, any throughput benchmark (`apr bench`, spec gate `H12`) or BrickProfiler trace (`cbtop`) must record:

1. **Exact hardware and binary identity**: host (a GB10 box), kernel, `MemTotal` (`119.63 GiB`), `apr` binary absolute path (`~/.cargo/bin/apr`), version (measured with `apr 0.80.0 (0c936fc7e)`), and `apr_bin_sha256` recorded in `evidence/receipts/gx10-0.80.0-real/phase0-capability-matrix.md` (`6fe2e546cb1fb8e07bc133578a4fb8b0185d4c9fa505ce6c1546efc5568f3bb2`).
2. **Cache state & distribution**: cold vs warm page cache, per-run timeout (`300 s`), and `min` / `median` / `max` latency percentiles (`--percentiles 50,95,99`).
3. **Real per-brick timings only**: `cbtop --headless` requires `--model-path` and errors out rather than falling back to simulated metrics.

During Phase 0 and Part 2 live verification on the GB10 box (`evidence/receipts/gx10-0.80.0-real/part2g-bench.md`), `apr bench`, measured with `apr 0.80.0`, failed on the 2-shard `Qwen4-35B-A3B` `UD-Q4_K_M` checkpoint (`verdict: FAIL`, `exit_code: 5` on CPU `--no-gpu`; `rc=124` at 30s probe on default GPU):

- `apr bench --no-gpu` detected MoE (`expert_count=256, top-k=8`) and invoked single-shard `load_qwen4exp_gguf` (`crates/aprender-serve/src/gguf/qwen4exp_load.rs:1170`).
- Because `per_layer_token_embd.weight` resides in shard 2 (`00002-of-00002.gguf`), `apr bench` exited with `rc=5`: `Validation failed: Failed to create MoE model: Operation 'load_qwen4exp_gguf' not supported: missing required tensor per_layer_token_embd.weight`.
- Tracked upstream in [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100), since closed, with the fix already part of the release in `APR_VERSION` (and CUDA forward in [paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079)).

## Command

Track B benchmarking and profiling recipe (`scripts/recipes/ch16_bench_and_cbtop.sh`):

```bash
{{#include ../../../scripts/recipes/ch16_bench_and_cbtop.sh:bench_and_cbtop}}
```

The probe command the `apr 0.80.0` receipt ran:

```bash
~/.cargo/bin/apr bench ~/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf \
  --no-gpu --warmup 0 --iterations 1 --max-tokens 4
```

## Real output

**Not measured yet** on the release in `APR_VERSION`. Its benchmark and profile output appear here when a real run of it lies under `evidence/`. Runs made with builds newer than `0.82.0` are recorded in [paiml/aprender#9707](https://github.com/paiml/aprender/issues/9707) and [paiml/aprender#9631](https://github.com/paiml/aprender/issues/9631); they are not runs of the release you install.

What the older release printed is kept in `evidence/receipts/gx10-0.80.0-real/part2g-bench.md` (`apr 0.80.0`, `verdict: FAIL`, `exit_code: 5`).

## Failure mode

Not measured yet on the release in `APR_VERSION`. Measured with `apr 0.80.0`:

- `apr bench --no-gpu` on shard 1 of 2-shard `Qwen4-35B-A3B` stopped with `rc=5` ([paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100)).
- `apr bench` without `--no-gpu` had no CUDA `qwen4exp` forward pass ([paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079)).

One rule holds for this book itself: `scripts/ci-check-claims.sh` rejects a `tok/s` figure written into a page.

## What this does NOT prove

This chapter proves nothing about the speed of this model under the release you install: no run of it is on this page yet. It documents the measurement protocol (timeouts, percentiles, `smaps_rollup`, `PIPESTATUS[0]`), and the older receipts show that `apr 0.80.0` stopped on incomplete single-shard `qwen4exp` input. It reports **no** decode or prefill throughput for `Qwen4-35B-A3B` on any machine.
