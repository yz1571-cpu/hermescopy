---
name: local-browser-control
description: Control the user's local Chrome/Edge browser via CDP to bypass CAPTCHA and use existing login sessions.
category: software-development
triggers:
  - User asks to log into a site that has CAPTCHA or bot detection
  - Browser tools (Browserbase) blocked by Cloudflare / Google / QQ login
  - Need to use the user's existing browser cookies and sessions
  - Downloading files that require authenticated sessions
---

# Local Browser Control via CDP

Control the user's local Chrome or Edge browser through Chrome DevTools Protocol.
Bypasses CAPTCHA and bot detection since it uses the user's real browser with their cookies and sessions.

## Setup

### Start Chrome (Chrome 150 — use isolated profile, does NOT interfere with user's daily browsing)
```bash
# Kill existing Chrome via PowerShell (MSYS taskkill often fails silently)
powershell.exe -Command "Get-Process chrome -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 3"
# Verify clean
tasklist | grep -i chrome | wc -l  # must be 0

# Start with isolated profile (C:\Users\china\chrome-hermes)
"C:/Program Files/Google/Chrome/Application/chrome.exe" \
  --remote-debugging-port=9222 \
  --remote-allow-origins=* \
  --user-data-dir="C:/Users/china/chrome-hermes" \
  --no-first-run --no-default-browser-check &

# Verify CDP is up
curl -s http://127.0.0.1:9222/json/version
```
**Why isolated profile, not `--profile-directory`**: Chrome silently merges new instances into existing ones if the same user-data-dir is already running. `--profile-directory="Profile 2"` does NOT create a separate process — the new window joins the existing Chrome session and CDP port binding fails. `--user-data-dir` forces a truly separate process.

### Start Edge (preferred for email — Edge 148+ works with Playwright 1.60)
```bash
powershell.exe -Command "Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 3"
"/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" \
  --remote-debugging-port=9222 \
  --remote-allow-origins=* \
  --disable-features=msEdgeStartupBoost \
  "https://target-site.com" &
```

## CRITICAL: Hermes browser_navigate ≠ local CDP

**Hermes's built-in browser tools (`browser_navigate`, `browser_click`, `browser_type`, `browser_snapshot`) use Browserbase cloud browser, NOT the local chrome-hermes on port 9222.** Even with local Chrome running CDP, `browser_navigate` opens pages in a remote browser with NO access to the user's cookies/sessions.

| Tool | Runs on | Has user's logins | Use for |
|------|---------|-------------------|---------|
| `browser_navigate` etc. | Browserbase cloud | NO | Public pages, scraping |
| Playwright via `execute_code` | Local chrome-hermes | YES | Authenticated sites |

To use the user's login sessions, **always use Playwright in execute_code**:
```python
from playwright.sync_api import sync_playwright
with sync_playwright() as p:
    browser = p.chromium.connect_over_cdp("http://127.0.0.1:9222", timeout=30000)
    page = browser.contexts[0].pages[0]
    page.goto("https://target-site.com")
    # ... interact with page
```

## Connection Methods

### Playwright (Chrome 150+ / Edge 148+) — for LOCAL CDP
```python
from playwright.sync_api import sync_playwright
with sync_playwright() as p:
    browser = p.chromium.connect_over_cdp("http://127.0.0.1:9222", timeout=30000)
    page = browser.contexts[0].pages[0]  # or ctx.new_page()
```

### Raw CDP via websocket (Chrome 119 fallback)
Use `websocket-client` with `suppress_origin=True`. See `references/raw-cdp-pattern.md` for the full pattern.

## Pitfalls

0. **Killing Chrome/Edge processes on Windows** — `taskkill //F //IM chrome.exe` from MSYS bash often fails silently. **Always use PowerShell instead**:
   ```bash
   powershell -Command "Stop-Process -Name chrome -Force -ErrorAction SilentlyContinue"
   powershell -Command "Stop-Process -Name msedge -Force -ErrorAction SilentlyContinue"
   powershell -Command "Stop-Process -Name msedgewebview2 -Force -ErrorAction SilentlyContinue"
   ```
   Verify with `tasklist | grep -i chrome` before proceeding. If processes remain, the new Chrome instance will merge into them and CDP port binding will fail silently.

