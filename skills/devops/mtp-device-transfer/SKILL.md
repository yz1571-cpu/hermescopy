---
name: mtp-device-transfer
description: Transfer photos/files from MTP devices (iPhone, Android) to PC via Windows Shell COM. Covers driver setup, navigation, batch copy, and iCloud quirks.
tags: [windows, iphone, mtp, photos, powershell, shell-com]
---

# MTP Device File Transfer (iPhone/Android)

## Trigger
User wants to copy photos or files from a phone (iPhone/Android) connected via USB to Windows PC.

## Prerequisites
- **iPhone**: Must have iTunes installed for Apple Mobile Device USB drivers.
  ```
  winget install Apple.iTunes --accept-source-agreements --accept-package-agreements --silent
  ```
- **Android**: Usually works with built-in MTP drivers.
- Phone must be **unlocked** and **"Trust this computer"** confirmed.

## Architecture: Windows Shell COM

MTP devices are NOT mapped to drive letters. Access via `Shell.Application` COM:

```
Shell.Application → Namespace(17) [My Computer] → "Apple iPhone" item → .GetFolder()
```

### iPhone folder structure
```
Apple iPhone
└── Internal Storage (Type=DCF)
    ├── 201907_a/     ← date folders, each with photos/videos
    ├── 202001_a/
    ├── 202109_a/
    └── ... (typically 30-40 folders)
```

**NOT** a DCIM folder like cameras. Folders named `YYYYMM_a` (or `_b` for large months).

### CopyHere flags (silent operation)
```powershell
$destNS.CopyHere($item, 0x21C)
# 0x200 = No confirm mkdir
# 0x010 = Yes to All (overwrite)
# 0x008 = Auto-rename if duplicate
# 0x004 = No progress dialog
```

## Performance: Folder-batch vs File-batch

**CRITICAL**: CopyHere file-by-file is extremely slow for large counts (25000 files = 1+ hour).
**Solution**: Copy entire date folders at once — Shell handles bulk internally, much faster.

```powershell
# FAST: copy entire folder
$destNS.CopyHere($dateFolderItem, 0x21C)

# SLOW: copy each file individually
foreach ($f in $files) { $destNS.CopyHere($f, 0x21C) }
```

CopyHere is **async** — must poll disk to know when done:
```powershell
$prev = 0; $stable = 0
for ($t = 0; $t -lt 360; $t++) {
    Start-Sleep -Seconds 5
    $cur = (Get-ChildItem $dest -File).Count
    if ($cur -eq $prev) { $stable++; if ($stable -ge 6) { break } }
    else { $stable = 0 }
    $prev = $cur
}
```

## Pitfalls

### Chinese path encoding (UTF-8 BOM required)
PowerShell reads .ps1 files as the system default encoding (GBK on Chinese Windows). If the script contains Chinese characters in paths (e.g. `E:\我的照片\2025`), they get garbled into mojibake (e.g. `E:\鎴戠殑鐓х墖\2025`) and files land in a wrong directory.

**Fix 1 (preferred): Use pure ASCII paths for destinations.** `E:\iPhone_Backup\2025` works perfectly. Avoid Chinese characters in destination paths entirely.

**Fix 2: Save .ps1 with UTF-8 BOM.** When generating scripts via Python:
```python
with open("script.ps1", "w", encoding="utf-8-sig") as f:
    f.write(script_content)
```
`utf-8-sig` adds the BOM that PowerShell needs to decode UTF-8 correctly. Without BOM, PowerShell falls back to GBK and Chinese chars become garbage.

### iCloud Optimized Storage
If iPhone has "Optimize iPhone Storage" enabled (Settings → Photos → iCloud), **recent photos are not visible via MTP**. Only locally-stored originals show up. Fix: switch to "Download and Keep Originals" and wait for download (slow, needs space).

### PowerShell in bash
When running PowerShell from bash (git-bash/MSYS), `$_` and `$variable` get eaten by bash. **Always write .ps1 files** then execute with `powershell -File script.ps1`. Never use inline `-Command "..."` with `$` references.

### PowerShell $name: drive interpretation
`$name:` in a string gets parsed as a PSDrive reference. Use `${name}:` instead:
```powershell
# BAD:  "  $name: $count files"  → error
# GOOD: "  ${name}: $count files"
```

### Conflict dialogs
CopyHere may still show "Replace or Skip" dialogs on MTP despite flags. Solution: **clean the destination folder first** so no conflicts can occur.

