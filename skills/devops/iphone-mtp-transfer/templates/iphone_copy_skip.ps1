# Single-pass iPhone MTP copy with JSON skip list
# Usage: powershell -ExecutionPolicy Bypass -File iphone_copy_skip.ps1
# Pre-requisite: build skip_list.json with Python script first

$ErrorActionPreference = "Continue"
$startTime = Get-Date
$DestDir = "E:\iPhone_Photos\2025"
$SkipFile = "C:\Users\china\skip_list.json"
New-Item -ItemType Directory -Path $DestDir -Force | Out-Null

# Load skip list from JSON (built by Python - handles Chinese paths)
$existing = @{}
if (Test-Path $SkipFile) {
    $skipList = Get-Content $SkipFile | ConvertFrom-Json
    foreach ($name in $skipList) { $existing[$name] = 1 }
}
Write-Host "Skip: $($existing.Count) files"

# Connect to iPhone via Shell COM
$shell = New-Object -ComObject Shell.Application
$iphone = $null
foreach ($item in $shell.Namespace(17).Items()) { if ($item.Name -like '*iPhone*') { $iphone = $item; break } }
$intStorage = $null
foreach ($item in $iphone.GetFolder().Items()) { if ($item.Name -like '*Internal*') { $intStorage = $item.GetFolder(); break } }

# Get date folders, filter by year pattern, sort newest-first
$dfs = @()
foreach ($df in $intStorage.Items()) {
    if ($df.IsFolder -and $df.Name -match '^(\d{4})(\d{2})') {
        $dfs += [PSCustomObject]@{ Name=$df.Name; Year=[int]$Matches[1]; Month=[int]$Matches[2] }
    }
}
$dfs = $dfs | Sort-Object { $_.Year * 100 + $_.Month } -Descending

$destNS = $shell.Namespace($DestDir)
$globalCopied = 0

foreach ($fi in $dfs) {
    $folder = $null
    foreach ($item in $intStorage.Items()) {
        if ($item.Name -eq $fi.Name -and $item.IsFolder) { $folder = $item.GetFolder(); break }
    }
    if (-not $folder) { continue }

    $toCopy = @(); $total = 0
    foreach ($file in $folder.Items()) {
        if ($file.IsFolder) { continue }
        $total++
        if (-not $existing.ContainsKey($file.Name)) { $toCopy += $file }
    }

    Write-Host "--- $($fi.Name) total:$total tocopy:$($toCopy.Count) ---"
    if ($toCopy.Count -eq 0) { continue }

    $c = 0
    foreach ($file in $toCopy) {
        $destNS.CopyHere($file, 0x14)  # 0x10=YesToAll + 0x04=NoProgress
        $c++; $globalCopied++
        $existing[$file.Name] = 1  # prevent re-copy within same run
        if ($c % 20 -eq 0 -or $c -eq $toCopy.Count) {
            $pct = [math]::Round($c / $toCopy.Count * 100)
            Write-Host "  [$pct%] $c/$($toCopy.Count) | Global: $globalCopied"
        }
    }
    Start-Sleep 2
}

$final = @(Get-ChildItem -LiteralPath $DestDir -File).Count
$mins = [math]::Round(((Get-Date) - $startTime).TotalMinutes, 1)
Write-Host "`n=== DONE: $final files, ${mins}min, copied $globalCopied ===" -ForegroundColor Green
