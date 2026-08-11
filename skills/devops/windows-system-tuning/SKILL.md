---
name: windows-system-tuning
description: "Reduce CPU temperature and free RAM via PowerShell."
---

# Windows System Tuning

Reduce CPU temperature, free RAM, and speed up boot by tuning power plans, disabling startup items, and killing bloatware — all via PowerShell from git-bash.

## Diagnosis First

Always check before changing anything:

```powershell
# CPU load
Get-WmiObject Win32_Processor | Select-Object Name,LoadPercentage,NumberOfCores

# RAM usage
$os = Get-CimInstance Win32_OperatingSystem
$total = [math]::Round($os.TotalVisibleMemorySize/1MB, 1)
$free = [math]::Round($os.FreePhysicalMemory/1MB, 1)
Write-Host "RAM: $total GB total, $($total-$free) GB used, $free GB free"

# Top CPU consumers
Get-Process | Sort-Object CPU -Descending | Select-Object -First 15 Name,Id,CPU,WorkingSet | Format-Table -AutoSize

# Top RAM consumers
Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 20 Name,Id,@{N='RAM_MB';E={[math]::Round($_.WorkingSet64/1MB,0)}} | Format-Table -AutoSize

# Current power plan
powercfg /getactivescheme

# Startup items
Get-CimInstance Win32_StartupCommand | Select-Object Name,Command,Location | Format-Table -AutoSize -Wrap
```

## Power Plan Tuning (Instant Temperature Drop)

High Performance plan keeps CPU at max clock. Balanced + capped max state disables turbo boost, dropping temps 10-15°C with negligible performance loss.

```powershell
# Switch to Balanced
powercfg /setactive 381b4222-f694-41f0-9685-ff5bb260df2e

$scheme = '381b4222-f694-41f0-9685-ff5bb260df2e'
# CPU max: 99% on AC (disables turbo boost), 85% on battery
powercfg /setacvalueindex $scheme 54533251-82be-4824-96c1-47b60b740d00 bc5038f7-23e0-4960-96da-33abaf5935ec 99
powercfg /setdcvalueindex $scheme 54533251-82be-4824-96c1-47b60b740d00 bc5038f7-23e0-4960-96da-33abaf5935ec 85
# CPU min: 0% on AC (allow idle)
powercfg /setacvalueindex $scheme 54533251-82be-4824-96c1-47b60b740d00 893dee8e-2bef-41e0-89c6-b55d0929964c 0
powercfg /setactive $scheme
```

**Why 99% not 100%**: At 100%, CPU uses turbo boost (temporary overclock). At 99%, turbo is disabled but base clocks still reach full speed. This is the single biggest thermal win.

**Pitfall**: PowerShell `$_` variables get mangled by git-bash. Always use `-File` or `-Command` with a script file, not inline heredoc with `$_`.

## Disable All Startup Items

Safe to disable everything except `ctfmon` (input method) and `SecurityHealth` (Windows Defender tray).

### HKCU (no admin needed)

```powershell
$path = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
$keep = @("ctfmon", "SecurityHealth")
$items = Get-ItemProperty $path -ErrorAction SilentlyContinue
$items.PSObject.Properties | Where-Object {
    $_.Name -notin @('PSPath','PSParentPath','PSChildName','PSProvider','PSDrive')
} | ForEach-Object {
    $name = $_.Name
    if ($name -notin $keep) {
        $val = (Get-ItemProperty $path -Name $name).$name
        $disabledPath = $path -replace "Run$","Run-Disabled"
        if (-not (Test-Path $disabledPath)) { New-Item $disabledPath -Force | Out-Null }
        Set-ItemProperty $disabledPath -Name $name -Value $val
        Remove-ItemProperty $path -Name $name
        Write-Host "Disabled: $name"
    }
}
```

### HKLM (needs admin via gsudo)

Same script but with `"HKLM:\Software\Microsoft\Windows\CurrentVersion\Run"`. Run via:
```bash
gsudo powershell.exe -ExecutionPolicy Bypass -Command "& 'C:\Users\china\disable_hklm.ps1'"
```

**Pitfall**: Inline PowerShell with `$_` and `$()` inside git-bash gets mangled — bash interprets `$` as shell variables. Always write to a `.ps1` file and execute with `-File`.

**Pitfall**: `Run-Disabled` under HKLM requires admin to create. Without gsudo, `New-Item` throws `UnauthorizedAccessException`.

### To re-enable an item
Move it back from `Run-Disabled` to `Run`, or just re-add to `Run` directly.

## Kill Bloatware Processes

```powershell
$kill = @('MuMuNxMain','MuMuNxService','YoudaoDict','yuanbao','360huabao','iTunesHelper','AUEPMaster')
foreach ($p in $kill) {
    Get-Process -Name $p -ErrorAction SilentlyContinue | Stop-Process -Force
}
```

Adjust the list based on what's actually running. Check top consumers first.

## Common Bloatware Startup Items (China PC)

Typical offenders on Chinese Windows installs:
- `360huabao` — 360 wallpaper/screensaver
- `BaiduYunDetect` — Baidu Netdisk background detection
- `YoudaoDict` — Youdao Dictionary autostart
- `Docker Desktop` — Docker daemon
- `Yuanbao` — Tencent Yuanbao AI assistant
- `MuMuNxMain` / `MuMuPlayerService` — MuMu emulator
- `iTunesHelper` — Apple iTunes background
- `AUEPMaster` — AMD User Experience Program (telemetry)
- `AMDNoiseSuppression` — AMD audio processing
- `RtkAudUService` — Realtek audio background
- `MicrosoftEdgeAutoLaunch_*` — Edge auto-launch

All safe to disable. None are system-critical.
