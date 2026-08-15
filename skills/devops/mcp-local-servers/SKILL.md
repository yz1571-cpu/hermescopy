---
name: mcp-local-servers
description: Local Python MCP servers for Hermes on Termux. Phone bridge + system tools. No npm/npx needed.
tags: [mcp, termux, android, local-servers]
---

# Local MCP Servers for Termux

## Architecture
Two Python MCP servers using `mcp.server.mcpserver.MCPServer` (mcp 2.0 API):
- `~/.hermes/mcp-servers/phone_tools.py` — phone bridge tools
- `~/.hermes/mcp-servers/system_tools.py` — system/network tools

## Config (in ~/.hermes/config.yaml)
```yaml
mcp_servers:
  phone:
    command: "python3"
    args: ["/root/.hermes/mcp-servers/phone_tools.py"]
    timeout: 30
  system:
    command: "python3"
    args: ["/root/.hermes/mcp-servers/system_tools.py"]
    timeout: 60
```

## Why Local Python Instead of npx
- PRoot Ubuntu on ARM64 has slow network for npm packages
- npx MCP servers (filesystem, github, etc) timeout on download
- Python mcp SDK installed via pip works fine
- No external dependencies needed at runtime

## Adding New Tools
Edit the .py files, add `@app.tool()` decorated functions:
```python
@app.tool(name="my_tool", description="does X")
def my_tool(param: str) -> str:
    return "result"
```
Then restart hermes to pick up changes.

## Restart Required
MCP servers connect at hermes startup. After editing .py or config.yaml mcp_servers section, restart hermes to reload.

## Example: Music Generation Server (HuggingFace Inference API)

A standalone MCP server at `/root/music_mcp_server.py` wraps HuggingFace's free Inference API for music generation. No GPU needed, runs on phone.

Config:
```yaml
mcp_servers:
  music:
    command: "python3"
    args: ["/root/music_mcp_server.py"]
    timeout: 180
```

Tools exposed:
- `music_generate` — prompt + model + duration → WAV file path
- `music_list_models` — list available models

Models (all free, no token required but token increases quota):
| Key | Model | Max Duration |
|-----|-------|--------------|
| musicgen-small | facebook/musicgen-small | 30s |
| musicgen-medium | facebook/musicgen-medium | 30s |
| musicgen-melody | facebook/musicgen-melody | 30s |
| audioldm | cvssp/audioldm2-music | 10s |

Server uses `mcp.server.Server` (1.x API) + `stdio_server` + `Tool`/`TextContent`. Auto-installs missing deps on import. `HF_TOKEN` env var optional.

See `templates/music_mcp_server.py` for the full server source.

## Pitfalls
- `MCPServer` not `Server` — the low-level `Server` class has no decorator API
- `@app.tool()` params inferred from function signature (type hints required)
- `run_stdio_async()` is a coroutine — needs `asyncio.run()` wrapper
- Phone bridge tools need bridge running on port 8765 in native Termux
- **HF Inference API returns 503 when model is cold-loading** — read `Retry-After` header, tell user to retry in ~20s
- **HF DNS may resolve to wrong IP on some networks** (observed: `31.13.95.18` is Meta, not HuggingFace). If connection times out, the network/DNS is the issue, not the API.
