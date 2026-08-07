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

## Debugging Checklist

**Phone can't find target**:
1. Same network? (not guest WiFi isolation)
2. Target firewall allows inbound?
3. Target actually listening? `netstat -ano | findstr PORT`
4. Target self-test: `curl localhost:PORT`
5. Phone manual IP test (not just auto-scan)

**Firewall bypass**:
```bash
netsh advfirewall firewall add rule name="App" dir=in action=allow protocol=TCP localport=8023
# Or disable entirely
netsh advfirewall set allprofiles state off
```

## Pitfalls

- **300ms timeout too short**: Use 800ms+ on mobile networks
- **Single subnet scan**: Always scan all NIC subnets
- **Missing Activity reference**: Runtime crash if Activity not in manifest
- **Hotspot NAT assumption**: Don't assume bidirectional connectivity
- **Modifying unrelated components**: Fix only what user asked about, don't "improve" other parts
