# Hardware Receipt Bundle: `gx10-a5b5` (`apr 0.80.0`)

- **Host**: `gx10-a5b5` (`Linux 6.17.0-1014-nvidia aarch64`, `NVIDIA GB10`, driver `590.48.01`, 128 GB UMA)
- **CLI Binary**: `apr 0.80.0 (0c936fc7e)`
- **Model**: `Qwen4-35B-A3B` (`general.architecture = qwen4exp`, `general.license = apache-2.0`, `total_params = 35,896,231,808`)
- **Staged Shards (on `gx10` only, not committed to git)**:
  - `Q8_0`: 2 shards (`36G` + `21G` = `56G` total)
  - `UD-Q4_K_M`: 2 shards (`23G` + `11G` = `33G` total)

## Provenance Disclaimer

Binary GGUF weight shards and full `.f32` logit dumps reside **only on `gx10-a5b5`** and are not committed to this repository. Every file listed in `SHA256SUMS` is a verbatim `gx10`-captured CLI output or P0-A oracle reference export (`oracle-0a59041a37/`) verified by `scripts/ci-check-receipts.sh`.
