---
name: pyinstaller-ngrok-integration
description: "PyInstaller EXE with ngrok tunnel for remote device access."
tags: [pyinstaller, ngrok, python, exe, tunnel, remote-access]
platforms: [windows]
---

# PyInstaller + ngrok Integration

## When to Use
- Python HTTP server needs to run as standalone EXE on Windows
- Remote clients (phone/tablet) access it via ngrok tunnel
- Same codebase serves both LAN and WAN clients

## PyInstaller Pitfalls

### 1. Hidden imports for HTTP servers
```python
# .spec file or command line
hiddenimports=['http.server', 'socketserver', 'json', 'os', 'threading']
```
Without these, EXE crashes silently on startup.

### 2. Data files bundled in EXE
```python
# In .spec file
a = Analysis(
    ['agent.py'],
    datas=[('static/', 'static/')],  # bundle static files
)
```
Access at runtime:
```python
import sys, os
if getattr(sys, 'frozen', False):
    base = sys._MEIPASS  # PyInstaller temp dir
else:
    base = os.path.dirname(__file__)
```

### 3. Console vs windowless
```python
# .spec file
exe = EXE(
    console=True,   # True = show terminal, False = hide (but no logs visible)
)
```
For servers: `console=True` so user sees logs. For GUI: `console=False`.

### 4. Kill before rebuild
```bash
taskkill /F /IM DeviceManager.exe 2>/dev/null  # must kill before overwriting
pyinstaller DeviceManager.spec
```
Windows locks running EXE files.

## ngrok Tunnel Integration

### Background process pattern
```python
# tunnel.py — run alongside EXE
from pyngrok import ngrok
ngrok.set_auth_token('TOKEN')
tunnel = ngrok.connect(8023, 'http')
print(f'PUBLIC_URL={tunnel.public_url}', flush=True)
import time
while True: time.sleep(60)
```

### Verify tunnel is alive
```bash
curl -s http://127.0.0.1:4040/api/tunnels
# If 4040 fails, try 4041 (port conflict fallback)
```

### Detect dead tunnel
```python
import urllib.request, json
try:
    r = urllib.request.urlopen("http://127.0.0.1:4040/api/tunnels", timeout=2)
    data = json.loads(r.read())
    url = data['tunnels'][0]['public_url']
except:
    url = None  # tunnel dead, need restart
```

## Client URL Routing (APK side)

When APK must support both LAN IP and ngrok domain:

```kotlin
private fun serverUrl(host: String, path: String): String {
    // Domain starts with letter, IP starts with digit
    return if (host.matches(Regex("^[a-zA-Z].*"))) "https://$host$path"
    else "http://$host:8023$path"
}
```

### Required header for ngrok
```kotlin
conn.setRequestProperty("ngrok-skip-browser-warning", "true")
```
Without this, ngrok returns HTML warning page instead of JSON response.

## Deployment Checklist

1. `taskkill /F /IM *.exe` — kill running processes
2. `pyinstaller *.spec` — rebuild EXE
3. Copy EXE to Desktop
4. `python tunnel.py` — start ngrok (note public URL)
5. Update APK default domain or user input
6. Test from remote device (phone on 4G)

## Monitoring Commands

```bash
# Check EXE running
tasklist | grep -i device

# Check ngrok status
curl -s http://127.0.0.1:4040/api/tunnels | python -m json.tool

# Check request log (status=0 = timeout)
curl -s http://127.0.0.1:4040/api/requests/http

# Check server health
curl http://127.0.0.1:8023/ping
```

## Common Issues

| Symptom | Cause | Fix |
|---------|-------|-----|
| EXE starts then crashes | Missing hidden imports | Add to .spec datas/hiddenimports |
| "Cannot overwrite EXE" | Still running | taskkill first |
| Phone timeout on ngrok | No skip-browser header | Add `ngrok-skip-browser-warning` |
| status=0 in ngrok log | Free tier bandwidth limit | Accept or upgrade |
| Tunnel URL gone | Process died | Restart tunnel.py |
