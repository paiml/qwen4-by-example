# Multi-Hardware Parity Receipts

Hosts: `rtx4090-box` (NVIDIA RTX 4090 `sm_89`), an Apple M4 desktop, a Xeon workstation (Intel Xeon W-3245 AVX-512 + AMD Radeon Pro W5700X `gfx1010`), a laptop (AMD Radeon RX 7700S `NAVI33` + Zen4 CPU)
apr=apr 0.80.0 (aprender main multi-hardware parity series)

## Included Sanitized Receipts

- `cuda-rtx4090.json` — Live RTX 4090 CUDA Graph (`619` kernels, `326.0 tok/s`, `cosine=0.9999`, `top1_match=true`) vs `llama.cpp` (`483.89 tok/s`) & `ollama` (`363.11 tok/s`)
- `hybrid-rtx4090.json` — Hybrid GPU/CPU (`MHW-HYBRID-03` `NOT_RUN`) with live `llama-bench` `-ngl` baselines for `Qwen3.5-35B-A3B` & `Qwen3-30B-A3B`
- `wgpu-apple-m4.json` — Apple M4 WGPU-Metal F32 baseline (`1.07 tok/s`, `cosine=0.9999`, `32/32` tokens identical to AMD W5700X) vs `llama.cpp` (`86.23 tok/s`)
- `wgpu-amd-w5700x.json` — AMD RDNA1 W5700X Mesa RADV Vulkan WGPU F32 baseline (`0.34 tok/s`, `cosine=0.9999`, `16/16` identical to CPU) vs `ollama` (`33.53 tok/s`)
- `amd-rdna3-framework16.json` — AMD RDNA3 RX 7700S laptop (`NOT_RUN`, `apr --features wgpu` build pending; live Zen4 CPU `llama-bench` `114.63 tok/s`)
- `rocm-not-run.json` — Native ROCm HIP (`NOT_RUN`, `libamdhip64` / `libhiprtc` not installed)
- `intel-cpu-avx512.json` — Intel Xeon W-3245 AVX-512 (`7.9 tok/s`, `126 ms` TTFT) vs `llama.cpp` (`7.83 tok/s`, `1.009x`)
- `vllm-probe.json` — Cross-host `vLLM` probe (`NOT_RUN` on the GB10 box & `rtx4090-box`: `vllm` not installed; `UNSUPPORTED` on Apple Metal, AMD RDNA1/WGPU, and Jetson WASM)
- `vllm-oxide-probe.json` — Cross-host `vllm-oxide` / `cuda-oxide` probe (`NOT_RUN` on the GB10 box & `rtx4090-box`: not installed, requires custom `rustc` codegen backend, NVIDIA-only, no GGUF `Q4_K`/`Q8_0`; `UNSUPPORTED` on Apple Metal, AMD RDNA1/RDNA3, WGPU, CPU, and Jetson WASM)

**Redacted** (2026-12-24): machine names read by kind and one inner address reads `<LAN-addr>`; file names are unchanged. The digests are in `../REDACTIONS` and `SHA256SUMS`. No measured value changed.
