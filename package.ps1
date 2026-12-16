# Builds dist\VanillaPlusDuo.zip: installers + scripts, ready to unzip and run.

$ErrorActionPreference = 'Stop'
$root  = $PSScriptRoot
$dist  = Join-Path $root 'dist'
$stage = Join-Path $dist 'VanillaPlusDuo'
$zip   = Join-Path $dist 'VanillaPlusDuo.zip'

if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
if (Test-Path $zip)   { Remove-Item $zip -Force }
New-Item -ItemType Directory -Force (Join-Path $stage 'scripts\sp\zom') | Out-Null

Copy-Item (Join-Path $root 'scripts\sp\zom\vd_*.gsc') (Join-Path $stage 'scripts\sp\zom')
foreach ($f in 'Install Vanilla+ Duo.bat', 'Uninstall Vanilla+ Duo.bat', 'Play LAN (no account).bat', 'install.ps1', 'uninstall.ps1') {
    Copy-Item (Join-Path $root $f) $stage
}
# The quick setup guide, as a .txt so it opens in Notepad.
Copy-Item (Join-Path $root 'SETUP.md') (Join-Path $stage 'SETUP GUIDE.txt')
@"
VANILLA+ DUO - Black Ops 1 Zombies tweaks for Plutonium T5

Only the HOST needs this. If you are joining a friend's game, you can skip it.

1. Double-click "Install Vanilla+ Duo.bat".
2. Start Plutonium > Black Ops > Zombies and load a map.
3. "Vanilla+ Duo loaded" appears top-left a few seconds after you spawn.

Step-by-step for both players: open "SETUP GUIDE.txt".
Remove: double-click "Uninstall Vanilla+ Duo.bat".
Full guide: https://lowluke99.github.io/bo1-vanilla-duo/
"@ | Set-Content -Encoding utf8 (Join-Path $stage 'READ ME.txt')

# Compress-Archive and ZipFile.CreateFromDirectory on Windows PowerShell 5.1
# write backslash entry paths, which some unzip tools mishandle. Write each
# entry by hand with forward slashes.
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [System.IO.Compression.ZipFile]::Open($zip, 'Create')
try {
    foreach ($file in Get-ChildItem $stage -Recurse -File) {
        $name = $file.FullName.Substring($stage.Length + 1) -replace '\\', '/'
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, $name) | Out-Null
    }
} finally {
    $archive.Dispose()
}
Remove-Item $stage -Recurse -Force
Write-Host "  built $zip"
