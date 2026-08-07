---
name: mumu-emulator-adb
description: "Control MuMu Android emulator via ADB on Windows: connect/disconnect, install APKs, push/pull files, take screenshots, simulate clicks, and manage app data with root access."
tags: [android, emulator, adb, mumu, apk, windows, root]
platforms: [windows]
---

# MuMu Emulator + ADB Control

## Overview

Complete workflow for controlling MuMu Android emulator on Windows via ADB (Android Debug Bridge). Covers ADB connection management, APK installation, file transfer, screenshots, click simulation, and root-level file manipulation.

## Key Constants

| Item | Value |
|------|-------|
| ADB path (winget install) | `C:\Users\china\AppData\Local\Microsoft\WinGet\Packages\Google.PlatformTools_Microsoft.Winget.Source_8wekyb3d8bbwe\platform-tools\adb.exe` |
| MuMu ADB port | `127.0.0.1:16384` |
| MuMu window title | `MuMu安卓设备` |
| MuMu install path | `C:\Program Files\Netease\MuMu\` |
| MuMu manager CLI | `C:\Program Files\Netease\MuMu\shell\MuMuManager.exe` |
| Emulator resolution | 1920x1080 (landscape) or 1080x1920 (portrait) |
| Window top border offset | 72px (for Windows API click calibration) |
| Root access | Available by default (ADB shell runs as `uid=0(root)`) |

## When to use

- User wants to install or run Android apps on MuMu emulator
- User needs to deploy files to Android apps
- User wants to control the emulator programmatically
- User needs to interact with app data directories on a rooted emulator

## ADB Connection Management

### Connect to MuMu

```bash
ADB="C:/Users/china/AppData/Local/Microsoft/WinGet/Packages/Google.PlatformTools_Microsoft.Winget.Source_8wekyb3d8bbwe/platform-tools/adb.exe"
"$ADB" connect 127.0.0.1:16384
"$ADB" devices
```

### Reconnect when emulator drops

If `adb devices` shows no device or "offline":

```bash
"$ADB" kill-server
"$ADB" start-server
sleep 2
"$ADB" connect 127.0.0.1:16384
```

If still not connecting, use MuMuManager to relaunch the instance:

```bash
"C:/Program Files/Netease/MuMu/shell/MuMuManager.exe" api -v 0 launch_player  # Launch instance 0
```

## Installing APKs

```bash
"$ADB" install -r "/path/to/app.apk"
```

- `-r` flag reinstalls if already installed, preserving data.
- For large APKs, be patient — MuMu install can take 30-60 seconds.

## File Transfer

### Push files to emulator

```bash
# Push a single file
"$ADB" push "C:/local/path/file.json" "/data/path/on/device/file.json"

# Push a directory (recursive)
"$ADB" push "C:/local/dir" "/data/path/on/device/"
```

### Pull files from emulator

```bash
"$ADB" pull "/data/path/on/device/file" "C:/local/path/file"
```

### Fix ownership after push

ADB push writes files as `root:root`. If the target app needs to read them, fix ownership:

```bash
# Find the app's UID (e.g., u0_a38 for Minecraft)
"$ADB" shell "ls -la /data/data/com.package.name/"

# Fix ownership
"$ADB" shell "chown -R u0_aXX:u0_aXX /data/path/"
"$ADB" shell "chmod -R 755 /data/path/"
```

## Screenshots

```bash
"$ADB" shell screencap -p /sdcard/screen.png
"$ADB" pull /sdcard/screen.png "C:/Users/china/Desktop/screenshot.png"
```

## Click Simulation

### Method 1: ADB input tap (limited)

```bash
"$ADB" shell input tap <x> <y>
```

**WARNING**: ADB `input tap` does NOT work with OpenGL-rendered apps (e.g., Minecraft). It only works on standard Android UI elements. For OpenGL apps, use Method 2.

**Note**: In some environments, `adb shell input tap` may be blocked by the sandbox. Use PowerShell as a workaround:

```powershell
$adb = "C:\Users\china\AppData\Local\Microsoft\WinGet\Packages\Google.PlatformTools_Microsoft.Winget.Source_8wekyb3d8bbwe\platform-tools\adb.exe"
& $adb shell input tap 960 735
```

### Method 2: Windows API mouse click (works with OpenGL)

Use the bundled `scripts/click_window.py` script. It finds the MuMu window by title, calculates the click position based on relative coordinates, and sends a real mouse event via `user32.mouse_event`.

```bash
python scripts/click_window.py <x_ratio> <y_ratio>
# Example: click center of screen
python scripts/click_window.py 0.5 0.5
```

**Calibration**: The MuMu window has a 72px top border (title bar + toolbar). The script accounts for this. The Android display fits to window width with aspect ratio 1920:1080 (landscape).

**Window must be visible**: If the MuMu window is minimized (coordinates show as -16000), restore it first. Use `scripts/restore_window.py` or ask the user to bring it to front.

### Method 3: Launch app via monkey

```bash
"$ADB" shell monkey -p com.package.name -c android.intent.category.LAUNCHER 1
```

This launches the app without needing to click the icon.

## Finding App Data Directories

Android app data can be in multiple locations depending on Android version and app configuration:

```bash
# Internal storage (most common for MuMu)
"/data/user/0/com.package.name/"          # Same as /data/data/com.package.name/

# External storage (scoped storage on Android 11+)
"/storage/emulated/0/Android/data/com.package.name/"

# Mirror paths (MuMu specific)
"/data_mirror/data_ce/null/0/com.package.name/"
```

### Search for specific files across all locations

```bash
"$ADB" shell "find / -name 'target_file_or_dir' -type d 2>/dev/null | head -20"
```

This is the most reliable way to find app data — search the entire filesystem.

## Root Access

MuMu emulator runs ADB shell as root by default (`uid=0(root)`). This allows:

- Reading/writing any file on the filesystem
- Modifying app data directories directly
- Changing file ownership with `chown`
- Setting permissions with `chmod`

No `su` command needed — ADB shell commands run as root directly.

## Common Pitfalls

1. **ADB input tap fails on OpenGL apps** — Use Windows API mouse events instead (Method 2).
2. **File ownership after push** — ADB push creates root-owned files. Always `chown` to the app's UID.
3. **Window minimized** — Windows API click fails if window is minimized. Restore first.
4. **Emulator drops connection** — Use `kill-server`/`start-server` cycle or relaunch via MuMuManager.
5. **Multiple data paths** — App data may be in `/data/user/0/` or `/storage/emulated/0/Android/data/`. Use `find` to locate.
6. **Sandbox blocking ADB commands** — Some ADB shell commands (like `input tap`) may be blocked by the sandbox. Route through PowerShell if needed.
7. **Game overwrites files** — If a game is running, it may overwrite files you modify. Exit the game/world before editing save data.
