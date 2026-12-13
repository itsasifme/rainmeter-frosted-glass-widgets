# Picks the clock's text look from the wallpaper behind it.
# Prints "text color|effect color|effect|shade color", like "245,247,250,245|0,0,0,120|Shadow|0,0,0,0".
#  - effect: Shadow (soft drop shadow) or Border (thin outline around the letters)
#  - shade: color of a soft area behind the text; fully clear unless the picture is busy
# X, Y, W, H: the clock window on the screen. ScreenX/Y/W/H: the screen it is on.
param(
    [int]$X = 0, [int]$Y = 0, [int]$W = 1000, [int]$H = 194,
    [int]$ScreenX = 0, [int]$ScreenY = 0, [int]$ScreenW = 1920, [int]$ScreenH = 1080,
    [string]$Fixed = ''
)

$clear = '0,0,0,0'
$light = "245,247,250,245|0,0,0,120|Shadow|$clear"

# hue (0-360) and saturation (0-1) of a color
function Get-Hue($r, $g, $b) {
    $max = [Math]::Max($r, [Math]::Max($g, $b)); $min = [Math]::Min($r, [Math]::Min($g, $b))
    $d = $max - $min
    $hue = 0
    if ($d -gt 0) {
        if ($max -eq $r) { $hue = 60 * ((($g - $b) / $d) % 6) }
        elseif ($max -eq $g) { $hue = 60 * (($b - $r) / $d + 2) }
        else { $hue = 60 * (($r - $g) / $d + 4) }
    }
    if ($hue -lt 0) { $hue += 360 }
    $sat = if ($max -gt 0) { $d / $max } else { 0 }
    return $hue, $sat
}

# A vivid color that stands out on this picture: the one from a fixed set whose hue is
# furthest from the picture's main color and whose brightness differs most from it.
# light: bright colors for darker pictures, otherwise deep colors for brighter pictures.
function Get-Vivid($lum, $r, $g, $b, [bool]$light) {
    $set = if ($light) {
        @('0,229,255', '255,214,0', '255,70,190', '130,255,70', '255,145,20')   # cyan, yellow, hot pink, lime, orange
    } else {
        @('0,80,220', '200,0,130', '210,20,50', '120,40,220')                    # deep blue, magenta, crimson, purple
    }
    $bgHue, $bgSat = Get-Hue $r $g $b
    $best = $set[0]; $bestScore = -1
    foreach ($c in $set) {
        $p = $c -split ',' | ForEach-Object { [double]$_ }
        $hue, $null = Get-Hue $p[0] $p[1] $p[2]
        $dist = [Math]::Abs($hue - $bgHue); if ($dist -gt 180) { $dist = 360 - $dist }
        $cLum = 0.2126 * $p[0] + 0.7152 * $p[1] + 0.0722 * $p[2]
        # a grey picture has no main color, so only brightness counts then
        $score = 2 * ($dist / 180) * [Math]::Max($bgSat, 0.1) + [Math]::Abs($cLum - $lum) / 255
        if ($score -gt $bestScore) { $bestScore = $score; $best = $c }
    }
    return $best
}
# The look for one wallpaper area.
#  lum:  average brightness 0-255
#  jump: average brightness change between neighbouring spots. Leaves, branches and palm
#        fronds score 30 and more; sky, sea and smooth clouds stay under 15.
#  r g b: average color
function Get-ClockLook($lum, $jump, $r, $g, $b) {
    # mix 12% of the wallpaper's color into plain text so it belongs to the picture
    function Mix($base, $tint) { [int]($base * 0.88 + $tint * 0.12) }
    $dark = $lum -ge 150
    if ($jump -gt 20) {
        # busy: colored letters, an outline and a soft shade behind them
        $color = Get-Vivid $lum $r $g $b (-not $dark)
        if ($dark) { return "$color,255|255,255,255,235|Border|255,255,255,95" }
        return "$color,255|0,0,0,235|Border|0,0,0,95"
    }
    if ($lum -gt 125 -and $lum -lt 165) {
        # smooth but in-between brightness: neither white nor dark stands out
        $color = Get-Vivid $lum $r $g $b (-not $dark)
        if ($dark) { return "$color,250|255,255,255,150|Shadow|$clear" }
        return "$color,250|0,0,0,190|Shadow|$clear"
    }
    if ($dark) { return "$(Mix 28 $r),$(Mix 30 $g),$(Mix 36 $b),235|255,255,255,90|Shadow|$clear" }
    return "$(Mix 250 $r),$(Mix 250 $g),$(Mix 252 $b),245|0,0,0,120|Shadow|$clear"
}

