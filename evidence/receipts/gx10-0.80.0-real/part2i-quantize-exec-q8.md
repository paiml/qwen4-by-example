---
verdict: TIMEOUT
exit_code: 124
device: cpu (gb10-host UMA)
apr_bin: <HOME-DIR>/.cargo/bin/apr
apr_bin_sha256: 7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
apr_version: apr 0.80.0 (0c936fc7e)
host: gb10-host
---

# Part 2(i-2): Live `apr quantize` (`Q8_0 -> Q4K`, 180s Budget) (`TIMEOUT`, `rc=124`)

- **Command**: `<HOME-DIR>/.cargo/bin/apr quantize "$Q8" --scheme q4k -o <HOME-DIR>/.cache/q4be-raw-v2/q8-to-q4k.apr`
- **Exit Code**: `124` (`verdict: TIMEOUT`, `183.34 s` / `183,340 ms` under 180s timeout; partial output deleted)
- **Measured Truncated-Run UMA Lower Bounds (`raw/quantize-exec-q8.stats`, `160` samples at 1 Hz)**:
  - Observed `smaps_rollup` RSS lower bound: `19.46 GiB` (`20,408,892 kB`)
  - Observed Anonymous RSS lower bound: `19.46 GiB` (`20,407,312 kB`)
  - Min Host `MemAvailable`: `48.59 GiB` (`50,945,512 kB`)
- **Honest Interpretation**: Because the process was killed at `180 s` while still in `◉ Quantizing`, `19.46 GiB` is a **lower bound from a truncated run**, not a completed peak, and conversion did not complete within the 180s smoke budget.
