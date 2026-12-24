# Summary

[Introduction](README.md)

# Pillar 1: Inference & Serving

- [Architecture, Crate Map & 60-Second Quickstart](pillar-1-inference/ch01-architecture.md)
- [Pulling, Inspecting & Running Models](pillar-1-inference/ch02-pull-inspect-run.md)
- [Hybrid Request State (GDN + QSA) & Chat](pillar-1-inference/ch03-hybrid-state-and-chat.md)
- [Serving OpenAI & Ollama APIs](pillar-1-inference/ch04-serve-apis.md)

# Pillar 2: Quality, Verification & Contracts

- [Release QA Gates & Fail-Closed Refusals](pillar-2-quality/ch05-fail-closed-gates.md)
- [Perplexity Evaluation & Layer Tracing](pillar-2-quality/ch06-eval-and-trace.md)
- [Provable Contracts & Tensor Testing](pillar-2-quality/ch07-contracts-and-test.md)
- [Cross-Backend & Oracle Parity Receipts](pillar-2-quality/ch08-parity-receipts.md)

# Pillar 3: Quantization & Hardware Tiers

- [Format Ecosystem: GGUF, APR & SafeTensors](pillar-3-quantization/ch09-formats-and-shards.md)
- [Quantization Planning & UD-Q4_K_M vs Q8_0](pillar-3-quantization/ch10-quant-tradeoffs.md)
- [Inference Hardware Tiers & Honest Memory Budgets](pillar-3-quantization/ch11-hardware-budgets.md)

# Pillar 4: Fine-Tuning & Adaptation

- [LoRA Target Presets & Memory Budget Planning](pillar-4-finetuning/ch12-lora-planning.md)
- [Hybrid Block Forward & Backward (LoRA Kernels)](pillar-4-finetuning/ch13-hybrid-backward.md)
- [QLoRA Planning, Merging & Device-Honesty Receipts](pillar-4-finetuning/ch14-qlora-and-receipt.md)

# Pillar 5: Operations & Integration

- [MCP Server & Tool-Calling Integration](pillar-5-operations/ch15-mcp-and-tools.md)
- [Benchmarking, Roofline & cbtop Profiling](pillar-5-operations/ch16-bench-and-cbtop.md)
- [Sovereign CI Gates for LLM Repositories](pillar-5-operations/ch17-ci-gates.md)

# Appendix

- [Qwen4-35B-A3B Hardware Receipts (GB10 box, measured with apr 0.80.0)](appendix/ch18-hardware-receipts.md)