1. **Edge CDP port not binding after taskkill** — Even after killing Edge + msedgewebview2, Edge may not actually listen on port 9222. `curl -s http://127.0.0.1:9222/json/version` returns "Connection refused". Fix: add `--user-data-dir=/tmp/edge-debug --no-first-run --no-default-browser-check` flags. Also kill msedgewebview2.exe separately. Wait 10s+ before checking. If still failing, the user may have another app holding Edge processes.

2. **Edge Startup Boost** — Edge keeps background processes. The `--remote-debugging-port` flag is silently ignored if another Edge process is already running. ALWAYS kill Edge first (via PowerShell), and use `--disable-features=msEdgeStartupBoost`.

3. **Chrome 119 + Playwright 1.60 incompatibility** — `connect_over_cdp` connects the browser WebSocket but times out waiting for browser info. Fall back to raw CDP via `websocket-client` with `suppress_origin=True`.

4. **`--profile-directory` vs `--user-data-dir` (critical)** — `--profile-directory="Profile 2"` does NOT create a separate Chrome process. If Chrome is already running with that profile, the new instance merges silently and CDP port 9222 never opens. **Always use `--user-data-dir`** with a dedicated path (e.g., `C:/Users/china/chrome-hermes`) to force a truly independent Chrome process. The tradeoff: isolated profile has no cookies/login state, so you'll need to log in. **Never use `--profile-directory` when the user's daily Chrome is open.**

5. **Default user-data-dir CDP** — Starting Chrome with `--user-data-dir` pointing to the user's real profile (`C:\\\\Users\\\\china\\\\AppData\\\\Local\\\\Google\\\\Chrome\\\\User Data`) preserves cookies/logins but ONLY works if zero Chrome processes remain. Any lingering chrome.exe causes silent merge and CDP port dies. **Isolated profile is preferred** — it's reliable and doesn't kill the user's open tabs.

6. **Cookie copy between profiles does NOT work** — Copying `Network/Cookies`, `Login Data`, `Web Data` from one profile directory to another fails silently. Chrome v80+ encrypts cookies with Windows DPAPI, and the encryption key is derived from the user-data-dir path. Copied cookies are rejected, landing on a login page. **The only way to seed login state in the isolated profile is for the user to log in once manually.** After that, cookies persist across restarts.

7. **Chrome v150 confirmed working** — Chrome 150.0.7871.124 with `--user-data-dir="C:/Users/china/chrome-hermes"` + `--remote-debugging-port=9222` works. Playwright `connect_over_cdp` compatible. The old pitfall #3 (Chrome 119 incompatibility) is irrelevant on this machine.

8. **Origin rejection** — Chrome/Edge reject WebSocket connections without `--remote-allow-origins=*`. The error is: "Rejected an incoming WebSocket connection from the http://127.0.0.1:9222 origin."

9. **Sandbox DNS** — `terminal` and `execute_code` resolve external hosts to fake 198.18.x.x IPs. SMTP/IMAP/API calls from these tools will fail. The browser has real DNS — use it for all network-bound work.

