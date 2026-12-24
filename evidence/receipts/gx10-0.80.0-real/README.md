# Hardware Receipt Bundle: `gb10-host` Real Execution (`apr 0.80.0`)

```text
host=gb10-host
apr=apr 0.80.0 (0c936fc7e)
apr_bin=<HOME-DIR>/.cargo/bin/apr
apr_bin_sha256=7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1
mem_total_kb=125442992
mem_total_gib=119.63
```

## Scope & Honesty Policy

Every receipt in this directory was executed on `gb10-host` (`Linux 6.17.0-1014-nvidia aarch64`, `NVIDIA GB10`, driver `590.48.01`, `119.63 GiB` usable `MemTotal` UMA vs `128 GiB` nominal) using the pinned binary `<HOME-DIR>/.cargo/bin/apr` (`apr 0.80.0 (0c936fc7e)`).

- Verbs supported at `apr 0.80.0` record `verdict: PASS` with verbatim outputs, exit codes (`rc=$?` / `PIPESTATUS[0]`), and resource measurements.
- Verbs refused or failing for 2-shard `qwen4exp` at `apr 0.80.0` record `verdict: FAIL` (for executed non-zero exits) or `verdict: TIMEOUT` (for `exit_code: 124`) with exact exit code, verbatim output in `raw/`, and the tracked `paiml/aprender` issue URL (`#8079`, `#9098`, `#9099`, `#9100`).
- Every file in this directory is listed and SHA-256 verified in `SHA256SUMS` (enforced by `scripts/ci-check-receipts.sh`).

**Redacted** (2026-12-24): the machine name reads `gb10-host` and the home folder reads `<HOME-DIR>`, both of the same byte length as the words they replace. `SHA256SUMS` was recomputed. No measured value changed.
