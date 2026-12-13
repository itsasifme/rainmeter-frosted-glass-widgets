# Checks every card and every version of it. check.ps1 runs this file;
# it uses $repo, $skins and Add-Problem from there.

$cardsDir = Join-Path $skins 'Cards'
$graphCards = 'CPU', 'GPU', 'Storage', 'Network', 'Apps'
# the version each card starts with, in the layout and the README
$defaults = @{ Clock = 'Clock.ini'; Welcome = 'Welcome.ini'; Weather = 'Weather.ini'; CPU = 'CPU.ini'; GPU = 'GPU.ini'; Storage = 'Storage.ini'; Network = 'Network.ini'; Apps = 'Apps.ini' }
# cards whose rows are placed by a Lua script, which also hides their bars under a graph
$luaPlaced = @{ Storage = 'storage.lua'; Apps = 'apps.lua' }

function Read-Unicode($path) { [IO.File]::ReadAllText($path, [Text.Encoding]::Unicode) }

# sections of a skin file: name -> text of its options
function Get-Sections($text) {
    $s = [ordered]@{}
    foreach ($m in [regex]::Matches($text, '(?ms)^\[([^\]\r\n]+)\]\r\n(.*?)(?=^\[|\z)')) {
        $name = $m.Groups[1].Value
        if ($s.Contains($name)) { $s[$name] += $m.Groups[2].Value } else { $s[$name] = $m.Groups[2].Value }
    }
    $s
}
function Get-Option($body, $option) {
    $m = [regex]::Match($body, "(?m)^$option=([^\r\n]*)")
    if ($m.Success) { $m.Groups[1].Value } else { $null }
}

# sections that every card gets from the shared include
$cardInc = Get-Sections (Read-Unicode "$skins\@Resources\Card.inc")

