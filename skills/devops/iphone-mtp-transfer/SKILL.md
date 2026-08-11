---
name: iphone-mtp-transfer
description: "Transfer photos from iPhone to Windows PC/USB via MTP (Shell COM). Covers driver install, navigation, async copy patterns."
tags: [iphone, mtp, windows, powershell, shell-com, photo-transfer]
triggers:
  - iPhone connected via USB
  - copy iPhone photos to PC
  - transfer photos from phone
  - iPhone MTP
  - extract iPhone photos
---

# iPhone MTP Photo Transfer on Windows

## CRITICAL: Speed First — One Script, Go

When user says "速度第一", "别弄这么半天", "直接做", or shows impatience:

1. **Use ASCII paths from the START** — `E:\iPhone_Backup\2025` not `E:\我的照片\2025`. Chinese paths cause encoding garbage (鎴戠殑鐓х墖) and waste entire script iterations debugging.
2. **Write exactly ONE script** — do NOT create multiple scripts (v1, v2, fix.py, merge.py). One `.ps1` file, ASCII paths, launch background, done.
3. **Create destination folder inline** (`New-Item -Force`), don't ask the user which folder.
4. **If user says "好了" (ready), launch within ONE tool call** — no intermediate checks, no helper scripts.

Anti-pattern (wastes 10+ min): write script → Chinese path fails → write fix → write merge → write another → user frustrated. Fix: NEVER use Chinese paths in destination.

**When resuming an interrupted copy, consolidate scattered files FIRST**: If previous sessions copied files to multiple locations (e.g. `E:\我的照片\2025`, `D:\iPhone_Photos`, `E:\iPhone_Photos\2025`), merge them into ONE destination before continuing. Use Python for the merge (handles Chinese paths):
```python
import os, shutil
sources = [r"E:\我的照片\2025", r"D:\iPhone_Photos"]
dest = r"E:\iPhone_Photos\2025"
os.makedirs(dest, exist_ok=True)
for src in sources:
    if not os.path.isdir(src): continue
    for f in os.listdir(src):
        sp = os.path.join(src, f)
        if not os.path.isfile(sp): continue
        dp = os.path.join(dest, f)
        if os.path.exists(dp):
            os.remove(sp)  # duplicate
        else:
            shutil.move(sp, dp)
```
Then build skip list from the consolidated destination. This prevents the script from re-copying files that exist in intermediate locations.

## Prerequisites

1. **iTunes must be installed** (provides Apple Mobile Device USB driver)
   - Install: `winget install --id Apple.iTunes --accept-source-agreements --accept-package-agreements --silent`
   - Without it, iPhone shows as unknown USB device, not as MTP/portable device
2. iPhone must be **unlocked** and **"Trust this computer"** tapped
3. All PowerShell must be written to `.ps1` files then executed (bash eats `$_` and `$var` in inline commands)

## Shell COM Navigation (3-level depth)

iPhone photos are accessed via Windows Shell COM, NOT filesystem paths:

```powershell
$shell = New-Object -ComObject Shell.Application
$myComputer = $shell.Namespace(17)  # 17 = My Computer / This PC
# Find iPhone in $myComputer.Items()
```

**Critical: Modern iPhones have NO "DCIM" folder via MTP.** The structure is:

```
Apple iPhone
└── Internal Storage  (Type=DCF)
    ├── 201907_a/     (date-based folders)
    │   ├── IMG_xxx.JPG
    │   └── IMG_xxx.MOV
    ├── 202002_a/
    ├── 202103_a/
    └── ...
```

Navigation code:
```
Level 1: $iphone.GetFolder()              → root
Level 2: root.Items() find "Internal Storage" → .GetFolder()
Level 3: intStorage.Items() are DATE FOLDERS → each .GetFolder() contains files
```

## Async Copy Pattern

`Folder.CopyHere()` is **asynchronous** — it queues work and returns immediately.

```powershell
$destNS = $shell.Namespace($destPath)
$destNS.CopyHere($fileItem, 0x14)  # 0x10=Yes to All, 0x4=No progress dialog
```

**Must wait for completion** by polling file count until stable:
```powershell
$prev = 0; $stable = 0
for ($t = 0; $t -lt 120; $t++) {
    Start-Sleep -Seconds 5
    $cur = (Get-ChildItem -Path $dest -File).Count
    if ($cur -eq $prev) { $stable++ } else { $stable = 0 }
    if ($stable -ge 4) { break }  # 20 seconds stable = done
    $prev = $cur
}
```

## MTP Limitations

