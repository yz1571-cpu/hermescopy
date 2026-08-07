# USB Sync Script - polls PC folder for new files, copies to USB
# Run alongside iPhone copy script for parallel iPhone->PC->USB pipeline
# Usage: powershell -ExecutionPolicy Bypass -File usb_sync.ps1
#        powershell -ExecutionPolicy Bypass -File usb_sync.ps1 -USBDrive "E:"

param(
    [string]$PCFolder = "D:\iPhone_Photos",
    [string]$USBDrive = ""
)

$ErrorActionPreference = "Continue"

# Auto-detect USB if not specified
if (-not $USBDrive) {
    $drives = Get-WmiObject Win32_LogicalDisk | Where-Object { $_.DriveType -eq 2 }
    if (-not $drives) { Write-Host "ERROR: No USB drive found" -ForegroundColor Red; exit 1 }
    $USBDrive = $drives.DeviceID
    Write-Host "Auto-detected USB: $USBDrive" -ForegroundColor Green
}

$usbFolder = Join-Path $USBDrive "iPhone_Photos"
if (-not (Test-Path $usbFolder)) {
    New-Item -ItemType Directory -Path $usbFolder -Force | Out-Null
}

Write-Host "=== USB Sync: ${PCFolder} -> ${usbFolder} ===" -ForegroundColor Cyan

# Initial bulk sync of existing files
Write-Host "Scanning..." -ForegroundColor Yellow
$existing = @{}
Get-ChildItem -Path $usbFolder -File -ErrorAction SilentlyContinue | ForEach-Object { $existing[$_.Name] = $true }
$srcFiles = Get-ChildItem -Path $PCFolder -File -ErrorAction SilentlyContinue
$toCopy = $srcFiles | Where-Object { -not $existing.ContainsKey($_.Name) }

Write-Host "USB has: $($existing.Count) | PC has: $($srcFiles.Count) | To copy: $(@($toCopy).Count)" -ForegroundColor Green

if (@($toCopy).Count -gt 0) {
    $copied = 0
    foreach ($f in $toCopy) {
        $destPath = Join-Path $usbFolder $f.Name
        Copy-Item $f.FullName $destPath -Force
        $copied++
        if ($copied % 50 -eq 0) {
            Write-Host "  Initial sync: $copied/$(@($toCopy).Count)" -ForegroundColor Yellow
        }
    }
    Write-Host "Initial sync done: $copied files copied" -ForegroundColor Green
}

# Watch for new files every 15 seconds
Write-Host "`nWatching for new files... (Ctrl+C to stop)" -ForegroundColor Cyan

while ($true) {
    Start-Sleep -Seconds 15

    $srcNow = Get-ChildItem -Path $PCFolder -File -ErrorAction SilentlyContinue
    $dstNow = @{}
    Get-ChildItem -Path $usbFolder -File -ErrorAction SilentlyContinue | ForEach-Object { $dstNow[$_.Name] = $true }

    $newFiles = $srcNow | Where-Object { -not $dstNow.ContainsKey($_.Name) }

    if (@($newFiles).Count -gt 0) {
        $copied = 0
        foreach ($f in $newFiles) {
            $destPath = Join-Path $usbFolder $f.Name
            Start-Sleep -Milliseconds 500  # wait for file write to finish
            Copy-Item $f.FullName $destPath -Force -ErrorAction SilentlyContinue
            if (Test-Path $destPath) { $copied++ }
        }
        $curDst = (Get-ChildItem -Path $usbFolder -File).Count
        Write-Host "$(Get-Date -Format 'HH:mm:ss') | Synced $copied new files | USB total: $curDst" -ForegroundColor Green
    }
}
