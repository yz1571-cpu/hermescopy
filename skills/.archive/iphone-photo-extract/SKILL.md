---
name: iphone-photo-extract
description: Extract photos from iPhone via USB MTP using PowerShell Shell COM
tags: [iphone, photos, mtp, powershell, usb]
---

# iPhone Photo Extraction via PowerShell

## Prerequisites
- iTunes installed (for Apple Mobile Device USB drivers): `winget install Apple.iTunes --silent`
- iPhone unlocked + "Trust this computer" confirmed
- USB-C or Lightning cable connected

## Key Technical Details

### Folder Structure (DCF format)
iPhone via MTP does NOT have a DCIM subfolder. The structure is:
```
Apple iPhone (Shell item in My Computer)
  └── Internal Storage (Type=DCF)
        ├── 201906_a (date folders: YYYYMM_suffix)
        ├── 201907_a
        ├── 202001_a
        ├── 202109_a
        └── ... etc
```
Files (photos/videos) are directly inside these date folders.

### Navigation via Shell COM
```powershell
$shell = New-Object -ComObject Shell.Application
$myComputer = $shell.Namespace(17)  # My Computer

# Find iPhone
foreach ($item in $myComputer.Items()) {
    if ($item.Name -like '*iPhone*') { $iphone = $item; break }
}

# Level 1: Get root folder, find Internal Storage
$root = $iphone.GetFolder()
foreach ($item in $root.Items()) {
    if ($item.Name -like '*Internal*') { $storage = $item.GetFolder(); break }
}

# Level 2: Date subfolders contain the actual files
foreach ($dateFolder in $storage.Items()) {
    $sub = $dateFolder.GetFolder()
    foreach ($file in $sub.Items()) {
        # $file is a photo/video
    }
}
```

### Copy files using CopyHere (async)
```powershell
$destNS = $shell.Namespace($destPath)
$destNS.CopyHere($file.ShellItem, 0x14)  # 0x14 = Yes-to-all + No progress dialog
```
CopyHere is ASYNC - must wait and poll disk count to confirm completion.

## Pitfalls
- **PowerShell in bash**: `$_` gets eaten by bash. Always write .ps1 files, never inline PowerShell with `$_`
- **`${name}:` syntax**: PowerShell interprets `$name:` as a drive reference. Use `${name}:` instead
- **Scanning is slow**: Shell COM enumeration of 25000+ files takes several minutes
- **CopyHere is async**: Must poll `(Get-ChildItem $dest -File).Count` and wait for stable count
- **Only photos accessible**: MTP/PTP protocol only exposes photos/videos, NOT apps, install packages, or other files. Cannot clean phone storage via USB
- **iCloud photos**: Photos only in iCloud (not downloaded to device) won't appear via MTP
- **Timeout issues**: Enumerating Internal Storage root can timeout if many items - be patient or increase timeout
