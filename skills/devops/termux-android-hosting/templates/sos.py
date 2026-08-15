#!/usr/bin/env python3
# SOS Emergency Script v2 - multi-contact + offline queue
# Works OFFLINE (GPS satellite + SMS cellular)
# Deploy to native Termux: ~/sos.py
# Usage: python3 ~/sos.py (send SOS)
#        python3 ~/sos.py flush (retry queued messages)
# CONTACTS must be hardcoded at deploy time (use chr() encoding via bridge)
import subprocess, json, os, math, time, sys

CACHE = os.path.expanduser("~/loc_history.json")
QUEUE = os.path.expanduser("~/sos_queue.json")
# Deployer replaces this line with actual contacts
CONTACTS = ["+86XXXXXXXXXX", "+86XXXXXXXXXX", "110", "911"]

def get_gps():
    try:
        r = subprocess.run(
            "termux-location -p gps",
            shell=True, capture_output=True, text=True, timeout=30)
        return json.loads(r.stdout)
    except:
        return None

def find_nearest(lat, lon):
    if not os.path.exists(CACHE):
        return None
    with open(CACHE) as f:
        data = json.load(f)
    results = []
    for e in data:
        dlat = (e["lat"] - lat) * 111
        dlon = (e["lon"] - lon) * 111 * math.cos(math.radians(lat))
        dist = math.sqrt(dlat**2 + dlon**2)
        results.append((dist, e))
    results.sort(key=lambda x: x[0])
    return results[0] if results else None

def send_sms(number, msg):
    try:
        r = subprocess.run(
            ["termux-sms-send", "-n", number, msg],
            capture_output=True, text=True, timeout=15)
        return r.returncode == 0
    except:
        return False

def save_queue(items):
    with open(QUEUE, "w") as f:
        json.dump(items, f, ensure_ascii=False)

def load_queue():
    if os.path.exists(QUEUE):
        with open(QUEUE) as f: return json.load(f)
    return []

def flush_queue():
    q = load_queue()
    if not q:
        print("No queued messages")
        return
    remain = []
    sent = 0
    for item in q:
        if send_sms(item["to"], item["msg"]):
            print("Sent to " + item["to"])
            sent += 1
        else:
            remain.append(item)
            break  # no signal, stop trying
    save_queue(remain)
    print("Flushed %d, remaining: %d" % (sent, len(remain)))

def main():
    print("=== SOS EMERGENCY ===")
    # First flush any previously queued messages
    flush_queue()

    print("Getting GPS...")
    gps = get_gps()
    if gps:
        lat = gps.get("latitude", 0)
        lon = gps.get("longitude", 0)
        acc = gps.get("accuracy", 999)
        print("GPS OK: %.6f, %.6f (acc: %.0fm)" % (lat, lon, acc))
    else:
        lat, lon = 0, 0
        print("GPS FAILED - using unknown location")

    near = find_nearest(lat, lon) if lat else None
    loc_name = "%.1fkm from %s" % (near[0], near[1]["name"]) if near else "Unknown"
    maps = "https://maps.google.com/?q=%.6f,%.6f" % (lat, lon)
    msg = "SOS! I need help! Location: %s | GPS: %.6f,%.6f | %s" % (
        loc_name, lat, lon, maps)
    print("Message: " + msg[:80] + "...")

    offline = []
    for c in CONTACTS:
        print("Sending to " + c + "...", end=" ")
        if send_sms(c, msg):
            print("OK")
        else:
            print("FAIL - queued")
            offline.append({
                "to": c, "msg": msg,
                "time": time.strftime("%Y-%m-%d %H:%M:%S")})

    if offline:
        q = load_queue()
        q.extend(offline)
        save_queue(q)
        print("Queued %d messages (no signal?)" % len(offline))
    else:
        print("All SOS sent!")

    subprocess.run(["termux-vibrate"], timeout=5)
    subprocess.run(["termux-toast", "SOS SENT"], timeout=5)

if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "send"
    if mode == "flush":
        flush_queue()
    else:
        main()
