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

## Host Memory Envelope (`/proc/meminfo`)

- `MemTotal`: `125,442,992 kB` (`119.63 GiB` usable vs `128 GiB` nominal GB10 UMA)
- `MemAvailable` (baseline before run): `108,660,900 kB` (`103.63 GiB`)
- Measurement harness: `systemd-run --user --scope -p MemoryAccounting=yes` + 1 Hz `/proc/<pid>/smaps_rollup` (`Rss`, `Anonymous`) + host `MemAvailable`.

## Measured Results (`UD-Q4_K_M` Shard 1, 22.04 GiB)

| Command | Exit Code | Wall Time | Peak `smaps_rollup` RSS | Peak Anonymous RSS | Min Host `MemAvailable` | Samples (1 Hz) | Output Bytes |
|---|---:|---:|---:|---:|---:|---:|---:|
| `apr inspect "$Q4" --json` | `0` | `89.75 s` (`89,753 ms`) | `43.17 GiB` (`45,271,868 kB`) | `43.27 GiB` (`45,368,556 kB`) | `67.88 GiB` (`71,179,680 kB`) | `72` | `14,924 B` |
| `apr tensors "$Q4" --limit 20 --json` | `0` | `86.99 s` (`86,988 ms`) | `42.83 GiB` (`44,907,748 kB`) | `43.64 GiB` (`45,758,920 kB`) | `65.10 GiB` (`68,257,048 kB`) | `71` | `3,210 B` |

## Key Systems Observation

Both `apr inspect` and `apr tensors` at `apr 0.80.0` materialize ~`43.2–43.6 GiB` of anonymous RSS (roughly `2x` the `22.04 GiB` shard-1 file size) and take `87–90 s` on `gx10-a5b5`. On `gx10-a5b5` (`119.63 GiB` usable `MemTotal`), `65–68 GiB` of `MemAvailable` headroom remained throughout both runs.

## Verbatim `apr tensors --limit 20 --json` Excerpt

```json
{
  "file": "/home/noah/models/qwen4-35b-a3b/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf",
  "format_version": "GGUF v3",
  "tensor_count": 911,
  "total_size_bytes": 23653322240,
  "tensors": [
    {
      "name": "blk.0.ffn_gate_inp.weight",
      "shape": [2048, 256],
      "dtype": "F32",
      "size_bytes": 2097152
    },
    {
      "name": "blk.0.ffn_gate_inp_shexp.weight",
      "shape": [2048],
      "dtype": "F32",
      "size_bytes": 8192
    },
    {
      "name": "blk.0.hc_attn_down_inject.weight",
      "shape": [8192, 260],
      "dtype": "Q8_0"
    }
  ]
}
```
