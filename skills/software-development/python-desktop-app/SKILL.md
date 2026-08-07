---
name: python-desktop-app
description: "PyInstaller: package Python apps as Windows EXE bundles."
tags: [python, pyinstaller, exe, desktop, tkinter, packaging]
trigger: PyInstaller | 打包EXE | 桌面应用 | python打包 | desktop app | tkinter打包 | onefile
---

# Python Desktop App Packaging (Windows)

## Quick Recipe

```bash
# Build single-file EXE (no console window)
python -m PyInstaller --onefile --windowed --name "AppName" --clean app.py
# Output: dist/AppName.exe
```

## Pitfalls

### --noconsole vs server/daemon apps
DO NOT use `--windowed` / `--noconsole` for apps that listen on a port or run as a background server. Users double-click the EXE, see nothing, think it's broken. Use console mode for server apps so the user sees status output:
```bash
# Server/daemon — needs visible console
pyinstaller --onefile --name "MyAgent" app.py
# GUI app (tkinter/PyQt) — hide console
pyinstaller --onefile --windowed --name "MyApp" app.py
```

### Windows firewall for network apps
If the EXE listens on a TCP port, Windows firewall blocks it by default. Add a rule (needs admin / gsudo):
```bash
gsudo netsh advfirewall firewall add rule name="MyApp" dir=in action=allow protocol=TCP localport=8023
```

### Killing running EXE before replacing
`taskkill /F /IM MyAgent.exe` before overwriting the .exe file, otherwise "Device or resource busy".

### Missing methods crash at runtime
PyInstaller bundles all imports, but `AttributeError` on missing methods still happens — the bundle succeeds, but the app crashes when user clicks a button. Always run a smoke test before declaring success:
```bash
python -c "import app; print('Import OK')"
```

### First run is slow
The `--onefile` EXE unpacks to `%TEMP%\_MEIxxxxxx` on every launch. First cold start can take 3-8 seconds for a 15-20MB bundle. Subsequent runs are faster if temp is cached.

### tkinter works out of the box
No special flags needed — PyInstaller auto-detects tkinter from imports.

### Background processes from EXE
If the app starts a web server (Flask/http.server) or background thread, the process won't terminate cleanly when user closes the window. Register atexit handlers or check `root.wm_state()` periodically.

### Icon embedding
```bash
--icon=path/to/icon.ico
```
Must be `.ico` format. Use `--icon=NONE` to skip.

## Size expectations
- Minimal tkinter app: 12-15 MB
- With paramiko (SSH): 18-22 MB  
- With pandas/numpy: 60-100 MB

## Build script template (build.bat)
```bat
@echo off
call venv\Scripts\activate.bat 2>nul || python -m venv venv && call venv\Scripts\activate.bat
pip install pyinstaller
pyinstaller --onefile --windowed --name "AppName" --clean app.py
echo Done: dist\AppName.exe
pause
```

## Distribute
Copy `dist/AppName.exe` to Desktop for one-click access. No installer needed for internal tools.