- **Photos/videos only** — cannot access apps, installers, or other files via USB
- **Cannot delete apps** — must be done on iPhone (Settings → General → iPhone Storage)
- **Read is slow** — MTP/USB2 speeds, expect 30-60 min for thousands of photos
- **Shell COM enumeration is slow** — ~1000 items takes ~20 seconds per folder

## iCloud Photo Library Limitation (Critical)

If iPhone has **iCloud Photos + "Optimize iPhone Storage"** enabled, newer photos only exist in iCloud and are NOT visible via MTP. Date folders stop at some historical point (e.g. 2021) even though user has recent photos.

**Diagnosis**: User confirms recent photos exist but MTP shows no 2022+ folders → iCloud optimization active.

**Solutions**:
1. **Settings → Photos → "Download and Keep Originals"** — forces local download, MTP works after (needs space + time)
2. **iCloud.com** — download via web
3. Accept limitation, copy only what MTP exposes

## MTP Deletion Limitation (Critical)

**MTP does NOT support deleting files from iPhone via PC.** `InvokeVerb("delete")` either shows a confirmation dialog on the iPhone screen (blocking), silently fails, or works unreliably. Do NOT attempt to build auto-delete into the copy script — it will corrupt the MTP session and cause copy failures.

The ONLY way to delete iPhone photos is on the phone itself: Settings → General → iPhone Storage → Photos, or Photos app → Select All → Delete, or after confirming backup: "Erase All Content and Settings".

## Robust "Never Break" Copy Pattern

MTP connections drop randomly during long transfers (hours). The fix is an infinite outer retry loop with batched copying:

```
while (true) {
    1. Check disk count → if >= target, break (done)
    2. Connect to iPhone (retry 10x with 10s sleep)
    3. Get storage (retry on failure, sleep 30s)
    4. Build existing file HashSet from PC
    5. Copy BatchSize (50) files via CopyHere
    6. Break out → re-scan (fresh COM objects)
    7. Wait for async writes to settle (4 stable checks × 5s = 20s)
    8. Loop back to 1
}
```

