# USB Sync + Auto-Delete: D:\iPhone_Photos -> E:\iPhone_Photos
# Syncs new files to USB, then deletes from D: after size-verified copy
# Run alongside iphone_copy_reverse.ps1 to keep PC disk free
# Usage: powershell -ExecutionPolicy Bypass -File usb_sync_delete.ps1

param(
    [string]$src = "D:\iPhone_Photos",
    [string]$dst = "E:\iPhone_Photos"
)

if (-not (Test-Path $dst)) {
    New-Item -ItemType Directory -Path $dst -Force | Out-Null
}

Write-Host "=== USB Sync + Delete: ${src} -> ${dst} ===" -ForegroundColor Cyan

while ($true) {
    $srcFiles = Get-ChildItem -Path $src -File -ErrorAction SilentlyContinue
    $dstFiles = @{}
    Get-ChildItem -Path $dst -File -ErrorAction SilentlyContinue | ForEach-Object { $dstFiles[$_.Name] = $_.Length }

    # Copy new files
    $toCopy = $srcFiles | Where-Object { -not $dstFiles.ContainsKey($_.Name) }
    if (@($toCopy).Count -gt 0) {
        Write-Host "`n$(Get-Date -Format 'HH:mm:ss') | Copying $(@($toCopy).Count) new files..." -ForegroundColor Yellow
        $copied = 0
        foreach ($f in $toCopy) {
            try {
                Copy-Item $f.FullName (Join-Path $dst $f.Name) -Force -ErrorAction Stop
                $copied++
            } catch {
                Write-Host "  FAIL copy: $($f.Name)" -ForegroundColor Red
            }
            if ($copied % 100 -eq 0 -and $copied -gt 0) {
                Write-Host "  Copied: $copied/$(@($toCopy).Count)" -ForegroundColor Yellow
            }
        }
        $curDst = (Get-ChildItem -Path $dst -File).Count
        Write-Host "  Copied $copied files. USB total: $curDst" -ForegroundColor Green
    }

    # Re-scan for deletion (size must match exactly)
    $srcFiles = Get-ChildItem -Path $src -File -ErrorAction SilentlyContinue
    $dstFiles = @{}
    Get-ChildItem -Path $dst -File -ErrorAction SilentlyContinue | ForEach-Object { $dstFiles[$_.Name] = $_.Length }
    $toDelete = $srcFiles | Where-Object { $dstFiles.ContainsKey($_.Name) -and $dstFiles[$_.Name] -eq $_.Length }

    if (@($toDelete).Count -gt 0) {
        Write-Host "$(Get-Date -Format 'HH:mm:ss') | Deleting $(@($toDelete).Count) verified files from D..." -ForegroundColor Magenta
        $deleted = 0
        foreach ($f in $toDelete) {
            try {
                Remove-Item $f.FullName -Force -ErrorAction Stop
                $deleted++
            } catch {
                Write-Host "  FAIL delete: $($f.Name)" -ForegroundColor Red
            }
            if ($deleted % 200 -eq 0 -and $deleted -gt 0) {
                Write-Host "  Deleted: $deleted/$(@($toDelete).Count)" -ForegroundColor Magenta
            }
        }
        $srcNow = (Get-ChildItem -Path $src -File).Count
        $dstNow = (Get-ChildItem -Path $dst -File).Count
        Write-Host "  Deleted $deleted. D: $srcNow | USB: $dstNow" -ForegroundColor Green
    }

    if (@($toCopy).Count -eq 0 -and @($toDelete).Count -eq 0) {
        $srcNow = (Get-ChildItem -Path $src -File -ErrorAction SilentlyContinue).Count
        $dstNow = (Get-ChildItem -Path $dst -File).Count
        Write-Host "$(Get-Date -Format 'HH:mm:ss') | Up to date. D: $srcNow | USB: $dstNow" -ForegroundColor Gray
    }

    Start-Sleep -Seconds 15
}