10. **Session loss on navigation** — Navigating away from an authenticated SPA page (e.g., QQ mail's wx.mail.qq.com) can trigger session timeouts. Avoid changing the URL of authenticated pages; use `ctx.new_page()` for parallel browsing.

8. **AngularJS / SPA iframe data not loading** — Ellucian Banner SaaS (and similar university portals) embed AngularJS SSB apps inside iframes. The page shell loads (headers, breadcrumbs) but `<select>` dropdowns stay empty and Angular controllers never populate data. This happens because (a) the Banner SSB iframe needs the parent Experience page's SSO session context, or (b) the Angular app detects the CDP environment and fails to initialize. **Hard limit: 2 attempts.** After 2 failures: (1) if a public .edu schedule page exists, scrape it for deep links; (2) if that also fails, hand off to the user immediately. The browser is already open and authenticated — say "Edge 窗口开着，页面在 XXX，你手动操作一下"。Cycling through 5+ click strategies on a stuck iframe is the #1 user frustration trigger. Stop early.

9. **Ellucian Experience card-based SPA** — The GU Experience dashboard (experience.elluciancloud.com) renders cards as S3-hosted iframes. Card clicks often don't navigate; JS `.click()` on the card's `h2` or `.MuiPaper-root` may expand the card inline but won't open the target page. To reach actual Banner functionality, use the deep links from the public schedule page (schedule.georgetown.edu) or navigate to `/?category=registration` to see the card list. See `references/georgetown-ellucian-banner.md` for the full Georgetown-specific flow.

10. **Chrome version may be newer than expected** — System-installed Chrome may be much newer than what the skill was written against. `curl http://127.0.0.1:9222/json/version` reports the actual version. Chrome 150+ works fine with Playwright `connect_over_cdp`; the "Chrome 119 incompatibility" (pitfall #3) applies only to that specific old version.

11. **Baidu Pan login via cloud browser** — Cloud browser (Browserbase) can navigate to pan.baidu.com login, fill credentials (账号登录 tab), and submit. But Baidu triggers SMS verification (6-digit code to bound phone). Code validity is ~60 seconds. **Must have the textbox focused and ready, then type the code the instant the user provides it.** Even with correct code, Baidu may show additional security challenges ("系统繁忙，请稍后重试"). **Hard limit: 2 failed login attempts, then abort** — tell user "验证码太短有效期太短，你在自己浏览器里登录吧". This is a frustration trigger — stop early rather than cycling through attempts.

12. **User frustration with CDP setup complexity** — The full CDP dance (kill Chrome, isolated profile, copy cookies, restart) is invisible to users and wastes their time. When the user says "别搞了" or similar, **immediately stop and propose the simplest fallback** (user logs in manually, provides HTML/截图, or shares the data directly). Do NOT continue trying CDP workarounds after the user expresses frustration. The 2-attempt limit applies to the entire CDP setup flow, not just individual page interactions.

## Download Workaround
When Playwright's download event is unreliable, use `fetch()` in the browser context:
```python
result = page.evaluate("""async (url) => {
    const resp = await fetch(url);
    const blob = await resp.blob();
    return new Promise(resolve => {
        const reader = new FileReader();
        reader.onloadend = () => resolve(reader.result);
        reader.readAsDataURL(blob);
    });
}""", pdf_url)
import base64; header, data = result.split(',', 1)
with open(filepath, 'wb') as f: f.write(base64.b64decode(data))
```

## Gmail Extraction

After navigating to Gmail inbox or search results, extract emails with these CSS selectors:

```python
page.goto("https://mail.google.com/mail/u/0/#search/TERM", wait_until="domcontentloaded")
page.wait_for_timeout(4000)

emails = page.evaluate("""() => {
    const rows = document.querySelectorAll('tr.zA');
    return Array.from(rows).map(row => ({
        sender: (row.querySelector('.yP, .zF')?.textContent || '').trim(),
        subject: (row.querySelector('.bog')?.textContent || '').trim(),
        snippet: (row.querySelector('.y2')?.textContent || '').trim(),
        date: (row.querySelector('.xW')?.textContent || '').trim()
    }));
}""")
```

## QQ Mail (mail.qq.com)

QQ Mail requires QR scan or CAPTCHA for web login. The user must log in once manually — cookies persist across browser restarts. After login, the URL becomes `wx.mail.qq.com/home/index?sid=...`. The mobile version `w.mail.qq.com` is simpler but still requires OAuth popup.

For email automation without browser interaction, enable IMAP/SMTP in QQ Mail Settings → Account → generate authorization code. See `references/email-accounts.md` for configured accounts.

## Terminal Network Sandbox

The MSYS/bash terminal resolves ALL external hosts to `198.18.x.x` (fake DNS). **Never use `urllib`, `requests`, `smtplib`, or `imaplib` from terminal/execute_code for real network calls** — they will fail. Use the browser's network stack (Playwright `page.goto`, `page.evaluate` with `fetch()`) for ALL HTTP operations. The browser runs on the real Windows host with real DNS.

## Reference Files

- `references/playwright-patterns.md` — Minimal connect, form fill, Duo 2FA, OAuth, Gmail extraction, multi-tab debugging patterns
- `references/raw-cdp-pattern.md` — Fallback WebSocket CDP when Playwright is incompatible (Chrome 119)
- `references/georgetown-sso.md` — Georgetown University SSO flow (NetID, Duo 2FA, service URLs)
- `references/georgetown-ellucian-banner.md` — Ellucian Banner SaaS portal and course search
- `references/email-accounts.md` — Configured email accounts (Georgetown Workspace, QQ Mail) with IMAP/SMTP details

## Cleanup
Always close Edge/Chrome when done via PowerShell (MSYS taskkill is unreliable):
```bash
powershell.exe -Command "Get-Process chrome -ErrorAction SilentlyContinue | Stop-Process -Force"
powershell.exe -Command "Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force"
```
