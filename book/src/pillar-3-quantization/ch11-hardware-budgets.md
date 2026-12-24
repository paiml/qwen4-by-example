# Chapter 11: Hardware Budgets (`16 GB` Laptop vs `24 GB` GPU vs `128 GB` GB10 UMA)

## What it shows

Deploying a `35.9B`-parameter sparse MoE model safely requires honest memory budgeting against **usable** physical RAM rather than marketing sticker numbers. A common trap on unified memory (UMA) accelerators like `NVIDIA GB10` is budgeting against the nominal `128 GiB` hardware specification while ignoring kernel reservations, display-server allocations, and full-load anonymous RSS amplification.

On the GB10 box, the committed `/proc/meminfo` snapshot (`evidence/receipts/gx10-0.80.0-real/raw/meminfo-before.txt`) and atomic 1 Hz `smaps_rollup` logs (`raw/*.stats`, `raw/*.smaps`, `0` violations of `anon_kb <= rss_kb` across `333` samples) establish ground truth:

- **Nominal hardware UMA**: `128 GiB`
- **Actual kernel `MemTotal`**: `125,442,992 kB` (`119.63 GiB`) — `8.37 GiB` below nominal before any user process starts.
- **Baseline snapshot before runs (`raw/meminfo-before.txt`)**: `MemAvailable = 110,084,160 kB` (`104.98 GiB`), `Buffers = 9,136,816 kB` (`8.71 GiB`), `Cached = 28,833,448 kB` (`27.50 GiB`).
- **Live measured RSS amplification, measured with `apr 0.80.0` (`scripts/gx10-measure.sh`)**:
  - `apr inspect "$Q4" --json` (`22.04 GiB` shard 1): peaked at **`43.91 GiB` RSS / `43.89 GiB` anonymous** (`min_mem_avail = 37.97 GiB`, `raw/inspect-ud-q4km.stats`).
  - `apr tensors "$Q4" --limit 20 --json` (`22.04 GiB` shard 1): peaked at **`41.52 GiB` RSS / `41.52 GiB` anonymous** (`min_mem_avail = 27.08 GiB`, `raw/tensors-ud-q4km.stats`).
  - `apr quantize "$Q8" --scheme q4k` (`35.61 GiB` shard 1, 180s truncated timeout): reached **`>= 19.46 GiB` RSS / anonymous** as a **lower bound from a truncated run** (`min_mem_avail = 48.59 GiB`, `raw/quantize-exec-q8.stats`).

Note the deliberate contrast between Track A and Track B: `examples/ch11_hardware_budgets.rs` exercises the library's static `check_memory_budget` helper (`src/lib.rs`) against the nominal `128 GiB`, `8 GiB`, and `4 GiB` fixture tiers (reporting `headroom_gib=91` on `128 GiB`), whereas Track B on the GB10 box accounts for both the `119.63 GiB` usable `MemTotal` ceiling and the ~`2x` anonymous RSS amplification measured with `apr 0.80.0`. Constrained `16 GB` laptops or `24 GB` discrete GPUs cannot hold the full `33 GB` `UD-Q4_K_M` or `56 GB` `Q8_0` weights in RAM and must use Track A zero-weight fixtures.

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

Live GB10-box `systemd-run` + atomic 1 Hz `smaps_rollup` memory receipts and raw logs are committed in `evidence/receipts/gx10-0.80.0-real/part2a-inspect-tensors-uma.md`, `part2i-quantize-exec-q8.md`, and `raw/`.

## Failure mode

- Requesting a `UD-Q4_K_M` (`33 GB`) or `Q8_0` (`56 GB`) allocation on a constrained tier (`8 GiB` or `4 GiB` in `ch11_hardware_budgets.rs`, or any `16 GiB` / `24 GiB` host) fails closed with **`BUDGET-EXCEEDED`** (`src/lib.rs`) rather than triggering an OS OOM kill.
- Using `nvidia-smi --query-gpu=memory.total,memory.used` on `NVIDIA GB10` UMA returns `[N/A]`; measuring memory without `scripts/gx10-measure.sh` (`systemd-run --user --scope` + atomic single-read `/proc/<pid>/smaps_rollup` + `/proc/meminfo` `MemAvailable`) produces blind or cache-confounded numbers.

## What this does NOT prove

This chapter proves static tier refusal math (`BUDGET-EXCEEDED` in `src/lib.rs`) on nominal `128 / 8 / 4 GiB` fixture tiers and commits auditable GB10-box UMA memory peaks for `apr inspect` (`43.91 GiB`) and `apr tensors` (`41.52 GiB`) plus a truncated-run lower bound (`>= 19.46 GiB`) for `apr quantize`. It does **not** prove peak UMA memory during live 2-shard 35B token generation or multi-turn long-context KV cache expansion (`FAIL`, measured with `apr 0.80.0`, due to [paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079) and [paiml/aprender#9099](https://github.com/paiml/aprender/issues/9099)).
