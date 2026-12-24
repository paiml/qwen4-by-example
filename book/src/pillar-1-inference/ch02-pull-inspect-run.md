# Chapter 02: Pull, Inspect & Run

## What it shows

This chapter demonstrates the Track B operational workflow for staging `Qwen4-35B-A3B` quantized GGUF shards on the GB10 box (`Linux 6.17.0-1014-nvidia aarch64`, `NVIDIA GB10`, `119.63 GiB` usable `MemTotal` out of `128 GiB` nominal UMA), inspecting their metadata and tensor tables with `apr inspect --json` and `apr tensors --json`, and asking it one question with `apr run`.

The release this book installs is the one in `APR_VERSION`. Its runs on this model are **not measured yet**, so this page shows no output of it.

Type the chat format by hand for now: `apr run` in that release passes your text to this model unchanged and does not apply the model's own chat template, not even with `--chat`. The recipe below types what the template inside the model file writes for one question with thinking off.

Measured with `apr 0.80.0 (0c936fc7e)`, an older release (provenance receipt `evidence/receipts/gx10-0.80.0-real/phase0-capability-matrix.md` `sha256=6fe2e546cb1fb8e07bc133578a4fb8b0185d4c9fa505ce6c1546efc5568f3bb2`), the results were:

- **`apr inspect --json` (`PASS`, `rc=0`)**: completed on `UD-Q4_K_M` shard 1 (`22.04 GiB`) in `83.33 s` (`83,330 ms`), emitting `14,924 B` of metadata JSON confirming `general.architecture = qwen4exp`, `qwen4exp.context_length = 1048576`, `qwen4exp.expert_count = 256`, `qwen4exp.expert_used_count = 8`, and `911` tensors in shard 1. Peak `smaps_rollup` RSS reached `43.91 GiB` (`43.89 GiB` anonymous) with `37.97 GiB` minimum host `MemAvailable` (`evidence/receipts/gx10-0.80.0-real/part2a-inspect-tensors-uma.md`, `raw/inspect-ud-q4km.stats`).
- **`apr tensors --limit 20 --json` (`PASS`, `rc=0`)**: completed on `UD-Q4_K_M` shard 1 in `112.52 s` (`112,520 ms`), reaching `41.52 GiB` peak RSS (`41.52 GiB` anonymous, `27.08 GiB` minimum `MemAvailable`) and reporting `tensor_count = 911` (`23,653,322,240 B`, `raw/tensors-ud-q4km.stats`).
- **`apr run --gpu` (`FAIL`, `rc=8`)**: hard-refused, measured with `apr 0.80.0`, with `No CUDA forward for architecture 'qwen4exp' yet (#8079); re-run without --gpu to use Qwen4CpuRunner on CPU.` Tracked in [paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079).
- **`apr run --no-gpu` (`FAIL`, `rc=5`)**: failed on both `UD-Q4_K_M` and `Q8_0` shards with `Validation failed: Qwen4 CPU load failed: missing qwen4exp.ple.seed`, because `crates/aprender-serve/src/qwen4_cpu_runner.rs:45` at `0c936fc7e` hard-requires a `qwen4exp.ple.seed` key that does not exist in real `Qwen4-35B-A3B` GGUFs. Tracked in [paiml/aprender#9099](https://github.com/paiml/aprender/issues/9099), since closed, with the fix already part of the release in `APR_VERSION`.

## Command

Track B shell recipe (`scripts/recipes/ch02_pull_inspect_run.sh`):

```bash
{{#include ../../../scripts/recipes/ch02_pull_inspect_run.sh:pull_inspect_run}}
```

Always capture exit codes via `rc=$?` or `PIPESTATUS[0]` (never through a pipe to `tee`) and wrap heavy runs in `systemd-run --user --scope -p MemoryAccounting=yes` alongside a 1 Hz `/proc/<pid>/smaps_rollup` sampler so anonymous RSS and host `MemAvailable` are recorded separately from kernel page cache.

## Real output

**Not measured yet** on the release in `APR_VERSION`. Its output appears here when a real run of it lies under `evidence/`.

The header of the model file, as `apr 0.80.0` printed it (`evidence/receipts/gx10-0.80.0/inspect-ud-q4km-shard1.json`, a receipt of that older run):

```json
{{#include ../../../evidence/receipts/gx10-0.80.0/inspect-ud-q4km-shard1.json:1:24}}
```

The timing and failure receipts of those older runs are `evidence/receipts/gx10-0.80.0-real/part2a-inspect-tensors-uma.md`, `part2b-run-cuda.md` and `part2b-run-cpu.md`.

## Failure mode

Not measured yet on the release in `APR_VERSION`. Measured with `apr 0.80.0`:

- `apr run --gpu` exited `8` ([paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079)) and did not fall back to CPU.
- `apr run --no-gpu` exited `5` (`missing qwen4exp.ple.seed`, [paiml/aprender#9099](https://github.com/paiml/aprender/issues/9099)).
- A 30-second timeout on `apr inspect` or `apr tensors` against a `22–36 GiB` shard ended with `rc=124`, because the load held about twice the file size in anonymous RAM (`87–90 s` on the GB10 box).

## What this does NOT prove

This chapter proves nothing about text generation with the release you install: no run of it is on this page yet. The older receipts show that `apr 0.80.0` inspected and enumerated the `Qwen4-35B-A3B` GGUF metadata and tensors on the GB10 box within the `119.63 GiB` envelope, and that its `apr run` stopped with a named error on both CUDA (`#8079`) and CPU (`#9099`). They show **no** generated text, no 5-prompt smoke completions and no decode speed.
