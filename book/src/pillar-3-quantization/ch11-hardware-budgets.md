# Chapter 11: Hardware Budgets (`16 GB` Laptop vs `24 GB` GPU vs `128 GB` `gx10` UMA)

## What it shows

Deploying a `35.9B`-parameter sparse MoE model safely requires honest memory budgeting against **usable** physical RAM rather than marketing sticker numbers. A common trap on unified memory (UMA) accelerators like `NVIDIA GB10` (`gx10-a5b5`) is budgeting against the nominal `128 GiB` hardware specification while ignoring kernel reservations, display-server allocations, and full-load anonymous RSS amplification.

On `gx10-a5b5`, `/proc/meminfo` reports exact ground-truth memory availability (`evidence/receipts/gx10-0.80.0-real/part2a-inspect-tensors-uma.md`):

- **Nominal hardware UMA**: `128 GiB`
- **Actual kernel `MemTotal`**: `125,442,992 kB` (`119.63 GiB`) — `8.37 GiB` below nominal before any user process starts.
- **Baseline `MemAvailable` before runs**: `108,660,900 kB` (`103.63 GiB`), with `Buffers = 9,105,100 kB` and `Cached = 16,582,812 kB`.
- **Live measured anonymous RSS amplification at `apr 0.80.0`**:
  - `apr inspect "$Q4" --json` (`22.04 GiB` shard 1): peaked at **`43.27 GiB` anonymous RSS** (`min_mem_avail = 67.88 GiB`).
  - `apr tensors "$Q4" --limit 20 --json` (`22.04 GiB` shard 1): peaked at **`43.64 GiB` anonymous RSS** (`min_mem_avail = 65.10 GiB`).
  - `apr quantize "$Q8" --scheme q4k` (`35.61 GiB` shard 1, 180s probe): peaked at **`68.69 GiB` anonymous RSS** (`min_mem_avail = 42.58 GiB`).

Because `apr 0.80.0` allocates roughly `2x` shard size into anonymous RAM during full-load GGUF inspection and quantization, a `16 GB` laptop or a `24 GB` discrete GPU cannot load the full `33 GB` `UD-Q4_K_M` or `56 GB` `Q8_0` 35B weights in RAM and must use Track A zero-weight fixtures (`examples/ch*.rs`). Track A (`examples/ch11_hardware_budgets.rs`) encodes these tier checks deterministically via `qwen4_by_example::check_memory_budget`.

## Command

Run the Track A hardware budget verification offline:

```bash
cargo run --locked --offline --example ch11_hardware_budgets
```

Verified Rust source included from `examples/ch11_hardware_budgets.rs`:

```rust
{{#include ../../../examples/ch11_hardware_budgets.rs:hardware_budgets}}
```

## Real output

Track A golden output (`tests/golden/ch11.stdout`):

```text
{{#include ../../../tests/golden/ch11.stdout}}
```

Live `gx10-a5b5` `systemd-run` + 1 Hz `smaps_rollup` memory receipts are committed in `evidence/receipts/gx10-0.80.0-real/part2a-inspect-tensors-uma.md` and `evidence/receipts/gx10-0.80.0-real/measured-summary-table.md`.

## Failure mode

- Requesting a `UD-Q4_K_M` (`33 GB`) or `Q8_0` (`56 GB`) allocation on a `16 GB` laptop or `24 GB` discrete GPU tier fails closed with `QWEN4-MEM-REFUSED` rather than triggering an OS OOM kill.
- Using `nvidia-smi --query-gpu=memory.total,memory.used` on `NVIDIA GB10` UMA returns `[N/A]`; measuring memory without `systemd-run --user --scope` + `/proc/<pid>/smaps_rollup` + `/proc/meminfo` `MemAvailable` produces blind or cache-confounded numbers.

## What this does NOT prove

This chapter proves static tier refusal math (`src/lib.rs`) and live `gx10-a5b5` UMA memory peaks for `apr inspect`, `apr tensors`, and `apr quantize` on single shards (`43.27–68.69 GiB` anon RSS against `119.63 GiB` `MemTotal`). It does **not** prove peak UMA memory during live 2-shard 35B token generation or multi-turn long-context KV cache expansion (`NOT_RUN` at `apr 0.80.0` due to [paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079) and [paiml/aprender#9099](https://github.com/paiml/aprender/issues/9099)).