# a color set in Settings.inc wins. It comes with a leading ":", because PowerShell
# refuses an empty argument when ClockColor is empty.
$Fixed = $Fixed.TrimStart(':')
if ($Fixed -match '^\s*(\d{1,3}\s*,\s*\d{1,3}\s*,\s*\d{1,3})') { "$($matches[1] -replace '\s', ''),245|0,0,0,120|Shadow|$clear"; exit }
if ($Fixed -eq 'test') { return } # lets the tests load the functions above

try {
    Add-Type -AssemblyName System.Drawing
    $desk = Get-ItemProperty 'HKCU:\Control Panel\Desktop'
    $path = $desk.WallPaper
    if (-not $path -or -not (Test-Path $path)) { $path = "$env:APPDATA\Microsoft\Windows\Themes\TranscodedWallpaper" }
    if (-not (Test-Path $path)) { $light; exit }
    $img = [Drawing.Bitmap]::FromFile($path)

    # where the screen's pixels come from in the picture. Fill (10, the default) crops to
    # cover the screen, Fit (6) shows all of it, Stretch (2) ignores the shape.
    $style = [int]$desk.WallpaperStyle
    $sx = $img.Width / $ScreenW; $sy = $img.Height / $ScreenH
    if ($style -eq 10 -or $style -eq 0) { $s = [Math]::Min($sx, $sy); $sx = $s; $sy = $s }
    elseif ($style -eq 6) { $s = [Math]::Max($sx, $sy); $sx = $s; $sy = $s }
    $offX = ($img.Width - $ScreenW * $sx) / 2
    $offY = ($img.Height - $ScreenH * $sy) / 2

    # brightness on an 80 x 24 grid over the clock
    $cols = 80; $rows = 24
    $grid = New-Object 'double[]' ($cols * $rows)
    $ok = New-Object 'bool[]' ($cols * $rows)
    $sum = 0.0; $r = 0.0; $g = 0.0; $b = 0.0; $n = 0
    for ($i = 0; $i -lt $cols; $i++) {
        for ($j = 0; $j -lt $rows; $j++) {
            $px = ($X - $ScreenX + ($i + 0.5) * $W / $cols) * $sx + $offX
            $py = ($Y - $ScreenY + ($j + 0.5) * $H / $rows) * $sy + $offY
            if ($px -lt 0 -or $py -lt 0 -or $px -ge $img.Width -or $py -ge $img.Height) { continue }
            $c = $img.GetPixel([int]$px, [int]$py)
            $bright = 0.2126 * $c.R + 0.7152 * $c.G + 0.0722 * $c.B
            $grid[$i * $rows + $j] = $bright; $ok[$i * $rows + $j] = $true
            $sum += $bright; $r += $c.R; $g += $c.G; $b += $c.B; $n++
        }
    }
    $img.Dispose()
    if ($n -eq 0) { $light; exit }

    $jump = 0.0; $pairs = 0
    for ($i = 0; $i -lt $cols - 1; $i++) {
        for ($j = 0; $j -lt $rows - 1; $j++) {
            $k = $i * $rows + $j
            if (-not $ok[$k]) { continue }
            if ($ok[$k + $rows]) { $jump += [Math]::Abs($grid[$k] - $grid[$k + $rows]); $pairs++ }
            if ($ok[$k + 1]) { $jump += [Math]::Abs($grid[$k] - $grid[$k + 1]); $pairs++ }
        }
    }
    if ($pairs -gt 0) { $jump /= $pairs }

    Get-ClockLook ($sum / $n) $jump ($r / $n) ($g / $n) ($b / $n)
} catch {
    $light
}
