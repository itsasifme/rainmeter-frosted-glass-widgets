# Puts your settings back after installing a new version.
# The cards keep a copy of Settings.inc in Rainmeter's settings folder (installs never touch it).
# A freshly installed Settings.inc has FreshInstall=1: this script copies your values from that
# copy into it, keeps the defaults of new settings, and sets FreshInstall=0.
param(
    [string]$Settings,
    [string]$Mirror,
    [string]$Lock,
    [switch]$Test   # load the functions only, for the tests
)

# Lines like Key=Value, in order. Comments and sections are skipped.
function Get-Values([string]$text) {
    $values = [ordered]@{}
    foreach ($m in [regex]::Matches($text, '(?m)^(\w+)=([^\r\n]*)')) { $values[$m.Groups[1].Value] = $m.Groups[2].Value }
    $values
}

# The new file with the old values of every setting both files have. Global for the tests.
function Merge-Settings([string]$newText, [string]$oldText) {
    $old = Get-Values $oldText
    $merged = [regex]::Replace($newText, '(?m)^(\w+)=([^\r\n]*)', {
        param($m)
        $key = $m.Groups[1].Value
        if ($key -ne 'FreshInstall' -and $old.Contains($key)) { "$key=$($old[$key])" } else { $m.Value }
    })
    $merged -replace '(?m)^FreshInstall=1', 'FreshInstall=0'
}

if ($Test) { return }

try {
    $unicode = [Text.Encoding]::Unicode
    $new = [IO.File]::ReadAllText($Settings, $unicode)
    $old = [IO.File]::ReadAllText($Mirror, $unicode)
    $merged = Merge-Settings $new $old
    [IO.File]::WriteAllText($Settings, $merged, $unicode)   # UTF-16 LE with BOM, like the other skin files
    [IO.File]::WriteAllText($Mirror, $merged, $unicode)
    'restored'
} finally {
    if ($Lock) { Remove-Item $Lock -ErrorAction SilentlyContinue }
}
