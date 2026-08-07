# iPhone/Android MTP Photo Copy - Folder-batch (fast)
# Copies all photos from MTP device to PC staging, then to USB drive.
# Usage: powershell -ExecutionPolicy Bypass -File copy_mtp_photos.ps1
param(
    [string]$PCFolder = "D:\iPhone_Photos",
    [string]$USBDrive = ""  # auto-detect if empty
)

$ErrorActionPreference = "Continue"

# Clean old to avoid conflict dialogs
if (Test-Path $PCFolder) {
    $old = (Get-ChildItem $PCFolder -File -ErrorAction SilentlyContinue).Count
    if ($old -gt 0) {
        Write-Host "Removing $old old files..." -ForegroundColor Yellow
        Remove-Item "$PCFolder\*" -Force -Recurse
    }
}
if (-not (Test-Path $PCFolder)) {
    New-Item -ItemType Directory -Path $PCFolder -Force | Out-Null
}

Write-Host "=== MTP Device -> PC ($PCFolder) ===" -ForegroundColor Cyan

$shell = New-Object -ComObject Shell.Application
$myComputer = $shell.Namespace(17)

$device = $null
foreach ($item in $myComputer.Items()) {
    # Match iPhone or Android device names
    if ($item.Name -like '*iPhone*' -or $item.Name -like '*Apple*' -or $item.Name -like '*Galaxy*' -or $item.Name -like '*Pixel*') {
        $device = $item
        break
    }
}
if (-not $device) { Write-Host "ERROR: No MTP device found" -ForegroundColor Red; exit 1 }
Write-Host "Found: $($device.Name)"

# Navigate to storage root
$root = $device.GetFolder()
$storage = $null
foreach ($item in $root.Items()) {
    if ($item.IsFolder) {
        $storage = $item.GetFolder()
        Write-Host "Storage: $($item.Name)"
        break
    }
}
if (-not $storage) { Write-Host "ERROR: Cannot access storage" -ForegroundColor Red; exit 1 }

# Copy each date folder as a whole (much faster than file-by-file)
Write-Host "Copying folders in batch..." -ForegroundColor Cyan
$destNS = $shell.Namespace($PCFolder)
$folders = @($storage.Items()) | Where-Object { $_.IsFolder }
$totalFolders = $folders.Count
$done = 0

foreach ($dateFolder in $folders) {
    $fname = $dateFolder.Name
    Write-Host "  [${fname}] copying..." -ForegroundColor Yellow
    $destNS.CopyHere($dateFolder, 0x21C)
    $done++
    Write-Host "  [$done/$totalFolders] ${fname} queued" -ForegroundColor Green
    Start-Sleep -Seconds 2
}

# Wait for async copies to finish
Write-Host "`nWaiting for copies to complete..." -ForegroundColor Cyan
$prev = 0; $stable = 0
for ($t = 0; $t -lt 360; $t++) {
    Start-Sleep -Seconds 5
    $cur = (Get-ChildItem -Path $PCFolder -File -ErrorAction SilentlyContinue).Count
    if ($cur -eq $prev) {
        $stable++
        if ($stable -ge 6) { break }
    } else {
        $stable = 0
        Write-Host "  Disk: $cur files" -ForegroundColor Yellow
    }
    $prev = $cur
}

$pcCount = (Get-ChildItem -Path $PCFolder -File).Count
Write-Host "`nStep 1 DONE: $pcCount files on PC" -ForegroundColor Green

# Step 2: PC -> USB
Write-Host "`n=== PC -> USB ===" -ForegroundColor Cyan
if (-not $USBDrive) {
    $drives = Get-WmiObject Win32_LogicalDisk | Where-Object { $_.DriveType -eq 2 }
    if (-not $drives) { Write-Host "No USB found" -ForegroundColor Red; exit 1 }
    $USBDrive = $drives.DeviceID
}
$usbFolder = Join-Path $USBDrive "iPhone_Photos"
if (Test-Path $usbFolder) { Remove-Item "$usbFolder\*" -Force -Recurse }
if (-not (Test-Path $usbFolder)) { New-Item -ItemType Directory -Path $usbFolder -Force | Out-Null }

Write-Host "Copying $pcCount files to $usbFolder..."
Copy-Item "$PCFolder\*" $usbFolder -Force -Recurse

$usbTotal = (Get-ChildItem $usbFolder -File).Count
Write-Host "`nALL DONE!" -ForegroundColor Green
Write-Host "PC: $PCFolder ($pcCount files)"
Write-Host "USB: $usbFolder ($usbTotal files)"
