# Removes the Vanilla+ Duo scripts. With -RestoreOverdrive, also moves the
# parked OVERDRIVE scripts back.

param([switch]$RestoreOverdrive)

$t5   = Join-Path $env:LOCALAPPDATA 'Plutonium\storage\t5'
$dest = Join-Path $t5 'scripts\sp\zom'
$park = Join-Path $t5 'scripts_disabled\overdrive'

$files = @(Get-ChildItem $dest -Filter 'vd_*.gsc' -ErrorAction SilentlyContinue)
foreach ($f in $files) {
    Remove-Item $f.FullName -Force
    Write-Host "  removed $($f.Name)"
}
Write-Host "  Vanilla+ Duo uninstalled ($($files.Count) files)."

if ($RestoreOverdrive -and (Test-Path $park)) {
    $od = @(Get-ChildItem $park -Filter 'od_*.gsc')
    foreach ($f in $od) {
        Move-Item $f.FullName (Join-Path $dest $f.Name) -Force
    }
    Write-Host "  restored $($od.Count) OVERDRIVE scripts."
}
