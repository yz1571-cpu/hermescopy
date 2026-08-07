# Organize iPhone_Photos folder into year subfolders
# Run AFTER iPhone copy finishes (safe to run mid-copy only if copy script
# checks subfolders too — otherwise wait until copy is fully done).
#
# Uses LastWriteTime of each file to determine year.
# Moves files (not copies) so no extra space needed.
# Skips files already in the correct subfolder.

$src = "E:\iPhone_Photos"
$files = Get-ChildItem -Path $src -File
$total = $files.Count
$moved = 0

Write-Host "Total files: $total" -ForegroundColor Cyan

foreach ($f in $files) {
    $year = $f.LastWriteTime.Year
    $destDir = Join-Path $src $year
    if (-not (Test-Path $destDir)) {
        New-Item -ItemType Directory -Path $destDir -Force | Out-Null
    }
    $dest = Join-Path $destDir $f.Name
    if (-not (Test-Path $dest)) {
        Move-Item -Path $f.FullName -Destination $dest -Force
    }
    $moved++
    if ($moved % 500 -eq 0) {
        Write-Host "  $moved / $total moved" -ForegroundColor Yellow
    }
}

Write-Host "`nDone! $moved files organized by year:" -ForegroundColor Green
Get-ChildItem -Path $src -Directory | ForEach-Object {
    $count = (Get-ChildItem -Path $_.FullName -File).Count
    Write-Host "  $($_.Name): $count files"
}
