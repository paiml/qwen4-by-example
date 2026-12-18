---
verdict: PASS
exit_code: 0
device: gx10-a5b5 (cpu+cuda-probe)
apr_bin: /home/noah/.cargo/bin/apr
apr_bin_sha256: 7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
apr_version: apr 0.80.0 (0c936fc7e)
host: gx10-a5b5
---

# Phase 0 Capability Matrix (`gx10-a5b5`, `apr 0.80.0`)

All 9 `apr 0.80.0 (0c936fc7e)` verbs were probed directly on `gx10-a5b5` against the staged 2-shard `Qwen4-35B-A3B` GGUF files:
- `UD-Q4_K_M`: `/home/noah/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf` (23,664,328,800 B) + shard 2 (11,520,258,240 B)
- `Q8_0`: `/home/noah/models/qwen4-35b-a3b/Q8_0/Qwen4-35B-A3B-Q8_0-00001-of-00002.gguf` (38,232,743,776 B) + shard 2 (21,760,487,616 B)

## 9-Verb Capability Matrix

| # | Verb & Mode | Shard | Exit Code | Status | Observed Outcome / Tracked Issue |
|---|---|---|---|---|---|
| 1 | `apr inspect --json` | `UD-Q4_K_M` shard 1 | `0` | `SUPPORTED` | Succeeded in `87s` (`14,924 B` JSON; 30s timeout too short on 23 GiB shard) |
| 2 | `apr tensors --limit 5 --json` | `UD-Q4_K_M` shard 1 | `0` | `SUPPORTED` | Succeeded in `89s` (`tensor_count=911`, `total_size_bytes=23,653,322,240`) |
| 3a | `apr run --gpu` | `UD-Q4_K_M` shard 1 | `8` | `NOT_RUN` | Refused: `No CUDA forward for architecture 'qwen4exp' yet (#8079); re-run without --gpu to use Qwen4CpuRunner on CPU.` ([aprender#8079](https://github.com/paiml/aprender/issues/8079)) |
| 3b | `apr run --no-gpu` | `UD-Q4_K_M` & `Q8_0` shard 1 | `5` | `NOT_RUN` | Refused on both quants: `Validation failed: Qwen4 CPU load failed: missing qwen4exp.ple.seed` (`qwen4_cpu_runner.rs:45`; real GGUF has no `ple.seed` key). ([aprender#9099](https://github.com/paiml/aprender/issues/9099)) |
| 4 | `apr run --no-gpu --logprobs 10 --json` | `UD-Q4_K_M` shard 1 | `5` | `NOT_RUN` | Blocked by same `Qwen4CpuRunner` loader error (`missing qwen4exp.ple.seed`); no full-vocab `.f32` logit dump flag exists (`--logprobs` caps at K=20). ([aprender#9099](https://github.com/paiml/aprender/issues/9099)) |
| 5 | `apr eval --device cpu` (`--device cuda` warns CPU-only) | `UD-Q4_K_M` shard 1 | `5` | `NOT_RUN` | Refused: `Failed to parse GGUF: Operation 'load_qwen4exp_gguf' not supported: missing required tensor per_layer_token_embd.weight` (tensor is in shard 2). ([aprender#9100](https://github.com/paiml/aprender/issues/9100)) |
| 6 | `apr serve run` (`--gpu` & `--no-gpu`) | `UD-Q4_K_M` shard 1 | `6` | `NOT_RUN` | Refused: `Failed to build quantized model: Operation 'load_qwen4exp_gguf' not supported: missing required tensor per_layer_token_embd.weight` (tensor is in shard 2). ([aprender#9100](https://github.com/paiml/aprender/issues/9100)) |
| 7 | `apr finetune --plan --method qlora --model-size 35B --vram 128` | `UD-Q4_K_M` shard 1 | `0` | `SUPPORTED` | Succeeded (`rank=256`, `alpha=64.0`, `419.4M` trainable, `35.12 GB` total, fits in `128.0 GB` VRAM) |
| 8a | `apr quantize --plan --scheme q4k` | `UD-Q4_K_M` & `Q8_0` shard 1 | `0` | `SUPPORTED (BUG)` | Exits `0` but reports `7.11x` (`3.10 GiB` / `5.01 GiB`) via silent F32 `4.5/32.0` fallback in `quantize.rs:99-106`. ([aprender#9098](https://github.com/paiml/aprender/issues/9098)) |
| 8b | `apr quantize --scheme q4k -o ...` | `Q8_0` shard 1 | `124` (30s probe) | `PROBE_TIMEOUT` | Entered full-load quantization (`◉ Quantizing`) on 35.61 GiB shard 1; requires extended timeout in Part 2(i) to determine completion vs multi-shard refusal |
| 9 | `apr bench --no-gpu` (and default GPU) | `UD-Q4_K_M` shard 1 | `5` (CPU) / `124` (30s GPU) | `NOT_RUN` | CPU fails fast (`rc=5`): `Failed to create MoE model: Operation 'load_qwen4exp_gguf' not supported: missing required tensor per_layer_token_embd.weight`. ([aprender#9100](https://github.com/paiml/aprender/issues/9100)) |

## Implications for Part 2 (`Q4BE-005`)

1. **Supported live `gx10-a5b5` runs** (executed with `systemd-run --user --scope` `memory.peak`, 1 Hz `/proc/<pid>/smaps_rollup`, host `MemAvailable`, and `PIPESTATUS[0]`):
   - `apr inspect --json` on both `UD-Q4_K_M` and `Q8_0` shards (full metadata + timing + UMA memory peak)
   - `apr tensors --json` on `UD-Q4_K_M` and `Q8_0` shards (full tensor inventory + timing + UMA memory peak)
   - `apr finetune --plan` (and probe of `apr finetune` non-plan on `qlora-tiny.jsonl`)
   - `apr quantize` on `Q8_0` shard 1 with extended timeout (or honest `NOT_RUN` receipt if single-shard/timeout/unsupported)
2. **Honest `NOT_RUN` receipts** (never faked, never silently substituted):
   - CUDA `apr run --gpu` -> `NOT_RUN` (`rc=8`, [aprender#8079](https://github.com/paiml/aprender/issues/8079))
   - CPU `apr run --no-gpu` (5-prompt smoke, throughput, `--logprobs` parity) -> `NOT_RUN` (`rc=5`, [aprender#9099](https://github.com/paiml/aprender/issues/9099))
   - `apr eval`, `apr serve run`, `apr bench` on 2-shard split `Qwen4-35B-A3B` -> `NOT_RUN` (`rc=5`/`rc=6`, [aprender#9100](https://github.com/paiml/aprender/issues/9100))
