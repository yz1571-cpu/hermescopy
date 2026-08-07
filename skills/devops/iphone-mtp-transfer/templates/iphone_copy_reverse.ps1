# iPhone Photo Copy Script - Reverse Chronological (2026 -> older)
# Copies newest date folders first so recent photos are backed up sooner.
# Usage: powershell -ExecutionPolicy Bypass -File iphone_copy_reverse.ps1

param(
    [string]$PCFolder = "D:\iPhone_Photos"
)

$ErrorActionPreference = "Continue"

Write-Host "=== iPhone -> PC (${PCFolder}) [Reverse: newest first] ===" -ForegroundColor Cyan

$shell = New-Object -ComObject Shell.Application
$myComputer = $shell.Namespace(17)

$iphone = $null
foreach ($item in $myComputer.Items()) {
    if ($item.Name -like '*iPhone*' -or $item.Name -like '*Apple*') {
        $iphone = $item
        break
    }
}
if (-not $iphone) { Write-Host "ERROR: iPhone not found" -ForegroundColor Red; exit 1 }
Write-Host "Found: $($iphone.Name)"

# Level 1: Root -> Internal Storage
$root = $iphone.GetFolder()
$intStorage = $null
foreach ($item in $root.Items()) {
    if ($item.Name -like '*Internal*' -or $item.Name -like '*Storage*') {
        $intStorage = $item.GetFolder()
        Write-Host "Storage: $($item.Name)"
        break
    }
}
if (-not $intStorage) { Write-Host "ERROR: No Internal Storage" -ForegroundColor Red; exit 1 }

# Level 2: Collect date folders and sort by year descending
Write-Host "`nScanning date folders..." -ForegroundColor Cyan
$dateFolders = @()

foreach ($dateFolder in $intStorage.Items()) {
    if (-not $dateFolder.IsFolder) { continue }
    $folder = $dateFolder.GetFolder()
    if (-not $folder) { continue }
    $yearMatch = $dateFolder.Name -match '^(\d{6})'
    if ($yearMatch) {
        $yearStr = $Matches[1].Substring(0, 4)
        $year = [int]$yearStr
        $dateFolders += [PSCustomObject]@{
            Name = $dateFolder.Name
            Year = $year
            Folder = $folder
        }
    }
}

$dateFolders = $dateFolders | Sort-Object -Property Year -Descending
Write-Host "Found $($dateFolders.Count) date folders, processing newest first" -ForegroundColor Green

if (-not (Test-Path $PCFolder)) {
    New-Item -ItemType Directory -Path $PCFolder -Force | Out-Null
}

$existing = @{}
Get-ChildItem -Path $PCFolder -File -ErrorAction SilentlyContinue | ForEach-Object { $existing[$_.Name] = $true }
Write-Host "Already on disk: $($existing.Count) files" -ForegroundColor Yellow

$totalCopied = 0
$destNS = $shell.Namespace($PCFolder)
$batchSize = 30

foreach ($df in $dateFolders) {
    Write-Host "`n=== Processing: $($df.Name) ===" -ForegroundColor Cyan
    $files = [System.Collections.ArrayList]@()
    foreach ($file in $df.Folder.Items()) {
        if (-not $file.IsFolder) {
            $files.Add([PSCustomObject]@{ Name = $file.Name; ShellItem = $file }) | Out-Null
        }
    }
    $totalInFolder = $files.Count
    $toCopy = $files | Where-Object { -not $existing.ContainsKey($_.Name) }
    $skipCount = $totalInFolder - @($toCopy).Count
    Write-Host "  Total: $totalInFolder | To copy: $(@($toCopy).Count) | Skip: $skipCount"

    if (@($toCopy).Count -eq 0) { Write-Host "  [Done]" -ForegroundColor Green; continue }

    $copied = 0
    foreach ($f in $toCopy) {
        $destNS.CopyHere($f.ShellItem, 0x14)
        $copied++
        if ($copied % $batchSize -eq 0) {
            Start-Sleep -Seconds 5
            $onDisk = (Get-ChildItem -Path $PCFolder -File).Count
            Write-Host "    Queued: $copied/$(@($toCopy).Count) | On disk: $onDisk" -ForegroundColor Yellow
        }
    }
    Write-Host "  Finalizing..." -ForegroundColor Yellow
    $prev = 0; $stable = 0
    for ($t = 0; $t -lt 60; $t++) {
        Start-Sleep -Seconds 5
        $cur = (Get-ChildItem -Path $PCFolder -File).Count
        if ($cur -eq $prev) { $stable++ } else { $stable = 0; Write-Host "    Disk: $cur files" }
        if ($stable -ge 4) { break }
        $prev = $cur
    }
    $totalCopied += @($toCopy).Count
    Write-Host "  [Done] $($df.Name)" -ForegroundColor Green
}

Write-Host "`n=== ALL DONE ===" -ForegroundColor Green
Write-Host "Total copied this run: $totalCopied" -ForegroundColor Green
Write-Host "Total files in ${PCFolder}: $((Get-ChildItem -Path $PCFolder -File).Count)" -ForegroundColor Green
