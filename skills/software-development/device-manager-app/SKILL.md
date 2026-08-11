---
name: device-manager-app
description: "Android Device Manager: PC Agent + phone discovery + relay."
tags: [android, kotlin, pc-agent, nat-relay, udp-broadcast, device-discovery, mumu, gradle]
platforms: [windows]
---

# Device Manager App

## Overview

Three-component remote control system: **Phone APP** (Android/Kotlin) + **PC Agent** (Python) + **NAT Relay** (Python HTTP). Phone exports device data and uploads to PC. Supports same-LAN (auto-discovery) and cross-network (relay) modes.

## Project Structure

| Component | Path | Language |
|-----------|------|----------|
| Phone APP | `C:\Users\china\device_manager\android_app\` | Kotlin |
| PC Agent | `C:\Users\china\device_manager\pc_agent\agent.py` | Python |
| NAT Relay | `C:\Users\china\device_manager\nat_relay_http.py` | Python |
| APK output | `android_app\app\build\outputs\apk\debug\app-debug.apk` | — |
| Final APK | `C:\Users\china\Desktop\DeviceManager.apk` | — |

## Key Architecture

### Three-Phase Discovery (Phone → PC)

1. **Phase 1**: Quick-check known IPs (gateway `.1`, emulator `10.0.2.2`)
2. **Phase 2**: Wait for UDP broadcast on port 8099 (up to 7s — PC broadcasts every 5s)
3. **Phase 3**: Parallel HTTP scan (30 threads, 254 IPs × 800ms timeout each)

### PC Agent

- Listens on `0.0.0.0:8023` for HTTP requests
- UDP broadcasts `{"type":"pc_agent","port":8023}` every 5 seconds
- Auto-pull: scans subnet for phone on port 8022 every 30s
- Endpoints: `/info`, `/ping`, `/upload_stream`, `/phone_data`, etc.

### Auto-Export Timing

**Critical**: APP auto-export must wait for `pcFound=true` before firing. Previous bug: fixed 3-second delay triggered export with empty PC IP. Fix: poll `pcFound` every 500ms for up to 15s, only trigger export when found or timeout.

```kotlin
Thread {
    var waited = 0
    while (!pcFound && waited < 30) {
        Thread.sleep(500); waited++
    }
    if (pcFound) {
        Thread.sleep(500)
        runOnUiThread { exportAndSend() }
    }
}.start()
```

## Build → Test → Deploy Workflow

User prefers: **build once, test once, copy to Desktop, stop**. Do NOT rebuild and re-test the same changes repeatedly.

```bash
# 1. Build
cd "C:/Users/china/device_manager/android_app"
"C:/Users/china/gradle/gradle-8.13/bin/gradle.bat" assembleDebug

# 2. Test on MuMu
ADB="C:/Users/china/AppData/Local/Microsoft/WinGet/Packages/Google.PlatformTools_Microsoft.Winget.Source_8wekyb3d8bbwe/platform-tools/adb.exe"
$ADB -s emulator-5554 install -r "app/build/outputs/apk/debug/app-debug.apk"
$ADB -s emulator-5554 shell am force-stop com.devicemgr.app
$ADB -s emulator-5554 logcat -c
$ADB -s emulator-5554 shell am start -n com.devicemgr.app/.MainActivity
sleep 10
$ADB -s emulator-5554 logcat -d | grep -i "DeviceMgr" | tail -20

# 3. Deploy to Desktop
cp "app/build/outputs/apk/debug/app-debug.apk" "C:/Users/china/Desktop/DeviceManager.apk"
```

## Network Debugging from MuMu

MuMu uses NAT: host PC appears as `10.0.2.2`. For real-device testing:

```bash
# Check connectivity from phone
$ADB shell "ping -c 2 <pc_ip>"
$ADB shell "curl -s -m 2 http://<pc_ip>:8023/ping"

# Check port listening on PC
netstat -an | grep 8023

