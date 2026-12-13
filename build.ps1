# Builds dist\Frosted Glass Widgets <version>.rmskin, the file people double-click to install.
param([string]$Version = '1.0.0')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

$root  = $PSScriptRoot
$dist  = Join-Path $root 'dist'
$stage = Join-Path $dist 'stage'
$out   = Join-Path $dist "Frosted Glass Widgets $Version.rmskin"

if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force $stage | Out-Null
Copy-Item (Join-Path $root 'Skins') $stage -Recurse
Copy-Item (Join-Path $root 'Layouts') $stage -Recurse

# never ship fonts we are not allowed to share
Get-ChildItem "$stage\Skins" -Recurse -Include 'Anurati*' | Remove-Item -Force

# VariableFiles keeps the values people changed in Settings.inc when they install a new version
$rmskin = @"
[rmskin]
Name=Frosted Glass Widgets
Author=Md. Asif Rahman
Version=$Version
MinimumRainmeter=4.5.0
MinimumWindows=10.0
LoadType=Skin
Load=FrostedGlass\Cards\Welcome\Welcome.ini
VariableFiles=FrostedGlass\@Resources\Settings.inc
"@
[IO.File]::WriteAllText("$stage\RMSKIN.ini", $rmskin.Replace("`n", "`r`n").Replace("`r`r", "`r"), [Text.Encoding]::Unicode)

if (Test-Path $out) { Remove-Item $out -Force }
# add files one by one so paths use forward slashes, as zip tools expect
$zip = [IO.Compression.ZipFile]::Open($out, 'Create')
foreach ($file in Get-ChildItem $stage -Recurse -File) {
    $name = $file.FullName.Substring($stage.Length + 1).Replace('\', '/')
    [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $file.FullName, $name, 'Optimal')
}
$zip.Dispose()

# Rainmeter's installer looks for a 16-byte footer: zip size (8 bytes), flags (1 byte), "RMSKIN\0"
$size = (Get-Item $out).Length
$footer = [BitConverter]::GetBytes([int64]$size) + [byte[]]@(0) + [Text.Encoding]::ASCII.GetBytes("RMSKIN`0")
$fs = [IO.File]::Open($out, 'Append'); $fs.Write($footer, 0, $footer.Length); $fs.Close()

Remove-Item $stage -Recurse -Force
"Built $out ($((Get-Item $out).Length) bytes)"
