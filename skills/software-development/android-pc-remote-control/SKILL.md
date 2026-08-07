---
name: android-pc-remote-control
description: Build Android APK + PC EXE LAN remote control agents.
---

# Android + PC Remote Control Architecture

Build systems where Android phones and Windows PCs act as both controllers and agents, communicating over LAN with auto-discovery, data export, and remote shell access.

## Architecture Pattern

```
Controller (EXE/Web UI)
  | TCP :8022 (shell)           | HTTP :8023 (REST API)
Phone Agent (APK)                PC Agent (EXE)
  - Foreground service          - HTTP server
  - Data export API             - File/shell/info endpoints
  - SSH-like shell              - Receives phone data
```

## Critical Pitfalls

### Android 14+ Foreground Service Crash

**Symptom**: App crashes on FGS start with `SecurityException: Starting FGS with type specialUse requires permissions`

**Root cause**: Android 14 (SDK 34) requires explicit `FOREGROUND_SERVICE_SPECIAL_USE` permission, but `specialUse` type needs Google Play justification.

**Fix**: Use `dataSync` type instead:

```xml
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_DATA_SYNC" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />

<service android:name=".SSHService"
    android:foregroundServiceType="dataSync" />
```

```kotlin
startForeground(1, notification, 
    ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
```

### PyInstaller --noconsole Pitfall

**Problem**: `pyinstaller --onefile --noconsole` creates silent EXE. For server-type apps (HTTP servers, listeners), user double-clicks and sees nothing.

**Fix**: Omit `--noconsole` for servers:
```bash
pyinstaller --onefile --name PC_Agent agent.py
```

Also: if EXE is running, `cp` fails with "Device or resource busy" -- kill first: `taskkill /F /IM PC_Agent.exe`

### Windows Firewall Blocks LAN Connections

**Symptom**: Agent listens on `0.0.0.0:8023`, localhost works, but LAN devices timeout.

**Fix** (requires admin/gsudo):
```bash
gsudo netsh advfirewall firewall add rule name="DeviceManager_Agent" dir=in action=allow protocol=TCP localport=8023
```

### Android Hotspot NAT Limitation

**Symptom**: Phone provides hotspot, computer connects to it, but phone CANNOT reach computer's IP on that subnet. Connection timeout.

**Root cause**: Android NAT prevents the hotspot host from accessing devices on the subnet it assigned. Direction matters:
- Computer → Phone: WORKS
- Phone → Computer: BLOCKED by NAT

**Fix**: Reverse the connection direction. Make PC pull data from phone instead of phone pushing to PC:

```python
def find_phone():
    subnet = ".".join(local_ip.split(".")[:3])
    for i in range(1, 255):
        sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        sock.settimeout(0.3)
        if sock.connect_ex((f"{subnet}.{i}", 8022)) == 0:
            return f"{subnet}.{i}"
    return None
```

Run auto-pull loop every 30 seconds in PC Agent thread.

### Multiple Network Interfaces on Windows

**Symptom**: `ipconfig` shows 3+ IPs. Wrong one used for LAN communication.

**Explanation**:
- Physical NIC IP (10.x.x.x or 192.168.x.x) -- actual LAN
- 192.168.243.1, 192.168.204.1 -- Virtual adapters (VMware, Docker, WSL, Hyper-V)

**Detect physical outbound IP**:
```python
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.connect(("8.8.8.8", 80))
local_ip = s.getsockname()[0]
```

### taskkill on Windows from git-bash

`taskkill //F` fails (bash interprets `//`). Use single slash: `taskkill /F /IM name.exe`

## Deployment Checklist

### Phone Agent (APK)
1. AndroidManifest: FGS + notifications + data permissions
2. Foreground service type: `dataSync` (not `specialUse`)
3. SSH-like server on port 8022 (plain TCP, not encrypted SSH)
4. Data export to `getExternalFilesDir()/device_data/`
5. Build: `gradle assembleDebug`
6. Verify: `aapt2 dump badging app-debug.apk`

### PC Agent (EXE)
1. HTTP server on port 8023 with REST API
2. PyInstaller without `--noconsole`
3. UDP broadcast thread for LAN discovery (port 8099)
4. Auto-pull loop for reverse-connection (hotspot NAT workaround)
5. Build: `pyinstaller --onefile --name PC_Agent agent.py`
6. Firewall rule for inbound port 8023

## Data Access APIs (Android)

| Data | API | Permission |
|------|-----|-----------|
| Contacts | ContactsContract.CommonDataKinds.Phone | READ_CONTACTS |
| SMS | content://sms/ | READ_SMS |
| Call log | CallLog.Calls.CONTENT_URI | READ_CALL_LOG |
| Files | getExternalFilesDir() | READ_EXTERNAL_STORAGE |
| Device info | Build.*, ANDROID_ID | none |
| WiFi | WifiManager.connectionInfo | ACCESS_WIFI_STATE |

## Network on Main Thread

Android HTTP on main thread crashes with `NetworkOnMainThreadException`.

Quick fix for dev/testing:
```kotlin
StrictMode.setThreadPolicy(
    StrictMode.ThreadPolicy.Builder().permitAll().build()
)
```

Proper fix: wrap in `Thread{}` or coroutines.
