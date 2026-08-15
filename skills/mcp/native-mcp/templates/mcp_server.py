#!/usr/bin/env python3
"""
MCP Server Template - Minimal HTTP API wrapper
Use this as a starting point for creating custom MCP servers that wrap external APIs.

Features:
- Auto-installs dependencies (mcp, aiohttp)
- Stdio transport (Hermes native MCP client compatible)
- Error handling with retry-after support
- Tool discovery and invocation

Configuration for Hermes:
  hermes config set mcp_servers.myserver.command python3
  hermes config set mcp_servers.myserver.args '["/path/to/this_script.py"]'
  hermes config set mcp_servers.myserver.timeout 180
"""

import os
import sys
import asyncio
import time
from pathlib import Path

# Auto-install dependencies
try:
    import aiohttp
except ImportError:
    os.system("pip install aiohttp -q")
    import aiohttp

try:
    from mcp.server import Server
    from mcp.server.stdio import stdio_server
    from mcp.types import Tool, TextContent
except ImportError:
    os.system("pip install mcp -q")
    from mcp.server import Server
    from mcp.server.stdio import stdio_server
    from mcp.types import Tool, TextContent

# ============================================================================
# CONFIGURATION
# ============================================================================

API_BASE = "https://api.example.com"
API_TOKEN=os.env...N", "")  # Read from environment

server = Server("myserver")

# ============================================================================
# TOOLS
# ============================================================================

@server.list_tools()
async def list_tools():
    return [
        Tool(
            name="tool_name",
            description="What this tool does",
            inputSchema={
                "type": "object",
                "properties": {
                    "param1": {
                        "type": "string",
                        "description": "Parameter description",
                    },
                    "param2": {
                        "type": "integer",
                        "description": "Another parameter",
                        "default": 10,
                    },
                },
                "required": ["param1"],
            },
        ),
    ]


@server.call_tool()
async def call_tool(name: str, arguments: dict):
    if name == "tool_name":
        param1 = arguments.get("param1", "")
        param2 = arguments.get("param2", 10)

        # Make API call
        url = f"{API_BASE}/endpoint"
        headers = {"Content-Type": "application/json"}
        if API_TOKEN:
            headers["Authorization"] = f"Bearer {API_TOKEN}"

        payload = {"param1": param1, "param2": param2}

        try:
            async with aiohttp.ClientSession() as session:
                async with session.post(
                    url, json=payload, headers=headers, timeout=180
                ) as resp:
                    if resp.status == 200:
                        result = await resp.json()
                        return [
                            TextContent(
                                type="text",
                                text=f"Success!\nResult: {result}",
                            )
                        ]
                    elif resp.status == 503:
                        wait = resp.headers.get("Retry-After", "20")
                        return [
                            TextContent(
                                type="text",
                                text=f"Service loading, retry in {wait}s",
                            )
                        ]
                    else:
                        error = await resp.text()
                        return [
                            TextContent(
                                type="text",
                                text=f"API error ({resp.status}): {error[:500]}",
                            )
                        ]
        except Exception as e:
            return [TextContent(type="text", text=f"Request failed: {e}")]

    return [TextContent(type="text", text=f"Unknown tool: {name}")]


# ============================================================================
# MAIN
# ============================================================================

async def main():
    async with stdio_server() as (read, write):
        await server.run(read, write, server.create_initialization_options())


if __name__ == "__main__":
    asyncio.run(main())
