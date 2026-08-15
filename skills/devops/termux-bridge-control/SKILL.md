---
name: termux-bridge-control
description: Control Android phone via Termux bridge (PRoot→native). Quick reference for common phone operations without asking user to run commands.
tags: [android, termux, bridge, phone-control, automation]
---

# Termux Bridge Phone Control

## Trigger
User asks to: check battery, send SMS, get location, show notification, read clipboard, open URL, vibrate, take photo, or any phone operation.

## Architecture
```
PRoot Ubuntu ──curl POST──→ Bridge (port 8765) ──→ native Termux ──→ Android API
```

## Health Check (do this FIRST)
```bash
curl -s -m 3 http://127.0.0.1:8765/
# {"out":"","err":"","rc":0} = bridge alive
# timeout/refused = bridge down, tell user to run: python3 ~/b.py
```

## Quick Commands

| Operation | Bridge Command |
|-----------|---------------|
| Battery | `termux-battery-status` |
| GPS (slow, 15-30s) | `termux-location -p gps` |
| GPS fast | `termux-location -p network` |
| Toast popup | `termux-toast "message"` |
| Clipboard read | `termux-clipboard-get` |
| Clipboard write | `termux-clipboard-set <<< "text"` |
| Open browser | `termux-open-url https://...` |
| Dial phone | `termux-open-url tel:1234567890` |
| SMS prefill | `termux-open-url sms:1234567890?body=hello` |
| Send SMS | `termux-sms-send -n NUMBER "text"` |
| Vibrate | `termux-vibrate` |
| Take photo | `termux-camera-photo /sdcard/photo.jpg` |
| Network IP | `ifconfig \| grep 'inet '` |
| WiFi info | `termux-wifi-connectioninfo` |
| Volume | `termux-volume` |
| TTS speak | `termux-tts-speak "hello"` |

## Usage Pattern
```bash
# Standard call
curl -s -m 10 -X POST -d 'COMMAND' http://127.0.0.1:8765/
# Response: {"out":"...","err":"...","rc":0}
```

## Network & Hotspot Discovery

### Hotspot Subnet
- Phone hotspot subnet varies: observed 10.182.188.x, could also be 192.168.43.x or 192.168.49.x
- Phone IP shown via: `ifconfig | grep 'inet '` or `termux-wifi-connectioninfo`
- wlan2 interface is typically the hotspot AP interface

