#!/usr/bin/env python3
"""
Music Generation MCP Server — HuggingFace Inference API (free, no GPU).

Config:
  mcp_servers:
    music:
      command: "python3"
      args: ["/path/to/music_mcp_server.py"]
      timeout: 180
"""
import os, sys, json, asyncio, time
from pathlib import Path

try:
    import aiohttp
except ImportError:
    os.system("pip install aiohttp -q"); import aiohttp
try:
    from mcp.server import Server
    from mcp.server.stdio import stdio_server
    from mcp.types import Tool, TextContent
except ImportError:
    os.system("pip install mcp -q")
    from mcp.server import Server
    from mcp.server.stdio import stdio_server
    from mcp.types import Tool, TextContent

HF_API_BASE = "https://api-inference.huggingface.co/models"
HF_TOKEN = os.environ.get("HF_TOKEN", "")

MODELS = {
    "musicgen-small":  {"id":"facebook/musicgen-small",  "name":"MusicGen Small",  "desc":"Fast, 30s max", "max_length":30},
    "musicgen-medium": {"id":"facebook/musicgen-medium", "name":"MusicGen Medium", "desc":"Balanced quality, 30s max", "max_length":30},
    "musicgen-melody": {"id":"facebook/musicgen-melody", "name":"MusicGen Melody", "desc":"Melody-focused, good for songs", "max_length":30},
    "audioldm":        {"id":"cvssp/audioldm2-music",    "name":"AudioLDM2 Music", "desc":"High quality, 10s max", "max_length":10},
}

server = Server("music")

@server.list_tools()
async def list_tools():
    return [
        Tool(name="music_generate",
             description="Generate music audio from text prompt. Returns file path.",
             inputSchema={"type":"object","properties":{
                 "prompt":{"type":"string","description":"Music description (English works best)"},
                 "model":{"type":"string","description":"musicgen-small/medium/melody or audioldm","default":"musicgen-small"},
                 "duration":{"type":"integer","description":"Duration seconds, max 30","default":10},
                 "output_path":{"type":"string","description":"Output .wav path"},
             },"required":["prompt"]}),
        Tool(name="music_list_models",
             description="List available music generation models",
             inputSchema={"type":"object","properties":{}}),
    ]

@server.call_tool()
async def call_tool(name: str, arguments: dict):
    if name == "music_list_models":
        lines = ["Available models:\n"]
        for k, m in MODELS.items():
            lines.append(f"  {k}: {m['name']} — {m['desc']} (max {m['max_length']}s)\n")
        return [TextContent(type="text", text="\n".join(lines))]

    elif name == "music_generate":
        prompt = arguments.get("prompt", "")
        model_key = arguments.get("model", "musicgen-small")
        duration = min(arguments.get("duration", 10), 30)
        output_path = arguments.get("output_path")

        if model_key not in MODELS:
            return [TextContent(type="text", text=f"Error: unknown model '{model_key}'")]

        model = MODELS[model_key]
        duration = min(duration, model["max_length"])
        if not output_path:
            output_path = f"/root/music_{int(time.time())}.wav"

        url = f"{HF_API_BASE}/{model['id']}"
        headers = {"Content-Type":"application/json"}
        if HF_TOKEN: headers["Authorization"] = f"Bearer {HF_TOKEN}"
        payload = {"inputs": prompt, "parameters": {"max_new_tokens": duration * 50}}

        try:
            async with aiohttp.ClientSession() as session:
                async with session.post(url, json=payload, headers=headers, timeout=180) as resp:
                    if resp.status == 200:
                        audio_data = await resp.read()
                        Path(output_path).write_bytes(audio_data)
                        return [TextContent(type="text",
                            text=f"Generated: {output_path}\nModel: {model['name']}\nPrompt: {prompt}\n~{duration}s")]
                    elif resp.status == 503:
                        wait = resp.headers.get("Retry-After", "20")
                        return [TextContent(type="text", text=f"Model loading, retry in {wait}s")]
                    else:
                        err = await resp.text()
                        return [TextContent(type="text", text=f"API error {resp.status}: {err[:500]}")]
        except Exception as e:
            return [TextContent(type="text", text=f"Request failed: {e}")]
    return [TextContent(type="text", text=f"Unknown tool: {name}")]

async def main():
    async with stdio_server() as (read, write):
        await server.run(read, write, server.create_initialization_options())

if __name__ == "__main__":
    asyncio.run(main())