Key design: Batch size 50 (COM objects don't go stale), re-scan every batch (fresh COM references), infinite outer loop (reconnect on disconnect), log to file for status checks from any terminal. Speed: ~85 files/minute. For 25,000 files, expect ~5 hours.

## Direct-to-USB-by-Year (Preferred Approach)

Instead of iPhone→D:→E: (two-step with sync+delete), copy **directly** from iPhone to `E:\iPhone_Photos\<year>\` subfolders. This eliminates the intermediate PC drive entirely.

Key design:
- Each date folder's `$df.Year` determines the target subfolder (`E:\iPhone_Photos\2026\`, `E:\iPhone_Photos\2025\`, etc.)
- Existing-file scan uses `-Recurse` on the USB root to find files in any year subfolder
- `$destNS = $shell.Namespace($yearDir)` targets the year subfolder directly
- No need for a separate organize step — files land in the right place immediately

```powershell
# Ensure year subfolder exists
$yearDir = Join-Path $USBRoot $df.Year
if (-not (Test-Path $yearDir)) { New-Item -ItemType Directory -Path $yearDir -Force | Out-Null }
$destNS = $shell.Namespace($yearDir)
$destNS.CopyHere($file, 0x14)
```

Existing file scan must be recursive:
```powershell
$existing = @{}
Get-ChildItem -Path $USBRoot -File -Recurse -ErrorAction SilentlyContinue | ForEach-Object { $existing[$_.Name] = $true }
```

See `templates/iphone_copy_to_usb.ps1`.

## Reverse Chronological Copy

When user wants newest photos first (e.g. "从2026年倒着拷"), sort date folders by year descending before copying:

```powershell
$dateFolders = @()
foreach ($dateFolder in $intStorage.Items()) {
    if (-not $dateFolder.IsFolder) { continue }
    $folder = $dateFolder.GetFolder()
    if (-not $folder) { continue }
    if ($dateFolder.Name -match '^(\d{6})') {
        $year = [int]$Matches[1].Substring(0, 4)
        $dateFolders += [PSCustomObject]@{ Name=$dateFolder.Name; Year=$year; Folder=$folder }
    }
}
$dateFolders = $dateFolders | Sort-Object -Property Year -Descending
```

Then iterate each `$dateFolders` entry, enumerate files, filter existing, batch-copy with `CopyHere`. The async finalize pattern per folder is the same as standard copy.

## Parallel USB Sync (iPhone→PC + PC→USB simultaneously)

When user plugs USB in mid-transfer, run a **second** background script that polls PC folder for new files and copies them to USB. The two scripts run independently:

1. **Script A** (iPhone→PC via MTP): slow, ~85 files/min
2. **Script B** (PC→USB via filesystem): fast, polls every 15s

```powershell
# Script B: USB sync loop
$src = "D:\iPhone_Photos"
$dst = "E:\iPhone_Photos"
if (-not (Test-Path $dst)) { New-Item -ItemType Directory -Path $dst -Force | Out-Null }

# Initial bulk sync
$existing = @{}
Get-ChildItem -Path $dst -File -EA SilentlyContinue | ForEach-Object { $existing[$_.Name] = $true }
foreach ($f in (Get-ChildItem -Path $src -File)) {
    if (-not $existing.ContainsKey($f.Name)) { Copy-Item $f.FullName (Join-Path $dst $f.Name) -Force }
}

# Watch loop
while ($true) {
    Start-Sleep -Seconds 15
    $dstExisting = @{}
    Get-ChildItem -Path $dst -File -EA SilentlyContinue | ForEach-Object { $dstExisting[$_.Name] = $true }
    foreach ($f in (Get-ChildItem -Path $src -File)) {
        if (-not $dstExisting.ContainsKey($f.Name)) {
            Start-Sleep -Milliseconds 500
            Copy-Item $f.FullName (Join-Path $dst $f.Name) -Force -EA SilentlyContinue
        }
    }
}
```

## Post-Copy Pipeline: D:→USB按年份+自动清理

iPhone拷到D盘后，自动将D盘文件按文件修改时间分到U盘"我的照片"年份子文件夹，然后清空D盘。**必须用Python**（PowerShell从bash调中文路径会乱码）。

```python
import shutil
from pathlib import Path
from datetime import datetime

d_photos = Path(r"D:\iPhone_Photos")
usb_photos = Path(r"E:\我的照片")  # 最终目的地

for f in d_photos.iterdir():
    if not f.is_file(): continue
    year = datetime.fromtimestamp(f.stat().st_mtime).year
    year_dir = usb_photos / str(year)
    year_dir.mkdir(exist_ok=True)
    dest = year_dir / f.name
    if dest.exists():
        f.unlink()  # 重复文件直接删
    else:
        shutil.move(str(f), str(dest))

# 清理空文件夹
if not any(d_photos.iterdir()):
    d_photos.rmdir()
```

关键：这个脚本在iPhone拷贝脚本**完成后**运行（通过 `notify_on_complete` 通知触发）。不要在拷贝过程中运行，否则D盘文件会被移走导致重复拷贝。

## USB Sync + Auto-Delete (Free PC Disk Space)

When PC disk is limited, sync to USB and delete from PC after **size-verified** copy. Run as a second background process alongside the iPhone copy script:

```powershell
# Every 15 seconds:
# 1. Copy new files from PC to USB
# 2. Re-scan both dirs, build size map for USB
# 3. Delete PC files where USB copy exists AND sizes match exactly
$toDelete = $srcFiles | Where-Object {
    $dstFiles.ContainsKey($_.Name) -and $dstFiles[$_.Name] -eq $_.Length
}
foreach ($f in $toDelete) { Remove-Item $f.FullName -Force }
```

**Critical**: Size verification (`$_ .Length` match) before deletion prevents data loss from partial copies. CopyHere is async — a file may exist on USB but be incomplete. The 15-second polling gap gives writes time to finish.

This keeps D: nearly empty while iPhone→USB continues flowing through. See `templates/usb_sync_delete.ps1`.

USB drive detection: `Get-WmiObject Win32_LogicalDisk | Where-Object { $_.DriveType -eq 2 }`

## Templates

- `templates/iphone_copy_skip.ps1` — **Resume pattern**: single-pass copy with JSON skip list (no pre-scan MTP enumeration). Use after merging scattered files and building skip list. Per-folder progress + cumulative counter.
- `templates/iphone_copy_to_usb.ps1` — **Preferred**: Direct-to-USB-by-year. Copies from iPhone directly to `E:\iPhone_Photos\<year>\` subfolders (2026, 2025, etc.). Uses recursive existing-file scan. Eliminates intermediate PC drive and sync+delete steps. Newest-first order.
- `templates/iphone_copy.ps1` — Standard two-step copy (iPhone→PC→USB) with dedup and progress tracking. Use only when USB drive not available initially.
- `templates/iphone_copy_reverse.ps1` — Two-step variant: processes date folders newest-first (2026→2025→…) so recent photos get backed up sooner.
- `templates/iphone_copy_robust.ps1` — Per-batch COM reconnection: outer while(true) loop, each iteration connects fresh COM, copies 30 files, releases COM, reconnects. Best for unstable MTP connections or multi-hour transfers where COM objects go stale.
- `templates/usb_sync_delete.ps1` — USB sync with auto-delete from PC after size-verified copy. Run alongside iPhone copy to keep PC disk free.
- `scripts/usb_organize_by_year.ps1` — Post-copy organization: moves files from USB root into year subfolders. **Only run AFTER copy is complete** (running during copy causes re-copy of all files).

## Scripts

- `scripts/merge_scattered.py` — Merge files from multiple locations into one destination (handles Chinese paths natively). Run BEFORE building skip list. Edit `sources` and `dest` arrays.
- `scripts/build_skip_list.py` — Build JSON skip list from destination folders (handles Chinese paths). PS1 copy script reads this JSON to skip already-copied files. Edit `dirs_to_scan` and `output` path.

## Token Efficiency (CRITICAL)

Launch scripts with `background=true, notify_on_complete=true` and **STOP polling**. User explicitly complained "别烧token了" from repeated `process wait` loops. After launching:
1. One `log` call to confirm scanning started — OK
2. When user checks progress ("进度", "jdu") — one `log` call — OK
3. **NEVER** do periodic polling loops (wait 60s, check, wait 60s, check...). This burns thousands of tokens per cycle.
4. When user says "挂机", "我睡觉了", or "别烧token" — set up the pipeline with `notify_on_complete=true` and WAIT for the automatic notification. Do NOT burn tokens on periodic status checks.

## Dual-Write Backup (iPhone→Local+USB simultaneously)

**PREREQUISITE: Run `chkdsk E:` (read-only, no /F) FIRST.** If it reports ANY filesystem problems, DO NOT dual-write. Writing to corrupted exFAT causes **ongoing data loss** — not only do new writes vanish, but previously-written files also disappear. Observed Aug 2026: robocopy had successfully placed 2060 files on USB, then dual-write script started and the count dropped to 40 (previous files vanished during concurrent corrupted writes).

When USB is healthy and user wants redundancy ("本地也备份", "免得再出问题"), write each file to BOTH local disk AND USB from iPhone:

```powershell
$destNSD = $shell.Namespace($DestDirD)  # D:\\iPhone_Photos\\$year
$destNSE = $shell.Namespace($DestDirE)  # E:\\iPhone_Photos\\$year
foreach ($file in $toCopy) {
    $destNSD.CopyHere($file, 0x14)  # local first (faster)
    $destNSE.CopyHere($file, 0x14)  # USB second
}
```

Key design:
- Existing-file scan merges BOTH locations so dedup works correctly
- ~50% slower than single-write but protects against USB data loss
- If local backup already exists on D:, use robocopy to sync to USB first (much faster than MTP):
  ```
  robocopy "D:\iPhone_Photos" "E:\iPhone_Photos" /E /MT:8 /R:1 /W:1 /NP /NFL /NDL
  ```
- Run robocopy as background process, launch iPhone dual-write in parallel (MTP→D only, robocopy→D→E)
- Actually both can run since robocopy only touches filesystem, not MTP

**D:-only fallback** (`ip_d_only.ps1`): When USB is corrupted/unreliable, copy iPhone→D: only. Same script structure but single `$destNS.CopyHere($file, 0x14)` to D: path. After completion: `chkdsk E: /F` → verify USB → `robocopy D→E` to sync. This is the **recommended first approach** when USB health is unknown — safer than dual-write, and robocopy at the end is fast (filesystem copy, not MTP).

**Per-year subfolders on D:**: Script creates `D:\iPhone_Photos\$year\` (e.g. `D:\iPhone_Photos\2026\`, `D:\iPhone_Photos\2025\`) matching the USB structure. Existing-file scan uses `-Recurse` on the year dir.

## exFAT USB Data Loss (CRITICAL)

**exFAT is fragile — "safe eject" does NOT guarantee data integrity.** Observed: 5696 files vanished from USB despite proper ejection. Symptoms:
- Folders exist but are completely empty (`total 0` via `ls -la`)
- System files (`.backupData`, `System Volume Information`) remain untouched
- `skip_2025.json` still has 5696 entries but USB has 0 files → stale skip list

**Diagnosis**: `skip_list.json` claims N files exist, but `find /e/iPhone_Photos/ -type f | wc -l` returns 0 or far fewer. Run `chkdsk E:` (without /F) to check — look for "位图时间损坏" (bitmap timestamp corruption) or "Windows has found problems with the file system".

**Repair: `chkdsk E: /F`** fixes exFAT bitmap corruption in ~1-2 min on a 1TB drive. **ALWAYS run this BEFORE writing new data to a corrupted USB.** After repair, verify stability: write a test file, check it persists across two `find` calls.

**Prevention**:
1. Always maintain local backup (D: drive) alongside USB — dual-write pattern
2. After ejecting USB, verify file count before trusting it
3. Consider NTFS for USB if only used on Windows (journaling = more robust)
4. Never dual-write to a potentially corrupted USB — diagnose and repair FIRST

**Hardware-level flash failure (chkdsk cannot fix)**: If data keeps disappearing AFTER chkdsk /F repair, the flash memory is dying. Symptoms:
- `FOUND.000` folder keeps reappearing after each chkdsk run (repeated filesystem repairs = recurring corruption)
- Write test passes, but files vanish after eject/replug
- chkdsk reports "已修复" but the problem recurs within minutes/hours
- Data confirmed present by robocopy (e.g. 6329 files / 9.6GB), then empty again after safe eject and replug

**Test: write → eject → replug → verify.** If files vanish, the drive is dead. No software fix exists.

**Fix: Abandon the drive. Switch to NTFS external HDD.** Observed: Seagate Basic 2TB NTFS external HDD worked perfectly — 10.8GB in 39 min at 48MB/s, data stable across eject/replug. NTFS journaling + mechanical/SSD storage eliminates flash wear issues. Flash drives with failing controllers cannot be repaired by software.

**Detection via wmic**: `wmic logicaldisk get DeviceID,FileSystem,FreeSpace,Size,VolumeName` — confirms NTFS filesystem and available space. External HDDs typically show as larger drives (1-4TB) vs flash drives (64-256GB).

**Robocopy to external HDD**: Same command works, just different drive letter:
```
robocopy "D:\iPhone_Photos" "F:\iPhone_Photos" /E /MT:8 /R:1 /W:1 /NP /NFL /NDL
```
Robocopy exit code 1 = "files copied" (normal). Speed: ~48MB/s on USB 3.0 HDD vs ~2-3MB/s on flash drive.

**Recovery workflow when USB is corrupted** (session-tested Aug 2026 × 2, confirmed working):
1. **Kill any dual-write script** — writing to corrupted exFAT causes more data loss
2. **Switch to D:-only copy** from iPhone (`ip_d_only.ps1`): single `$destNS.CopyHere($file, 0x14)` to D: path. Per-year folders (`D:\iPhone_Photos\2026\`, `D:\iPhone_Photos\2025\`, etc.). Dedup scan uses `-Recurse` on D: root to cover both new year folders AND old `_a` suffix folders from previous backups (e.g. `201906_a`, `202002_a`).
3. **Run `chkdsk E: /F`** in background to repair the filesystem (~1-2 min on 1TB)
4. **Verify USB stability** — write a test file, `find` it twice to confirm persistence
5. **Robocopy D:→E:** to sync everything (run as background, notify_on_complete):
   ```
   robocopy "D:\iPhone_Photos" "E:\iPhone_Photos" /E /MT:8 /R:1 /W:1 /NP /NFL /NDL
   ```
   Can be started **in parallel** with iPhone→D: copy — robocopy only touches filesystem, not MTP, so no conflict. Robocopy exit code 1 = "files copied" (not error).
6. **Save progress file** (`C:\Users\china\iphone_backup_progress.txt`) with D: total files/GB, E: files/GB, and the robocopy command for next session.
7. If USB needs to be ejected mid-sync: kill robocopy → safe-eject. Next time: just re-run the same robocopy command (auto-skips existing files).

## Validated Full-Backup Workflow (Session Aug 2026)

**Complete pipeline, tested end-to-end with 47,842 files / 70.2GB, zero failures:**

1. **iPhone → D: (local)**: `ip_d_only.ps1` background script, per-year folders (`D:\iPhone_Photos\2026\`, `2025\`, etc.), ~137 min for full library
2. **D: → External HDD (F:)**: `robocopy "D:\iPhone_Photos" "F:\iPhone_Photos" /E /MT:8 /R:1 /W:1 /NP /NFL /NDL` — 17 min for 56.8GB incremental
3. **Verify**: Per-folder count comparison (all 26 folders matching), then total count + size match: `D盘: N files, X GB` vs `F盘: N files, X GB`
4. **Eject + replug + re-verify**: Confirms drive hardware is stable before trusting the backup
5. **Save progress file**: `C:\Users\china\iphone_backup_progress.txt` with file counts, sizes, robocopy command

**Robocopy notes:**
- Exit code 1 = "files copied" (normal, not error)
- Exit code 0 = "no files to copy" (all already exist)
- `/NP /NFL /NDL` suppresses per-file output (essential for 47K+ files — otherwise output is 400KB+)
- `/MT:8` = 8 parallel threads, optimal for HDD write speed (~48MB/s on USB 3.0)

**Eject pattern:**
```powershell
Get-WmiObject Win32_Volume | Where-Object { $_.DriveLetter -eq 'F:' } | ForEach-Object { $_.DriveLetter = $null; $_.Put() | Out-Null }
```
The "access denied" error on `.Put()` is cosmetic — the drive still unmounts successfully. User can physically unplug after.

**Mixed folder naming on D:**: Old backups use `_a`/`_b` suffix (`201906_a`, `202107_a`), new copies use plain year names (`2026`, `2025`). The `-Recurse` dedup scan handles both correctly since it matches by filename, not folder name.

**Recovery when skip list is stale**:
- Do NOT use stale `skip_list.json` — scan actual disk instead
- `Get-ChildItem $DestDir -File -Recurse` correctly returns 0 if empty
- If local D: backup exists, robocopy to USB first (fast), then resume iPhone copy for remaining
- Per-year skip files (`skip_2025.json`, `skip_2024.json`) should be deleted or rebuilt after data loss

## Pitfalls

- **Chinese folder names break PowerShell via bash**: `powershell -Command "Get-ChildItem 'E:\我的照片'"` produces garbled output and silent failures when run from bash (encoding mismatch). `powershell -File` with a .ps1 file also fails if the script references Chinese paths inline via `-Command`. **Fix**: For any file operation on Chinese-named folders (我的照片, 我的视频, 我的通讯录), write a **Python script** instead. Python handles Unicode paths natively: `Path(r"E:\\我的照片").iterdir()` works correctly. Use `python script.py` from bash. PowerShell is fine for English paths (iPhone_Photos, D:\\, etc.).
- **CRITICAL: Dedup scan on Chinese paths silently returns incomplete results**: Even when using `-Recurse` in a .ps1 file, `Get-ChildItem "E:\我的照片" -File -Recurse` may return only a fraction of actual files (e.g., 12979 instead of 38579+). The scan appears successful but misses thousands of files, causing the copy script to re-copy everything. **Root cause**: PowerShell encoding mismatch with Windows filesystem for Chinese characters in path literals. **Fix**: Use Python for dedup scans on Chinese paths:
  ```python
  from pathlib import Path
  existing = set()
  for f in Path(r"E:\我的照片").rglob("*"):
      if f.is_file():
          existing.add(f.name)
  print(f"Found {len(existing)} existing files")
  ```
  Then pass the existing set to the copy logic or write it to a temp file the PS1 script reads.
- **Agent cannot truly "watch" overnight**: When user asks agent to monitor while sleeping ("我睡觉了，挂机帮我监控"), agent can only respond when user sends messages. It cannot maintain continuous background monitoring. **Fix**: Use `notify_on_complete=true` for all background processes and rely on automatic notifications. Do NOT promise continuous monitoring — explain that the agent will be notified when scripts complete, but cannot actively check status without user interaction.
- **Always confirm the final destination folder with user before organizing**: User may have multiple folders on USB (e.g. "我的照片" as the real photo library, "iPhone_Photos" as a staging area). Do NOT assume which folder is the target — ask or check context. The user was frustrated when files were organized into the wrong folder. Rule: if user says "都到我的照片去", move files there, not to a different folder.
- **Python organize-by-year pattern for USB folders**: When organizing a flat folder of 25000+ files into year subfolders, Python `Path.rename()` is fast (~1000 files per 10 seconds on USB 2.0). Use `item.stat().st_mtime` for year extraction. Handle duplicates by `item.unlink()` if `dest.exists()`.

```python
from pathlib import Path
from datetime import datetime

root = Path(r"E:\我的照片")
for item in root.iterdir():
    if not item.is_file():
        continue
    year = datetime.fromtimestamp(item.stat().st_mtime).year
    year_dir = root / str(year)
    year_dir.mkdir(exist_ok=True)
    dest = year_dir / item.name
    if dest.exists():
        item.unlink()  # duplicate
    else:
        item.rename(dest)
```

- **User deleting photos on phone while copying causes MTP hangs**: If user manually deletes photos in iPhone Photos app while the copy script is running, the MTP file list changes mid-enumeration → COM objects go stale → process hangs silently (pid alive, no new log lines). Fix: tell user to STOP deleting photos on the phone until the copy is fully done. All deletion should happen AFTER the copy+verify cycle is complete.
- **Bash eats backslash paths in `powershell -File`**: When launching `.ps1` from bash, `C:\\Users\\china\\script.ps1` gets mangled (bash interprets `\\` as escape). Fix: use forward slashes `"C:/Users/china/script.ps1"` or write the script to a known path first.
- **GetFolder() hangs indefinitely**: Device shows as "Found: Apple iPhone" but `$iphone.GetFolder()` never returns (hangs 3+ min with no output). Cause: MTP storage not accessible even though device is detected — phone auto-locked after initial unlock, or USB reconnected without re-trust. Fix: kill process, have user disconnect/reconnect USB while phone is unlocked and screen ON, re-run script immediately. Add a 15-second timeout wrapper for `GetFolder()` in the script to fail fast instead of hanging silently.
- **iPhone auto-locks between checks**: Even if user says "ok" (unlocked), by the time the script reaches `GetFolder()` the phone may have re-locked. Always remind user to set auto-lock to Never (Settings → Display → Auto-Lock → Never) or keep screen physically on during transfer.
- If DCIM lookup fails → photos are directly under Internal Storage in date folders (no DCIM subfolder)
- If "Internal Storage" returns empty items → iPhone is locked or needs re-trust. **Software retries are useless** — even 3 attempts with 5s/15s/20s waits will all return 0. The ONLY fix is physical: unplug USB, wait 5s, replug while phone screen is ON and unlocked. Then immediately re-run the script. Do NOT waste time with retry loops.
- **Script must guard against empty date folders array**: If `$dateFolders.Count -eq 0` (due to MTP enumeration failure), accessing `$dateFolders[0].Name` throws NullArray exception and crashes. Always add early exit: `if ($dateFolders.Count -eq 0) { Write-Host "No date folders found - MTP may be inaccessible. Unplug/replug iPhone."; exit 1 }` before any array indexing.
- CopyHere on large batches without Sleep between batches → files may silently fail
- `${name}:` syntax: PowerShell interprets `$name:` as drive reference (e.g. `C:`). Use `${name}:` when variable followed by colon
- Folder naming: `YYYYMM_suffix` (e.g. `202109_a`) — use regex `'^20(2[4-9]|[3-9]\d)'` to filter by year
- U盘 auto-detection: `Get-WmiObject Win32_LogicalDisk | Where-Object { $_.DriveType -eq 2 }`
- Always check D: drive has space before copying (photos can be 10-50GB total)
- **Resume check**: When re-running script, verify `Already on disk: N files` output shows nonzero before assuming scan is correct. If scan reports 0 total but disk has 99+ files, the scan failed (GetFolder hang), not "all done".
- **Cross-source dedup with sync+delete**: When USB sync+delete empties D: concurrently, a restarted iPhone copy script sees 0 files on D: and re-copies ALL files from scratch (wasting hours). Fix: the copy script's existing-file check MUST scan BOTH D: AND E:\iPhone_Photos: `$existing = @{}; Get-ChildItem $PCFolder -File | % { $existing[$_.Name] = $true }; Get-ChildItem "E:\iPhone_Photos" -File | % { $existing[$_.Name] = $true }`. This way Skip count reflects total progress across both locations.
- **Existing-file scan must be recursive when USB has year subfolders**: After organizing "我的照片" into year folders (2019/, 2024/, 2025/, 2026/), the iPhone copy script's dedup check MUST use `-Recurse` to find files in those subfolders. Without it, the script sees 0 existing files and re-copies everything. Fix: `$existing = @{}; Get-ChildItem $USBRoot -File -Recurse | % { $existing[$_.Name] = $true }`. This applies to both `E:\iPhone_Photos` and `E:\我的照片` or any organized destination.
- **Never organize USB into subfolders while iPhone copy is running**: The copy script's dedup check scans the destination folder. If a concurrent organize script moves files into year subfolders (e.g. `E:\我的照片\2026\`), the copy script may see them as missing and re-copy everything. Only run organize scripts AFTER the iPhone copy is fully finished and confirmed complete.
- **MTP stalls silently on large folders (3000+ files) — THREE failure modes**:
  (a) **Enumeration hang**: `foreach ($file in $folder.Items())` never finishes — process alive, no log output, no disk writes. Observed: 202604_a (3527 files) hung 26+ minutes at enumeration with only 1 file needing copy. The COM `.Items()` call itself hangs on large folders. Fix: kill and restart; if it hangs again, unplug/replug the device. Consider a 3-minute timeout: if no "Queued" output within 180s of entering a folder, kill and retry.
  (b) **Copy initiation hang**: Enumeration completes (shows "Total: X | To copy: Y | Skip: Z") but zero "Queued" lines appear for 5+ minutes. CopyHere is called but MTP pipe never starts delivering. Observed on 202512_a: hung 20+ min with 114 files to copy. Fix: if no "Queued" output within 5 minutes of entering copy phase, kill and restart. Dedup will skip already-copied files correctly.
  (c) **Mid-copy stall**: Copy queues files normally, then stops mid-batch with no new "Queued" lines. Cause: COM object stale after queueing too many items, or MTP pipe saturated. Fix: kill the process and restart — dedup (`Already on disk: N`) skips already-copied files and resumes correctly. Add a stall detector: if disk file count unchanged for 2+ minutes, auto-kill and restart.
- **HEIC/AAE files appear "corrupted" to user**: HEIC is iPhone native photo format (iOS 11+). Windows needs HEIF extension (`Microsoft.HEIFImageExtension`) AND HEVC extension (`Microsoft.HEVCVideoExtension`) to view them. Check: `Get-AppxPackage -Name '*heif*'|'*hevc*'`. AAE files (~1KB XML) are Apple edit records (crop/filter metadata), NOT photos — cannot be opened by any viewer. Explain this to user when they report broken files. 0-byte files check: `(Get-ChildItem -File | Where-Object { $_.Length -eq 0 }).Count` — if 0, files are fine, it's a codec issue.
- **PowerShell param() must be FIRST**: In .ps1 files, `param()` declaration MUST be the very first statement. If you add `[Console]::OutputEncoding = [System.Text.Encoding]::UTF8` or any other code before `param()`, PowerShell throws "无法将"param"项识别为 cmdlet". Fix: put encoding/variable initialization AFTER the param block:
  ```powershell
  param([string]$USBRoot = "E:\我的照片\2025")
  [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
  $ErrorActionPreference = "Continue"
  ```
- **Never use inline `powershell -Command "..."` from bash**: bash eats `$variables`, backticks, and mangles escape sequences. Always write a `.ps1` file then run with `powershell -ExecutionPolicy Bypass -File "C:/path/to/script.ps1"` (forward slashes in paths work from bash).

- **Skip list from Chinese paths returns 0 even with UTF-8 BOM**: `Get-ChildItem -LiteralPath 'E:\我的照片\2025'` inside a .ps1 file returns 0 files even with `utf-8-sig` encoding. The dedup scan silently fails → script re-copies everything. **Fix**: Use Python to build the skip list and save to JSON, then PS1 reads it:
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
  PS1 reads: `$skipList = Get-Content "C:\Users\china\skip_list.json" | ConvertFrom-Json; foreach ($n in $skipList) { $existing[$n] = 1 }`

- **Pre-scanning ALL MTP folders for a global total wastes 10-30 min**: Enumerating every file in every date folder takes 2-5 min per folder. Two-pass script wastes huge time before copying anything. **Fix**: Skip pre-scanning. Copy per-folder, show per-folder progress + cumulative `Global: N` counter.

- **MTP is single-channel — no parallel copy**: Two PowerShell processes on the same iPhone MTP device block each other silently. Only one MTP copy at a time. Do NOT launch a second copy script while one is running.

- **iPhone息屏后MTP断连**: 即使之前连过，iPhone息屏后MTP folder enumeration返回0个文件。必须：设置→显示与亮度→自动锁定→永不，保持亮屏+解锁状态。

- **Garbled directory from PowerShell encoding failure**: When PowerShell writes to a Chinese path and encoding is wrong, it silently creates a garbled directory (e.g. `鎴戠殑鐓х墖` on E:\) and files land there. The correct-looking directory exists but has 0 files. **Detection**: `python -c "import os; [print(repr(d)) for d in os.listdir('E:\\\\')]"` shows both correct and garbled names. **Fix**: Use Python to find and merge garbled directories into the correct path, then delete the garbled one. Always use ASCII paths for destinations to prevent this entirely.

- **Multi-year backwards copy (2024→2023→...)**: When user wants to skip a year and copy older years, use a single script that iterates years descending. Group date folders by year, sort years descending, create per-year destination folders. Skip list built per-year from JSON. This avoids multiple script launches. Key pattern:
  ```powershell
  $years = $allFolders | Select-Object -ExpandProperty Year -Unique | Sort-Object -Descending
  $years = $years | Where-Object { $_ -le 2024 }  # skip 2025/2026 if already done
  foreach ($year in $years) {
      $DestDir = "E:\iPhone_Photos\$year"
      New-Item -ItemType Directory -Path $DestDir -Force | Out-Null
      # copy date folders for this year...
  }
  ```

- **Don't switch destination mid-task**: If the copy script writes to `E:\iPhone_Photos\2025` and there are also files in `E:\我的照片\2025`, do NOT switch the script's destination — merge the old files into the new location first, then build skip list from the merged destination. Switching destinations causes scattered copies that need cleanup.
