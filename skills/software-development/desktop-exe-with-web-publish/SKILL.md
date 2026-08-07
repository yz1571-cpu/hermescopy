---
name: desktop-exe-with-web-publish
description: Tkinter EXE apps publishing data to GitHub Pages.
tags: [tkinter, pyinstaller, exe, github-pages, paramiko, desktop-app, static-site]
trigger: 做EXE | 桌面应用 | 做个app | tkinter | PyInstaller打包 | 发布到网页 | GitHub Pages | 关机不影响
---

# Desktop EXE + GitHub Pages Publishing

Build tkinter desktop apps (packaged as EXE via PyInstaller) that do local operations (SSH, scanning, data collection) and publish results to GitHub Pages so data stays accessible after shutdown.

## User Preference (IMPORTANT)
- **Tools = EXE desktop app**, not Flask/web server. User explicitly rejected web-first approach.
- **Data = GitHub Pages**, so it persists after computer shutdown. Not localhost.
- **Don't ask** which format — default to EXE + web publish unless user says otherwise.

## Architecture

```
Desktop EXE (tkinter)          GitHub Pages (static)
┌─────────────────┐           ┌──────────────────┐
│ Scan / SSH /    │  push     │ index.html       │
│ Terminal /      │ ──────►   │ devices.json     │
│ File Browse /   │  git      │ files.json       │
│ Download        │           │ files/* (binary) │
└─────────────────┘           └──────────────────┘
```

## Stack
- **GUI**: tkinter + ttk (built-in, no pip install needed)
- **SSH**: paramiko
- **Scanning**: python-nmap
- **Packaging**: `pyinstaller --onefile --windowed --name AppName app.py`
- **Publishing**: `gh` CLI + git (must be authed: `gh auth login`)

## Key Pitfalls

### 1. Mihomo VPN returns fake IP via socket.connect
`socket.connect(("8.8.8.8", 80))` returns 198.18.x.x (Mihomo virtual NIC).
**Fix**: Parse ipconfig output with GBK encoding, filter out 198.18.x.x:
```python
import subprocess, re
result = subprocess.run(['ipconfig'], capture_output=True)
text = result.stdout.decode('gbk', errors='replace')
ips = re.findall(r'IPv4.*?(\d+\.\d+\.\d+\.\d+)', text)
real_ips = [ip for ip in ips if not ip.startswith('198.18.')]
```

### 2. tkinter method references
All methods bound to `command=` must be defined on the class. Missing method = instant `AttributeError` crash.

### 3. PyInstaller + paramiko
Works without hidden-imports. Standard `--onefile --windowed` sufficient. ~18MB EXE.

### 4. ipconfig encoding on Windows git-bash
`subprocess.run(['ipconfig'], capture_output=True, text=True)` fails with UnicodeDecodeError (Chinese Windows uses GBK). Must use `.decode('gbk', errors='replace')` on raw bytes.

### 5. GitHub Pages publish flow
```python
# 1. Generate static files in web/ dir
# 2. git init (if first time), add, commit
# 3. git push -u origin main --force
# 4. Pages auto-deploys at https://{user}.github.io/{repo}/
```
Requires `gh` CLI logged in: `gh auth login` (browser OAuth flow).

## Build Command
```bash
python -m PyInstaller --onefile --windowed --name "DeviceManager" --clean app.py
# Output: dist/DeviceManager.exe (~18MB)
```

## When to Use This vs Flask
- **This pattern**: User wants a double-click EXE, runs independently, data lives online
- **Flask**: User wants real-time interactive web UI with server-side state, doesn't need persistence
