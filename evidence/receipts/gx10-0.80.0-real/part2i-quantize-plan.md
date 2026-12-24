---
verdict: PASS
exit_code: 0
device: cpu (gb10-host UMA, planner defect #9098)
apr_bin: <HOME-DIR>/.cargo/bin/apr
apr_bin_sha256: 7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
apr_version: apr 0.80.0 (0c936fc7e)
host: gb10-host
issue_url: https://github.com/paiml/aprender/issues/9098
---

# Part 2(i-1): `apr quantize --plan` Estimator Defect (`rc=0`, `#9098`)

- **Commands**: `apr quantize "$Q4" --plan --scheme q4k` and `apr quantize "$Q8" --plan --scheme q4k`
- **Exit Code**: `0` (`verdict: PASS` on exit status, with tracked estimator bug [paiml/aprender#9098](https://github.com/paiml/aprender/issues/9098))
- **Defect**: `estimate_sizes` (`crates/apr-cli/src/commands/quantize.rs:99-106`) silently falls back to `estimate_memory` (`quantize.rs:62-74`), assuming F32 input (`32.0 / 4.5 = 7.111x`) and falsely estimating `3.10 GiB` on `UD-Q4_K_M` shard 1 (`22.04 GiB`) and `5.01 GiB` on `Q8_0` shard 1 (`35.61 GiB`).
