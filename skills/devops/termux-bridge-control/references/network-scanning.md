# Hotspot Network Scanning — Proven Pattern

## Quick Scan from PRoot (15s for full subnet)

```python
import socket, concurrent.futures

def check(ip):
    for port in [22, 3389, 445, 135, 80, 902]:
        s = socket.socket()
        s.settimeout(0.5)
        try:
            s.connect((ip, port))
            s.close()
            return f"{ip}:{port}"
        except:
            s.close()
    return None

ips = [f"SUBNET.{i}" for i in range(1, 255)]
with concurrent.futures.ThreadPoolExecutor(100) as pool:
    results = list(pool.map(check, ips))
found = [r for r in results if r]
print(found)
```

## Key Findings (2026-08-08 session)
- Phone hotspot assigned phone IP `10.182.188.211` on wlan2
- Windows PC found at `10.182.188.1` (gateway address)
- Windows ports open: 135, 139, 445, 902, 912
- SSH (port 22) NOT open — Windows OpenSSH Server not installed
- **PRoot scanning works perfectly** — bridge scanning fails for complex scripts

## Why PRoot Works but Bridge Doesn't
- PRoot shares the phone's network stack via TCP localhost
- Bridge executes commands in native Termux shell — complex heredocs/python scripts get mangled
- Socket connections from PRoot traverse to the phone's actual network interface

## Tailscale Setup (for non-LAN scenarios)
1. Install Tailscale APK on phone (Google Play or F-Droid)
2. Install Tailscale on Windows: https://tailscale.com/download/windows
3. Login with same account on both
4. Use `tailscale ip -4` on either side to get the other's IP
5. SSH via the Tailscale IP (stable, never changes)

## ngrok Setup (alternative)
1. Download ngrok on Windows: https://ngrok.com/download
2. Signup: https://dashboard.ngrok.com/signup → get auth token
3. Run: `ngrok config add-authtoken TOKEN && ngrok tcp 22`
4. Connect: `ssh user@0.tcp.ngrok.io -p PORT`
5. Limitation: free tier has connection limits, address changes on restart
