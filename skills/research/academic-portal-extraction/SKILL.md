---
name: academic-portal-extraction
description: Extract student data (class schedule, grades, transcripts) from university portals via browser automation. Covers SSO login flows, device-trust prompts, and JavaScript-based extraction from dynamically-loaded dashboards.
---

# Academic Portal Data Extraction

Log into university student portals and extract structured data (class schedules, grades, transcripts, degree progress) using browser tools.

## Trigger

User asks to check their class schedule, grades, registration, or any academic data from a university portal.

## Workflow

### 1. Navigate and authenticate

- Find the portal URL and navigate there.
- Look for "Log In" links, click through to the SSO page.
- Fill NetID/username and password fields, submit.
- **Watch for intermediate prompts**: device-trust ("Is this your device?"), passkey, MFA — click through as needed. Device-trust: click "Yes, this is my device" to proceed.
- Confirm login success: look for the user's name/initial in the top bar.

### 2. Locate the target data

- University portals (Ellucian Banner, Experience, etc.) typically use a **tabbed dashboard**: Home, Registration, Student, Student Accounts, etc.
- Class schedules are usually under the **Student** tab (not Registration).
- Look for section headings: "Class Schedule", "Classes", "My Schedule", "Student Detail Schedule".
- If the card is collapsed/truncated in snapshot, scroll down or click the card body.

### 3. Extract with JavaScript when snapshots truncate

The accessibility snapshot often truncates deeply-nested or long content. When this happens:

```
browser_console(expression="...")
```

Use `document.querySelectorAll` to target by heading text, then extract `innerText`. Example:
```js
(() => {
  const sections = document.querySelectorAll('section');
  let result = [];
  for (let s of sections) {
    const h2 = s.querySelector('h2');
    if (h2 && h2.textContent.includes('Class Schedule')) {
      result.push(s.innerText.substring(0, 3000));
    }
  }
  return result.join('\n') || 'not found';
})()
```

### 4. Report results

- Format as a clear table with: course code, name, schedule, location, dates.
- Note any timezone ambiguity (portal times may be server-local, not user-local).
- Include advisor info and relevant dates if visible.

## Pitfalls

- **Iframes**: Many portal cards are iframes. Clicks inside them navigate within the iframe. If a click leads to a broken/empty page, navigate back to the root and try a different tab or section.
- **Session loss on root navigation**: Navigating back to the portal root may re-trigger SSO. Check if still logged in; if the "Log Into" link is visible, re-authenticate.
- **Truncated snapshots**: The `browser_snapshot` output caps at ~200 lines. Always have `browser_console` extraction as fallback.
- **Broken Chinese SSO flow**: Some university SSO prompts appear in Chinese ("这是您的设备吗？") even on English-language portals. Don't be thrown off — click through.
- **Maintenance windows**: Portals may show maintenance banners. Note them but proceed if the system is still accessible.
- **SPA iframe data not loading**: Banner SSB and similar AngularJS apps embedded in iframes often fail to populate dropdowns (term selector, subject filter) when accessed via CDP automation. The Angular controllers never initialize. **After 2 failed attempts, stop retrying.** The browser window is already open and authenticated — tell the user to complete the search manually. Do NOT cycle through 5+ different click strategies on the same stuck iframe; this frustrates the user.

## GU Experience specifics

See `references/gu-experience.md` for Georgetown University's Ellucian Experience portal navigation.
