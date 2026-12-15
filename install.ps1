# Installs the Vanilla+ Duo scripts into Plutonium T5 (host PC only).
# Any OVERDRIVE scripts (od_*.gsc) are moved aside, not deleted, so the
# game feels vanilla. Run uninstall.ps1 -RestoreOverdrive to put them back.

$ErrorActionPreference = 'Stop'
$t5   = Join-Path $env:LOCALAPPDATA 'Plutonium\storage\t5'
$dest = Join-Path $t5 'scripts\sp\zom'
$park = Join-Path $t5 'scripts_disabled\overdrive'
$src  = Join-Path $PSScriptRoot 'scripts\sp\zom'

if (-not (Test-Path $t5)) {
    Write-Host "  Plutonium T5 folder not found: $t5"
    Write-Host '  Install Plutonium and launch Black Ops (T5) once, then run this again.'
    exit 1
}

New-Item -ItemType Directory -Force $dest | Out-Null

$od = @(Get-ChildItem $dest -Filter 'od_*.gsc' -ErrorAction SilentlyContinue)
if ($od.Count -gt 0) {
    New-Item -ItemType Directory -Force $park | Out-Null
    foreach ($f in $od) {
        Move-Item $f.FullName (Join-Path $park $f.Name) -Force
    }
    Write-Host "  moved $($od.Count) OVERDRIVE scripts to $park"
}

$files = @(Get-ChildItem $src -Filter 'vd_*.gsc')
foreach ($f in $files) {
    Copy-Item $f.FullName (Join-Path $dest $f.Name) -Force
    Write-Host "  installed $($f.Name)"
}
Write-Host "  Done. $($files.Count) script(s) in $dest"
