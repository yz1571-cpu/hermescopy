# Blender MCP Setup Guide

## Architecture

Blender MCP has two components that communicate over a local socket (default port 9876):

1. **MCP Server (Python)** -- `blender-mcp` package, launched by Hermes as stdio subprocess
2. **Blender Addon (inside Blender)** -- runs a socket server, receives commands from the MCP server

Both must be running for tools to work.

## Step 1: Install Python MCP Server

```bash
pip install blender-mcp
```

## Step 2: Install Blender Addon

Download the addon script to Blender's user addons directory:

```bash
# Windows
mkdir -p "$APPDATA/Blender Foundation/Blender/<version>/scripts/addons"
curl -sL "https://raw.githubusercontent.com/ahujasid/blender-mcp/main/addon.py" \
  -o "$APPDATA/Blender Foundation/Blender/<version>/scripts/addons/blender_mcp_addon.py"

# Linux
mkdir -p ~/.config/blender/<version>/scripts/addons
curl -sL "https://raw.githubusercontent.com/ahujasid/blender-mcp/main/addon.py" \
  -o ~/.config/blender/<version>/scripts/addons/blender_mcp_addon.py
```

Check your Blender version to fill in `<version>` (e.g., `5.2`, `4.2`).

## Step 3: Enable Addon in Blender

1. Open Blender
2. Edit > Preferences > Add-ons
3. Search for "MCP" or install the addon.py via "Install from Disk"
4. Check the box to enable
5. Click "Start Server" in the addon panel (N-panel or sidebar)

## Step 4: Add to Hermes config.yaml

```yaml
mcp_servers:
  blender:
    command: "uvx"
    args: ["blender-mcp"]
    timeout: 120
    connect_timeout: 30
```

## Step 5: Pre-cache uvx Dependencies

Run once to avoid startup timeouts:

```bash
uvx blender-mcp --help
```

This downloads all deps. Subsequent runs are instant.

## Step 6: Restart Hermes

On startup, Hermes will:
- Launch `uvx blender-mcp` as subprocess
- Discover tools (register as `mcp_blender_*`)
- Attempt to connect to Blender on port 9876

If Blender isn't running with the addon active, you get connection refused -- this is fine, tools will retry when called.

## Available Tools (mcp_blender_*)

After setup, typical tools include:
- `mcp_blender_get_scene_info` -- list objects, cameras, lights
- `mcp_blender_execute_blender_code` -- run arbitrary Python in Blender's context
- `mcp_blender_get_viewport_screenshot` -- see current viewport
- `mcp_blender_create_object` -- add primitives
- `mcp_blender_modify_object` -- transform, materials, modifiers

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| `[WinError 10061]` connection refused | Blender addon not running. Open Blender, enable addon, click Start Server. |
| Tools timeout | Increase `connect_timeout` in config. Check Blender is responsive. |
| `uvx` hangs on first run | Pre-cache with `uvx blender-mcp --help` (may take 60s+). |
| Addon not showing in Blender | Wrong addons directory. Check `blender --version` matches folder name. |