### Hotspot Client Discovery (use PRoot, not bridge)
- **PRoot socket scanning WORKS** for finding devices on the hotspot subnet
- Use Python `socket.connect()` with `concurrent.futures.ThreadPoolExecutor(100)` from PRoot
- **Bridge fails** for complex scan scripts (semicolons, loops return `"fail"` / `"rc": -1`)
- Scan strategy: port 445 = Windows (SMB), port 22 = SSH, port 3389 = RDP, port 135 = Windows RPC
- Typical result: hotspot gateway is .1 (often the Windows PC if it's the first client)

### Hotspot Client Detection Ports
| Port | Service | Indicates |
|------|---------|-----------|
| 445 | SMB | Windows machine |
| 135 | MS-RPC | Windows machine |
| 139 | NetBIOS | Windows machine |
| 22 | SSH | Linux/Mac/macOS or Windows with OpenSSH |
| 3389 | RDP | Windows with Remote Desktop enabled |
| 902/912 | VMware | Windows running VMware |

### Windows OpenSSH Server Setup (run on Windows as admin PowerShell)
```powershell
# Install SSH server
Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
# Start and auto-start
Start-Service sshd
Set-Service -Name sshd -StartupType Automatic
# Enable password auth (if needed)
# Edit C:\ProgramData\ssh\sshd_config: uncomment PasswordAuthentication yes
Restart-Service sshd
```

### Cross-Network Remote Access
- Same hotspot: scan from PRoot, SSH directly
- Different networks: use **Tailscale** (free, install on both devices, virtual LAN)
- Alternative: **ngrok** (`ngrok tcp 22` on remote, then `ssh user@addr -p port`)
- Tailscale preferred: stable IPs, no port limits, free tier sufficient

## BLE Device Reverse Engineering

For apps that control BLE devices (smart glasses, wearables, IoT):

1. **Extract APK** from phone (see `references/apk-reverse-engineering.md`)
2. **Search for JS/config files** in assets/ — often contain plain-text protocol specs
3. **Extract BLE UUIDs** from DEX files via regex on raw bytes
4. **Analyze frame format** — look for magic bytes, direction flags, command dispatch
5. **Build control script** — use `templates/ble_control.py` as starting point, run on native Termux with `pip install bleak`

Key workflow: analyze on native side (APK lives there), extract only small files (JS, JSON) to PRoot for deeper analysis, build control script and deploy back to native Termux.

## File Transfer: PRoot → Phone Download (IMPORTANT)

PRoot overlay FS means files written in PRoot are **invisible** to native Termux. To get generated files (PPTX, PDF, images) to the phone where WeChat/file managers can see them:

### Pattern A: HTTP server + curl download (files < 100MB)
```bash
# 1. Start HTTP server in PRoot (background=true)
python3 -m http.server 9876 --directory /root

# 2. URL-encode the filename (Python urllib.parse.quote)
#    e.g. "科技成果转化.pptx" → "%E7%A7%91%E6%8A%80..."

# 3. Bridge: curl download to native Download folder
curl -s -X POST -d "curl -o /data/data/com.termux/files/home/storage/shared/Download/FILENAME 'http://localhost:9876/ENCODED'" http://127.0.0.1:8765/

# 4. Kill the HTTP server process
```
Best for: any file that exists in PRoot and needs to reach phone storage.

### Pattern B: printf + base64 decode (files < 500KB, no server needed)
```python
import base64
# 1. Read file in PRoot, base64 encode
b64 = base64.b64encode(open("file","rb").read()).decode()

# 2. Bridge: printf b64 string to native file (alphanumeric = no shell issues)
curl -s -X POST -d 'printf {b64} > /data/data/com.termux/files/home/s.b64' http://127.0.0.1:8765/

# 3. Bridge: decode on native side
curl -s -X POST -d 'base64 -d /data/data/com.termux/files/home/s.b64 > /data/data/com.termux/files/home/output.ext' http://127.0.0.1:8765/
```
Best for: small scripts, configs, extracted APK resources.

### Pattern C: Analyze in-place + extract small files (large binaries like APK)
For large files (>10MB) that can't be transferred:
1. Analyze on the side where the file lives (e.g., native Termux for APKs)
2. Extract only the small files you need (JS, XML, specific resources)
3. Transfer extracted files via Pattern A or B
```bash
# Example: extract APK resource on native side
# Bridge: python3 script that reads zip, writes small file
# Then transfer the small file via HTTP server
```

### Default target
Always put generated files in `/storage/shared/Download/` — user opens WeChat and sends from there directly.

### Pitfalls
- **Native Termux has `curl` but NOT `wget`** — always use curl on native side
- **Chinese filenames**: URL-encode them for the HTTP URL, but the `-o` output path can use ASCII fallback names to avoid shell quoting hell
- **Bridge can't handle multi-line python scripts via echo/printf** — shell quoting breaks. The HTTP pattern avoids this entirely.
- **Kill server after transfer** — don't leave port 9876 bound
- **PRoot `cp` to native paths fails silently** — the overlay means native paths don't exist from PRoot's perspective
- **printf with b64 is shell-safe** — base64 output is alphanumeric + `/+=`, no shell metacharacters. Use this for small file injection.
- **Large files (>50MB) via HTTP may timeout** — use 120s+ timeout on curl, or analyze in-place instead

## Video/Audio Acquisition & Analysis

### Downloading video/audio with yt-dlp (from PRoot)
yt-dlp works from PRoot Ubuntu for Bilibili, YouTube, etc.:
```bash
pip install yt-dlp --break-system-packages  # may take a while, retry on timeout
# Download best audio only (m4a, no ffmpeg needed for extraction):
yt-dlp -f 'bestaudio/best' -o "output.%(ext)s" "URL"
# With audio extraction to mp3 (needs ffmpeg — often unavailable):
yt-dlp -f 'bestaudio/best' --extract-audio --audio-format mp3 -o "output.%(ext)s" "URL"
```
**Bilibili auth**: use `--cookies-from-browser chrome` or `--cookies cookies.txt` for 4K/premium formats.

### ffmpeg availability
`apt-get install ffmpeg` frequently times out (120s+) on this Termux. If unavailable:
- Use yt-dlp without `--extract-audio` to keep original m4a format
- Parse m4a containers with pure Python (see below)
- Transfer m4a to a machine with ffmpeg for full analysis if needed

### Pure Python MP4/M4A container parsing (no ffmpeg, no librosa)
When audio libraries are unavailable (pydub breaks on Python 3.14 due to removed `audioop`), parse the container directly:

```python
import struct
def parse_m4a_info(filepath):
    with open(filepath, 'rb') as f: data = f.read()
    info = {}
    # Walk top-level boxes
    pos = 0
    while pos < len(data) - 8:
        size = struct.unpack('>I', data[pos:pos+4])[0]
        btype = data[pos+4:pos+8].decode('ascii', errors='ignore')
        if size < 8: break
        if btype == 'mvhd':  # movie header → duration
            ver = data[pos+8]
            if ver == 0:
                ts = struct.unpack('>I', data[pos+20:pos+24])[0]
                dur = struct.unpack('>I', data[pos+24:pos+28])[0]
            else:
                ts = struct.unpack('>I', data[pos+28:pos+32])[0]
                dur = struct.unpack('>Q', data[pos+32:pos+40])[0]
            info['duration'] = dur / ts if ts else 0
        pos += size
    return info
```
This gets duration + sample rate. For full spectral analysis (BPM, key, instruments), you need librosa/ffmpeg which may not be available on Termux — fall back to:
- Content-based style inference (search web for the video's genre/context)
- Generate Suno-style prompt based on video description (see songwriting-and-ai-music skill)

### Python 3.14 audio library gotcha
Python 3.14 removed the `audioop` module. Consequences:
- **pydub** breaks: tries `import audioop`, fallback `import pyaudioop` doesn't exist on PyPI
- **librosa** install may fail on ARM64 Termux due to numpy/scipy build issues
- Workaround: pure Python container parsing (above) + web search for style context

## Pitfalls
- **Always check bridge first** before telling user to run anything manually
- **Phone numbers get redacted** in bridge output (shown as ****). Verify indirectly.
- **GPS needs -m 30** timeout, first fix can be slow
- **termux-toast blocks** until toast disappears, use -m 10
- **f-strings break** through bridge. Use % formatting in deployed scripts.
- **Bridge output is JSON** with out/err/rc fields. Parse properly.
- **Complex bridge commands fail**: semicolons, for-loops, pipes often return `"fail"` or `"rc": -1`. Wrap multi-step commands in a single Python script or use heredoc to create a script file on bridge side, then execute it.
- **PRoot can't see hotspot interface**: wlan2/hotspot NIC not visible inside PRoot. But PRoot CAN scan the hotspot subnet via socket connections.
- **PRoot socket scanning WORKS from PRoot**: Use `concurrent.futures.ThreadPoolExecutor(100)` for fast parallel scanning. Scanning 254 IPs x 6 ports takes ~15 seconds.
- **Windows SSH not installed by default**: Must run `Add-WindowsCapability` as admin. Don't waste time looking for port 22 on a fresh Windows — it won't be there.
- **SSH scan from bridge fails**: Don't try Python socket scans via bridge — the heredoc/script injection breaks. Always scan from PRoot side.

## MCP Tools Available (after restart)
- `mcp_phone_bridge_run` - run any command via bridge
- `mcp_phone_phone_battery` - battery status
- `mcp_phone_phone_location` - GPS location
- `mcp_phone_phone_toast` - show toast
- `mcp_phone_phone_clipboard` - read clipboard
- `mcp_phone_phone_open_url` - open URL
- `mcp_phone_phone_vibrate` - vibrate
- `mcp_phone_phone_sms` - send SMS
