#!/usr/bin/env python3
# Location cache: store coord->name mappings for offline reverse geocoding
# Deploy to native Termux: ~/loc_cache.py
# Commands: add <lat> <lon> [name], search <lat> <lon>, list
import json, os, sys, math, time
import urllib.request

CACHE = os.path.expanduser("~/loc_history.json")

def load():
    if os.path.exists(CACHE):
        with open(CACHE) as f: return json.load(f)
    return []

def save(data):
    with open(CACHE, "w") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)

def geocode(lat, lon):
    """Online reverse geocode via Nominatim (needs network)"""
    try:
        url = "https://nominatim.openstreetmap.org/reverse?lat=%s&lon=%s&format=json&accept-language=zh" % (lat, lon)
        req = urllib.request.Request(url, headers={"User-Agent": "HermesAgent/1.0"})
        r = urllib.request.urlopen(req, timeout=10)
        d = json.loads(r.read())
        return d.get("display_name", "unknown")
    except:
        return None

def add(lat, lon, name=None):
    data = load()
    entry = {"lat": lat, "lon": lon, "time": time.strftime("%Y-%m-%d %H:%M")}
    entry["name"] = name or geocode(lat, lon) or "unknown"
    data.insert(0, entry)
    save(data[:200])  # keep last 200 entries
    return entry

def search(lat, lon, radius_km=2):
    """Find nearest cached entries within radius_km"""
    data = load()
    results = []
    for e in data:
        dlat = (e["lat"] - lat) * 111
        dlon = (e["lon"] - lon) * 111 * math.cos(math.radians(lat))
        dist = math.sqrt(dlat**2 + dlon**2)
        if dist < radius_km:
            results.append((dist, e))
    results.sort(key=lambda x: x[0])
    return results

if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "add":
        lat, lon = float(sys.argv[2]), float(sys.argv[3])
        name = sys.argv[4] if len(sys.argv) > 4 else None
        e = add(lat, lon, name)
        print(json.dumps(e, ensure_ascii=False))
    elif cmd == "search":
        lat, lon = float(sys.argv[2]), float(sys.argv[3])
        r = search(lat, lon)
        for dist, e in r[:5]:
            print("%.1fkm | %s | %s" % (dist, e.get("name", "?"), e.get("time", "")))
    elif cmd == "list":
        for e in load()[:20]:
            print("%.4f,%.4f | %s | %s" % (e["lat"], e["lon"], e.get("name", "?"), e.get("time", "")))
    else:
        print("Usage: loc_cache.py [add|search|list] ...")
