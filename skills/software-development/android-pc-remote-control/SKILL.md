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

## Debugging Priority Order (CHECK BASICS FIRST)

When phone can't find PC, check in THIS order before touching scan algorithms:

1. **Is the agent actually running?** Check port locally:
   ```python
   s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
   print("OPEN" if s.connect_ex(('127.0.0.1', 8023)) == 0 else "CLOSED")
   ```
   If CLOSED → agent crashed or was never started. Fix that first.

2. **Windows Firewall blocking inbound?** Localhost works but LAN devices timeout:
   ```bash
   # Requires admin — use gsudo from git-bash:
   gsudo netsh advfirewall firewall add rule name="DeviceManager TCP 8023" dir=in action=allow protocol=TCP localport=8023
   gsudo netsh advfirewall firewall add rule name="DeviceManager UDP 8099" dir=in action=allow protocol=UDP localport=8099
   ```
   Without admin, `netsh` fails silently (garbled GBK output = "需要管理员权限").

3. **Same network/subnet?** Verify both devices see IPs in the same range.

4. **Cleartext HTTP blocked?** (See pitfall below.)

5. **Only THEN** look at scanning algorithm improvements.

**Lesson from 5 sessions of debugging**: Steps 1-2 solved it every time. The HTTP scan algorithm was never the actual problem.

## NAT Traversal via HTTP Long-Polling (No Port Forwarding)

For cross-network control without port forwarding or third-party overlay networks, use HTTP long-polling through a public relay server. All connections are **outbound** — both PC and phone initiate connections to the relay, which means any NAT/firewall is trivially penetrated.

```
[Phone APP] ──POST /command──> [Relay on VPS:8026] <──GET /poll── [PC Agent]
                                 (public VPS)
[Phone APP] <──HTTP response── [Relay] <──POST /response── [PC Agent]
```

### Relay Server (nat_relay_http.py)
- Pure stdlib Python (no third-party deps)
- **Must use ThreadedHTTPServer** (not plain HTTPServer) — the poll endpoint blocks 55s per connection while commands need concurrent handling
- Endpoints: POST /register, GET /poll, POST /command, POST /response, GET /devices
- Deploy on any public VPS, port 8026

### PC Agent relay mode
```bash
python agent.py --relay VPS_IP:8026 --device-id my-pc-001
```
- Registers once via POST /register, then loops GET /poll?device_id=xxx (55s timeout)
- When command arrives: execute locally, POST /response back to relay
- `http_register_loop()` handles register + long-poll + command execution

### Phone APP relay UI
APP has relay section with: Relay Server input, Device ID input, Command input, Check Online button, Send Command button. Uses `httpPostJson()` helper for HTTP POST.

### Critical pitfall: relay forward via public IP FAILS
The first approach was: relay receives command, HTTP-forwards to PC's public IP. This **always fails** because the PC's "public IP" is the router's external IP, not directly routable to the PC behind NAT. The fix is long-polling: PC initiates outbound connection, relay pushes commands through that existing connection.

### Critical pitfall: ThreadedHTTPServer required
Plain `http.server.HTTPServer` processes one request at a time. The /poll endpoint blocks for 55s, so /command requests queue and timeout. Must subclass:
```python
class ThreadedHTTPServer(http.server.HTTPServer):
    def process_request(self, request, client_address):
        t = threading.Thread(target=self.process_request_thread, args=(request, client_address))
        t.daemon = True
        t.start()
    def process_request_thread(self, request, client_address):
        try:
            self.finish_request(request, client_address)
        except Exception:
            self.handle_error(request, client_address)
        finally:
            self.shutdown_request(request)
```

### Critical pitfall: argparse for flag-value pairs
`enumerate(sys.argv[1:], 1)` gives the flag's own index, not the value's index. Use a while loop:
```python
args = sys.argv[1:]
i = 0
while i < len(args):
    if args[i] == "--relay" and i + 1 < len(args):
        relay_host = args[i + 1]
        i += 2
    elif args[i] == "--device-id" and i + 1 < len(args):
        device_id = args[i + 1]
        i += 2
    else:
        i += 1
```

### Keep relay command handlers lightweight
Don't call `get_public_ip()` or other network-blocking functions in relay command handlers — they block the poll-response cycle. The `/info` endpoint should return only local data (hostname, platform, cpu_count).

