---
name: android-device-diagnosis
description: Diagnose Android app crashes, system state, and device health via ADB — logcat, tombstones, ANR analysis, package inspection, and permission audits.
version: 1.0.0
category: devops
triggers:
  - User asks why an Android app crashes, freezes, or behaves oddly
  - Debugging Android apps from a Windows desktop
  - Android device health check (storage, memory, root detection, bloatware)
  - Inspecting app install sources, permissions, battery optimization
platforms: [windows]
---

# Android Device Diagnosis via ADB

## Setup

### Install ADB on Windows (one-liner)
```bash
cd ~ && curl -L -o platform-tools.zip "https://dl.google.com/android/repository/platform-tools-latest-windows.zip" \
  && unzip -o platform-tools.zip -d platform-tools \
  && ADB=~/platform-tools/platform-tools/adb.exe
```
Store `$ADB` for reuse across commands.

### Enable USB Debugging on phone
1. Settings → About Phone → tap "Build number" 7 times → Developer Options
2. Developer Options → USB Debugging → ON
3. Connect USB → phone popup → "Allow" (check "Always allow")

Verify: `$ADB devices` → should show `device` (not `unauthorized`)

---

## Quick Diagnostics

### Device overview
```bash
$ADB shell getprop ro.product.manufacturer   # Xiaomi / Samsung / etc
$ADB shell getprop ro.product.model          # Model number
$ADB shell getprop ro.build.version.release  # Android version
```

### App crash triage (Snapchat, Instagram, etc.)
```bash
# Check install source (Play Store = com.android.vending, sideloaded = null)
$ADB shell pm list packages -i | grep <package>

# Version and install date
$ADB shell dumpsys package <package> | grep -E "versionName|firstInstallTime|lastUpdateTime"

# Previous crash records (native crashes)
$ADB shell "grep -l -i <app-name> /data/tombstones/trace_* 2>/dev/null"

# ANR (App Not Responding) records
$ADB shell "grep -l -i <app-name> /data/anr/* 2>/dev/null"

# Storage pressure
$ADB shell df -h /data
```

### Live crash capture
```bash
# Clear log buffer, then start watching
$ADB logcat -c
$ADB logcat | grep -i "<app-filter>"
# → Reproduce crash on phone, watch output
```

### Root / tamper detection
```bash
$ADB shell "which su 2>/dev/null; which magisk 2>/dev/null; ls /data/adb/magisk 2>/dev/null"
```
No output = clean. Many apps (Snapchat, banking) crash on rooted devices.

---

## Common Root Causes (by symptom)

| Symptom | Most Likely Cause | Check |
|---------|------------------|-------|
| App crashes on launch | Root detected, or corrupted cache | Root check, clear cache |
| Auto-logout (Instagram, etc.) | Server-side: VPN IP hopping, multi-device login, or account flagged | Not a phone issue |
| Intermittent crash | Xiaomi/OPPO battery optimization killing background processes | `dumpsys deviceidle` |
| "App not installed" after APK | Signature mismatch with existing install | Uninstall old version first |
| Fresh-install crash | Missing permissions or Play Integrity failing | Check permissions, install source |

## Pitfalls

- **`df -h /data` may fail in some shells** — the `/data` path gets parsed as a Windows path by git-bash. Use `$ADB shell "df -h /data"` (quoted) or switch to cmd.
- **`unauthorized` status** — phone popup wasn't accepted. Re-plug USB or revoke/re-enable USB debugging.
- **tombstones require root on some devices** — Android 12+ restricts access to `/data/tombstones/`.
- **Instagram/Snapchat auto-logout** is almost always server-side (IP change, multi-device, account flagging), not a phone bug. Don't waste time on client-side diagnosis.
