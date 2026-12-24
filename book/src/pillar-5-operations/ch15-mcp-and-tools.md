# Chapter 15: MCP Tool Calling & Agent Integration (`apr mcp`)

## What it shows

Modern agentic workflows invoke local LLMs and model-inspection tools over the **Model Context Protocol (MCP)** using structured JSON-RPC over `stdio` or HTTP, paired with strict JSON-Schema or GBNF grammar constraints (`--json-schema`, `--grammar`) so tool arguments never degenerate into unparseable prose.

In the release pinned in `APR_VERSION`, `apr` exposes both an MCP server (`apr mcp`) for agent-driven model inspection, validation, and QA, and structured-output enforcement flags on `apr run` (`--json-schema <SCHEMA|@PATH>` and `--grammar <GRAMMAR|@PATH>`). Critically, `apr run` enforces **fail-closed constrained decoding**: if a requested schema or grammar cannot be compiled or enforced by the active backend, `apr run` refuses by name with **exit code 15** rather than silently dropping the constraint and generating unconstrained text.

Because every MCP integration in a Sovereign AI pipeline must be auditable and deterministic:
1. The `apr` commands named in inline code in the book pages (`book/src`) are checked against the command list of the release in `APR_VERSION` by `scripts/ci-check-cli-verbs.sh`; recipe scripts and code blocks are not checked.
2. Structured tool invocations should always run with `--temperature 0` (greedy decoding) and explicit `--max-tokens` ceilings so tool-call latency and output tokens remain bounded.
3. Any live `Qwen4-35B-A3B` inference backing an MCP tool server is bounded by what `apr` can do with this model. Measured with `apr 0.80.0` in Phase 0 (`evidence/receipts/gx10-0.80.0-real/phase0-capability-matrix.md`): metadata/tensor inspection (`apr inspect`, `apr tensors`) and QLoRA planning (`apr finetune --plan`) ran on the GB10 box, while `qwen4exp` token generation and `apr serve run` recorded `FAIL`. With the release in `APR_VERSION` this is **not measured yet**. Its command list holds the `apr` commands the pages name (`scripts/ci-check-cli-verbs.sh`), and the fixes for [paiml/aprender#9099](https://github.com/paiml/aprender/issues/9099) and [paiml/aprender#9100](https://github.com/paiml/aprender/issues/9100), both since closed, are part of it. CUDA forward is still open in [paiml/aprender#8079](https://github.com/paiml/aprender/issues/8079).

## Command

Verified Track B MCP and tool-calling recipe (`scripts/recipes/ch15_mcp_and_tools.sh`):

```bash
{{#include ../../../scripts/recipes/ch15_mcp_and_tools.sh:mcp_and_tools}}
```

Validate CLI verb hygiene locally:

```bash
scripts/ci-check-cli-verbs.sh --self-test
```

## Real output

The recipe above executes cleanly under `bash -n`, `shellcheck -S error`, and `bashrs lint --level error`, and `scripts/ci-check-cli-verbs.sh --self-test` emits:

```text
SELF-TEST PASS: ci-check-cli-verbs.sh
```

For live GB10-box `apr` verb availability backing MCP calls, see the Phase 0 capability matrix in `evidence/receipts/gx10-0.80.0-real/phase0-capability-matrix.md` and Chapter 18.

## Failure mode

- Passing an invalid JSON Schema or uncompiled grammar to `apr run --json-schema` fails closed with exit code `15` rather than falling back to unconstrained sampling.
- Invoking live `qwen4exp` text generation behind an MCP tool server, measured with `apr 0.80.0`, failed closed with `rc=8` (`--gpu`, `#8079`) or `rc=5` (`--no-gpu`, `#9099`), or `rc=6` (`apr serve run`, `#9100`).
- A nonexistent `apr` subcommand named in inline code in a book page is caught by `scripts/ci-check-cli-verbs.sh`; one in a recipe script is not.

## What this does NOT prove

This chapter proves shell/CLI hygiene of the MCP recipe and documents the fail-closed constrained-decoding contract (`exit 15`) alongside the Phase 0 capability boundary measured with `apr 0.80.0`. It does **not** prove live multi-turn MCP tool-call accuracy or end-to-end agent execution on `Qwen4-35B-A3B` weights (`FAIL` when measured with `apr 0.80.0`, then tracked in `#8079`, `#9099`, `#9100`).
