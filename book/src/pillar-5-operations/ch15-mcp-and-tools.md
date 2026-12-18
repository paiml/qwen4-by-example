# Chapter 15: MCP Server & Tool-Calling Integration

## 1. Goal & Prerequisites

Expose `apr` capabilities to agentic clients over stdio JSON-RPC using `apr mcp`, and pair it with OpenAI-compatible `response_format` constrained JSON generation on `/v1/chat/completions`.

## 2. Verified Recipe (`scripts/recipes/ch15_mcp_and_tools.sh`)

```bash
{{#include ../../../scripts/recipes/ch15_mcp_and_tools.sh:mcp_and_tools}}
```

## 3. MCP Client Configuration Example

```json
{
  "mcpServers": {
    "aprender": {
      "command": "apr",
      "args": ["mcp"]
    }
  }
}
```

## 4. Failure Modes & Refusals

- Never print unstructured logs to `stdout` when running `apr mcp`; JSON-RPC frames require clean stdio framing.
