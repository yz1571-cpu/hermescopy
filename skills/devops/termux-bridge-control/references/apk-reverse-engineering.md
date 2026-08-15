# APK Reverse Engineering for Device Control

## When to Use
- User wants to control a BLE device (smart glasses, wearables, IoT) via Termux
- Need to extract communication protocol from companion app
- Reverse engineering Android app behavior

## Workflow Overview

```
1. Locate APK → 2. Extract on native Termux → 3. Search for protocol files → 
4. Transfer small files to PRoot → 5. Analyze protocol → 6. Build control script
```

## Step 1: Locate and Extract APK

```bash
# Bridge: find APK path
curl -s -X POST -d 'pm path com.app.package' http://127.0.0.1:8765/
# Returns: package:/data/app/.../base.apk

# Bridge: copy to accessible location
curl -s -X POST -d 'cp /data/app/.../base.apk /data/data/com.termux/files/home/app.apk' http://127.0.0.1:8765/

# Bridge: extract (unzip APK)
curl -s -X POST -d 'cd /data/data/com.termux/files/home && unzip -q app.apk -d app_extracted' http://127.0.0.1:8765/
```

**Pitfall**: APKs are 50-100MB. Never try to transfer the full APK to PRoot — extract on native side and transfer only small files (JS, JSON, XML).

## Step 2: Search for Protocol Files

### Priority targets (search in order):

```bash
# Bridge: list assets (often contain plain JS/JSON protocol specs)
curl -s -X POST -d 'find /data/data/com.termux/files/home/app_extracted/assets -type f' http://127.0.0.1:8765/

# Bridge: search for BLE-related strings in DEX files
curl -s -X POST -d 'grep -r "serviceUUID\|characteristicUUID\|bluetooth" /data/data/com.termux/files/home/app_extracted/assets/ 2>/dev/null | head -20' http://127.0.0.1:8765/
```

**Key insight**: BLE companion apps often include plain JavaScript files in `assets/` that define the entire communication protocol. These are gold — much easier to analyze than decompiled Java.

### Common file patterns:
- `*.js` — Protocol definitions, command builders, API wrappers
- `*.json` — Configuration, device parameters
- `*.html` — Web-based control interfaces
- `config/*` — Device-specific settings

## Step 3: Transfer Analysis Files to PRoot

### Method: HTTP server on native + curl download

```python
# execute_code on PRoot side:
from hermes_tools import terminal

# Start HTTP server on native Termux (background)
terminal("curl -s -X POST -d 'cd /data/data/com.termux/files/home/app_extracted/assets && python3 -m http.server 9876 &' http://127.0.0.1:8765/", background=True)

# Download specific files
import urllib.parse
filename = "ble_protocol.js"
encoded = urllib.parse.quote(filename)
terminal(f"curl -o /root/{filename} 'http://localhost:9876/{encoded}'")

# Kill server after
terminal("curl -s -X POST -d 'pkill -f \"python3 -m http.server 9876\"' http://127.0.0.1:8765/")
```

## Step 4: Analyze Protocol

### What to look for in JavaScript:

**BLE Service/Characteristic UUIDs:**
```javascript
const SERVICE_UUID = "0000ffe0-0000-1000-8000-00805f9b34fb";
const CHAR_WRITE = "0000ffe1-0000-1000-8000-00805f9b34fb";
const CHAR_NOTIFY = "0000ffe2-0000-1000-8000-00805f9b34fb";
```

**Frame format:**
```javascript
// Look for byte array construction
let frame = new Uint8Array([0xA5, cmd, param1, param2, checksum]);
// Or DataView usage
view.setUint8(0, 0xA5);  // magic byte
view.setUint8(1, command);
view.setUint16(2, length, true);  // little-endian
```

**Command dispatch:**
```javascript
switch(command) {
  case 0x01: return handleLogin(data);
  case 0x02: return handleSync(data);
}
```

**API endpoints (if cloud-connected):**
```javascript
const API_BASE = "https://api.example.com/v1/";
fetch(`${API_BASE}/device/control`, { method: 'POST', body: ... });
```

### Analysis tools in PRoot:
```bash
# Pretty-print JavaScript
node --check protocol.js  # syntax check
cat protocol.js | python3 -m json.tool  # if JSON

# Search for specific patterns
grep -i "uuid\|service\|characteristic" protocol.js
grep -E "0x[0-9a-fA-F]{2}" protocol.js  # hex constants
```

## Step 5: Build Control Script

Use `templates/ble_control.py` as starting point. Key sections:

1. **BLE connection setup** (using bleak library)
2. **Frame builder** (replicate the protocol from JS analysis)
3. **Command sender** (write to characteristic, wait for notify)
4. **Response parser** (decode notifications)

### Deployment back to native Termux:

```python
# Transfer script via HTTP server (PRoot) → curl download (native)
import subprocess
subprocess.Popen(["python3", "-m", "http.server", "9877", "--directory", "/root"])

# Bridge: download and install dependencies
terminal("curl -s -X POST -d 'pip install bleak --user' http://127.0.0.1:8765/")
terminal("curl -s -X POST -d 'curl -o /data/data/com.termux/files/home/control.py http://localhost:9877/ble_control.py' http://127.0.0.1:8765/")

# Run on native Termux
terminal("curl -s -X POST -d 'python3 /data/data/com.termux/files/home/control.py scan' http://127.0.0.1:8765/")
```

## Real-World Example: TuneBuds Smart Glasses

**Source app**: `com.xyheyo.tunebuds` (TuneBuds companion app)

**Key discovery**: `assets/ble_analyze.js` contained complete NetEase Cloud Music integration protocol:
- BLE frame format: `[0x43, direction, cmd_lo, cmd_hi, payload...]`
- 17 command types (login, sync playlists, get lyrics, download URLs)
- Three custom service UUIDs for different functions
- Integration with NetEase Cloud Music API (OAuth, song metadata)

**Outcome**: Built `ble_control.py` that can:
- Scan for TuneBuds devices
- Enumerate BLE services/characteristics
- Send raw protocol commands
- Interactive command-line control

## Pitfalls

1. **Shell quoting hell**: Never try to execute multi-line Python via bridge echo/printf. Always write to file first, then execute.

2. **DEX decompilation is slow**: Focus on assets/ first. Plain JS/JSON files are faster to analyze than decompiling classes.dex.

3. **BLE library not pre-installed**: Native Termux needs `pip install bleak` before running control scripts. Check first: `pip list | grep bleak`

4. **Large APK transfer fails**: 80MB+ files timeout via HTTP. Extract on native side, transfer only what you need.

5. **Bridge can't handle pipes**: `cmd1 | cmd2 | cmd3` breaks in bridge. Use single commands or write a script file.

6. **Permissions**: Some APK paths require root. If `pm path` works but `cp` fails, try `cat ... > /data/data/com.termux/files/home/app.apk` instead.

7. **Obfuscated code**: Some apps minify JS. Look for `eval()` or `atob()` — these often decode the real protocol at runtime.

## When This Doesn't Work

- **Heavy obfuscation**: If all code is minified/encrypted, need Frida dynamic instrumentation (advanced)
- **Cloud-only protocol**: Some devices require server-side authentication, can't control locally
- **Proprietary encryption**: BLE payload encrypted with device-specific keys, need to extract keys from app memory

In these cases, suggest user try official API/SDK or contact manufacturer.
