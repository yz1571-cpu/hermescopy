# Raw CDP Pattern (websocket-client)

Used when Playwright's `connect_over_cdp` fails (e.g., Chrome 119 compatibility issue).

```python
import json, time, urllib.request
import websocket

# Get page list
resp = urllib.request.urlopen("http://127.0.0.1:9222/json/list")
tabs = json.loads(resp.read())

# Pick the right tab
page_ws = None
for tab in tabs:
    if tab['type'] == 'page':
        page_ws = tab['webSocketDebuggerUrl']
        break

# Connect with suppress_origin to bypass origin check
ws = websocket.create_connection(page_ws, timeout=15, suppress_origin=True)
ws.settimeout(15)

def send_cmd(method, params=None, timeout=10):
    """Send a CDP command and wait for response."""
    msg_id = int(time.time() * 1000) % 100000
    ws.send(json.dumps({"id": msg_id, "method": method, "params": params or {}}))
    deadline = time.time() + timeout
    while time.time() < deadline:
        try:
            ws.settimeout(max(1, deadline - time.time()))
            resp = json.loads(ws.recv())
            if resp.get('id') == msg_id:
                return resp
        except:
            pass
    return None

# Enable domains
send_cmd("Page.enable")

# Navigate
send_cmd("Page.navigate", {"url": "https://example.com"})
time.sleep(3)

# Evaluate JavaScript
result = send_cmd("Runtime.evaluate", {
    "expression": "document.title"
})
title = result.get('result', {}).get('result', {}).get('value', '')
print(f"Title: {title}")

ws.close()
```

## Key differences from Playwright
- Must manually enable CDP domains (`Page.enable`, `Runtime.enable`)
- Navigation returns immediately; need explicit `time.sleep()` for page load
- `Runtime.evaluate` returns `{result: {result: {value: ...}}}` — double `.result`
- WebSocket timeout handling is manual; use `ws.settimeout()` before each `recv()`
- No automatic wait for selectors; use `Runtime.evaluate` for DOM queries
