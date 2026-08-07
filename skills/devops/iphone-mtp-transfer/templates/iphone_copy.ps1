# iPhone Photo Copy Script
# Copies photos from iPhone (MTP) to PC folder, then syncs to USB drive
# Usage: powershell -ExecutionPolicy Bypass -File iphone_copy.ps1
#        powershell -ExecutionPolicy Bypass -File iphone_copy.ps1 -CopyToUSBOnly

param(
    [string]$PCFolder = "D:\iPhone_Photos",
    [switch]$CopyToUSBOnly,
    [string]$USBDrive = ""
)

$ErrorActionPreference = "Continue"

function Copy-FromIPhone {
    if (-not (Test-Path $PCFolder)) {
        New-Item -ItemType Directory -Path $PCFolder -Force | Out-Null
    }

    Write-Host "=== Step 1: iPhone -> PC ($PCFolder) ===" -ForegroundColor Cyan

    $shell = New-Object -ComObject Shell.Application
    $myComputer = $shell.Namespace(17)

    $iphone = $null
    foreach ($item in $myComputer.Items()) {
        if ($item.Name -like '*iPhone*' -or $item.Name -like '*Apple*') {
            $iphone = $item
            break
        }
    }
    if (-not $iphone) { Write-Host "ERROR: iPhone not found" -ForegroundColor Red; return }
    Write-Host "Found: $($iphone.Name)"

    # Level 1: Root folder (contains "Internal Storage")
    $root = $iphone.GetFolder()
    $intStorage = $null
    foreach ($item in $root.Items()) {
        if ($item.Name -like '*Internal*' -or $item.Name -like '*Storage*') {
            $intStorage = $item.GetFolder()
            Write-Host "Storage: $($item.Name)"
            break
        }
    }
    if (-not $intStorage) { Write-Host "ERROR: No Internal Storage" -ForegroundColor Red; return }

    # Level 2: Date subfolders (202007_a, 202103_a, etc.)
    Write-Host "Scanning date folders..." -ForegroundColor Cyan
    $allFiles = [System.Collections.ArrayList]@()

    foreach ($dateFolder in $intStorage.Items()) {
        if (-not $dateFolder.IsFolder) { continue }
        $folder = $dateFolder.GetFolder()
        if (-not $folder) { continue }
        $count = 0
        foreach ($file in $folder.Items()) {
            if (-not $file.IsFolder) {
                $allFiles.Add([PSCustomObject]@{
                    Name = $file.Name
                    ShellItem = $file
                    DateFolder = $dateFolder.Name
                }) | Out-Null
                $count++
            }
        }
        if ($count -gt 0) { Write-Host "  $($dateFolder.Name): $count files" }
    }

    $total = $allFiles.Count
    Write-Host "`nTotal: $total files" -ForegroundColor Green

    if ($total -eq 0) {
        Write-Host "No files found. iPhone may need to be unlocked/re-trusted." -ForegroundColor Red
        return
    }

    # Filter already copied (dedup)
    $existing = @{}
    Get-ChildItem -Path $PCFolder -File -ErrorAction SilentlyContinue | ForEach-Object { $existing[$_.Name] = $true }
    $toCopy = $allFiles | Where-Object { -not $existing.ContainsKey($_.Name) }
    $skip = $total - @($toCopy).Count
    Write-Host "To copy: $(@($toCopy).Count), Skip: $skip"

    if (@($toCopy).Count -eq 0) {
        Write-Host "All done already!" -ForegroundColor Green
        return
    }

    # Copy in batches (CopyHere is async, need periodic sleeps)
    $destNS = $shell.Namespace($PCFolder)
    $copied = 0
    $batchSize = 30

    foreach ($f in $toCopy) {
        $destNS.CopyHere($f.ShellItem, 0x14)  # 0x14 = Yes to All + No dialog
        $copied++
        if ($copied % $batchSize -eq 0) {
            Start-Sleep -Seconds 5
            $onDisk = (Get-ChildItem -Path $PCFolder -File).Count
            Write-Host "  Queued: $copied/$(@($toCopy).Count) | On disk: $onDisk" -ForegroundColor Yellow
        }
    }

    # Wait for async copies to finish (poll until stable)
    Write-Host "Finalizing..." -ForegroundColor Yellow
    $prev = 0; $stable = 0
    for ($t = 0; $t -lt 120; $t++) {
        Start-Sleep -Seconds 5
        $cur = (Get-ChildItem -Path $PCFolder -File).Count
        if ($cur -eq $prev) { $stable++ } else { $stable = 0; Write-Host "  Disk: $cur files" }
        if ($stable -ge 4) { break }
        $prev = $cur
    }

    Write-Host "`nStep 1 DONE: $((Get-ChildItem -Path $PCFolder -File).Count) files in $PCFolder" -ForegroundColor Green
}

function Copy-ToUSB {
    Write-Host "`n=== Step 2: PC -> USB ===" -ForegroundColor Cyan
    if (-not $USBDrive) {
        $drives = Get-WmiObject Win32_LogicalDisk | Where-Object { $_.DriveType -eq 2 }
        if (-not $drives) { Write-Host "No USB found" -ForegroundColor Red; return }
        $USBDrive = $drives.DeviceID
    }
    Write-Host "USB: $USBDrive"

    $usbFolder = Join-Path $USBDrive "iPhone_Photos"
    if (-not (Test-Path $usbFolder)) {
        New-Item -ItemType Directory -Path $usbFolder -Force | Out-Null
    }

    $pcFiles = Get-ChildItem -Path $PCFolder -File
    Write-Host "PC files: $($pcFiles.Count)"

    $copied = 0
    foreach ($f in $pcFiles) {
        $dest = Join-Path $usbFolder $f.Name
        if (-not (Test-Path $dest)) {
            Copy-Item $f.FullName $dest -Force
            $copied++
            if ($copied % 100 -eq 0) { Write-Host "  USB: $copied/$($pcFiles.Count)" -ForegroundColor Yellow }
        }
    }

    Write-Host "`nStep 2 DONE: $copied copied, total on USB: $((Get-ChildItem $usbFolder -File).Count)" -ForegroundColor Green
}

# Main
if ($CopyToUSBOnly) { Copy-ToUSB }
else {
    Copy-FromIPhone
    $drives = Get-WmiObject Win32_LogicalDisk | Where-Object { $_.DriveType -eq 2 }
    if ($drives) { Copy-ToUSB }
    else { Write-Host "No USB - run later with -CopyToUSBOnly" -ForegroundColor Yellow }
}
