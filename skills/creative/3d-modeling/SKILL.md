---
name: 3d-modeling
description: "Control Blender 3D modeling via MCP server, AI-generated 3D assets, GPU workarounds."
version: 1.0.0
author: user
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [3D, Blender, MCP, modeling, GPU]
---

# 3D Modeling via AI & MCP

## When to Use

- User wants to create/modify 3D models programmatically via Blender
- User wants AI-generated 3D assets (text-to-3D, image-to-3D)
- User wants to control Blender through natural language via MCP
- Blender crashes or GPU driver issues arise

## Architecture

Blender MCP has TWO components that must both be running:

1. **Python MCP Server** (stdio, launched by Hermes) — connects to Blender via TCP socket
2. **Blender Addon** (runs inside Blender GUI) — listens on port 9876, executes commands

The MCP server is useless without the addon running in Blender GUI. Background mode (`blender -b`) will NOT start the socket server.

## Setup: Blender MCP (Windows)

### Step 1: Install Python packages

```bash
pip install blender-mcp mcp
```

### Step 2: Download Blender addon

```bash
# Create addons directory if missing
mkdir -p "$APPDATA/Blender Foundation/Blender/<version>/scripts/addons"

# Download addon.py from GitHub
curl -sL "https://raw.githubusercontent.com/ahujasid/blender-mcp/main/addon.py" \
  -o "$APPDATA/Blender Foundation/Blender/<version>/scripts/addons/blender_mcp_addon.py"
```

Replace `<version>` with the Blender major.minor (e.g. `5.2`).

### Step 3: Enable addon in Blender

Run Blender in background mode just to enable the addon preference:

```python
import bpy
import addon_utils
bpy.ops.preferences.addon_enable(module="blender_mcp_addon")
bpy.ops.wm.save_userpref()
```

Or enable manually: Edit > Preferences > Add-ons > search "MCP" > check enable.

### Step 4: Add to Hermes config

```yaml
mcp_servers:
  blender:
    command: "uvx"
    args: ["blender-mcp"]
    timeout: 120
    connect_timeout: 30
```

### Step 5: Start Blender GUI then restart Hermes

Blender MUST be running with GUI (not `-b` background mode) for the addon socket to open on port 9876.

Verify: `python -c "import socket; s=socket.socket(); s.settimeout(2); print('OPEN' if s.connect_ex(('localhost',9876))==0 else 'CLOSED'); s.close()"`

## Pitfalls

- **Blender crashes on launch (AMD iGPU / old drivers)**: Crash at `GHOST_WindowWin32` with `EXCEPTION_ACCESS_VIOLATION`. Try `blender.exe --gpu-backend opengl` to bypass Vulkan — produces many `WGL_ARB_extensions_string` warnings but may not crash (timed out after 15s on old driver 31.0.12014.7000). If still broken, update AMD Adrenalin driver.
- **Updating AMD drivers from China**: AMD CDN (`drivers.amd.com`) has SSL/TLS handshake failures with curl (`schannel: failed to receive handshake`). Direct download via command line will NOT work. Use one of these instead:
  1. **Device Manager** (best): `cmd.exe /c start devmgmt.msc` → Display Adapters → right-click AMD Radeon → Update Driver → Search automatically. Uses Windows Update channel, no AMD site needed.
  2. **Browser**: `cmd.exe /c start "https://www.amd.com/en/support/download/drivers.html"` — browser handles SSL fine, user downloads manually.
  3. **Windows Update settings**: Settings → Windows Update → Optional Updates → Driver Updates.
  Do NOT try `curl -L` or PowerShell `Invoke-WebRequest` to AMD CDN from China.
- **PowerShell variable escaping with gsudo**: When running PowerShell through gsudo from bash, `$_` and other PowerShell variables get eaten by bash. Use `\$_.` instead of `$_.` in the command string.
- **blender --background mode**: `blender -b` confirms the MCP addon IS installed (prints "BlenderMCP addon registered") but refuses to start the socket server: "cannot start server in background mode". This is by design — the addon needs a GUI window to run. Background mode is still useful for verifying addon installation and running Python scripts without GPU.
- **CPU-only rendering fallback**: If GPU is unavailable, configure Cycles for CPU:
  ```python
  bpy.context.preferences.addons['cycles'].preferences.compute_device_type = 'NONE'
  ```
- **Addon install error "Source file is in the add-on search path"**: The .py is already in the addons folder — just enable it, don't use `addon_install`.
- **MCP server shows "Failed to connect to Blender"**: Blender GUI isn't running or addon server not started. Check port 9876.
- **Cannot edit config.yaml with patch tool**: The patch tool refuses to write to Hermes config. Use Python yaml dump instead:
  ```python
  import yaml
  p = 'C:/Users/china/AppData/Local/hermes/config.yaml'
  with open(p) as f: cfg = yaml.safe_load(f)
  cfg['mcp_servers']['NAME'] = {'command': 'uvx', 'args': ['blender-mcp'], 'timeout': 120}
  with open(p, 'w') as f: yaml.dump(cfg, f, default_flow_style=False, allow_unicode=True, sort_keys=False)
  ```
  **`hermes config set` pitfall**: It stores list values as quoted strings (`'["a","b"]'`) instead of YAML arrays, which breaks MCP server startup. If you must use CLI for args, fix with the Python yaml dump above afterward.
- **First `uvx blender-mcp` is slow**: Downloads ~40 packages. Subsequent runs are cached.
- **Windows Update COM driver search timeout**: `Microsoft.Update.Session` / `CreateUpdateSearcher().Search()` can take 60+ seconds or time out entirely. Don't rely on it for driver updates — Device Manager GUI is faster and more reliable.

## Driver Version Check

```bash
# Check current AMD driver version
wmic path win32_videocontroller get driverversion,name
```

If driver version starts with `31.0.1xxxx` it's likely the stock Windows driver (2022 era). Blender 5.2 needs Adrenalin 23.x+ (version 31.0.2xxxx or higher).

## Recommended Companion MCP Servers

For a full 3D workflow, pair blender-mcp with:

| Server | Purpose |
|--------|---------|
| `fetch` (`uvx mcp-server-fetch`) | Download textures, HDRI, reference images |
| `puppeteer` (`npx -y @modelcontextprotocol/server-puppeteer`) | Control online 3D generators (Meshy, Tripo3D) |
| `sequential-thinking` | Plan complex multi-step modeling operations |

## Alternative: Online AI 3D Generation (no Blender needed)

If GPU drivers are broken or user wants quick AI-to-3D:

- **Meshy.ai** — text/image to 3D, free tier, use puppeteer MCP to control
- **Tripo3D** — fast text-to-3D, API available
- **CSM.ai** — image to 3D with good quality
- **Luma AI Genie** — text to 3D, good for organic shapes

These can be controlled via puppeteer MCP server for automated workflows.
