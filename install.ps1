# Installs the Vanilla+ Duo scripts into Plutonium T5 (host PC only).
# Other zombie mods of mine (OVERDRIVE od_*, FINAL NOTICE fn_*) are moved
# aside, not deleted: two mods at once would fight. To play one of them,
# run its own installer, or uninstall.ps1 -RestoreOverdrive for OVERDRIVE.

$ErrorActionPreference = 'Stop'
$t5   = Join-Path $env:LOCALAPPDATA 'Plutonium\storage\t5'
$dest = Join-Path $t5 'scripts\sp\zom'
$park = Join-Path $t5 'scripts_disabled'
$src  = Join-Path $PSScriptRoot 'scripts\sp\zom'

if (-not (Test-Path $t5)) {
    Write-Host "  Plutonium T5 folder not found: $t5"
    Write-Host '  Install Plutonium and launch Black Ops (T5) once, then run this again.'
    exit 1
}

New-Item -ItemType Directory -Force $dest | Out-Null

$others = @{ 'od_*.gsc' = 'overdrive'; 'fn_*.gsc' = 'final-notice' }
foreach ($pattern in $others.Keys) {
    $found = @(Get-ChildItem $dest -Filter $pattern)
    if ($found.Count -eq 0) { continue }
    $folder = Join-Path $park $others[$pattern]
    New-Item -ItemType Directory -Force $folder | Out-Null
    foreach ($f in $found) {
        Move-Item $f.FullName (Join-Path $folder $f.Name) -Force
    }
    Write-Host "  moved $($found.Count) $pattern scripts to $folder"
}

$files = @(Get-ChildItem $src -Filter 'vd_*.gsc')
foreach ($f in $files) {
    Copy-Item $f.FullName (Join-Path $dest $f.Name) -Force
    Write-Host "  installed $($f.Name)"
}
Write-Host "  Done. $($files.Count) script(s) in $dest"
