# Hardware Receipt Bundle: `gx10-a5b5` Real Execution (`apr 0.80.0`)

```text
host=gx10-a5b5
apr=apr 0.80.0 (0c936fc7e)
apr_bin=/home/noah/.cargo/bin/apr
apr_bin_sha256=7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
mem_total_kb=125442992
mem_total_gib=119.63
```

## Scope & Honesty Policy

Every receipt in this directory was executed on `gx10-a5b5` (`Linux 6.17.0-1014-nvidia aarch64`, `NVIDIA GB10`, driver `590.48.01`, `119.63 GiB` usable `MemTotal` UMA vs `128 GiB` nominal) using the pinned binary `/home/noah/.cargo/bin/apr` (`apr 0.80.0 (0c936fc7e)`).

- Verbs supported at `apr 0.80.0` record `verdict: PASS` with verbatim outputs, exit codes (`rc=$?` / `PIPESTATUS[0]`), and resource measurements.
- Verbs refused or failing for 2-shard `qwen4exp` at `apr 0.80.0` record `verdict: FAIL` (for executed non-zero exits) or `verdict: TIMEOUT` (for `exit_code: 124`) with exact exit code, verbatim output in `raw/`, and the tracked `paiml/aprender` issue URL (`#8079`, `#9098`, `#9099`, `#9100`).
- Every file in this directory is listed and SHA-256 verified in `SHA256SUMS` (enforced by `scripts/ci-check-receipts.sh`).
