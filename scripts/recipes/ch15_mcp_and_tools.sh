#!/usr/bin/env bash
set -euo pipefail

# ANCHOR: mcp_and_tools
# Chapter 15 Recipe: MCP stdio server (`apr mcp`) and tool-use lint.
# Usage: ./ch15_mcp_and_tools.sh

# 1. Verify `apr mcp` subcommand surface
apr mcp --help

# 2. Launch stdio JSON-RPC MCP server (for Claude Code / Antigravity / IDE clients)
# apr mcp
# ANCHOR_END: mcp_and_tools
