---
name: android-app-network-dev
description: "Android app network scanning and discovery pitfalls."
triggers:
  - Android app needs to discover devices on LAN
  - Mobile hotspot connectivity issues
  - Network scanning from Android app
---

# Android App Network Development

## Mobile Hotspot NAT Limitation

**Critical**: Phone providing hotspot cannot reach devices it assigned IPs to.

```
Phone (hotspot): 192.168.243.143
PC (connected):  192.168.243.1
Phone → PC: BLOCKED (NAT)
PC → Phone: WORKS
```

**Solutions**:
- Reverse connection direction (PC initiates)
- mDNS/Bonjour discovery
- Manual IP entry fallback

## Multi-NIC Subnet Scanning

Android has multiple NetworkInterfaces (tethering, wlan0, rmnet). Scanning only first IP's subnet misses devices.

**Correct approach**:
```kotlin
fun getAllSubnets(): List<String> {
    val subnets = mutableSetOf<String>()
    val interfaces = Collections.list(NetworkInterface.getNetworkInterfaces())
    for (ni in interfaces) {
        val addrs = Collections.list(ni.inetAddresses)
        for (addr in addrs) {
            if (addr.isLoopbackAddress || addr.isLinkLocalAddress) continue
            val ip = addr.hostAddress ?: continue
            if (ip.contains(":")) continue
            subnets.add(ip.substringBeforeLast("."))
        }
    }
    return subnets.toList()
}
```

**Scan strategy**:
- Try `.1` first (gateway/common server)
- Then `.2-.254`
- Use 800ms+ connect timeout, 1000ms+ read timeout

## Windows Virtual NIC Interference

Windows with Docker/WSL/Hyper-V creates fake subnets (`192.168.243.1`, `192.168.204.1`) alongside real network (`10.182.188.211`).

When scanning from Android:
- Scan all visible subnets
- Prioritize `.1` addresses
- Manual IP entry as fallback

## Debugging Checklist (Priority Order)

**Phone can't find target — check THIS order before touching scan algorithms:**

1. **Is the target actually running?** Check locally first:
   ```python
   s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
   print("OPEN" if s.connect_ex(('127.0.0.1', PORT)) == 0 else "CLOSED")
   ```
   If CLOSED → target crashed or never started. Fix that first.

2. **Firewall blocking inbound?** Localhost works but LAN devices timeout:
   ```bash
   gsudo netsh advfirewall firewall add rule name="App" dir=in action=allow protocol=TCP localport=PORT
   ```
   Without admin, netsh fails silently (garbled GBK = "需要管理员权限").

3. **Same network/subnet?** Both devices must be on same LAN (not guest isolation).

4. **Android cleartext HTTP blocked?** See `android-pc-remote-control` skill.

5. **Only then** improve scan algorithm (parallel, UDP broadcast, mDNS).

**Lesson from 5 sessions**: Steps 1-2 solve 90% of "phone can't find PC" issues. Don't over-engineer the scan before checking basics.

## 3-Phase Discovery Pattern (Recommended Architecture)

When an Android app needs to find a PC/server on LAN, use this ordered approach:

**Phase 1: Quick-check known IPs** (< 100ms for emulators/gateways) — **MUST BE FIRST**
```kotlin
val quickIPs = mutableListOf<String>()
quickIPs.add("10.0.2.2") // MuMu/Android emulator host gateway
for (subnet in getAllSubnets()) {
    quickIPs.add("$subnet.1") // Common gateway IPs
}
```

**Phase 2: Wait for UDP broadcast** (7 seconds max — PC broadcasts every 5s, so 7s guarantees catching at least one)
PC agent broadcasts every 5 seconds on port 8099:
```json
{"type": "pc_agent", "port": 8023, "host": "hostname"}
```
Phone listens on DatagramSocket(8099), sets IP on first valid packet.

**Phase 3: Full subnet scan** (last resort, slow)
Only if Phases 1-2 fail. Scan .1 first, then .2-.254 with 800ms timeout.

**Why quick-check MUST be Phase 1**: UDP broadcast often fails (MuMu NAT, router AP isolation, subnet mismatch). Quick-check 10.0.2.2 catches emulator in 30ms. Real LAN devices may also need quick-check if UDP is blocked. Only wait for UDP after quick-check misses.

