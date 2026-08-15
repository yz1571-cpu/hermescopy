# Bridge Command Patterns

Proven command patterns for common tasks via the HTTP bridge.

## Find recent files by extension
```bash
curl -s -m 10 -X POST \
  -d 'find /storage/emulated/0 -name "*.pdf" -type f -printf "%T@ %Tc %p\n" 2>/dev/null | sort -rn | head -3' \
  http://127.0.0.1:8765/
```
Replace `*.pdf` with `*.jpg`, `*.mp3`, `*.mp4`, `*.docx`, etc.

## Device info
```bash
# Model
curl -s -m 5 -X POST -d 'getprop ro.product.model' http://127.0.0.1:8765/
# Android version
curl -s -m 5 -X POST -d 'getprop ro.build.version.release' http://127.0.0.1:8765/
# Battery (requires Termux:API app)
curl -s -m 5 -X POST -d 'termux-battery-status' http://127.0.0.1:8765/
```

## Clipboard
```bash
# Read
curl -s -m 3 -X POST -d 'termux-clipboard-get' http://127.0.0.1:8765/
# Write
curl -s -m 3 -X POST -d 'termux-clipboard-set "text to copy"' http://127.0.0.1:8765/
```

## Notification + vibration
```bash
curl -s -m 3 -X POST -d 'termux-toast "message"' http://127.0.0.1:8765/
curl -s -m 3 -X POST -d 'termux-vibrate -f' http://127.0.0.1:8765/
```

## Chat app data access (DO NOT ATTEMPT)
WeChat, QQ, and other chat apps store data in encrypted databases under their private directories.
- `/storage/emulated/0/Android/data/com.tencent.mobileqq/` — blocked by Android scoped storage (11+)
- `/data/data/com.tencent.mobileqq/` — requires root
- `/storage/emulated/0/tencent/` — does not exist on modern QQ versions
- WeChat data is fully encrypted with no public API

**Verdict**: Without root, chat app data is inaccessible through the bridge or any other means. Do not waste time probing these paths.
