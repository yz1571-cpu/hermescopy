---
name: windows-disk-management
description: "Free up C drive space on Windows by migrating large directories to another drive using robocopy + directory junctions — transparent to applications."
version: 1.0.0
author: Hermes Agent
platforms: [windows]
metadata:
  hermes:
    tags: [windows, disk, cleanup, migration, junction, robocopy, space]
---

# Windows Disk Management via Directory Junctions

Move large directories from a full C drive to a spacious D drive while keeping all applications working — they follow the junction transparently. Unlike symbolic links or registry hacks, directory junctions require no application reconfiguration.

## Trigger

Use when:
- C drive is above 80% full, D has free space
- User asks to "move stuff from C to D" or "free up disk space" or "clear cache" or "清理内存/缓存"
- Need to relocate Docker Desktop, WSL, IDE data, npm cache, Ollama models, WeChat files, or similar large app data directories

## Phase 0: Cache Cleanup (Try This First — Often Frees 5-20 GB)

Before moving directories with junctions, scan and purge caches. Zero risk, instant space.

### Scan Script

Write as `.ps1` file with `write_file`, then execute. Do NOT use inline `powershell -Command` — string formatting (`-f`) and Chinese chars break in bash→PowerShell passthrough.

```powershell
function Get-Size($path) {
    if (Test-Path $path) {
        $s = (Get-ChildItem -Path $path -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
        if ($s) { return [math]::Round($s / 1GB, 2) } else { return 0 }
    } else { return -1 }
}

$paths = @{
    "Windows Temp" = "$env:TEMP"
    "pip cache" = "$env:LOCALAPPDATA\pip\cache"
    "uv cache" = "$env:LOCALAPPDATA\uv\cache"
    "npm cache" = "$env:LOCALAPPDATA\npm-cache"
    "Chrome cache" = "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache"
    "Edge cache" = "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache"
    "Conda pkgs" = "$env:USERPROFILE\miniconda3\pkgs"
    "Windows Update" = "C:\Windows\SoftwareDistribution\Download"
    "Recycle Bin" = "C:\`$Recycle.Bin"
}

foreach ($item in $paths.GetEnumerator()) {
    $size = Get-Size $item.Value
    if ($size -ge 0) { Write-Host "$($item.Key): $size GB" } else { Write-Host "$($item.Key): not found" }
}
```

### Clean Commands (bash/git-bash, run user-level first)

```bash
# User-level (no admin needed) — run these first
rm -rf /c/Users/<user>/AppData/Local/Temp/*
npm cache clean --force
uv cache clean
python -m pip cache purge
conda clean --all -y

# Windows Update cache (needs admin via gsudo) — run last
"C:\Users\china\gsudo\x64\gsudo.exe" powershell -Command "Stop-Service wuauserv -Force; Remove-Item 'C:\Windows\SoftwareDistribution\Download\*' -Recurse -Force; Start-Service wuauserv"
```

### Typical Cache Sizes

| Cache | Typical Size | Admin? |
|-------|-------------|--------|
| Windows Update | 10-14 GB | Yes (gsudo) |
| Windows Temp | 2-3 GB | No |
| npm cache | 1-2 GB | No |
| uv cache | 1-2 GB | No |
| Conda pkgs | 0.5 GB | No |
| Chrome/Edge cache | 0.2-0.3 GB each | No |
| pip cache | 0.2 GB | No |

### Cache Cleanup Pitfalls

- **gsudo timeout**: `gsudo` pops a UAC dialog. If terminal times out, the UAC prompt may still be waiting — ask user to click "Yes". Run all non-admin cleans first.
- **du is extremely slow** on Windows user directories from bash. Use the PowerShell scan script instead.
- **Always verify with `df -h /c/`** after cleanup to confirm space freed.

If cache cleanup doesn't free enough, proceed to Phase 1 (junctions) below.

## The Pattern (Directory Junctions)

```
1. Stop any processes using the directory
2. robocopy <source> <dest> /E /MOVE /R:2 /W:2
3. rmdir <source>  (or Remove-Item -Force)
4. mklink /J <source> <dest>
5. Start the app — it follows the junction, no config change needed
```

## Recipe (PowerShell)

```powershell
# Move a single directory with junction
$src = "C:\Users\<user>\AppData\Local\Docker"
$dst = "D:\Docker"

# Ensure dest parent exists
New-Item -ItemType Directory -Path $dst -Force | Out-Null

# Move everything
robocopy $src $dst /E /MOVE /R:2 /W:2 /NP /NFL /NDL
if ($LASTEXITCODE -ge 8) {
    Write-Host "FAIL: files locked — stop the app and retry"
    exit 1
}

# Remove source, create junction
Remove-Item $src -Recurse -Force
cmd /c mklink /J "$src" "$dst"

# Verify: junction shows as reparse point
$item = Get-Item $src -Force
$isJunction = ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -eq [System.IO.FileAttributes]::ReparsePoint
Write-Host "Junction: $isJunction"
```

`/E /MOVE` copies everything then deletes source. Junction makes apps see files at original path.

## Discovery: Find What to Move

