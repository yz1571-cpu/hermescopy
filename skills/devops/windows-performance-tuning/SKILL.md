---
name: windows-performance-tuning
description: "Windows thermal fix, startup cleanup, power plan tuning."
version: 1.0.0
author: Hermes Agent
platforms: [windows]
metadata:
  hermes:
    tags: [Windows, Performance, Thermal, Startup, Power-Plan]
---

# Windows Performance Tuning

Fix overheating, slow boot, high RAM usage, and general system sluggishness.

## Quick Diagnosis

```bash
# CPU load
powershell.exe -Command "Get-WmiObject Win32_Processor | Select-Object Name,LoadPercentage,NumberOfCores"

# RAM usage
powershell.exe -Command "$os = Get-CimInstance Win32_OperatingSystem; $u=[math]::Round(($os.TotalVisibleMemorySize-$os.FreePhysicalMemory)/1MB,1); Write-Host \"Used: ${u}GB / $([math]::Round($os.TotalVisibleMemorySize/1MB,1))GB\""

# Top CPU consumers
powershell.exe -Command "Get-Process | Sort-Object CPU -Descending | Select-Object -First 15 Name,Id,CPU,WorkingSet | Format-Table -AutoSize"

# Top RAM consumers
powershell.exe -Command "Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 20 Name,Id,@{N='MB';E={[math]::Round($_.WorkingSet64/1MB)}} | Format-Table"

# Current power plan
powershell.exe -Command "powercfg /getactivescheme"
```

## Power Plan — Disable Turbo Boost (Biggest Temp Drop)

CPU turbo boost is the #1 cause of laptop overheating. Setting max processor state to 99% disables it, dropping temps 10-15C with negligible performance loss for non-HPC workloads.

```powershell
# Balanced plan with turbo disabled
$scheme = '381b4222-f694-41f0-9685-ff5bb260df2e'
# AC: CPU max 99% (disables turbo)
powercfg /setacvalueindex $scheme 54533251-82be-4824-96c1-47b60b740d00 bc5038f7-23e0-4960-96da-33abaf5935ec 99
# Battery: CPU max 85%
powercfg /setdcvalueindex $scheme 54533251-82be-4824-96c1-47b60b740d00 bc5038f7-23e0-4960-96da-33abaf5935ec 85
# AC min 0% (let CPU idle)
powercfg /setacvalueindex $scheme 54533251-82be-4824-96c1-47b60b740d00 893dee8e-2bef-41e0-89c6-b55d0929964c 0
powercfg /setactive $scheme
```

**Pitfall**: "High Performance" plan = CPU always at max frequency. Switch to Balanced + 99% max for best thermal/perf tradeoff.

## Startup Items — Disable via Registry

### HKCU items (no admin needed)

Write a `.ps1` file and execute it. Do NOT inline PowerShell from bash — `$_` gets mangled.

```powershell
# disable_startup.ps1
$path = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
$keep = @("ctfmon", "SecurityHealth")  # never disable these
$items = Get-ItemProperty $path -ErrorAction SilentlyContinue
$items.PSObject.Properties | Where-Object {
    $_.Name -notin @('PSPath','PSParentPath','PSChildName','PSProvider','PSDrive')
} | ForEach-Object {
    $name = $_.Name
    if ($name -notin $keep) {
        $disabledPath = $path -replace "Run$","Run-Disabled"
        if (-not (Test-Path $disabledPath)) { New-Item $disabledPath -Force | Out-Null }
        $val = (Get-ItemProperty $path -Name $name).$name
        Set-ItemProperty $disabledPath -Name $name -Value $val
        Remove-ItemProperty $path -Name $name
        Write-Host "Disabled: $name"
    }
}
```

### HKLM items (need admin via gsudo)

Same script but with `HKLM:\...` path. Run via gsudo:

```bash
"C:\Users\china\gsudo\x64\gsudo.exe" powershell.exe -ExecutionPolicy Bypass -Command "& 'C:\Users\china\disable_hklm.ps1'"
```

**Pitfall**: `gsudo powershell -File "path"` has encoding issues from bash. Use `-Command "& 'path'"` instead.

**Pitfall**: Never disable `ctfmon` (input method) or `SecurityHealth` (Windows Defender). Everything else is safe to disable.

### Verify remaining items

Write `check_startup.ps1` and run it. Output should show only ctfmon + SecurityHealth.

## Kill Running Processes (Immediate Cooling)

```bash
powershell.exe -Command "Stop-Process -Name MuMuNxMain,Yuanbao,YoudaoDict -Force -ErrorAction SilentlyContinue"
```

Common RAM hogs to kill when not needed:
- MuMuNxMain/MuMuNxService (emulator, ~200MB)
- AUEPMaster (AMD profiling, CPU hog)
- YoudaoDict (dictionary daemon)
- yuanbao (Tencent AI assistant)
- 360huabao (wallpaper slideshow)

## PowerShell from Bash — Critical Pitfalls

When running PowerShell commands from git-bash/MSYS:

1. **`$_` gets mangled** — bash interprets `$_` as a variable. ALWAYS write `.ps1` files for anything using `$_`, `ForEach-Object`, or pipeline variables.
2. **`$()` gets mangled** — bash tries to evaluate command substitution. Use `.ps1` files.
3. **Encoding** — Chinese characters in inline scripts garble. Use `.ps1` files with proper encoding.
4. **gsudo + -File** has encoding issues from bash. Use `gsudo powershell -Command "& 'path.ps1'"` instead.

**Rule**: If a PowerShell command has more than one line or uses `$_`, write it to a `.ps1` file first.
