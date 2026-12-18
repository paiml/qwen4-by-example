# Chapter 16: Benchmarking, Roofline & `cbtop` Profiling

## 1. Goal & Prerequisites

Measure throughput and tail latency (`apr bench`, `apr test llm bench`), run Roofline profiling (`apr profile`), and enforce real ComputeBrick profiling gates via `apr cbtop --model-path <file> --headless --json --ci`.

> **Real Profiling Mandate**: `apr cbtop --simulated` is strictly a CLI plumbing smoke test and is NEVER reported as hardware performance telemetry. Real profiling always requires `--model-path` on target hardware.

## 2. Verified Recipe (`scripts/recipes/ch16_bench_and_cbtop.sh`)

```bash
{{#include ../../../scripts/recipes/ch16_bench_and_cbtop.sh:bench_and_cbtop}}
```

## 3. Endpoint Benchmark Harness (`apr test llm bench`)

```bash
apr test llm bench --url http://127.0.0.1:8080 --model qwen4-35b-a3b
```

## 4. Failure Modes & Refusals

- `apr cbtop --headless --ci` exits non-zero when throughput falls below `--throughput` or brick score falls below `--brick-score`.