# Check firewall (all profiles disabled = open)
powershell.exe -Command "Get-NetFirewallProfile | Select-Object Name,Enabled"
```

## Pitfalls

1. **MuMu host IP is 10.0.2.2** — Phase 1 must include this for emulator testing
2. **UDP wait must exceed broadcast interval** — PC broadcasts every 5s, so Phase 2 needs ≥7s
3. **Auto-export race condition** — Never trigger export before pcFound is set
4. **Don't re-test same build** — Build once, test on MuMu, copy APK, done
5. **Serial scan is slow** — Always use parallel (30+ threads) for Phase 3 subnet scan
6. **Real device vs MuMu networks differ** — Real device sees PC at router-assigned IP; MuMu sees it at 10.0.2.2
7. **frp download** — Use curl with `-L` flag (GitHub redirects). Extract with Python zipfile if Windows unzip has permission issues
8. **Domain vs IP URL construction** — When APK input contains a ngrok domain (e.g., `guy-edging-sludge.ngrok-free.dev`), hardcoded `http://$pcIp:8023/...` fails because ngrok uses `https://domain` (no port). Fix: add a `serverUrl()` helper that detects domain vs IP:
   ```kotlin
   private fun serverUrl(host: String, path: String): String {
       return if (host.matches(Regex("^[a-zA-Z].*"))) "https://$host$path"
       else "http://$host:8023$path"
   }
   ```
   Replace all `URL("http://$pcIp:8023/endpoint")` with `URL(serverUrl(pcIp, "/endpoint"))` for key endpoints (`/phone_data`, `/delete_uploads`, `/upload_stream`).

9. **ngrok browser interstitial blocks API calls** — ngrok free tier injects an HTML warning page for requests without specific headers. Fix: add `ngrok-skip-browser-warning: true` header to ALL API connections:
   ```kotlin
   conn.setRequestProperty("ngrok-skip-browser-warning", "true")
   ```
   Must be added to phone_data, delete_uploads, AND upload_stream connections.

10. **Auto-fill overwrites manual input** — When PC discovery finds a LAN IP, it calls `pcIpInput.setText(ip)` unconditionally, overwriting user-entered ngrok domain. Fix: guard with `isNullOrEmpty()`:
    ```kotlin
    if (pcIpInput.text.isNullOrEmpty()) pcIpInput.setText(ip)
    ```
    Apply to ALL 3 discovery sites (checkIP, UDP listener, full scan).

11. **ngrok tunnel dies silently** — Background `python -c` process exits without error. Use nohup + log file for persistence, or check `curl http://127.0.0.1:4040/api/tunnels` to verify alive.

12. **Upload requests show status=0 in ngrok log** — This means the request was started but never completed (client timeout or network drop). Normal for large files over free tier. Increase client timeout (300000ms for upload_stream) and accept partial failures.

13. **Verify APK is actually installed** — After rebuilding APK, old version may still be running on phone. Check: build time vs source time, and verify key strings exist in dex:
    ```python
    import zipfile
    with zipfile.ZipFile("app.apk") as z:
        dex = b"".join(z.read(n) for n in z.namelist() if n.endswith(".dex"))
        assert b"your_new_string" in dex  # confirm latest code
    ```

## Public Network Tunnel (ngrok)

When phone and PC are NOT on same LAN, use ngrok to expose PC Agent to internet.

### Setup (one-time)
```python
# Install
pip install pyngrok

# Auth token (free, from https://dashboard.ngrok.com/get-started/your-authtoken)
ngrok.set_auth_token('YOUR_TOKEN_HERE')
```

### Run Tunnel
```python
# Background process — keep alive
python -c "
from pyngrok import ngrok
ngrok.set_auth_token('YOUR_TOKEN')
tunnel = ngrok.connect(8023, 'http')
print(f'PUBLIC_URL={tunnel.public_url}', flush=True)
import time
while True: time.sleep(60)
"
```

### Monitoring
```bash
# Check tunnel status (ngrok web dashboard runs on port 4040/4041)
curl -s http://127.0.0.1:4040/api/tunnels | python -m json.tool
# View request log (status=0 means timeout/drop)
curl -s http://127.0.0.1:4040/api/requests/http
```

### ngrok Free Tier Limitations
- **URL changes on restart**: every process kill → new random subdomain
- **Bandwidth**: slow, ~100KB/s typical
- **Connection drops**: status=0 in request log = request timed out mid-transfer
- **Concurrent limit**: ~40 connections max
- **Browser warning page**: ngrok injects HTML interstitial that blocks API clients unless bypassed

### Cloudflare Tunnel Alternative (free, no registration)
More stable than ngrok free tier, but needs manual install of `cloudflared` binary.

## Pitfalls
