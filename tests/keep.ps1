# Tests for keepsettings.ps1, which puts your settings back after a new install.
# check.ps1 runs this file; it uses $skins and Add-Problem from there.

. (Join-Path $skins '@Resources\keepsettings.ps1') -Test

function Assert-Keep($name, $actual, $expected) {
    if ($actual -ne $expected) { Add-Problem "keepsettings.ps1: $name`n  expected: $expected`n  got:      $actual" }
}

$installed = "[Variables]`r`n; units`r`nUnits=`r`nTimeFormat=%#I:%M %p`r`nGraphCPU=0`r`nNewSetting=on`r`nFreshInstall=1`r`n"
$mine      = "[Variables]`r`nUnits=m`r`nTimeFormat=%H:%M`r`nGraphCPU=1`r`nRemovedSetting=x`r`nFreshInstall=0`r`n"
$merged = Merge-Settings $installed $mine

Assert-Keep 'keeps your values' ([regex]::Match($merged, '(?m)^Units=[^\r\n]*').Value) 'Units=m'
Assert-Keep 'keeps values with special characters' ([regex]::Match($merged, '(?m)^TimeFormat=[^\r\n]*').Value) 'TimeFormat=%H:%M'
Assert-Keep 'keeps a graph you turned on' ([regex]::Match($merged, '(?m)^GraphCPU=[^\r\n]*').Value) 'GraphCPU=1'
Assert-Keep 'new settings keep their default' ([regex]::Match($merged, '(?m)^NewSetting=[^\r\n]*').Value) 'NewSetting=on'
Assert-Keep 'settings that are gone stay gone' ($merged -match 'RemovedSetting') $false
Assert-Keep 'marks the file as restored' ([regex]::Match($merged, '(?m)^FreshInstall=[^\r\n]*').Value) 'FreshInstall=0'
Assert-Keep 'keeps comments and order' ($merged.StartsWith("[Variables]`r`n; units`r`nUnits=m`r`n")) $true

# the whole script on real files: UTF-16 in, UTF-16 out, both files updated, lock removed
$dir = Join-Path ([IO.Path]::GetTempPath()) "cg-keep-test-$PID"
New-Item -ItemType Directory -Force $dir | Out-Null
try {
    $set, $copy, $lock = "$dir\Settings.inc", "$dir\copy.inc", "$dir\copy.inc.lock"
    [IO.File]::WriteAllText($set, "[Variables]`r`nCity=$([char]0x09A2)aka`r`nFreshInstall=1`r`n", [Text.Encoding]::Unicode)
    [IO.File]::WriteAllText($copy, "[Variables]`r`nCity=M$([char]0x00FC)nchen`r`nFreshInstall=0`r`n", [Text.Encoding]::Unicode)
    Set-Content $lock '1'
    $out = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $skins '@Resources\keepsettings.ps1') -Settings $set -Mirror $copy -Lock $lock
    $b = [IO.File]::ReadAllBytes($set)
    Assert-Keep 'prints restored' "$out" 'restored'
    Assert-Keep 'writes UTF-16 with BOM' ($b[0] -eq 0xFF -and $b[1] -eq 0xFE) $true
    Assert-Keep 'keeps non-English values' ([IO.File]::ReadAllText($set, [Text.Encoding]::Unicode) -match "City=M$([char]0x00FC)nchen") $true
    Assert-Keep 'updates the saved copy' ([IO.File]::ReadAllText($copy, [Text.Encoding]::Unicode)) ([IO.File]::ReadAllText($set, [Text.Encoding]::Unicode))
    Assert-Keep 'removes the lock' (Test-Path $lock) $false
} finally {
    Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue
}