### iPhone disconnects during long transfers
Keep phone unlocked and screen on (auto-lock = Never). Unplug interrupts all async copies.

### Stale PowerShell/COM processes blocking re-runs
If a previous script run was killed or errored, the Shell COM object hangs around and `GetFolder()` hangs forever (60s+ with no output). Fix before re-running:
```
powershell -Command "Get-Process powershell -ErrorAction SilentlyContinue | Where-Object { \$_.Id -ne \$PID } | Stop-Process -Force"
```
Also: physically unplug and replug the iPhone USB to reset the MTP session.

## Workflow

**PRINCIPLE: Keep it simple.** Use pure ASCII paths (`E:\iPhone_Photos\2025`), write one script with UTF-8 BOM, launch background with notify, and leave it alone. Do NOT create multiple scripts, do NOT over-engineer with complex folder structures, do NOT poll repeatedly. The user has explicitly complained about unnecessary complexity.

1. **MANDATORY FIRST**: Tell user to set iPhone auto-lock to Never (Settings → Display & Brightness → Auto Lock → Never). Screen lock = MTP storage inaccessible. Do this BEFORE running anything.
2. Install iTunes if needed (for drivers)
3. Verify detection: Shell COM Namespace(17) should show "Apple iPhone"
4. **Kill stale PowerShell processes** (see pitfall below) before each run
5. Navigate: device → Internal Storage → enumerate date folders
6. Filter folders by date if needed (regex `^20(2[4-9])` for 2024+)
7. Copy entire folders via CopyHere (not individual files) to `E:\iPhone_Photos\<year>\`
8. Poll disk file count until stable (async wait)
9. Launch with `background=true, notify_on_complete=true` and STOP polling

## Robust-Mode Pattern (Never-Die Script)

For large transfers (10000+ files), MTP connections WILL drop mid-transfer. The original linear script silently exits when COM objects become invalid. Solution: **outer infinite retry loop** with batch-based processing.

Architecture:
```
while ($true) {
    1. Count files on disk → if >= target, break (done)
    2. Connect to iPhone (retry 10× with 10s wait)
    3. Build existing-file HashSet from disk
    4. Copy BatchSize files (default 50)
    5. Wait for async writes to settle
    6. Loop back to step 1
}
```

Key design choices:
- **Batch then re-scan**: Copy N files, then release COM and re-enumerate. Keeps COM objects fresh.
- **Per-file retry**: 3 attempts per file before marking failed.
- **Auto-reconnect**: If iPhone disappears, wait and retry instead of `exit 1`.
- **Log to file**: Write progress to `C:\Users\<user>\iphone_copy.log` for post-mortem.
- **Stable-detection**: After each batch, poll file count until 4 consecutive stable reads (20s).

Speed: ~50 files per 30s round = ~6000/hour. 25000 files ≈ 4 hours.

See `templates/iphone_copy_robust.ps1` for the full implementation.

## Token efficiency
Launch the script with `background=true, notify_on_complete=true` and STOP. Do NOT poll repeatedly in the chat — the user gets notified automatically when done. One `log` call after 60s to confirm it started scanning is fine, then leave it alone. The user has explicitly complained about "烧token" from repeated polling.

## Script locations
- `C:\\Users\\china\\iphone_copy.ps1` — original linear script (breaks on MTP drop)
- `C:\\Users\\china\\iphone_copy_robust.ps1` — robust infinite-retry version (preferred)

## MTP is single-channel
Cannot run two PowerShell copy processes against the same MTP device simultaneously — they silently block each other. Only one MTP copy at a time.

## Skip list from Chinese paths returns 0
`Get-ChildItem -LiteralPath 'E:\我的照片\2025'` inside a .ps1 file returns 0 files even with UTF-8 BOM. **Fix**: Use Python to build skip list → save JSON → PS1 reads JSON:
```python
import os, json
existing = set()
for folder in [r"E:\我的照片\2025", r"E:\iPhone_Photos\2025"]:
    if os.path.isdir(folder):
        for f in os.listdir(folder):
            if os.path.isfile(os.path.join(folder, f)):
                existing.add(f)
with open(r"C:\Users\china\skip_list.json", "w") as fp:
    json.dump(list(existing), fp)
```
PS1: `$skipList = Get-Content "C:\Users\china\skip_list.json" | ConvertFrom-Json`

## Pre-scanning MTP wastes 10+ minutes
Two-pass (count-then-copy) wastes 10-30 min on MTP enumeration. **Fix**: Single-pass, copy per-folder, show cumulative `Global: N` counter instead of global percentage.