$checked = 0
$files = @(Get-ChildItem $cardsDir -Recurse -Filter *.ini) + @(Get-ChildItem "$skins\Clock" -Filter *.ini)
foreach ($f in $files) {
    $checked++
    $rel = Get-Rel $f.FullName
    $card = $f.Directory.Name
    $t = Read-Unicode $f.FullName
    $sec = Get-Sections $t
    $all = @{}; foreach ($k in $sec.Keys) { $all[$k] = 1 }; foreach ($k in $cardInc.Keys) { $all[$k] = 1 }
    $rm = $sec['Rainmeter']
    $isCard = $f.FullName.StartsWith($cardsDir)

    # menu items are numbered with no gaps, and each has an action
    $nums = [regex]::Matches($rm, '(?m)^ContextTitle(\d*)=') | ForEach-Object { if ($_.Groups[1].Value) { [int]$_.Groups[1].Value } else { 1 } } | Sort-Object
    for ($i = 0; $i -lt @($nums).Count; $i++) {
        if ($nums[$i] -ne $i + 1) { Add-Problem "${rel}: right-click menu numbers skip $($i + 1)"; break }
    }
    foreach ($n in $nums) {
        $suffix = if ($n -eq 1) { '' } else { "$n" }
        if ($rm -notmatch "(?m)^ContextAction$suffix=") { Add-Problem "${rel}: menu item $n has no action" }
    }

    # cards snap to each other and keep their place
    if ($isCard -and -not $sec.Contains('MeasureGap')) { Add-Problem "${rel}: no MeasureGap, so the card does not snap" }

    # every measure a meter shows, and every measure or meter an action names, exists in this file
    foreach ($body in $sec.Values) {
        foreach ($m in [regex]::Matches($body, '(?m)^MeasureName\d*=(\w+)')) {
            if (-not $all[$m.Groups[1].Value]) { Add-Problem "${rel}: shows measure $($m.Groups[1].Value), which does not exist" }
        }
    }
    foreach ($m in [regex]::Matches($t, '\[!CommandMeasure\s+"?(\w+)"?\s+"[^"]*"\]')) {
        if (-not $all[$m.Groups[1].Value]) { Add-Problem "${rel}: runs measure $($m.Groups[1].Value), which does not exist" }
    }
    foreach ($m in [regex]::Matches($t, '\[!(?:Hide|Show|Toggle|Update)Meter\s+"?(\w+)"?\]')) {
        if (-not $all[$m.Groups[1].Value]) { Add-Problem "${rel}: changes meter $($m.Groups[1].Value), which does not exist" }
    }

    # the window and the glass card are the same height
    $skinH = Get-Option $rm 'SkinHeight'
    $card3 = $sec.Keys | Where-Object { $_ -match '^Card\d*$' } | Select-Object -First 1
    if ($isCard -and $card3 -and $skinH) {
        $shape = Get-Option $sec[$card3] 'Shape'
        $shapeH = [regex]::Match($shape, '\(212/#Scale#\),\((.*?)/#Scale#\),\(7\.5').Groups[1].Value
        $want = if ($skinH -match '^\d+$') { "$([int]$skinH - 1)" } else { $null }
        if ($want -and $shapeH -ne $want) { Add-Problem "${rel}: card is $shapeH high but the window is $skinH" }
        if ($skinH -match '^\((\d+)\+Round\(#GraphH#\*#Scale#\)\)$' -and $shapeH -ne "($([int]$Matches[1] - 1)+Round(#GraphH#*#Scale#))") {
            Add-Problem "${rel}: card and window grow by different amounts with the graph"
        }
    }

    if ($graphCards -notcontains $card) { continue }

    # ---- graph cards: right-click > Show/hide graph, a graph that matches the bars ----
    if ($rm -notmatch 'ContextTitle\d*=Show/hide graph') { Add-Problem "${rel}: no Show/hide graph in the right-click menu" }
    if ($rm -notmatch 'ToggleGraph\(\)') { Add-Problem "${rel}: Show/hide graph does not run ToggleGraph()" }
    $vars = $sec['Variables']
    if ($vars -notmatch "(?m)^GraphOn=#Graph$card#") { Add-Problem "${rel}: GraphOn does not read Graph$card" }
    if ($vars -notmatch "(?m)^GraphH=\(#Graph$card# \* 54\)") { Add-Problem "${rel}: GraphH does not read Graph$card" }
    foreach ($need in 'MeasureGraphOn', 'GraphBack', 'Graph') {
        if (-not $sec.Contains($need)) { Add-Problem "${rel}: no [$need]" }
    }
    if (-not $sec.Contains('Graph')) { continue }

    $graph = $sec['Graph']
    if ((Get-Option $graph 'Meter') -ne 'Line') { Add-Problem "${rel}: [Graph] is not a line graph" }
    if ((Get-Option $graph 'Hidden') -ne '1' -or (Get-Option $sec['GraphBack'] 'Hidden') -ne '1') { Add-Problem "${rel}: graph shows before its setting is read" }
    if (-not (Get-Option $graph 'ToolTipText')) { Add-Problem "${rel}: graph has no hover text" }

    # off by default: measures that only feed the graph do not run
    foreach ($k in $sec.Keys) {
        $b = $sec[$k]
        if ((Get-Option $b 'Group') -match '\bGraph\b' -and $b -match '(?m)^Measure=' -and (Get-Option $b 'Disabled') -ne '1') {
            Add-Problem "${rel}: graph measure [$k] runs while the graph is off"
        }
    }

    # one line per bar, a color for each line, and every line has a measure
    $bars = @($sec.Keys | Where-Object { $_ -match 'Bar$' -and $sec[$_] -match '(?m)^Meter=' })
    $colors = @([regex]::Matches($graph, '(?m)^LineColor\d*=')).Count
    $names = @([regex]::Matches($graph, '(?m)^MeasureName\d*=')).Count
    $lc = Get-Option $graph 'LineCount'; $lineCount = if ($lc) { [int]$lc } else { 1 }
    if ($names -lt $lineCount) { Add-Problem "${rel}: graph has $lineCount lines but $names measures" }
    if ($luaPlaced[$card]) {
        # the script sets LineCount and MeasureNameN for the rows shown, so every row needs a color
        $rows = @($bars).Count
        if ($colors -lt $rows) { Add-Problem "${rel}: $rows bars but only $colors line colors" }
        $lua = [IO.File]::ReadAllText("$skins\@Resources\$($luaPlaced[$card])")
        if ($t -notmatch "ScriptFile=#@#$($luaPlaced[$card])") { Add-Problem "${rel}: does not use $($luaPlaced[$card])" }
        foreach ($need in "'!HideMeter'", "'Graph', 'LineCount'", "'Graph', 'ToolTipText'", 'GraphH') {
            if (-not $lua.Contains($need)) { Add-Problem "$($luaPlaced[$card]): does not set $need for the graph" }
        }
        $luaColors = @([regex]::Matches([regex]::Match($lua, 'LINE_COLORS = \{([^}]*)\}').Groups[1].Value, "'[^']+'")).Count
        if ($luaColors -lt $colors) { Add-Problem "$($luaPlaced[$card]): names $luaColors line colors, the card has $colors" }
    } else {
        if ($lineCount -lt $bars.Count) { Add-Problem "${rel}: $($bars.Count) bars but the graph has $lineCount lines" }
        if ($colors -lt $lineCount) { Add-Problem "${rel}: $lineCount lines but $colors line colors" }
        $on = Get-Option $sec['MeasureGraphOn'] 'IfTrueAction'
        foreach ($b in $bars) { if ($on -notmatch "!HideMeter $b\]") { Add-Problem "${rel}: bar $b still shows next to the graph" } }

        # the rows under the title move down by the graph strip, and the window grows with it
        if ($skinH -notmatch '#GraphH#') { Add-Problem "${rel}: window does not grow with the graph" }
        foreach ($k in $sec.Keys) {
            $y = Get-Option $sec[$k] 'Y'
            if ($sec[$k] -match '(?m)^Meter=' -and $k -notmatch '^Graph' -and $y -match '^\d+$' -and [int]$y -ge 33) {
                Add-Problem "${rel}: [$k] stays at Y=$y when the graph shows"
            }
        }
    }
}

