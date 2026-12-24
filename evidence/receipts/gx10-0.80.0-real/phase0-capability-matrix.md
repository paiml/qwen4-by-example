---
verdict: PASS
exit_code: 0
device: gb10-host (119.63 GiB usable UMA)
apr_bin: <HOME-DIR>/.cargo/bin/apr
apr_bin_sha256: 7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
apr_version: apr 0.80.0 (0c936fc7e)
host: gb10-host
---

# Phase 0 Capability Matrix (`gb10-host`, `apr 0.80.0`)

All 8 `apr 0.80.0 (0c936fc7e)` verbs (9 probe rows including `--logprobs`) were probed directly on `gb10-host` against the staged 2-shard `Qwen4-35B-A3B` GGUF files (`UD-Q4_K_M` and `Q8_0`). Verdicts use the closed enum `PASS` (`rc=0`), `FAIL` (`rc!=0`), and `TIMEOUT` (`rc=124`).

| # | Verb & Mode | Shard | Exit Code | Verdict | Observed Outcome / Tracked Issue |
|---|---|---|---:|---|---|
| 1 | `apr inspect --json` | `UD-Q4_K_M` shard 1 | `0` | `PASS` | Succeeded in `83.33 s` (`43.91 GiB` peak RSS, `43.89 GiB` peak anon, `raw/inspect-ud-q4km.stats`) |
| 2 | `apr tensors --limit 20 --json` | `UD-Q4_K_M` shard 1 | `0` | `PASS` | Succeeded in `112.52 s` (`41.52 GiB` peak RSS, `41.52 GiB` peak anon, `911` tensors, `raw/tensors-ud-q4km.stats`) |
| 3a | `apr run --gpu` | `UD-Q4_K_M` shard 1 | `8` | `FAIL` | Refused: `No CUDA forward for architecture 'qwen4exp' yet (#8079)` ([aprender#8079](https://github.com/paiml/aprender/issues/8079)) |
| 3b | `apr run --no-gpu` | `UD-Q4_K_M` & `Q8_0` shard 1 | `5` | `FAIL` | Refused on both quants: `Qwen4 CPU load failed: missing qwen4exp.ple.seed` ([aprender#9099](https://github.com/paiml/aprender/issues/9099)) |
| 4 | `apr run --no-gpu --logprobs 10 --json` | `UD-Q4_K_M` shard 1 | `5` | `FAIL` | Blocked by same `missing qwen4exp.ple.seed` error (`--logprobs` also caps at `K<=20`) ([aprender#9099](https://github.com/paiml/aprender/issues/9099)) |
| 5 | `apr eval --device cpu` | `UD-Q4_K_M` shard 1 | `5` | `FAIL` | Refused: `Operation 'load_qwen4exp_gguf' not supported: missing required tensor per_layer_token_embd.weight` ([aprender#9100](https://github.com/paiml/aprender/issues/9100)) |
| 6 | `apr serve run` (`--gpu` & `--no-gpu`) | `UD-Q4_K_M` shard 1 | `6` | `FAIL` | Refused: `Failed to build quantized model: ... missing required tensor per_layer_token_embd.weight` ([aprender#9100](https://github.com/paiml/aprender/issues/9100)) |
| 7a | `apr finetune --plan --method qlora --model-size 35B --vram 128` | `UD-Q4_K_M` shard 1 | `0` | `PASS` | Static planner arithmetic (`1.03 s`, `3.14 MiB` RSS, `rank=256`, `35.12 GB` planned) |
| 7b | `apr finetune --method qlora --data qlora-tiny.jsonl` | `UD-Q4_K_M` shard 1 | `124` | `TIMEOUT` | Killed at `60 s` budget (`60.93 s` wall, `>= 19.45 GiB` truncated RSS, `raw/finetune-exec.stats`) |
| 8a | `apr quantize --plan --scheme q4k` | `UD-Q4_K_M` & `Q8_0` shard 1 | `0` | `PASS` | Exits `0` but reports invalid `7.11x` F32 fallback ([aprender#9098](https://github.com/paiml/aprender/issues/9098)) |
| 8b | `apr quantize --scheme q4k -o ...` | `Q8_0` shard 1 | `124` | `TIMEOUT` | Killed at `180 s` (`183.34 s` wall, `19.46 GiB` truncated-run RSS lower bound, `raw/quantize-exec-q8.stats`) |
| 9 | `apr bench --no-gpu` | `UD-Q4_K_M` shard 1 | `5` | `FAIL` | Refused: `Failed to create MoE model: ... missing required tensor per_layer_token_embd.weight` ([aprender#9100](https://github.com/paiml/aprender/issues/9100)) |
