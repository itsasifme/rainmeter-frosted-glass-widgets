# Writes the release description from .github\release-template.md.
# "What's new" lists the commits since the previous tag, grouped by their type.
# Run: .github\release-notes.ps1 -Tag v1.1.0 -Out dist\notes.md
param(
    [Parameter(Mandatory)][string]$Tag,
    [string]$Out = 'dist\notes.md'
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$root = Split-Path $PSScriptRoot

# commits since the previous tag, or every commit for the first release
# (Windows PowerShell turns git's "no tags" message into an error, so catch it)
$previous = $null
try { $previous = git -C $root describe --tags --abbrev=0 "$Tag^" 2>$null } catch { }
$range = if ($previous) { "$previous..$Tag" } else { $Tag }
$subjects = git -C $root log --format=%s $range

# commit types people care about, in the order they are shown;
# Docs, Test, CI, Build, Chore, Comment, Refactor and Revert are left out
$groups = [ordered]@{
    'New'      = 'Feature', 'Add'
    'Improved' = 'Update', 'Perf', 'Style'
    'Fixed'    = 'Fix', 'Security'
    'Removed'  = 'Remove'
}
$lines = foreach ($group in $groups.Keys) {
    $items = foreach ($s in $subjects) {
        # subjects look like "<emoji> Fix: keep your cards on updates"
        if ($s -match '^\S+\s+(\w+):\s*(.+)$' -and $groups[$group] -contains $Matches[1]) {
            $text = $Matches[2]
            '- ' + $text.Substring(0, 1).ToUpper() + $text.Substring(1)
        }
    }
    if ($items) { "**$group**"; ''; $items; '' }
}
$changes = if ($lines) { ($lines -join "`n").TrimEnd() } else { 'Small fixes and updates behind the scenes.' }

# GitHub turns the spaces in an uploaded file name into dots
$version = $Tag.TrimStart('v')
$file = "Frosted.Glass.Widgets.$version.rmskin"

$notes = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'release-template.md'))
$notes = $notes.Replace('{{TAG}}', $Tag).Replace('{{FILE}}', $file).Replace('{{CHANGES}}', $changes)
$outPath = if ([IO.Path]::IsPathRooted($Out)) { $Out } else { Join-Path $root $Out }
New-Item -ItemType Directory -Force (Split-Path $outPath) | Out-Null
[IO.File]::WriteAllText($outPath, $notes, (New-Object Text.UTF8Encoding($false)))
"Wrote $outPath"