Use PowerShell to scan user directories:
```powershell
Get-ChildItem "C:\Users\china" -Directory | ForEach-Object {
    $size = (Get-ChildItem $_.FullName -Recurse -ErrorAction SilentlyContinue | 
             Measure-Object -Property Length -Sum).Sum
    [PSCustom]@{Name=$_.Name; SizeGB=[math]::Round($size/1GB,2)}
} | Sort SizeGB -Descending
```

Also check: `C:\Program Files`, `AppData\Local\Docker`, `AppData\Local\Packages` (WSL vhdx).

**Note:** WSL `du` is extremely slow on `/mnt/c`. Use the PowerShell approach above instead.

## Safe Targets (OK to Junction)

| Target | Method | Typical Size |
|--------|--------|-------------|
| Desktop files | Move files to `D:\Users\<user>\Desktop`, keep active projects on C | 5-15 GB |
| VS Code / Cursor | Stop IDE first, then robocopy + junction `.vscode`, `.cursor`, `AppData\Roaming\Code`, `AppData\Roaming\Cursor` | 2-4 GB |
| npm global | Junction `AppData\Roaming\npm` to D | 0.5-2 GB |
| Videos, Downloads | Move + junction | varies |
| Ollama models | Move `.ollama` + set `OLLAMA_MODELS` env var | 2-10 GB |
| WeChat files (`xwechat_files`) | Close WeChat first, then robocopy + junction | 2-5 GB |

## Risky Targets (Need Special Handling)

| Target | Method |
|--------|--------|
| Docker Desktop | Stop Docker, then `wsl --shutdown`. Move `AppData\Local\Docker` to D:, junction back. Container IDs change on restart — in-container fixes are lost. |
| WSL distro vhdx | `wsl --shutdown`, `wsl --export <name> D:\WSL\distro.tar`, `wsl --unregister <name>`, `wsl --import <name> D:\WSL\<name> D:\WSL\distro.tar`, delete tar after. Default user becomes root after import. |
| Program Files | Do NOT move — will break installed software |

## Pitfalls

1. **gsudo + bash path mangling (CRITICAL)**: `gsudo` strips backslashes from Windows paths when called from git-bash/MSYS. `gsudo robocopy "C:\Users\china\.ollama" "D:\ollama"` becomes `C:\Userschina\.ollama` — file not found. **Fix**: Write a `.bat` wrapper that calls the `.ps1`, then execute with `MSYS_NO_PATHCONV=1 cmd /c "C:\path\to\script.bat"`. Never pass Windows paths directly through gsudo from bash.
2. **App must be STOPPED before moving.** Files locked by running processes cause robocopy exit code >= 8. Chrome's `icudtl.dat` is a common locker — kill Chrome first with `taskkill //F //IM chrome.exe`.
3. **Docker Desktop locks its data directory even when "stopped"** — the `docker-desktop` WSL distro may still be running. Run `wsl --shutdown` first, then move Docker data.
4. **WSL vhdx is a sparse file** — `ls -lh` may show 1TB allocated but only a few GB used. After exporting and reimporting to D, the old vhdx on C should disappear (unregister removes it).
5. **Junction creation requires empty source.** If robocopy fails to move some files (locked), the source directory won't be empty and `mklink /J` will fail. Retry after stopping the holding process.
6. **Chrome extensions break** when loaded from Desktop and Desktop files are moved to D:. See `references/chrome-extension-paths.md` for fix: keep extension folders on C permanently.
7. **PowerShell encoding**: When using Chinese characters in `.ps1` files, write them with the `write_file` tool rather than inline `-Command` strings — the console code page can corrupt multi-byte characters.
8. **Desktop caution**: Do NOT junction the entire Desktop folder. Move individual subdirectories. Active projects (currently being worked on) should stay on C.
9. **Container restarts**: Docker containers started with `--restart unless-stopped` will auto-restart after Docker Desktop comes back up. But the **container ID changes** on Docker Desktop restart — any in-container fixes (Python, pip, packages) are lost.
10. **WeChat locks files**: Close WeChat before `robocopy /MOVE` or files won't move. WeChat stores files in `xwechat_files\<user_id>\msg\` with hashed chat IDs and encrypted filenames. Use WeChat's built-in file browser to locate files.
11. **robocopy timeout**: Large dirs (2GB+) need `timeout=120` in terminal tool.
12. **Batch migration script pattern**: When moving multiple dirs, write a `.bat` that calls a `.ps1` script. Execute with `MSYS_NO_PATHCONV=1 cmd /c "script.bat"`. The `.ps1` should handle errors per-item and continue (use `try/catch`, don't `exit 1` on first failure).

## Verification

After each junction:
```powershell
$item = Get-Item "C:\path" -Force
$isJunction = ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -eq [System.IO.FileAttributes]::ReparsePoint
```
Should return `True`.

Then check disk usage:
```powershell
Get-PSDrive C, D | Select Name, @{N='FreeGB';E={[math]::Round($_.Free/1GB,1)}}
```

## Reference Files

- `references/chrome-extension-paths.md` — Fix for Chrome extensions broken after moving Desktop files
