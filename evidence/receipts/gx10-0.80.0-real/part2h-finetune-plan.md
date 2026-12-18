---
verdict: PASS
exit_code: 0
device: cpu (gx10-a5b5 UMA, static planner arithmetic)
apr_bin: /home/noah/.cargo/bin/apr
apr_bin_sha256: 7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
apr_version: apr 0.80.0 (0c936fc7e)
host: gx10-a5b5
---

# Part 2(h-1): `apr finetune --plan` QLoRA Static Planner (`rc=0`)

- **Command**: `/home/noah/.cargo/bin/apr finetune "$Q4" --plan --method qlora --model-size 35B --vram 128`
- **Exit Code**: `0` (`verdict: PASS` — static planner arithmetic from CLI flags, does not load 35B weights)
- **Measured Process Stats (`raw/finetune-plan.stats`)**:
  - Wall Time: `1.03 s` (`1,030 ms`)
  - Peak `smaps_rollup` RSS: `3.14 MiB` (`3,220 kB`), Peak Anonymous RSS: `1.03 MiB` (`1,052 kB`), `samples = 1`
  - Min Host `MemAvailable`: `68.00 GiB` (`71,304,968 kB`)
- **Planner Output Summary**:
  - `Method`: `QLoRA`, `Rank`: `256`, `Alpha`: `64.0`, `Trainable params`: `419.4M (1.20%)`
  - `Memory required`: `35.12 GB` (`32.71 GiB`) against the nominal `--vram 128` (`128.0 GB` = `119.21 GiB`, ~`27.4%` of `128.0 GB` / `27.3%` of `119.63 GiB` usable `MemTotal`).
