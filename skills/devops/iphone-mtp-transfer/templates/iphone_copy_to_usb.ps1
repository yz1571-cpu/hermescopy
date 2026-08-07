# iPhone Photo Copy - Direct to USB by Year
# Copies from iPhone (MTP) directly to E:\iPhone_Photos\<year>\ subfolders
# Skips files already in any year subfolder (recursive scan)
# Usage: powershell -ExecutionPolicy Bypass -File iphone_copy_to_usb.ps1

param(
    [string]$USBRoot = "E:\iPhone_Photos"
)

$ErrorActionPreference = "Continue"

Write-Host "=== iPhone -> USB ($USBRoot) by Year ===" -ForegroundColor Cyan

# Connect to iPhone via Shell COM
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

# Navigate to Internal Storage
$root = $iphone.GetFolder()
$intStorage = $null
foreach ($item in $root.Items()) {
    if ($item.Name -like '*Internal*' -or $item.Name -like '*Storage*') {
        $intStorage = $item.GetFolder()
        break
    }
}
if (-not $intStorage) { Write-Host "ERROR: Internal Storage not found" -ForegroundColor Red; exit 1 }
Write-Host "Found: Internal Storage"

# Collect date folders (YYYYMM_a format)
$dateFolders = @()
foreach ($df in $intStorage.Items()) {
    if (-not $df.IsFolder) { continue }
    $folder = $df.GetFolder()
    if (-not $folder) { continue }
    if ($df.Name -match '^(\d{4})(\d{2})') {
        $year = [int]$Matches[1]
        $month = [int]$Matches[2]
        $dateFolders += [PSCustomObject]@{
            Name = $df.Name
            Year = $year
            Month = $month
            Folder = $folder
        }
    }
}

# Sort by year+month descending (newest first)
$dateFolders = $dateFolders | Sort-Object -Property Year, Month -Descending
Write-Host "`nDate folders: $($dateFolders.Count) (from $($dateFolders[0].Name) to $($dateFolders[-1].Name))" -ForegroundColor Cyan

# Ensure USB root exists
if (-not (Test-Path $USBRoot)) {
    New-Item -ItemType Directory -Path $USBRoot -Force | Out-Null
}

# Build existing files set from ALL year subfolders (recursive scan)
$existing = @{}
Get-ChildItem -Path $USBRoot -File -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
    $existing[$_.Name] = $true
}
Write-Host "Already on USB: $($existing.Count) files" -ForegroundColor Yellow

$totalCopied = 0

# Process each date folder (newest first)
foreach ($df in $dateFolders) {
    Write-Host "`n=== Processing: $($df.Name) (Year $($df.Year)) ===" -ForegroundColor Cyan

    # Enumerate files in this date folder
    $files = @()
    try {
        foreach ($file in $df.Folder.Items()) {
            if ($file.IsFolder) { continue }
            $files += $file
        }
    } catch {
        Write-Host "  [Skipped: enumeration failed]" -ForegroundColor Yellow
        continue
    }

    $total = $files.Count
    $toCopy = $files | Where-Object { -not $existing.ContainsKey($_.Name) }
    $skipped = $total - $toCopy.Count

    Write-Host "  Total: $total | To copy: $($toCopy.Count) | Skip: $skipped"

    if ($toCopy.Count -eq 0) {
        Write-Host "  [Done]" -ForegroundColor Green
        continue
    }

    # Ensure year subfolder exists
    $yearDir = Join-Path $USBRoot $df.Year
    if (-not (Test-Path $yearDir)) {
        New-Item -ItemType Directory -Path $yearDir -Force | Out-Null
    }

    $destNS = $shell.Namespace($yearDir)
    $copied = 0

    foreach ($file in $toCopy) {
        $destNS.CopyHere($file, 0x14)
        $copied++
        $totalCopied++

        if ($copied % 30 -eq 0) {
            Write-Host "    Queued: $copied/$($toCopy.Count)" -ForegroundColor Yellow
        }
    }

    # Wait for async copy to settle
    Write-Host "  Finalizing..." -ForegroundColor Yellow
    Start-Sleep -Seconds 10
    $usbTotal = (Get-ChildItem -Path $USBRoot -File -Recurse -ErrorAction SilentlyContinue).Count
    Write-Host "    USB total: $usbTotal files" -ForegroundColor Green
    Write-Host "  [Done] $($df.Name)" -ForegroundColor Green
}

Write-Host "`n=== ALL DONE ===" -ForegroundColor Green
$usbFinal = (Get-ChildItem -Path $USBRoot -File -Recurse -ErrorAction SilentlyContinue).Count
Write-Host "Total copied this run: $totalCopied" -ForegroundColor Cyan
Write-Host "USB total: $usbFinal files" -ForegroundColor Cyan

# Show breakdown by year
Get-ChildItem -Path $USBRoot -Directory | Sort-Object Name | ForEach-Object {
    $count = (Get-ChildItem -Path $_.FullName -File).Count
    Write-Host "  $($_.Name): $count files"
}
