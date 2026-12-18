---
verdict: PASS
exit_code: 0
device: cpu (gx10-a5b5 UMA)
apr_bin: /home/noah/.cargo/bin/apr
apr_bin_sha256: 7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
apr_version: apr 0.80.0 (0c936fc7e)
host: gx10-a5b5
---

# Part 2(a): Live `apr inspect` & `apr tensors` UMA Memory Profile (`gx10-a5b5`)

## Host Memory Envelope (`raw/meminfo-before.txt`)

- `MemTotal`: `125,442,992 kB` (`119.63 GiB` usable vs `128 GiB` nominal GB10 UMA)
- `MemFree`: `52,661,180 kB` (`50.22 GiB`)
- `MemAvailable`: `110,084,160 kB` (`104.98 GiB`)
- `Buffers`: `9,136,816 kB` (`8.71 GiB`), `Cached`: `28,833,448 kB` (`27.50 GiB`)
- Measurement harness: `scripts/gx10-measure.sh` (`systemd-run --user --scope -p MemoryAccounting=yes` + atomic single-read 1 Hz `/proc/<pid>/smaps_rollup` guaranteeing `Anonymous <= Rss` in every sample + `/proc/uptime` monotonic timer). Raw logs committed in `raw/`.

## Measured Results (`UD-Q4_K_M` Shard 1, 22.04 GiB)

| Command | Exit Code | Wall Time | Peak `smaps_rollup` RSS | Peak Anonymous RSS | Min Host `MemAvailable` | Samples (1 Hz) | Raw Receipt |
|---|---:|---:|---:|---:|---:|---:|---|
| `apr inspect "$Q4" --json` | `0` | `83.33 s` (`83,330 ms`) | `43.91 GiB` (`46,039,036 kB`) | `43.89 GiB` (`46,026,536 kB`) | `37.97 GiB` (`39,815,384 kB`) | `75` | `raw/inspect-ud-q4km.stats` |
| `apr tensors "$Q4" --limit 20 --json` | `0` | `112.52 s` (`112,520 ms`) | `41.52 GiB` (`43,537,316 kB`) | `41.52 GiB` (`43,535,864 kB`) | `27.08 GiB` (`28,390,768 kB`) | `97` | `raw/tensors-ud-q4km.stats` |

## Key Systems Observation

Both `apr inspect` and `apr tensors` at `apr 0.80.0` materialize ~`41.5–43.9 GiB` of anonymous RSS (roughly `2x` the `22.04 GiB` shard-1 file size) and take `83–113 s` on `gx10-a5b5`. Every sample in `raw/inspect-ud-q4km.smaps` and `raw/tensors-ud-q4km.smaps` satisfies `anon_kb <= rss_kb` (`0` violations across `333` total raw samples).
