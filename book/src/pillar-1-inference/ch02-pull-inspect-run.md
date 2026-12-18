# Chapter 02: Pull, Inspect & Run (`apr 0.80.0`)

## What it shows

This chapter demonstrates the Track B operational workflow for staging `Qwen4-35B-A3B` quantized GGUF shards on `gx10-a5b5` (`Linux 6.17.0-1014-nvidia aarch64`, `NVIDIA GB10`, `119.63 GiB` usable `MemTotal` out of `128 GiB` nominal UMA), inspecting their metadata and tensor tables with `apr inspect --json` and `apr tensors --json`, and probing `apr run` under both `--gpu` and `--no-gpu` execution modes.

On `gx10-a5b5` with pinned `/home/noah/.cargo/bin/apr` (`apr 0.80.0 (0c936fc7e)`, `sha256=7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1`), Phase 0 and Part 2 live measurements establish an exact, falsifiable capability boundary:

- **`apr inspect --json` (SUPPORTED, `PASS`, `rc=0`)**: completes on `UD-Q4_K_M` shard 1 (`22.04 GiB`) in `89.75 s` (`89,753 ms`), emitting `14,924 B` of metadata JSON confirming `general.architecture = qwen4exp`, `qwen4exp.context_length = 1048576`, `qwen4exp.expert_count = 256`, `qwen4exp.expert_used_count = 8`, and `911` tensors in shard 1. Peak anonymous RSS reached `43.27 GiB` (`45,368,556 kB`) with `67.88 GiB` minimum host `MemAvailable` (`evidence/receipts/gx10-0.80.0-real/part2a-inspect-tensors-uma.md`).
- **`apr tensors --limit 20 --json` (SUPPORTED, `PASS`, `rc=0`)**: completes on `UD-Q4_K_M` shard 1 in `86.99 s` (`86,988 ms`), reaching `43.64 GiB` peak anonymous RSS (`65.10 GiB` minimum `MemAvailable`) and reporting `tensor_count = 911` (`23,653,322,240 B`).
- **`apr run --gpu` (`NOT_RUN`, `rc=8`)**: hard-refused at `apr 0.80.0` with `No CUDA forward for architecture 'qwen4exp' yet (#8079); re-run without --gpu to use Qwen4CpuRunner on CPU.` Tracked in [paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079).
- **`apr run --no-gpu` (`NOT_RUN`, `rc=5`)**: fails on both `UD-Q4_K_M` and `Q8_0` shards with `Validation failed: Qwen4 CPU load failed: missing qwen4exp.ple.seed`, because `crates/aprender-serve/src/qwen4_cpu_runner.rs:45` at `0c936fc7e` hard-requires a `qwen4exp.ple.seed` key that does not exist in real `Qwen4-35B-A3B` GGUFs. Tracked in [paiml/aprender#9099](https://github.com/paiml/aprender/issues/9099).

## Command

Verified Track B shell recipe (`scripts/recipes/ch02_pull_inspect_run.sh`):

```bash
{{#include ../../../scripts/recipes/ch02_pull_inspect_run.sh:pull_inspect_run}}
```

Always capture exit codes via `rc=$?` or `PIPESTATUS[0]` (never through a pipe to `tee`) and wrap heavy runs in `systemd-run --user --scope -p MemoryAccounting=yes` alongside a 1 Hz `/proc/<pid>/smaps_rollup` sampler so anonymous RSS and host `MemAvailable` are recorded separately from kernel page cache.

## Real output

Verbatim `gx10-a5b5` `apr inspect --json` header excerpt from `evidence/receipts/gx10-0.80.0/inspect-ud-q4km-shard1.json`:

```json
{{#include ../../../evidence/receipts/gx10-0.80.0/inspect-ud-q4km-shard1.json:1:24}}
```

Full live UMA timing and `apr run` refusal receipts are recorded in `evidence/receipts/gx10-0.80.0-real/part2a-inspect-tensors-uma.md` and `evidence/receipts/gx10-0.80.0-real/part2b-run-cuda-and-cpu.md`.

## Failure mode

- Passing `--gpu` to `apr run` on `qwen4exp` fails closed with exit code `8` ([paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079)); it never silently falls back to CPU.
- Passing `--no-gpu` to `apr run` at `0.80.0` fails closed with exit code `5` (`missing qwen4exp.ple.seed`, [paiml/aprender#9099](https://github.com/paiml/aprender/issues/9099)).
- Setting a 30-second timeout on `apr inspect` or `apr tensors` against a `22–36 GiB` shard fails with `rc=124` because `apr 0.80.0` materializes ~`2x` file size into anonymous RAM (`87–90 s` on `gx10`).

## What this does NOT prove

This chapter proves that `apr 0.80.0` inspects and enumerates `Qwen4-35B-A3B` GGUF metadata and tensors on `gx10-a5b5` within the `119.63 GiB` UMA envelope, and proves that `apr run` fails closed with explicit diagnostics on both CUDA (`#8079`) and CPU (`#9099`). It does **not** produce generated text tokens, 5-prompt smoke completions, or decode throughput (`tok/s`) at `apr 0.80.0`.
