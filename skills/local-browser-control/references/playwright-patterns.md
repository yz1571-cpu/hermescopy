# Playwright + CDP Working Patterns

## Minimal connect-and-navigate
```python
from playwright.sync_api import sync_playwright

with sync_playwright() as p:
    browser = p.chromium.connect_over_cdp("http://127.0.0.1:9222", timeout=30000)
    ctx = browser.contexts[0]
    page = ctx.pages[0] if ctx.pages else ctx.new_page()
    
    page.goto("https://example.com", timeout=30000, wait_until="domcontentloaded")
    page.wait_for_timeout(5000)
    
    # Extract data
    result = page.evaluate("() => document.body.innerText.substring(0, 2000)")
    print(result)
    
    browser.close()
```

## Fill a form (Georgetown SSO pattern)
```python
page.locator('#username').clear()
page.locator('#username').fill('netid')
page.locator('#password').fill('password')
page.locator('button:has-text("Sign in")').first.click()
page.wait_for_timeout(5000)
```

## Handle Duo 2FA
The Duo prompt appears in the local browser. User approves on their device.
```python
# After login, check if Duo page appeared
if 'duosecurity.com' in page.url:
    print("Duo 2FA required — user must approve on device")
    page.wait_for_timeout(15000)  # Wait for user to approve
```

## Google OAuth consent screen
```python
# Account chooser
page.locator('div[data-email*="yz1571"]').first.click(timeout=5000)
page.wait_for_timeout(3000)

# Consent page "Continue"
page.locator('button:has-text("Continue")').first.click(timeout=5000)
page.wait_for_timeout(5000)
```

## Gmail inbox extraction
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

## Handle "newtab" / "profile-picker" pages
When Edge/Chrome starts fresh, it may show profile picker or new tab page.
Navigate away from it:
```python
if 'newtab' in page.url or 'profile-picker' in page.url:
    page.goto("https://example.com", wait_until="domcontentloaded")
    page.wait_for_timeout(3000)
```

## Check all pages (debugging multi-tab flows)
```python
for i, pg in enumerate(ctx.pages):
    print(f"Page {i}: [{pg.title()[:50]}] {pg.url[:120]}")
```
