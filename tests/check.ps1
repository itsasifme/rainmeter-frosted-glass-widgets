# Checks the skin files for mistakes that Rainmeter does not report clearly.
# Run from anywhere:  powershell -ExecutionPolicy Bypass -File tests\check.ps1
# Exits with 1 when something is wrong.

$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$skins = Join-Path $repo 'Skins\FrostedGlass'
$problems = New-Object System.Collections.Generic.List[string]
function Add-Problem($msg) { $problems.Add($msg) }
function Get-Rel($path) { $path.Substring($repo.Length + 1) }

# 1. Lua files must be plain UTF-8 without a BOM, or Rainmeter fails with "unexpected symbol near 'ï'"
foreach ($f in Get-ChildItem $skins -Recurse -Filter *.lua) {
    $b = [IO.File]::ReadAllBytes($f.FullName)
    if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { Add-Problem "$(Get-Rel $f.FullName): has a UTF-8 BOM" }
}

# 2. Skin and include files: UTF-16 LE with BOM (so non-English text works) and Windows line endings
$iniFiles = Get-ChildItem $skins -Recurse -Include *.ini, *.inc
foreach ($f in $iniFiles) {
    $b = [IO.File]::ReadAllBytes($f.FullName)
    if ($b.Length -lt 2 -or $b[0] -ne 0xFF -or $b[1] -ne 0xFE) { Add-Problem "$(Get-Rel $f.FullName): not UTF-16 LE with BOM"; continue }
    $t = [IO.File]::ReadAllText($f.FullName, [Text.Encoding]::Unicode)
    if ($t -match '(?<!\r)\n') { Add-Problem "$(Get-Rel $f.FullName): has lines ending in LF only" }
    # text saved through the wrong encoding, like Â° instead of °
    if ($t -match '\u00C2[\u00A0-\u00BF]|\u00E2\u20AC') { Add-Problem "$(Get-Rel $f.FullName): has garbled characters (wrong encoding)" }
}

# 3. Nothing personal in the package
$personal = 'C:\\Users\\', 'OneDrive', '@gmail', 'Minimal\\'
foreach ($f in Get-ChildItem $skins -Recurse -File -Include *.ini, *.inc, *.lua, *.ps1) {
    $t = if ($f.Extension -in '.ini', '.inc') { [IO.File]::ReadAllText($f.FullName, [Text.Encoding]::Unicode) } else { [IO.File]::ReadAllText($f.FullName) }
    foreach ($p in $personal) { if ($t -match $p) { Add-Problem "$(Get-Rel $f.FullName): contains '$($p.Replace('\\','\'))'" } }
}

# 4. Every #Variable# a skin uses is defined somewhere
$builtIn = 'CURRENTPATH', 'CURRENTFILE', 'CURRENTCONFIG', 'ROOTCONFIG', 'ROOTCONFIGPATH', 'SKINSPATH', 'SETTINGSPATH', 'PROGRAMPATH', 'ADDONSPATH', 'PLUGINSPATH', '@', 'CRLF', 'SCREENAREAX', 'SCREENAREAY', 'SCREENAREAWIDTH', 'SCREENAREAHEIGHT', 'WORKAREAWIDTH', 'WORKAREAHEIGHT', 'CURRENTCONFIGX', 'CURRENTCONFIGY', 'CURRENTCONFIGWIDTH', 'CURRENTCONFIGHEIGHT'
$shared = @{}
foreach ($inc in Get-ChildItem "$skins\@Resources" -Filter *.inc) {
    foreach ($m in [regex]::Matches([IO.File]::ReadAllText($inc.FullName, [Text.Encoding]::Unicode), '(?m)^(\w+)=')) { $shared[$m.Groups[1].Value] = 1 }
}
foreach ($f in Get-ChildItem $skins -Recurse -Filter *.ini) {
    $t = [IO.File]::ReadAllText($f.FullName, [Text.Encoding]::Unicode)
    $known = @{}
    $vars = [regex]::Match($t, '(?s)\[Variables\]\r\n(.*?)(?=\r\n\[|$)').Groups[1].Value
    foreach ($m in [regex]::Matches($vars, '(?m)^(\w+)=')) { $known[$m.Groups[1].Value] = 1 }
    foreach ($m in [regex]::Matches($t, '!SetVariable\s+"?(\w+)')) { $known[$m.Groups[1].Value] = 1 }
    # variables set from Lua scripts the skin uses
    foreach ($s in [regex]::Matches($t, 'ScriptFile=#@#(\S+)')) {
        $lua = [IO.File]::ReadAllText("$skins\@Resources\$($s.Groups[1].Value)")
        foreach ($m in [regex]::Matches($lua, "'!SetVariable',\s*'(\w+)'")) { $known[$m.Groups[1].Value] = 1 }
    }
    $code = ($t -split "\r\n" | Where-Object { $_ -notmatch '^\s*;' }) -join "`n"
    foreach ($m in [regex]::Matches($code, '#(\w+|@)#')) {
        $n = $m.Groups[1].Value
        if (-not ($known[$n] -or $shared[$n] -or $builtIn -contains $n)) { Add-Problem "$(Get-Rel $f.FullName): uses #$n# but it is not defined" }
    }
}

# 5. Every setting in Settings.inc is explained in the README
$readme = [IO.File]::ReadAllText("$repo\README.md")
$settings = [IO.File]::ReadAllText("$skins\@Resources\Settings.inc", [Text.Encoding]::Unicode)
foreach ($m in [regex]::Matches($settings, '(?m)^(\w+)=')) {
    if ($readme -notmatch "\b$($m.Groups[1].Value)\b") { Add-Problem "README.md: setting $($m.Groups[1].Value) is not mentioned" }
}

# 6. Every card and version: menus, measures, graph, layout, README
. (Join-Path $PSScriptRoot 'cards.ps1')

# 6b. Settings survive installing a new version
. (Join-Path $PSScriptRoot 'keep.ps1')

# 7. Lua unit tests
$lua = Get-Command luajit, lua5.1, lua -ErrorAction SilentlyContinue | Select-Object -First 1
if ($lua) {
    Push-Location $repo
    try { & $lua.Source tests/run.lua; if ($LASTEXITCODE -ne 0) { Add-Problem 'Lua tests failed' } } finally { Pop-Location }
} else {
    Write-Host 'Lua not found, skipping the Lua tests (install LuaJIT or Lua 5.1)'
}

# 8. A built .rmskin has the footer Rainmeter looks for
foreach ($pkg in Get-ChildItem "$repo\dist" -Filter *.rmskin -ErrorAction SilentlyContinue) {
    $b = [IO.File]::ReadAllBytes($pkg.FullName)
    $tail = [Text.Encoding]::ASCII.GetString($b, $b.Length - 7, 6)
    $size = [BitConverter]::ToInt64($b, $b.Length - 16)
    if ($tail -ne 'RMSKIN' -or $size -ne $b.Length - 16) { Add-Problem "$($pkg.Name): bad .rmskin footer" }
}

if ($problems.Count) {
    $problems | ForEach-Object { Write-Host "PROBLEM  $_" }
    Write-Host "$($problems.Count) problem(s)"
    exit 1
}
Write-Host 'All checks passed'
