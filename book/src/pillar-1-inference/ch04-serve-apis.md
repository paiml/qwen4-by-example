# Chapter 04: Serving OpenAI & Ollama APIs

## 1. Goal & Prerequisites

Run pre-flight capacity planning (`apr serve plan`) and launch a production HTTP server (`apr serve run`) exposing OpenAI-compatible (`/v1/chat/completions`, `/v1/chat/completions/stream`) and Ollama-compatible (`/api/chat`, `/api/generate`) endpoints plus `/health/ready` and `/metrics`.

## 2. Verified Recipe (`scripts/recipes/ch04_serve_apis.sh`)

```bash
{{#include ../../../scripts/recipes/ch04_serve_apis.sh:serve_apis}}
```

## 3. OpenAI & Ollama Request Examples

```bash
# OpenAI-compatible chat completion
curl -sS http://127.0.0.1:8080/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{"model":"qwen4-35b-a3b","messages":[{"role":"user","content":"Summarize Hyper-Connections."}],"temperature":0.0}'

# Ollama-compatible generate endpoint
curl -sS http://127.0.0.1:8080/api/generate \
  -H 'Content-Type: application/json' \
  -d '{"model":"qwen4-35b-a3b","prompt":"What is 2+2?","stream":false}'

# Readiness & Prometheus metrics
curl -sS http://127.0.0.1:8080/health/ready
curl -sS http://127.0.0.1:8080/metrics | head -n 20
```

## 4. Failure Modes & Refusals

- Passing `--gpu-layers all` when the model exceeds available VRAM fails loudly rather than silently falling back to CPU (invariant `I-17`). Use `--gpu-layers auto` for explicit auto-fit reporting.
- Use `apr serve run --list-devices` to verify which accelerators are compiled into your `apr` binary before deploying.
