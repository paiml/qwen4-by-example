---
schema_version: "1.0"
kind: readme
entrypoints:
  - "https://paiml.github.io/qwen4-by-example/"
  - "contracts/qwen4-by-example-readme-v1.yaml"
  - "contracts/qwen4-by-example-v1.yaml"
  - "book/src/SUMMARY.md"
---

# Qwen4 by Example

![Qwen4 by Example — Sovereign Rust Workflows with aprender](book/src/assets/hero.png)

Falsifiable, runnable `mdBook` handbook for running, verifying, quantizing, fine-tuning, and operating **Qwen4-35B-A3B** (hybrid `GDN` + `QSA` + `4-Stream HC` + `PLE` + `256/Top-8 MoE`) with [`paiml/aprender`](https://github.com/paiml/aprender) (the version in [`APR_VERSION`](APR_VERSION)).

- **Live Handbook**: [https://paiml.github.io/qwen4-by-example/](https://paiml.github.io/qwen4-by-example/)
- **Install**: `cargo install aprender --version "$(cat APR_VERSION)"`
- **Receipts measured with**: `apr 0.80.0 (0c936fc7e)` (provenance receipt `evidence/receipts/gx10-0.80.0-real/phase0-capability-matrix.md`, `sha256=6fe2e546cb1fb8e07bc133578a4fb8b0185d4c9fa505ce6c1546efc5568f3bb2`)

## Measured on a GB10 box (CPU / UMA — CUDA `FAIL` `#8079`)

Host: a GB10 box (`Linux 6.17.0-1014-nvidia aarch64`, `NVIDIA GB10`, `119.63 GiB` usable `MemTotal` / `125,442,992 kB` vs `128 GiB` nominal UMA). All receipts and raw 1 Hz `smaps_rollup` logs verified by `scripts/ci-check-receipts.sh` (`evidence/receipts/gx10-0.80.0-real/SHA256SUMS`) and diffed against `measured-summary-table.md` by `scripts/ci-check-claims.sh`.

<!-- ANCHOR: gx10_measured_table -->
| Verb / Workload | Device | Verdict | Exit Code | Wall Time | Peak / Observed RSS | Min `MemAvailable` | Receipt / Issue |
|---|---|---|---:|---:|---:|---:|---|
| `apr inspect "$Q4" --json` | CPU (GB10 UMA) | `PASS` | `0` | `83.33 s` | `43.91 GiB` (`43.89 GiB` anon) | `37.97 GiB` | `part2a-inspect-tensors-uma.md` |
| `apr tensors "$Q4" --limit 20 --json` | CPU (GB10 UMA) | `PASS` | `0` | `112.52 s` | `41.52 GiB` (`41.52 GiB` anon) | `27.08 GiB` | `part2a-inspect-tensors-uma.md` |
| `apr finetune --plan --method qlora --model-size 35B --vram 128` | CPU (static planner) | `PASS` | `0` | `1.03 s` | `3.14 MiB` (`1.03 MiB` anon) | `68.00 GiB` | `part2h-finetune-plan.md` |
| `apr finetune --method qlora --data qlora-tiny.jsonl` (60s) | CPU (GB10 UMA) | `TIMEOUT` | `124` | `60.93 s` | `>= 19.45 GiB` (truncated) | `94.52 GiB` | `part2h-finetune-exec.md` |
| `apr quantize --plan --scheme q4k` | CPU (planner bug) | `PASS` | `0` | `1.04 s` | `16.84 MiB` (`5.04 MiB` anon) | `113.63 GiB` | [aprender#9098](https://github.com/paiml/aprender/issues/9098) |
| `apr quantize "$Q8" --scheme q4k` (180s) | CPU (GB10 UMA) | `TIMEOUT` | `124` | `183.34 s` | `>= 19.46 GiB` (truncated) | `48.59 GiB` | `part2i-quantize-exec-q8.md` |
| `apr run --gpu` (`UD-Q4_K_M`) | CUDA (`GB10`) | `FAIL` | `8` | `1.07 s` | `16.76 MiB` (`5.03 MiB` anon) | `114.33 GiB` | [aprender#8079](https://github.com/paiml/aprender/issues/8079) |
| `apr run --no-gpu` (`UD-Q4_K_M`, `Q8_0`, `--logprobs`) | CPU (`Qwen4CpuRunner`) | `FAIL` | `5` | `1.07 s` | `59.55 MiB` (`41.96 MiB` anon) | `114.28 GiB` | [aprender#9099](https://github.com/paiml/aprender/issues/9099) |
| `apr eval` (`UD-Q4_K_M` 2-shard) | CPU | `FAIL` | `5` | `68.28 s` | `22.01 GiB` (`5.04 MiB` anon) | `113.35 GiB` | [aprender#9100](https://github.com/paiml/aprender/issues/9100) |
| `apr serve run` (`UD-Q4_K_M` 2-shard) | CPU / CUDA | `FAIL` | `6` | `6.38 s` | `21.96 GiB` (`5.54 MiB` anon) | `114.28 GiB` | [aprender#9100](https://github.com/paiml/aprender/issues/9100) |
| `apr bench --no-gpu` (`UD-Q4_K_M` 2-shard) | CPU | `FAIL` | `5` | `14.45 s` | `44.18 GiB` (`44.17 GiB` anon) | `70.11 GiB` | [aprender#9100](https://github.com/paiml/aprender/issues/9100) |
<!-- ANCHOR_END: gx10_measured_table -->

## Updated Pillar 2 (CLI Verbs) & Pillar 3 (QLoRA) Receipts on a GB10 box (`PRs #9110–#9142`)

Sanitized, full-SHA-256-verified receipts under [`evidence/receipts/gx10-qwen4-20pct-faster/SHA256SUMS`](evidence/receipts/gx10-qwen4-20pct-faster/SHA256SUMS) (Pillar 1 full-model Qwen4-35B-A3B inference / serving remains `NOT_RUN` pending `#8079` GPU runner integration):

| Pillar / Workload | Measured Result (GB10 box, 128 GB) | vs Competitor | Receipt (`SHA-256`) |
|---|---|---|---|
| Pillar 2: `apr inspect` / `apr tensors` (`UD-Q4_K_M` + shard 2 PLE) | `0.04–0.10 s`, `54 MiB` RSS | `377x–754x` faster vs `llama-gguf` (`37.70 s`, `22.06 GiB`) | `q4-verb-01b-02a-gx10-receipt.json` (`efc054b0fdb11dacd1e0cd9390250837f114358ccdfe14e69b28562803695dbf`) |
| Pillar 2: `apr validate` & `apr validate --checksum` | `41–49 ms` / `51.8 MiB` RSS; `1,466.10 MB/s` cold / `20,064.71 MB/s` warm XXH64 | `754x` header, `1.76x` cold / `24.05x` warm vs `llama-gguf-hash` (`834.24 MB/s`) | `q4-verb-02c-gx10-receipt.json` (`3a768d01b31750b4788d343bb0f75908779d705f982bc750d57d55955922c2ff`) |
| Pillar 2: `apr convert --quantize q4k` (`Qwen3-0.6B-BF16`, `/dev/shm`) | `590.57–803.38 MB/s` (`620.44 MB/s` median) | `1.953x` min/max interleaved (`1.607x` vs isolated best `llama-quantize -t 16`) | `q4-verb-03-quantize-gx10-receipt.json` (`38e74ea29fbe2d9eaa9047a64a4c62670d2d7552c8bf1fc8ee9dcbc7f017e92c`) |
| Pillar 3: `Qwen4QloraTensorCoreLayer` (`M=512, N=2048, K=2048, r=16`, 50 steps) | `2,056.68 steps/s` median (`1,992.35` min), `37.03 MB` VRAM, `loss 0.966 -> 0.444` | `1.540x` min/max (`1.668x` median, `2.96x` lower VRAM) vs `PyTorch + bitsandbytes` | `q4-qlora-head2head-v2-gx10.json` (`58b7a6ecd6e904293b6fb5b571661189a08b6510fdcc06b0298e245976534b9f`) |
| Pillar 3: Competitor Baseline (`PyTorch 2.12.1 + bitsandbytes 0.49.2`) | `1,233.27 steps/s` median (`1,294.10` max), `109.71 MB` VRAM | Reference baseline | `q4-qlora-competitor-baseline-gx10.json` (`ea72e21dd08152513b5b1c8d38f901c547ef5b764ee71acb5eafcd9e7466a6ee`) |
| GB10 `sm_121a` PTX Kernel Parity | `62/62` PTX kernels PASS on `NVIDIA GB10` | Reference CPU parity | `q4-gb10-ptx-parity-receipt.json` (`09c5d2d6d29a1cc002efcb9d67156464a9357ca0abbeebb81996823776fb3376`) |
| Pillar 1 (Prefill TTFT Kernel): `C=64` `Qwen4ChunkedGdnPrefillKernel` (`#9121`) + cuBLAS FP16 TC (`pp512` / `pp2048` / `pp8192`, excludes on-the-fly weight dequant) | `94.70 ms` / `377.87 ms` / `1,520.80 ms` TTFT (`150.5 MiB` GDN workspace) | `2.565x` / `2.561x` / `2.558x` vs `llama.cpp` `Q8_0` (`2.202x` / `2.222x` / `2.214x` vs `UD-Q4_K_M`; `+148 ms` Q8_0 dequant bound -> `1.84x` at `pp2048`, `2.34x` at `pp8192`) | `q4-inference-head2head-gx10.json` (`59c01185312f765c311b806cadff5ee8454b35023ea0184ea5af7bde98614673`) |

## Embedded WASM SIMD128 Qwen & Qwen4 GDN Receipts (`wasm32-unknown-unknown`, `+simd128`)

Sanitized, full-SHA-256-verified receipts under [`evidence/receipts/embedded-wasm-simd128/SHA256SUMS`](evidence/receipts/embedded-wasm-simd128/SHA256SUMS) (Node.js v22.13.1 V8 WASM SIMD128, `wasm-opt -O3`, including **LIVE NVIDIA Jetson Orin Nano Super** `/usr/bin/tegrastats` `VDD_IN` power telemetry):

| Kernel / Workload | Before (Scalar) | After (WASM SIMD128) | Speedup | Receipt (`SHA-256`) |
|---|---|---|---|---|
| `Q4_K×Q8_K` (`fused_q4k_q8k_dot_simd` / `bsums`) | `23.06 ms` / `22.99 ms` | `9.87 ms` / `8.48 ms` (`14.85 GOPS`) | `2.34x` / `2.71x` | `qwen-jetson-wasm-final.json` (`40881a654a158c8fd7d72b240f923c916c2b329a3de0d48bdc7433352dbc29b0`) |
| `Q8_0×Q8_0` LM head (`fused_q8_0_q8_0_parallel_matvec_into`) | `51.41 ms` (`1.30 GB/s`) | `7.39 ms` (`17.03 GOPS`, `9.05 GB/s`, bit-identical) | `6.96x` | `qwen-jetson-wasm-final.json` (`40881a654a158c8fd7d72b240f923c916c2b329a3de0d48bdc7433352dbc29b0`) |
| `Q6_K×f32` / `Q4_K×f32` (`fused_q6k_dot_simd` / `fused_q4k_dot_simd`) | `40.10 ms` / `33.68 ms` | `9.27 ms` / `10.85 ms` (`9.05` / `7.73 GOPS`) | `4.32x` / `3.10x` | `qwen-jetson-wasm-e2e.json` (`d7f8fda0e8db41f2ddcf5fa52ee720c865e18fb6b53cae4db87fad16b5a88957`) |
| E2E 4-Layer Embedded Qwen (`8.31 MB` linear RAM, `136.8 KB` gzip) | `167.90 ms` prefill / `166.24 ms` decode | `47.16 ms` prefill / `47.15 ms` decode (exact `last_token_id=92`) | `3.56x` / `3.53x` | `qwen-jetson-wasm-e2e.json` (`d7f8fda0e8db41f2ddcf5fa52ee720c865e18fb6b53cae4db87fad16b5a88957`) |
| Qwen4-35B-A3B GDN Recurrent Step (`nk=16, dk=128, nv=32, dv=128`, 0 alloc) | `0.5999 ms/step` (`6.99 GB/s`) | `0.1413 ms/step` (`25.97 GOPS`, `29.68 GB/s`, `abs_err=2.1e-8`) | `4.25x` | `qwen4-gdn-wasm-simd128.json` (`15458267c7eefcdb5d9fb708cbb25d7beaa55a6187acd5013017fdbc1436a38b`) |
| Qwen4-35B-A3B 40-Layer HC (`S=4, D=2048`) & QSA Attention | `1.961 ms` / 40 layers | `1.725 ms` / 40 layers (bit-identical checksum, `1.19 MB` RAM) | `1.14x` | `qwen4-hc-wasm-simd128.json` (`52a67c7baf096df495d313c2b0dfe26beb95d567ad65d8869d47332858d25faf`) |
| `Q8_K` / `Q8_0` Act Quant, `bsums`, Zero-Alloc `RMSNorm` (`D=2048 × 400`) | `4.14 ms` / `4.12 ms` / `0.25 ms` / `0.48 ms` | `0.94 ms` / `1.07 ms` / `0.05 ms` / `0.23 ms` (all bit-identical, `-7.6 KB` `.wasm`) | `4.40x` / `3.86x` / `5.04x` / `2.13x` | `qwen-wasm-act-quant-norm.json` (`361923c2d458641e4b4c6e0e4e56b03ac0aa7181a365fc2295ed63e637beea8f`) |
| `Q4_0×Q8_0` / `Q5_K×f32` (`1024×1024 × 40`, full quant zoo) | `30.53 ms` / `47.46 ms` | `5.32 ms` (`15.77 GOPS`, bit-identical) / `11.63 ms` (`7.21 GOPS`) | `5.74x` / `4.08x` | `qwen-wasm-q40-q5k.json` (`a22092f8fa7e35cc63ff39a09afda341fc6cf757da97b56f648dfd688495a5f5`) |
| `RoPE` (`D=64×100k`) / `SwiGLU` (`4096×2k`) / `Softmax` (`4096×2k`) (`#9165`) | `4.84 ms` / `52.26 ms` / `61.20 ms` | `1.40 ms` / `16.03 ms` / `22.22 ms` (`max_abs_err=2.38e-7`, `1.13 MB` RAM) | `3.45x` / `3.26x` / `2.75x` | `qwen-wasm-rope-swiglu-softmax.json` (`f1b0a875bf08e4d626922ba8a82530b7884ceec677f98cc4c67fc9b31afce205`) |
| GQA KV-Cache Attention `c512` / `c2048` / `dot+axpy` (`16H/4KV/128D`, `#9166`) | `20.90 ms` / `45.05 ms` / `23.24 ms` | `6.24 ms` (`13.43 GOPS`) / `15.49 ms` (`10.83 GOPS`) / `4.15 ms` (`max_abs_err=1.66e-8`) | `3.35x` / `2.91x` / `5.59x` | `qwen-wasm-kv-attn.json` (`91b373ce4c19073abfcae5255198d2afc2ec2476e18c50db3337c476781b0dad`) |
| Bookends: `BF16` dot / `BF16->F32` / `F16->F32` / `argmax` (`V=248k`, `#9171`) | `45.67 ms` / `10.05 ms` / `10.37 ms` / `11.43 ms` | `0.93 ms` (`17.71 GOPS`) / `0.81 ms` / `3.89 ms` / `6.90 ms` (all bit-identical) | `49.37x` / `12.35x` / `2.67x` / `1.65x` | `qwen-wasm-bookend-after.json` (`98b9b6ac83599c66fd3613a4c05410f7f2865ebbd3aea2ee701af4952c2f444b`) |
| Full Token-in->Token-out Qwen4 Hybrid E2E (`32` tok, `V=4096`, `ctx=256`, `-O3`/`-Oz`) | `41.70 ms` (`1.30 ms/tok`, `3.31 MB` RAM) | `8.05 ms` (`0.25 ms/tok`, `-O3`) / `8.10 ms` (`0.25 ms/tok`, `-Oz`, `-21.6 KB` `.wasm`) | `5.18x` / `5.15x` | `qwen4-wasm-token-e2e-O3.json` (`88632902e18b22c6b7f0e4afc0ac34bc77982de7996040bb42ad7211712d7446`) |
| **Real ARM64 GB10 (Cortex-X925 NEON)** Qwen4 Hybrid E2E (`-O3`/`-Oz`) | `60.46 ms` (`1.89 ms/tok`, `3.31 MB` RAM) | **`7.24 ms` (`0.23 ms/tok`, `-O3`)** / `16.24 ms` (`0.51 ms/tok`, `-Oz`) | **`8.36x`** / `3.72x` | `gx10-arm64-qwen4-e2e-O3.json` (`e0191422b42f1e349f138c6d0902f7a774704f9e232bc5850c43248d42be4de4`) |
| **Real ARM64 GB10** Bookends (`BF16` dot / `BF16->F32` / `argmax V=248k`) & GQA `c512` | `37.58 ms` / `9.19 ms` / `67.26 ms` / `15.20 ms` | `2.96 ms` / `1.75 ms` / `18.22 ms` / `4.63 ms` (`18.11 GOPS`, bit-identical) | `12.69x` / `5.26x` / `3.69x` / `3.28x` | `gx10-arm64-bookend-after.json` (`0ecae27ef8a363721e91495d4aa513db8f9c7744e8a370c8bfb95e7651dfaef3`) |
| **Real ARM64 GB10** 4-Token Prefill GEMM `Q4_K pp64` / `Q8_0 pp256` (vs SIMD128 `dot1`, `#9174`) | `4.43 ms` / `14.87 ms` (`dot1`) | `3.37 ms` (`19.91 GOPS`) / `11.39 ms` (`23.57 GOPS`, bit-identical) | `1.315x` / `1.306x` | `gx10-arm64-prefill-gemm4.json` (`195bea3faee45debc13fd7aea54ad217feaacd26f100a882a8ad178961a5b7bb`) |
| **Apple Silicon M4 (ARM64 NEON)** Qwen4 Hybrid E2E (`-O3`/`-Oz`) | `23.55 ms` (`0.74 ms/tok`, `3.31 MB` RAM) | **`4.90 ms` (`0.15 ms/tok`, `-O3`)** / `4.95 ms` (`0.15 ms/tok`, `-Oz`) | **`4.81x`** / `4.76x` | `mini-m4-qwen4-e2e-O3.json` (`079bb03c92931f554da6dc499ca3539d73965968f93a71b7a602bf8cbf1da544`) |
| **Apple Silicon M4** Bookends (`BF16` dot / `argmax V=248k`), GQA `c2048` & `Q8_0` Prefill `pp256` | `28.54 ms` / `74.88 ms` / `25.68 ms` / `10.04 ms` | `0.73 ms` (`22.50 GOPS`) / `5.77 ms` (`17.23 GB/s`) / `8.42 ms` (`19.92 GOPS`) / `8.42 ms` (`31.87 GOPS`) | `39.21x` / `12.99x` / `3.05x` / `1.192x` | `mini-m4-bookend-after.json` (`33eeff30a0a35d48a9b0af8259eec35181a0aa699feb5e25556057a086558a38`) |
| **3-Arch 4-Token Prefill `Q6_K×f32` / `Q4_K×f32` (`pp256` vs SIMD128 `dot1`, `#9186`)** | `17.43 ms` / `17.44 ms` (M4), `19.72 ms` / `18.89 ms` (GB10) | `8.98 ms` (`29.88 GOPS`) / `8.50 ms` (`31.57 GOPS`) M4; `9.86 ms` (`27.22 GOPS`) / `9.51 ms` (`28.22 GOPS`) GB10 | **`1.940x` / `2.051x`** (M4), **`1.999x` / `1.985x`** (GB10) | `mini-m4-prefill-f32-gemm4.json` (`a466e1dba8706a98f605f78513afa2f1651e27392fa54cecadd483c70d6e2814`) |
| **3-Arch 4-Token Prefill `Q5_K×f32` / `Q8_0×f32` (`pp256`, `#9201`)** | `21.07 ms` / `60.62 ms` (M4), `23.38 ms` / `65.19 ms` (GB10) | `9.41 ms` (`28.52 GOPS`) / `6.90 ms` (`38.88 GOPS`) M4; `10.75 ms` (`24.97 GOPS`) / `8.64 ms` (`31.06 GOPS`) GB10 | **`2.239x` / `8.780x`** (M4), **`2.175x` / `7.542x`** (GB10) | `mini-m4-prefill-q5k-q80-gemm4.json` (`ed4f26e8ecd9137d426dbbfdf04f997922745f9b7772ba9b5aaa87386fe6596f`) |
| **3-Arch Fused `RMSNorm + Q8_0` In-Place (vs SIMD128 unfused, `#9216`)** | `14.38 ms` (x86), `5.40 ms` (M4), `7.18 ms` (GB10) | `7.81 ms` (x86), `3.76 ms` (`19.90 GB/s`, M4), `5.95 ms` (`12.62 GB/s`, GB10), bit-identical | **`1.842x`** (x86), **`1.436x`** (M4), **`1.207x`** (GB10) | `mini-m4-rmsnorm-q8-fused.json` (`75772cc214c324038e6915acd48aad2d5c67f0f06217800efb4a38a7f0ad7e4e`) |
| **LIVE Jetson Orin Nano Super (`MAXN_SUPER`, `tegrastats` `VDD_IN`)** Qwen E2E / Qwen4 E2E (`-Oz`, Low-Load) | `0.2909 J/tok` @ `9.65 W` / `0.0292 J/tok` @ `10.87 W` | **`0.0909 J/tok` @ `8.97 W`** / **`0.0081 J/tok` @ `9.06 W`** | **`3.199x`** / **`3.61x`** efficiency | `jetson-qwen4-e2e-simd-Oz-idle-power.json` (`22a283b624d9ca065e58863d83569e3b658883fc50c2d558181cb54670e8e36a`) |
| **4-Arch Fused `RMSNorm + Q8_K + bsums` (vs SIMD128 unfused, `#9224`)** | `12.88 ms` (x86), `5.28 ms` (M4), `21.09 ms` (Jetson) | `4.02 ms` (`18.65 GB/s` x86), `4.20 ms` (`17.83 GB/s` M4), `17.13 ms` (Jetson), bit-identical | **`3.207x`** (x86), **`1.258x`** (M4), **`1.231x`** (Jetson) | `qwen-wasm-rmsnorm-q8k-x86.json` (`dea2599cdd3861c8ec8ac4867778a652fe922f15134530a2dcf9dac7fa521182`) |
| **4-Arch Fused `SwiGLU + Q8_K + bsums` (vs SIMD128 unfused, `#9228`)** | `8.03 ms` (M4), `13.92 ms` (x86), `25.89 ms` (Jetson) | `4.01 ms` (`9.31 GB/s` M4), `10.92 ms` (x86), `24.09 ms` @ **`7.35 W`** (Jetson) | **`2.002x`** (M4), **`1.275x`** (x86), **`1.075x`** (Jetson) | `mini-m4-swiglu-q8-fused.json` (`8060620a70792ad4103363ca11bd43ae7ad61076187a133ec248ddd98b5c733d`) |
| **4-Arch Fused Per-Head QK-`RMSNorm + NeoX RoPE` (`16H×128D`, `#9229`)** | `2.79 ms` (M4), `3.04 ms` (GB10), `9.90 ms` (Jetson) | `1.75 ms` (`37.46 GB/s` M4), `1.97 ms` (`33.22 GB/s` GB10), `7.36 ms` @ **`7.77 W`** (Jetson) | **`1.594x`** (M4), **`1.541x`** (GB10), **`1.346x`** (Jetson) | `mini-m4-qk-rope-fused.json` (`735132320deea65b29d9d603e439b5510d838d965958c692b3e1b755268ba1a1`) |
| **4-Arch 4-Row Decode GEMV `Q8_0` / `Q4_0` (vs SIMD128 `matvec1`, `#9238`)** | `3.21 ms` (M4), `4.48 ms` (GB10), `5.39 ms` (x86) | `2.79 ms` (`30.06 GOPS` M4), `3.81 ms` (`22.01 GOPS` GB10), `17.58 ms` @ **`7.63 W`** (Jetson), bit-identical | **`1.149x`** (M4), **`1.176x`** (GB10), **`1.211x`** (x86) | `mini-m4-matvec4.json` (`51e526d2829d15df93442aadaee042e274bab1b173e3c88add01a7ca242b2103`) |
| **4-Arch 4-Row Decode GEMV `Q4_K × Q8_K` + `bsums` (vs SIMD128 `matvec1`, `#9245`)** | `6.61 ms` (x86), `4.21 ms` (GB10), `3.41 ms` (M4) | `4.94 ms` (`16.99 GOPS` x86), `3.74 ms` (`22.41 GOPS` GB10), `3.05 ms` (`27.53 GOPS` M4), `18.83 ms` @ **`7.66 W`** (Jetson) | **`1.338x`** (x86), **`1.124x`** (GB10), **`1.120x`** (M4) | `mini-m4-q4k-matvec4.json` (`fa02fd0e8512f2772c334634bfacee121ae74a032a02b52470474b892b24f660`) |
| **4-Arch 4-Row Decode GEMV `Q6_K × f32` (vs SIMD128 `matvec1`, `#9247`)** | `5.60 ms` (M4), `9.52 ms` (x86), `6.21 ms` (GB10) | `4.66 ms` (`18.01 GOPS` M4), `7.94 ms` (`10.57 GOPS` x86), `5.23 ms` (`16.04 GOPS` GB10), `28.11 ms` @ **`7.63 W`** (Jetson) | **`1.201x`** (M4), **`1.200x`** (x86), **`1.187x`** (GB10) | `mini-m4-q6k-matvec4.json` (`4f9a069d713871671954ab79a99d1e2c0c1c741dfc28fc2ba63e6b03d47a9ede`) |
| **4-Arch 4-Row Decode GEMV `Q5_K × f32` (vs SIMD128 `matvec1`, `#9278`)** | `6.72 ms` (M4), `7.35 ms` (GB10), `39.82 ms` (Jetson) | `5.41 ms` (`15.49 GOPS` M4), `6.03 ms` (`13.92 GOPS` GB10), `33.42 ms` @ **`7.38 W`** (Jetson), `10.11 ms` (x86) | **`1.241x`** (M4), **`1.220x`** (GB10), **`1.192x`** (Jetson) | `mini-m4-q5k-matvec4.json` (`270d2f1cccf1ae9713d51e43c9f806bd18180e20e0fb325e97848c8a186aa4cb`) |
| **4-Arch 4-Row Decode GEMV `Q4_K × f32` (vs SIMD128 `matvec1`, `#9289`)** | `11.71 ms` (x86), `34.46 ms` (Jetson), `5.54 ms` (M4), `5.94 ms` (GB10) | `6.95 ms` (`12.07 GOPS` x86), `26.52 ms` @ **`7.16 W`** (Jetson), `4.37 ms` (`19.19 GOPS` M4), `4.85 ms` (`17.31 GOPS` GB10) | **`1.685x`** (x86), **`1.299x`** (Jetson), **`1.267x`** (M4), **`1.225x`** (GB10) | `mini-m4-q4k-f32-matvec4.json` (`0565aa06b2d8e768486a94f82b786fab842ac0800ecf647c5c01dcd66339b9e6`) |
| **4-Arch 4-Row Decode GEMV `Q8_0 × f32` (vs scalar `matvec1`, `#9297`)** | `26.51 ms` (M4), `22.28 ms` (GB10), `30.16 ms` (x86), `83.05 ms` (Jetson) | `4.32 ms` (`19.42 GOPS` M4), `5.01 ms` (`16.74 GOPS` GB10), `7.30 ms` (`11.49 GOPS` x86), `26.78 ms` @ **`7.53 W`** (Jetson) | **`6.136x`** (M4), **`4.447x`** (GB10), **`4.130x`** (x86), **`3.102x`** (Jetson) | `mini-m4-q80-f32-matvec4.json` (`647aaa0cb9a111798c94fdf849e2c1a8b72a33c760728532b5a6173b84634456`) |
| **4-Arch 4-Row Decode GEMV `Q4_0 × f32` (vs GGML scalar, `#9305`)** | `35.12 ms` (M4), `32.20 ms` (GB10), `42.64 ms` (x86), `94.04 ms` (Jetson) | `4.25 ms` (`19.76 GOPS` M4), `4.85 ms` (`17.31 GOPS` GB10), `7.33 ms` (`11.44 GOPS` x86), `27.02 ms` @ **`7.49 W`** (Jetson), bit-identical (`0.0`) | **`8.271x`** (M4), **`6.644x`** (GB10), **`5.817x`** (x86), **`3.480x`** (Jetson) | `mini-m4-q40-f32-matvec4.json` (`be7e8a78d9fc3dd25225beaac6ef2cf3003487492ffb81d6599d7094a06f86cf`) |
| **4-Arch 4-Row Decode GEMV `BF16 × f32` (`QMat::matvec`, `#9310`)** | `28.97 ms` (M4), `26.08 ms` (GB10), `36.69 ms` (x86), `69.34 ms` (Jetson) | `3.50 ms` (`23.96 GOPS` M4), `3.39 ms` (`24.72 GOPS` GB10), `5.05 ms` (`16.61 GOPS` x86), `19.47 ms` @ **`7.58 W`** (Jetson), bit-identical (`0.0`) | **`8.274x`** (M4), **`7.683x`** (GB10), **`7.265x`** (x86), **`3.562x`** (Jetson) | `mini-m4-bf16-matvec4.json` (`7a353c2cc38f9ac4fce98f7d3ebb078c7aac1b6e3b0ed5a67b014d592d7b4495`) |
| **4-Arch 4-Row Decode GEMV `F32 × f32` (`QMat::matvec`, `#9316`)** | `25.23 ms` (M4), `32.31 ms` (x86), `21.62 ms` (GB10), `53.28 ms` (Jetson) | `3.01 ms` (`27.85 GOPS` M4), `4.38 ms` (`19.14 GOPS` x86), `3.32 ms` (`25.29 GOPS` GB10), `12.53 ms` @ **`7.82 W`** (Jetson), bit-identical (`0.0`) | **`8.376x`** (M4), **`7.373x`** (x86), **`6.517x`** (GB10), **`4.251x`** (Jetson) | `mini-m4-f32-matvec4.json` (`e48a143ac250d99b468cdaa2727138eff04adbf9f02f21b5f62b0ca3f9bb07a0`) |
| **4-Arch 4-Row Decode GEMV `F16 × f32` (`QMat::matvec`, `#9329`)** | `95.07 ms` (GB10), `114.56 ms` (x86), `73.88 ms` (M4), `252.50 ms` (Jetson) | `18.17 ms` (`4.62 GOPS` GB10), `23.70 ms` (`3.54 GOPS` x86), `18.53 ms` (`4.53 GOPS` M4), `96.86 ms` @ **`8.66 W`** (Jetson), bit-identical (`0.0`) | **`5.231x`** (GB10), **`4.835x`** (x86), **`3.986x`** (M4), **`2.607x`** (Jetson) | `gx10-arm64-f16-matvec4.json` (`eaf3425fad9cfac357405e186071522021c10074353c9550e28f12770b8af514`) |
| **4-Arch 4-Row Decode GEMV `IQ4_NL × f32` (`i8x16_swizzle` LUT, `#9353`)** | `36.36 ms` (M4), `33.49 ms` (GB10), `41.60 ms` (x86), `103.53 ms` (Jetson) | `4.74 ms` (`17.68 GOPS` M4), `5.32 ms` (`15.77 GOPS` GB10), `7.42 ms` (`11.30 GOPS` x86), `28.49 ms` @ **`7.42 W`** (Jetson), bit-identical (`0.0`) | **`7.664x`** (M4), **`6.295x`** (GB10), **`5.605x`** (x86), **`3.634x`** (Jetson) | `mini-m4-iq4nl-matvec4.json` (`bab36f12bc3c52076d7b64b45bdac6134818b812af6a37891affa2e2f9479c8b`) |
| **4-Arch 4-Row Decode GEMV `IQ4_XS × f32` (`i8x16_swizzle` LUT, `#9361`)** | `35.26 ms` (M4), `32.02 ms` (GB10), `39.19 ms` (x86), `99.57 ms` (Jetson) | `4.91 ms` (`17.09 GOPS` M4), `5.91 ms` (`14.20 GOPS` GB10), `8.67 ms` (`9.68 GOPS` x86), `31.36 ms` @ **`7.42 W`** (Jetson), bit-identical (`0.0`) | **`7.182x`** (M4), **`5.419x`** (GB10), **`4.523x`** (x86), **`3.175x`** (Jetson) | `mini-m4-iq4xs-matvec4.json` (`65d63b3ef96113819a0d743c79ab1c78c3c74d1347251d82051b80a2d992b867`) |

## Multi-Hardware Parity Receipts (`evidence/receipts/multi-hardware-parity/SHA256SUMS`)

Sanitized, full-SHA-256-verified multi-hardware receipts across NVIDIA RTX 4090, Hybrid GPU/CPU, Multi-GPU, Distributed GPU, Apple M4, AMD RDNA1/RDNA3, ROCm, and Intel Xeon AVX-512 (decode rates in bare tokens per second):

| Hardware Target | Backend | Model | Status | `aprender` | `llama.cpp` | `ollama` | `vLLM` | `vllm-oxide` / `cuda-oxide` | `unsloth` | Receipt (`SHA-256`) |
|---|---|---|---|---:|---:|---:|---|---|---|---|
| NVIDIA RTX 4090 (`sm_89`) | CUDA Graph (`619` kernels) | `qwen2.5-coder-1.5b-instruct-q4_k_m.gguf` | `PASS` | `326.0` (`cos=0.9999`) | `483.89` (`0.6737x`) | `363.11` (`0.8978x`) | `NOT_RUN` (`vllm-probe.json`) | `NOT_RUN` (`vllm-oxide-probe.json`) | `NOT_RUN` | `cuda-rtx4090.json` (`88f0abe5dcf56d6bf4f55b0a5df3a8f4d29753b931a1d54d7b03221c1063f3dd`) |
| Hybrid GPU/CPU (RTX 4090 24G + 192G RAM) | Hybrid MoE offload (`#9221`) | `Qwen3.5-35B-A3B-UD-IQ4_XS` / `Qwen3-30B-A3B-Q4_K_M` | `NOT_RUN` | `NOT_RUN` (pending `#9221`) | `8.95` (`ngl20`) / `69.06` (`ngl24`) | `NOT_RUN` | `NOT_RUN` | `NOT_RUN` | `NOT_RUN` | `hybrid-rtx4090.json` (`26ab438581b16ad2146b47a0071fd491de3ca56094ba39302ea31a0bf4c196ac`) |
| Multi-GPU (Single Host, Xeon workstation, 2x AMD W5700X 32G) | Multi-GPU sharding (`#9180`/`#9205`/`#9212`) | Qwen4 multi-GPU inference | `NOT_RUN` | `NOT_RUN` (pending `#9226`) | `NOT_RUN` | `NOT_RUN` | `UNSUPPORTED` | `UNSUPPORTED` | `NOT_RUN` | Pending (`#9226`) |
| Distributed GPU (Multi-Node, RTX 4090 + GB10 box, 10G LAN) | Multi-node distributed (`#9180`/`#9205`/`#9212`) | Qwen4 multi-node inference | `NOT_RUN` | `NOT_RUN` (pending `#9226`) | `NOT_RUN` | `NOT_RUN` | `NOT_RUN` | `NOT_RUN` | `NOT_RUN` | Pending (`#9226`) |
| Apple M4 (desktop, 16GB Unified) | WGPU-Metal (F32 baseline) | `qwen2.5-coder-1.5b-instruct-q4_k_m.gguf` | `PASS` | `1.07` (`cos=0.9999`) | `86.23` (`0.0124x`) | `NOT_RUN` | `UNSUPPORTED` | `UNSUPPORTED` | `NOT_RUN` | `wgpu-apple-m4.json` (`47f0aa7db93f055d99ff7cf3d7ce8c854f33581d24f248e25123f7288d4f5059`) |
| AMD RDNA1 W5700X (Xeon workstation, `gfx1010`) | Mesa RADV Vulkan WGPU | `qwen2.5-coder-1.5b-instruct-q4_k_m.gguf` | `PASS` | `0.34` (`cos=0.9999`) | not measured | `33.53` (`0.0101x`) | `UNSUPPORTED` | `UNSUPPORTED` | `NOT_RUN` | `wgpu-amd-w5700x.json` (`49db34fe2ea1a0fc1aa491a51b3500287e751549492b9d04d3177ff6c24ebe47`) |
| AMD RDNA3 RX 7700S (laptop, NAVI33) | Mesa RADV Vulkan WGPU | `Qwen2.5-0.5B-Instruct-IQ4_XS.gguf` | `NOT_RUN` | `NOT_RUN` (`wgpu` build pending) | `114.63` (Zen4 CPU) | `NOT_RUN` | `NOT_RUN` | `UNSUPPORTED` | `NOT_RUN` | `amd-rdna3-framework16.json` (`bb3ddabed5a7356fef68746127d59a6e0c65aa8d17154a31b728091c7f74426b`) |
| AMD ROCm (Xeon workstation / laptop) | Native ROCm HIP | Qwen inference | `NOT_RUN` | `NOT_RUN` (`libamdhip64` absent) | `NOT_RUN` | `NOT_RUN` | `UNSUPPORTED` | `UNSUPPORTED` | `NOT_RUN` | `rocm-not-run.json` (`ac31feeabc58c9d48e6e78bb82578ce21ac4330e5a80aea2e1c3369eff43c1f3`) |
| Intel Xeon W-3245 (Cascade Lake) | CPU AVX-512 (`avx512_vnni`) | `qwen2.5-coder-1.5b-instruct-q4_k_m.gguf` | `PASS_BASELINE` | `7.9` (`126 ms` TTFT) | `7.83` (**`1.009x`**) | `NOT_RUN` | `NOT_RUN` | `UNSUPPORTED` | `NOT_RUN` | `intel-cpu-avx512.json` (`03d0e0f1ff8d4818f872363fd39012174d53fa90f4496057dde5ed045742c780`) |
| `vLLM` Cross-Host Probe (GB10 / RTX 4090 / non-CUDA) | `vLLM` | Multi-hardware probe | `NOT_RUN` / `UNSUPPORTED` | — | — | — | `NOT_RUN` (GB10, RTX 4090), `UNSUPPORTED` (Metal/RDNA1/WGPU/WASM) | — | — | `vllm-probe.json` (`b196c0280f745557ab77aa3cd95770d4ab08a4a5756f810163b247cc73bab264`) |
| `vllm-oxide` / `cuda-oxide` Cross-Host Probe (GB10 / RTX 4090 / non-CUDA) | `vllm-oxide` / `cuda-oxide` | Multi-hardware probe | `NOT_RUN` / `UNSUPPORTED` | — | — | — | — | `NOT_RUN` (GB10, RTX 4090), `UNSUPPORTED` (Metal/AMD/WGPU/CPU/WASM) | — | `vllm-oxide-probe.json` (`14be0f2b0e522ac343181ccba58bb50847c58cc79f3ee5d747e24a256f756355`) |

## Quality Enforcement (Sovereign Stack)

Every PR and commit is gated by:
- **`tests/golden.rs`** — prebuilt example execution, dynamic bijection with `tests/golden/*.stdout`, and 1-byte tempdir falsifier (`FALSIFY-Q4BE-007`)
- **`pv validate` + `pv lint`** — provable YAML contract verification (`contracts/qwen4-by-example-v1.yaml`, `contracts/qwen4-by-example-readme-v1.yaml`)
- **`pmat comply`** — continuous compliance and hygiene enforcement
- **`cargo llvm-cov --lib --fail-under-lines 100`** — 100% library line coverage
- **`cargo deny check`** — supply-chain, license, and advisory audit
- **Self-testing zero-Python CI scripts** (`scripts/ci-check-*.sh --self-test` + real runs, `bash -n`, `shellcheck -S error`, `bashrs lint --level error`)

## Quick Start

```bash
cargo fetch --locked
cargo deny check
cargo fmt --all -- --check
cargo clippy --locked --offline --all-targets -- -D warnings
cargo build --locked --offline --examples
cargo test --locked --offline
cargo llvm-cov --locked --offline --lib --fail-under-lines 100
mdbook build book
```