### Critical pitfall: parallel command execution in poll loop
When the PC Agent's poll thread receives a command, executing it synchronously blocks the next poll cycle. If auto-pull (subnet scanning) or any other long task is running, commands timeout. **Fix**: spawn a thread for each command:
```python
def execute_command(cmd):
    """In background thread: execute + send response"""
    result = execute_relay_command(cmd)
    result["request_id"] = cmd.get("request_id")
    send_response(result)  # POST /response to relay

# In poll loop:
cmd = json.loads(resp.read().decode())
t = threading.Thread(target=execute_command, args=(cmd,), daemon=True)
t.start()  # Don't block — immediately poll again
```
Without this, any command arriving during auto-pull (which takes 10-30s scanning the subnet) will timeout at the relay (60s) before the PC finishes scanning.

### Critical pitfall: Windows cmd GBK encoding
`subprocess.run(cmd, text=True)` crashes with `UnicodeDecodeError: 'utf-8' codec can't decode byte 0xb4` because Windows cmd outputs GBK, not UTF-8. Fix: use bytes mode + fallback decode:
```python
# shell=True is intentional: remote shell tool for authorized user commands
result = subprocess.run(cmd, shell=True, capture_output=True, timeout=30)
try:
    stdout = result.stdout.decode('utf-8')
except UnicodeDecodeError:
    stdout = result.stdout.decode('gbk', errors='replace')
```
Do NOT use `text=True` — it assumes UTF-8 and crashes on Chinese Windows.

### Zero-dependency deployment constraint
**User requirement**: Controlled devices must not require any extra software installation beyond the agent itself.
- **PC Agent**: Single Python file (`agent.py`), stdlib only, no pip install. Copy file + `python agent.py --relay ...`
- **Phone APP**: Pure Android native (Kotlin + HttpURLConnection), no Python runtime, no Termux, no third-party deps
- **Relay server**: Single Python file (`nat_relay_http.py`), stdlib only, no pip install

## ngrok Tunnel (Quick NAT Traversal, Free Tier)

When user needs non-LAN devices to connect without setting up a VPS relay, use pyngrok:

```python
pip install pyngrok
from pyngrok import ngrok
ngrok.set_auth_token("USER_TOKEN")  # from https://dashboard.ngrok.com/get-started/your-authtoken
tunnel = ngrok.connect(8023, "http")
print(tunnel.public_url)  # https://xxxx.ngrok-free.dev
```

