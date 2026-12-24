# Hardware Receipt Bundle: `gb10-host` (`apr 0.80.0`)

- **Host**: `gb10-host` (`Linux 6.17.0-1014-nvidia aarch64`, `NVIDIA GB10`, driver `590.48.01`, `119.63 GiB` usable `MemTotal` / `125,442,992 kB` vs `128 GiB` nominal UMA)
- **CLI Binary**: `apr 0.80.0 (0c936fc7e)` (`apr_bin=<HOME-DIR>/.cargo/bin/apr`, `sha256=7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1`)
- **Model**: `Qwen4-35B-A3B` (`general.architecture = qwen4exp`, `general.license = apache-2.0`, `qwen4exp.context_length = 1048576`, `total_params = 35,896,231,808`)
- **Staged Shards (on the GB10 box only, not committed to git)**:
  - `Q8_0`: 2 shards (`36G` + `21G` = `56G` total)
  - `UD-Q4_K_M`: 2 shards (`23G` + `11G` = `33G` total)

## Oracle Reference Provenance (`oracle-0a59041a37/`)

- **Tool & Commit**: Custom `llama-qwen4-oracle` harness built locally on `gb10-host` from `llama.cpp@0a59041a37` (143 commits ahead of upstream `74e7f44650`).
- **Inputs**: Both 2-shard staged sets (`Q8_0` and `UD-Q4_K_M`) evaluated at prompt lengths `tok32`, `tok512`, and `tok2048` (`prompt_source.txt` on the GB10 box).
- **Artifacts**:
  - Full-vocabulary `last_logits.f32` (`993,280 bytes = 248,320 × f32`) reside **only on `gb10-host`** under `<HOME-DIR>/models/qwen4-35b-a3b/oracle-0a59041a37/{q8_0,ud-q4km}/tok{32,512,2048}/last_logits.f32`; their SHA-256 digests are committed in `oracle-0a59041a37/logits-sha256.txt`.
  - Committed `top10_logits_*.tsv` files record only the top-10 logits for inspection and are **never** used to compute full-vocab cosine similarity.

## Known Defect Receipt: `quantize-plan-ud-q4km.txt` ([paiml/aprender#9098](https://github.com/paiml/aprender/issues/9098))

`quantize-plan-ud-q4km.txt` is preserved verbatim and immutable. Its `Estimated output: 3.10 GiB` / `Reduction: 7.11x` output is a known `apr 0.80.0` estimator defect: `estimate_sizes` (`crates/apr-cli/src/commands/quantize.rs:99-106`) silently falls back to `estimate_memory` (`quantize.rs:62-74`), which assumes an unquantized F32 input (`32.0 / 4.5 = 7.111x`) even on an already-quantized `UD-Q4_K_M` split shard. Do **not** cite `3.10 GiB / 7.11x` as a valid compression plan.

## Provenance Disclaimer

Binary GGUF weight shards and full `.f32` logit dumps reside **only on `gb10-host`** and are not committed to this repository. Every file listed in `SHA256SUMS` is a verbatim CLI output from the GB10 box or P0-A oracle reference export (`oracle-0a59041a37/`) verified by `scripts/ci-check-receipts.sh` (which also enforces byte-for-byte immutability of all non-README data files against `origin/main`, apart from the redactions listed in `../REDACTIONS`).

**Redacted** (2026-12-24): the machine reads `gb10-host`, the home folder `<HOME-DIR>`, the user `user`, the model store `<network-models>`. The digests are in `../REDACTIONS` and `SHA256SUMS`. No measured value changed.
