# iPhone Photo Copy - Robust version with per-batch COM reconnection
# Each batch: reconnect COM, copy 30 files, release COM, loop.
# Prevents MTP stalls on large folders (3000+ files) where COM objects go stale.
# Usage: powershell -ExecutionPolicy Bypass -File iphone_copy_robust.ps1

param(
    [string]$PCFolder = "D:\iPhone_Photos"
)

$ErrorActionPreference = "Continue"

function Connect-IPhone {
    $shell = New-Object -ComObject Shell.Application
    $myComputer = $shell.Namespace(17)
    $iphone = $null
    foreach ($item in $myComputer.Items()) {
        if ($item.Name -like '*iPhone*' -or $item.Name -like '*Apple*') {
            $iphone = $item
            break
        }
    }
    if (-not $iphone) { return $null, $null, $null }
    
    $root = $iphone.GetFolder()
    if (-not $root) { return $null, $null, $null }
    
    $intStorage = $null
    foreach ($item in $root.Items()) {
        if ($item.Name -like '*Internal*' -or $item.Name -like '*Storage*') {
            $intStorage = $item.GetFolder()
            break
        }
    }
    if (-not $intStorage) { return $null, $null, $null }
    
    return $shell, $intStorage, $PCFolder
}

function Get-DateFolders {
    param($intStorage)
    $dateFolders = @()
    foreach ($df in $intStorage.Items()) {
        if (-not $df.IsFolder) { continue }
        $yearMatch = $df.Name -match '^(\d{6})'
        if ($yearMatch) {
            $year = [int]$Matches[1].Substring(0, 4)
            $dateFolders += [PSCustomObject]@{ Name = $df.Name; Year = $year }
        }
    }
    return $dateFolders | Sort-Object -Property Year -Descending
}

function Get-ExistingFiles {
    $existing = @{}
    Get-ChildItem -Path $PCFolder -File -ErrorAction SilentlyContinue | ForEach-Object { $existing[$_.Name] = $true }
    Get-ChildItem -Path "E:\iPhone_Photos" -File -ErrorAction SilentlyContinue | ForEach-Object { $existing[$_.Name] = $true }
    return $existing
}

# Main loop - infinite retry with reconnection
if (-not (Test-Path $PCFolder)) {
    New-Item -ItemType Directory -Path $PCFolder -Force | Out-Null
}

while ($true) {
    Write-Host "`n[$(Get-Date -Format 'HH:mm:ss')] Connecting to iPhone..." -ForegroundColor Cyan
    
    $shell, $intStorage, $pcPath = Connect-IPhone
    if (-not $intStorage) {
        Write-Host "  Failed to connect. Retrying in 15s..." -ForegroundColor Red
        Start-Sleep -Seconds 15
        continue
    }
    Write-Host "  Connected!" -ForegroundColor Green
    
    # Get date folders sorted newest-first
    $dateFolders = Get-DateFolders $intStorage
    Write-Host "  Found $($dateFolders.Count) date folders" -ForegroundColor Cyan
    
    # Get existing files (check BOTH D: and E: to avoid re-copying)
    $existing = Get-ExistingFiles
    Write-Host "  Already on disk+USB: $($existing.Count) files" -ForegroundColor Yellow
    
    # Find next folder with files to copy
    $foundWork = $false
    foreach ($df in $dateFolders) {
        # Navigate to this date folder
        $folder = $null
        foreach ($item in $intStorage.Items()) {
            if ($item.Name -eq $df.Name -and $item.IsFolder) {
                $folder = $item.GetFolder()
                break
            }
        }
        if (-not $folder) { continue }
        
        # Collect files and filter against existing
        $toCopy = @()
        $total = 0
        foreach ($file in $folder.Items()) {
            if (-not $file.IsFolder) {
                $total++
                if (-not $existing.ContainsKey($file.Name)) {
                    $toCopy += $file
                }
            }
        }
        
        if ($toCopy.Count -eq 0) { continue }
        
        $foundWork = $true
        Write-Host "`n=== $($df.Name): $($toCopy.Count) to copy (total $total) ===" -ForegroundColor Cyan
        
        # Copy batch of 30
        $batch = $toCopy | Select-Object -First 30
        $destNS = $shell.Namespace($PCFolder)
        $copied = 0
        foreach ($f in $batch) {
            $destNS.CopyHere($f, 0x14)
            $copied++
        }
        
        # Wait for async to settle
        Start-Sleep -Seconds 8
        $onDisk = (Get-ChildItem -Path $PCFolder -File -ErrorAction SilentlyContinue).Count
        Write-Host "  Copied batch of $copied/$($toCopy.Count) | D: $onDisk" -ForegroundColor Yellow
        
        # Break out to reconnect (fresh COM objects)
        break
    }
    
    if (-not $foundWork) {
        $pcCount = (Get-ChildItem -Path $PCFolder -File -ErrorAction SilentlyContinue).Count
        $usbCount = (Get-ChildItem -Path "E:\iPhone_Photos" -File -ErrorAction SilentlyContinue).Count
        Write-Host "`n=== ALL DONE ===" -ForegroundColor Green
        Write-Host "D: $pcCount | USB: $usbCount" -ForegroundColor Green
        break
    }
    
    # Release COM and loop back for fresh connection
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($shell) | Out-Null
    Start-Sleep -Seconds 2
}