Phone APK: enter the domain (without https://) as PC IP. Works from any network (4G, other WiFi).

**Caveats**:
- Free tier URL changes on every restart (no fixed domain without paid plan)
- **ngrok serves a browser-warning HTML page instead of your API response** unless the request includes `ngrok-skip-browser-warning: true` header. This affects HttpURLConnection too — not just browsers. Without the header, POST requests (like file uploads) silently fail because ngrok returns a redirect/warning page instead of forwarding to your server. Add the header to every HttpURLConnection:
  ```kotlin
  conn.setRequestProperty("ngrok-skip-browser-warning", "true")
  ```
- If a tunnel is already running, starting another on the same port fails with ERR_NGROK_334. Check with `curl -s http://127.0.0.1:4040/api/tunnels` first
- The first `ngrok.connect()` auto-downloads the ngrok binary (~20MB)

**Background process management**:
When launching ngrok tunnel from terminal, the process may exit immediately. Use `nohup` or proper daemon mode:
```bash
nohup python -c "
from pyngrok import ngrok
ngrok.set_auth_token('TOKEN')
tunnel = ngrok.connect(8023, 'http')
print(f'PUBLIC_URL={tunnel.public_url}', flush=True)
import time
while True:
    time.sleep(60)
" > /tmp/ngrok.log 2>&1 &
```
Check tunnel status: `curl -s http://127.0.0.1:4040/api/tunnels` (or 4041 if 4040 is busy).

**Critical pitfall: Domain vs IP URL construction**:
When APK's `pcIpInput` contains a ngrok domain (like `guy-edging-sludge.ngrok-free.dev`), buttons that construct URLs as `http://$pcIp:8023/...` will **fail** because ngrok uses `https://domain` (no port suffix). 

Fix: Detect if input is a domain (contains `.` and not all numeric) vs IP:
```kotlin
val pcIp = pcIpInput.text.toString().trim()
val baseUrl = if (pcIp.matches(Regex("\\d+\\.\\d+\\.\\d+\\.\\d+"))) {
    "http://$pcIp:8023"  // LAN IP
} else {
    "https://$pcIp"  // ngrok domain (no port)
}
val url = URL("$baseUrl/phone_data")
```
Without this, pre-filling a ngrok domain as default in APK makes the buttons non-functional from external networks.

**cloudflared alternative**: No account needed, but download often times out from China. `winget install cloudflare.cloudflared` then `cloudflared tunnel --url http://localhost:8023`.

**Critical pitfall: Auto-fill overwrites default domain**
When you pre-fill a ngrok domain in `pcIpInput` via `setText("guy-edging-sludge.ngrok-free.dev")`, the UDP broadcast listener and Phase 3 subnet scanner will **unconditionally overwrite it** with `pcIpInput.setText(ip)` as soon as they find any LAN PC. User sees an empty or LAN-IP-filled field instead of the ngrok domain they wanted.

**Fix**: Guard every auto-fill site with an `isNullOrEmpty()` check — only auto-fill when the user hasn't already got a value:
```kotlin
// WRONG (overwrites pre-filled ngrok domain):
runOnUiThread { pcIpInput.setText(ip) }

// RIGHT (only fill when empty):
runOnUiThread {
    if (pcIpInput.text.isNullOrEmpty()) pcIpInput.setText(ip)
}
```
There are typically 3 sites to patch:
1. Phase 1 `checkIP()` success callback (around line 164)
2. Phase 2 `listenUDP()` broadcast receiver (around line 201)
3. Phase 3 `detectPC()` parallel scan `compareAndSet` callback (around line 709)

Verify with `grep -n "pcIpInput.setText" MainActivity.kt` — every line that sets from a discovered IP must be guarded.

## Cross-Network Without Third-Party Software

**User preference**: No Tailscale, ZeroTier, frp, or other overlay networks. User considers "install another app on every device" pointless.

**ISP Public IP** (China):
- 电信: Call 10000, say "我需要公网IP，装监控用", free, same day
- 联通: Call 10010, same approach, ~80% success rate
- 移动: Usually refused

After getting public IP: router port-forward 8023 → PC's LAN IP. Phone connects directly via public IP, no extra software needed.

**UDP Broadcast Discovery** (LAN only):
PC Agent already broadcasts on port 8099 every 5s: `{"type": "pc_agent", "port": 8023, "host": hostname}`.
APP needs a UDP listener to receive — reduces discovery from minutes (full subnet scan) to 1-5 seconds (wait for next broadcast). Both approaches coexist.

APP-side UDP listener (add to MainActivity):
```kotlin
@Volatile private var isScanning = false
@Volatile private var isExporting = false

private fun listenUDP() {
    try {
        val sock = java.net.DatagramSocket(8099)
        sock.broadcast = true
        sock.reuseAddress = true
        val buf = ByteArray(1024)
        while (true) {
            val packet = java.net.DatagramPacket(buf, buf.size)
            sock.receive(packet)
            val msg = String(packet.data, 0, packet.length)
            val json = JSONObject(msg)
            if (json.optString("type") == "pc_agent") {
                val pcIp = packet.address.hostAddress
                detectedPcIp = pcIp
                runOnUiThread {
                    pcIpInput.setText(pcIp)
                    transferStatus.text = "✅ PC found via UDP: $pcIp"
                    transferStatus.setTextColor(0xFF10B981.toInt())
                }
            }
        }
    } catch (e: Exception) {}
}
```
Start in onCreate: `Thread { listenUDP() }.start()`

**Thread-safety for UI updates**: Two race conditions to prevent:
1. **isExporting flag**: When scan and export both update `transferStatus`, check `if (!isExporting)` before any scan-related UI update.
2. **isScanning flag in UDP listener**: When UDP receives a broadcast, set `isScanning = false` so the HTTP scan loop exits immediately. Without this, the scan thread keeps overwriting "✅ PC found via UDP" with "Scanning x.x.x.x..." — user sees the scan UI, not the instant UDP result.

## Critical Pitfalls

### ContentResolver LIMIT Syntax Crash

**Symptom**: `contentResolver.query(..., "date DESC LIMIT 50")` crashes with `Invalid token LIMIT` at runtime.

**Root cause**: Android ContentResolver does not support SQL `LIMIT` in the sortOrder parameter. Some ContentProviders silently ignore it, but CallLog and MediaStore throw.

**Fix**: Remove LIMIT from sortOrder, use in-code counter:
```kotlin
// WRONG: null, null, "date DESC LIMIT 500"  ← crashes
// RIGHT: null, null, "date DESC"  + counter in loop
var count = 0
cursor?.use {
    while (it.moveToNext() && count < 500) {
        // process row
        count++
    }
}
```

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

### Android 9+ Blocks Cleartext HTTP (Critical for LAN Agents)

**Symptom**: App's HTTP connections to PC Agent timeout silently. `curl` from adb shell works fine but the app's `HttpURLConnection` to the same IP:port never reaches the server. Logcat shows no error from the app itself.

**Root cause**: Android 9 (API 28) and above disable cleartext (non-HTTPS) HTTP traffic by default. `HttpURLConnection` to `http://ip:8023/...` is silently blocked.

**Fix**: Add `usesCleartextTraffic` to the `<application>` tag in AndroidManifest.xml:

```xml
<application
    android:usesCleartextTraffic="true"
    ...>
```

**Why this is easy to miss**: adb shell `curl` or `wget` is NOT subject to this restriction — it bypasses Android's network security config. Only Java/Kotlin `HttpURLConnection` and `OkHttp` inside the app are affected. Testing connectivity from adb shell gives a false positive.

**Diagnostic**: Add `android.util.Log.d("TAG", ...)` to the scan loop. If logcat shows `Failed ip: connection refused` for reachable IPs that adb curl can reach, this is the cause.

### taskkill on Windows from git-bash

`taskkill //F` fails (bash interprets `//`). Use single slash: `taskkill /F /IM name.exe`

### In-App Debug Log Panel (Real-Device Testing Without USB/ADB)

When testing on a real phone without USB, add an in-app log panel so the user can copy-paste logs to the developer instead of requiring ADB logcat.

```kotlin
private var logView: TextView? = null
private val logBuffer = StringBuilder()

private fun appLog(msg: String) {
    val ts = java.text.SimpleDateFormat("HH:mm:ss", java.util.Locale.getDefault())
        .format(java.util.Date())
    val line = "[$ts] $msg\n"
    logBuffer.append(line)
    android.util.Log.d("TAG", msg)  // keep logcat too
    runOnUiThread { logView?.append(line) }
}
```
Add "Copy Log" button (ClipboardManager) + "Clear Log" button. User copies log → pastes into chat for debugging.

**DO NOT auto-scroll** (`fullScroll(View.FOCUS_DOWN)`) — it steals scroll focus and makes the entire page unresponsive while logging is active. User frustration signal: "日志更新不要自动下滑让我页面都操作不了". Let the user scroll manually.

### patch replace_all causes infinite recursion in helper functions

When bulk-replacing `android.util.Log.d("TAG"` → `appLog(` with `replace_all=true`, the `Log.d` call **inside the appLog() helper** also gets replaced → `appLog()` calls itself → StackOverflowError.

**Fix**: After replace_all, manually restore the one call inside the helper:
```kotlin
private fun appLog(msg: String) {
    // ...
    android.util.Log.d("TAG", msg)  // ← must stay as Log.d, NOT appLog()
    // ...
}
```

### Don't re-test on emulator when user needs real-device path

When emulator (MuMu) tests already pass and user wants to test on real device, focus on APK delivery (copy to Desktop) — not more emulator validation rounds. User frustration signal: repeating "mumu你究竟测试成功没有". Build → copy APK → done. Let user install on real device and report back via in-app log panel.

## Remote PC File Management — Button Placement Design Rule

**Critical design principle**: Buttons that trigger OS-level actions (open Explorer, open file manager) belong on the **controller side** (PC EXE), NOT on the phone. The phone CANNOT see a PC Explorer window — putting such a button on the phone does nothing useful. User frustration signal: "我手机apk咋可能打得开接收控制端电脑路径的文件夹".

| Action | Phone APK | PC EXE |
|--------|-----------|--------|
| Open upload folder (Explorer) | ❌ NO — phone can't see it | ✅ YES — `subprocess.Popen(["explorer", folder])` |
| View what PC received | ✅ YES — GET `/phone_data`, parse JSON, show file list on phone | ✅ YES — read local `phone_uploads/` dir |
| Delete uploads | ✅ YES — GET `/delete_uploads` with AlertDialog confirmation | ✅ YES — `shutil.rmtree` with messagebox confirmation |

### PC Agent endpoints
```python
elif path == "/open_uploads":
    subprocess.Popen(["explorer", UPLOAD_DIR])
    self.respond({"status": "opened", "path": UPLOAD_DIR})
elif path == "/delete_uploads":
    for d in os.listdir(UPLOAD_DIR):
        shutil.rmtree(os.path.join(UPLOAD_DIR, d))
    self.respond({"status": "deleted_all"})
```

### Phone "View Files" button (calls /phone_data, displays result on phone screen)
```kotlin
val viewFilesBtn = Button(this).apply {
    text = "📋 View Files on PC (查看PC已收到的文件)"
    setOnClickListener {
        // ... validate pcIp ...
        Thread {
            val conn = URL("http://$pcIp:8023/phone_data")
                .openConnection() as HttpURLConnection
            conn.connectTimeout = 5000; conn.readTimeout = 5000
            val body = conn.inputStream.bufferedReader().readText()
            val json = JSONObject(body)
            val sb = StringBuilder()
            json.optJSONArray("devices")?.let { devices ->
                for (d in 0 until devices.length()) {
                    val dev = devices.getJSONObject(d)
                    sb.append("📱 ${dev.optString("device", "?")}:\n")
                    dev.optJSONArray("files")?.let { files ->
                        for (f in 0 until files.length()) {
                            val file = files.getJSONObject(f)
                            val sz = file.optLong("size", 0)
                            sb.append("  📄 ${file.optString("name","?")} (${formatSize(sz)})\n")
                        }
                    }
                }
            } ?: sb.append("No files received yet")
            runOnUiThread { transferStatus.text = sb.toString() }
        }.start()
    }
}
```

### Phone "Delete" with confirmation dialog
```kotlin
android.app.AlertDialog.Builder(this@MainActivity)
    .setTitle("Confirm Delete (确认删除)")
    .setMessage("Delete ALL uploaded files on PC?\n删除PC上所有上传的文件？")
    .setPositiveButton("Delete (删除)") { _, _ -> /* do delete in Thread */ }
    .setNegativeButton("Cancel (取消)", null)
    .show()
```

### PC EXE (tkinter) phone data management methods
```python
def open_upload_folder(self):
    folder = os.path.join(os.path.expanduser("~"), "DeviceManager", "data", "phone_uploads")
    if os.path.isdir(folder):
        subprocess.Popen(["explorer", folder])

def view_phone_data(self):
    folder = self._get_upload_dir()
    lines = []
    for device in sorted(os.listdir(folder)):
        dp = os.path.join(folder, device)
        if os.path.isdir(dp):
            lines.append(f"📱 {device}:")
            for f in sorted(os.listdir(dp)):
                fp = os.path.join(dp, f)
                sz = os.path.getsize(fp) if os.path.isfile(fp) else 0
                lines.append(f"  📄 {f} ({format_size(sz)})")
    self._show_in_terminal("\n".join(lines))

def delete_uploads(self):
    if not messagebox.askyesno("Confirm", "Delete ALL uploaded phone data?"):
        return
    for d in os.listdir(folder):
        shutil.rmtree(os.path.join(folder, d))
```

## iOS Feasibility (Limited)

iOS can do **file upload only** — no full remote control like Android:
- **No background services**: iOS kills background processes aggressively, no persistent SSH server
- **No contacts/SMS/call log access**: App sandbox prevents reading other apps' data
- **Photos only**: `UIImagePickerController` can export user-selected photos/videos
- **No system info**: Limited to `UIDevice` basics (model, OS version, battery)

What works on iOS: single-shot file picker → upload selected files to PC Agent. That's it.
If user asks about iOS support, explain this limitation clearly — full feature parity with Android is impossible without jailbreak.

## PyInstaller Build Command

Working command with all hidden imports:
```bash
cd device_manager/pc_agent
pyinstaller --onefile --hidden-import=paramiko --hidden-import=sshtunnel agent.py
```
Output: `dist/agent.exe` (~16MB). Copy to Desktop for user distribution.

**Kill before rebuild**: If agent.exe is running, `cp` or pyinstaller fails with "Device or resource busy":
```bash
taskkill /F /IM agent.exe
```

## Deployment Checklist

### Phone Agent (APK)
1. AndroidManifest: `usesCleartextTraffic="true"` (required for HTTP LAN comms)
2. AndroidManifest: FGS + notifications + data permissions
3. Foreground service type: `dataSync` (not `specialUse`)
4. SSH-like server on port 8022 (plain TCP, not encrypted SSH)
5. Data export to `getExternalFilesDir()/device_data/`
6. Build: `gradle assembleDebug`
7. Verify: `aapt2 dump badging app-debug.apk`

### PC Agent (EXE)
1. HTTP server on port 8023 with REST API
2. PyInstaller without `--noconsole`
3. UDP broadcast thread for LAN discovery (port 8099)
4. Auto-pull loop for reverse-connection (hotspot NAT workaround)
5. Build: `pyinstaller --onefile --name PC_Agent agent.py`
6. Firewall rule for inbound port 8023

## Public IP Display

PC Agent startup shows both LAN and public IP. Phone can connect via public IP if router port-forwards 8023:
```python
def get_public_ip():
    try:
        import urllib.request
        resp = urllib.request.urlopen("https://api.ipify.org", timeout=5)
        return resp.read().decode().strip()
    except:
        return "unknown"
```

Router port-forward: forward external TCP 8023 → PC's LAN IP:8023.

## Emulator Testing

Android emulator (MuMu, stock AVD) uses **10.0.2.2** to reach the host machine, NOT the host's LAN IP. The emulator sits on a 10.0.2.0/24 virtual network behind NAT.

For testing upload from emulator, input `10.0.2.2` as the PC IP in the app.

ADB connectivity test:
```bash
adb -s emulator-5554 shell "curl -s http://10.0.2.2:8023/info"
```

## Multiple Processes on Same Port

When restarting PC Agent, old processes may linger. Check before restart:
```bash
netstat -ano | grep :8023
# Kill ALL PIDs listed, then restart
taskkill /F /PID <pid>
```
Multiple processes on the same port cause silent failures — new connections may hit the wrong (old) process.

## Data Access APIs (Android)

| Data | API | Permission |
|------|-----|-----------|
| Contacts | ContactsContract.CommonDataKinds.Phone | READ_CONTACTS |
| SMS | content://sms/ | READ_SMS |
| Call log | CallLog.Calls.CONTENT_URI | READ_CALL_LOG |
| Files | getExternalFilesDir() | READ_EXTERNAL_STORAGE |
| Device info | Build.*, ANDROID_ID | none |
| WiFi | WifiManager.connectionInfo | ACCESS_WIFI_STATE |
| Storage/Memory | StatFs + ActivityManager.getMemoryInfo() | none |
| Installed apps | PackageManager.getInstalledApplications(0) | none |
| Location | LocationManager.getLastKnownLocation() | ACCESS_FINE_LOCATION |
| Photos | MediaStore.Images.Media.EXTERNAL_CONTENT_URI | READ_MEDIA_IMAGES (Android 13+) |
| Call log | CallLog.Calls.CONTENT_URI | READ_CALL_LOG |

**Permission declarations** — Android 13+ (API 33+) split READ_EXTERNAL_STORAGE into granular media permissions. Must declare AND request all of these:
```kotlin
Manifest.permission.READ_MEDIA_IMAGES,
Manifest.permission.READ_MEDIA_VIDEO,
Manifest.permission.READ_MEDIA_AUDIO,
Manifest.permission.ACCESS_COARSE_LOCATION,
```

**Photos/Videos/Audio — actual file transfer (direct binary copy, NOT base64)**:
User wants real data files, not metadata lists and not base64. Direct binary copy via ContentResolver InputStream into separate subdirectories:
```kotlin
val mediaDir = File(dir, "media"); mediaDir.mkdirs()
val videosDir = File(dir, "videos"); videosDir.mkdirs()
val audioDir = File(dir, "audio"); audioDir.mkdirs()
var totalCopied = 0L; var fileCount = 0
val maxTotal = 10L * 1024 * 1024 * 1024  // 10GB total cap

fun copyMedia(uri: Uri, proj: Array<String>, targetDir: File) {
    contentResolver.query(uri, proj, null, null, "date_added DESC")?.use { cursor ->
        while (cursor.moveToNext() && totalCopied < maxTotal && fileCount < 500) {
            val name = cursor.getString(0) ?: continue
            val id = cursor.getLong(1)
            val srcUri = ContentUris.withAppendedId(uri, id)
            val out = File(targetDir, name)
            if (out.exists()) continue
            contentResolver.openInputStream(srcUri)?.use { ins ->
                out.outputStream().use { os -> ins.copyTo(os) }
            }
            totalCopied += out.length(); fileCount++
        }
    }
}
copyMedia(MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
    arrayOf("_display_name", "_id", "_size"), mediaDir)
copyMedia(MediaStore.Video.Media.EXTERNAL_CONTENT_URI,
    arrayOf("_display_name", "_id", "_size"), videosDir)
copyMedia(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
    arrayOf("_display_name", "_id", "_size"), audioDir)
```
**Why direct copy instead of base64**: Base64 adds 33% overhead and is extremely slow for multi-MB files. Direct binary is 3-5x faster. PC Agent receives via multipart/form-data upload and saves binary directly.

**Upload via multipart/form-data** (not JSON with embedded base64):
```kotlin
val boundary = "----FormBoundary${System.currentTimeMillis()}"
conn.setRequestProperty("Content-Type", "multipart/form-data; boundary=$boundary")
// Write device_id, filename (with subpath), and raw file bytes as multipart parts
```
PC Agent parses multipart, saves file to `phone_uploads/{device_id}/{subpath}/{filename}`.

**SMS with type field** (inbox/outbox distinction):
```kotlin
contentResolver.query(
    Uri.parse("content://sms/"),
    arrayOf("address", "body", "date", "type"),  // type: 1=IN, 2=OUT
    null, null, "date DESC"
)
```

**Call log** (was previously missing from export):
```kotlin
contentResolver.query(
    CallLog.Calls.CONTENT_URI,
    arrayOf("number", "date", "duration", "type", "name"),
    null, null, "date DESC LIMIT 500"
)
// type: 1=呼入, 2=呼出, 3=未接
```

## Parallel Subnet Scanning (Phase 3 Fallback)

When UDP broadcast (Phase 2) fails — router isolation, VPN, cross-subnet — `detectPC()` falls through to full subnet scan. **Serial scanning is unusable** (254 IPs × 800ms = 3+ minutes). Use a 30-thread parallel pool (~10 seconds):

```kotlin
private fun detectPC() {
    if (isScanning) return
    isScanning = true
    val subnets = getAllSubnets()
    val allIPs = mutableListOf<String>()
    for (subnet in subnets) {
        allIPs.add("$subnet.1")  // .1 first (gateway/common)
        for (i in 2..254) allIPs.add("$subnet.$i")
    }
    val totalIPs = allIPs.size
    val scanned = java.util.concurrent.atomic.AtomicInteger(0)
    val found = java.util.concurrent.atomic.AtomicBoolean(false)
    val pool = java.util.concurrent.Executors.newFixedThreadPool(30)

    for (ip in allIPs) {
        if (found.get()) break
        pool.submit {
            if (found.get() || isExporting) return@submit
            try {
                val url = URL("http://$ip:8023/ping")
                val conn = url.openConnection() as HttpURLConnection
                conn.connectTimeout = 600
                conn.readTimeout = 800
                conn.requestMethod = "GET"
                if (conn.responseCode == 200) {
                    val body = conn.inputStream.bufferedReader().readText()
                    if (body.contains("ok")) {
                        if (found.compareAndSet(false, true)) {
                            detectedPcIp = ip
                            pcFound = true
                            runOnUiThread { /* update UI */ }
                            pool.shutdownNow()
                            return@submit
                        }
                    }
                }
                conn.disconnect()
            } catch (e: Exception) {}
            scanned.incrementAndGet()
        }
    }
    pool.shutdown()
    pool.awaitTermination(60, java.util.concurrent.TimeUnit.SECONDS)
    isScanning = false
}
```

**Key points**:
- `AtomicBoolean.compareAndSet()` prevents multiple threads racing to set the result
- `pool.shutdownNow()` cancels remaining tasks immediately when PC is found
- Lower timeouts (600ms connect, 800ms read) since parallel
- Progress UI: update every 50 IPs to avoid flooding main thread
- Discovery flow: Phase 1 (quick-check .1 + known IPs) → Phase 2 (UDP wait 3s) → Phase 3 (parallel scan)

## Network on Main Thread

Android HTTP on main thread crashes with `NetworkOnMainThreadException`.

Quick fix for dev/testing:
```kotlin
StrictMode.setThreadPolicy(
    StrictMode.ThreadPolicy.Builder().permitAll().build()
)
```

Proper fix: wrap in `Thread{}` or coroutines.