## Emulator NAT Topology

MuMu and other Android emulators use NAT networking:
- Emulator IP: `10.0.2.15` (fixed on 10.0.2.x subnet)
- Host gateway: `10.0.2.2` (always the PC)
- **UDP broadcast from PC does NOT reach emulator** (different subnets)
- Direct TCP to `10.0.2.2:PORT` works from emulator → PC

This means Phase 1 (quick-check 10.0.2.2) is essential for emulator testing.

## Thread-Safe Discovery UI

When discovery and data export run concurrently, use volatile flags to prevent UI race conditions:

```kotlin
@Volatile private var pcFound: Boolean = false
@Volatile private var isScanning: Boolean = false
@Volatile private var isExporting: Boolean = false
```

- `pcFound`: Set by any discovery phase, all phases check before proceeding
- `isExporting`: Discovery threads skip UI updates when export is in progress
- Guard `runOnUiThread` with flag checks: `if (!isExporting && !pcFound)`

## Android Data Export: Actual Files vs Metadata

To export real data (not just lists), use ContentResolver with proper permissions:

**Photos (actual files, base64)**:
```kotlin
// Requires READ_MEDIA_IMAGES (Android 13+) or READ_EXTERNAL_STORAGE (older)
val uri = ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, id)
val bytes = contentResolver.openInputStream(uri)?.readBytes()
val b64 = Base64.encodeToString(bytes, Base64.DEFAULT)
```

**SMS (full content with type)**:
```kotlin
// Requires READ_SMS
contentResolver.query(Uri.parse("content://sms/"),
    arrayOf("address", "body", "date", "type"), ...)
// type: 1=inbox, 2=sent, 3=draft
```

**Call logs**:
```kotlin
// Requires READ_CALL_LOG
contentResolver.query(CallLog.Calls.CONTENT_URI,
    arrayOf("number", "date", "duration", "type", "name"), ...)
// type: 1=incoming, 2=outgoing, 3=missed
```

## Cross-Network URL Routing (ngrok/tunnel)

When the same app must work on both LAN (direct IP:port) and WAN (HTTPS tunnel domain), URL construction must branch:

```kotlin
private fun serverUrl(host: String, path: String): String {
    return if (host.matches(Regex("^[a-zA-Z].*"))) "https://$host$path"  // domain
    else "http://$host:8023$path"  // IP
}
```

**Pitfall**: ngrok free tier injects HTML interstitial that breaks API clients. Add bypass header:
```kotlin
conn.setRequestProperty("ngrok-skip-browser-warning", "true")
```

**Pitfall**: Auto-discovery overwrites user-entered tunnel domain. Guard all `setText()` calls:
```kotlin
if (pcIpInput.text.isNullOrEmpty()) pcIpInput.setText(discoveredIp)
```

## Pitfalls

- **300ms timeout too short**: Use 800ms+ on mobile networks
- **Single subnet scan**: Always scan all NIC subnets
- **Missing Activity reference**: Runtime crash if Activity not in manifest
- **Hotspot NAT assumption**: Don't assume bidirectional connectivity
- **Modifying unrelated components**: Fix only what user asked about, don't "improve" other parts
- **UDP before quick-check**: On MuMu, UDP never arrives — wastes 3-5 seconds. Quick-check 10.0.2.2 first.
- **Concurrent threads racing on UI**: Without volatile flags, scan thread overwrites "PC found" status with "Scanning x.x.x.x..."
- **Photo export only writes list**: Must read actual file bytes via ContentResolver InputStream, not just query metadata columns

## Auto-Export Timing: Wait for pcFound Before Triggering

When auto-exporting data on app launch, don't fire export immediately — wait for discovery to finish. Pattern:

```kotlin
Thread {
    var waited = 0
    while (!pcFound && waited < 30) {  // 15s max (500ms * 30)
        Thread.sleep(500)
        waited++
    }
    if (pcFound) {
        Thread.sleep(500)  // small buffer after discovery
        runOnUiThread { exportAndSend() }
    }
    // else: skip auto-export silently
}.start()
```

Without this wait, auto-export fires before Phase 2/3 discovery completes → "PC not found" error on first launch.