# every version is in the README, and the layout starts with the default version
$readme = [IO.File]::ReadAllText("$repo\README.md")
$layout = [IO.File]::ReadAllText("$repo\Layouts\Frosted Glass\Rainmeter.ini")
foreach ($dir in @(Get-ChildItem $cardsDir -Directory) + @(Get-Item "$skins\Clock")) {
    # Rainmeter numbers the versions in this order (a space sorts before the dot)
    $names = @(Get-ChildItem $dir.FullName -Filter *.ini | ForEach-Object Name)
    [Array]::Sort($names, [StringComparer]::OrdinalIgnoreCase)
    foreach ($n in $names) {
        if ($readme -notmatch [regex]::Escape('`' + [IO.Path]::GetFileNameWithoutExtension($n) + '`') -and $names.Count -gt 1) { Add-Problem "README.md: version $n of $($dir.Name) is not listed" }
    }
    $config = if ($dir.Name -eq 'Clock') { 'FrostedGlass\Clock' } else { "FrostedGlass\Cards\$($dir.Name)" }
    $m = [regex]::Match($layout, "(?m)^\[$([regex]::Escape($config))\]\r?\nActive=(\d+)")
    if (-not $m.Success) { Add-Problem "Layouts: $config is missing"; continue }
    $active = $names[[int]$m.Groups[1].Value - 1]
    if ($active -ne $defaults[$dir.Name]) { Add-Problem "Layouts: $config starts with $active, not $($defaults[$dir.Name])" }
}

Write-Host "Checked $checked card versions"
