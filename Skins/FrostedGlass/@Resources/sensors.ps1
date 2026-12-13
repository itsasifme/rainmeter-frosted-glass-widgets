# Reads CPU and GPU sensors with LibreHardwareMonitorLib and writes them to a small text file
# every few seconds, for the "sensors" versions of the CPU and GPU cards.
# sensors-setup.ps1 copies this script next to the library in Program Files and starts it
# hidden at logon. It has no window, no tray icon and opens no network port.
#
# Each line of the file is  Hardware|Type|Name=Value  (for example Cpu|Temperature|Core (Tctl/Tdie)=48.3)
# and the first line is Time=<seconds since 1970>, so the cards can tell when it has stopped.
param(
    [string]$Out = "$env:APPDATA\Rainmeter\FrostedGlass-Sensors.txt",
    [int]$Seconds = 2,
    [switch]$Once,
    # the folder with LibreHardwareMonitorLib.dll (normally this script's own folder)
    [string]$Lib = $PSScriptRoot
)

$ErrorActionPreference = 'Stop'
$lib = $Lib

# Only one copy runs at a time
$mutex = New-Object Threading.Mutex($false, 'Global\FrostedGlassSensors')
if (-not $mutex.WaitOne(0)) { exit 0 }

# The library's own DLLs sit next to it
[AppDomain]::CurrentDomain.add_AssemblyResolve({
    param($source, $e)
    $name = (New-Object Reflection.AssemblyName $e.Name).Name
    $path = Join-Path $lib "$name.dll"
    if (Test-Path $path) { [Reflection.Assembly]::LoadFrom($path) }
})
Add-Type -Path (Join-Path $lib 'LibreHardwareMonitorLib.dll')

function Get-Lines($computer) {
    $inv = [Globalization.CultureInfo]::InvariantCulture
    $lines = New-Object Collections.Generic.List[string]
    $lines.Add('Time=' + [DateTimeOffset]::UtcNow.ToUnixTimeSeconds())
    foreach ($hw in $computer.Hardware) {
        $hw.Update()
        $all = @($hw) + @($hw.SubHardware)
        foreach ($h in $all) {
            if ($h -ne $hw) { $h.Update() }
            foreach ($s in $h.Sensors) {
                if ($null -eq $s.Value) { continue }
                $value = ([double]$s.Value).ToString('0.0', $inv)
                $lines.Add("$($hw.HardwareType)|$($s.SensorType)|$($s.Name)=$value")
            }
        }
    }
    return $lines
}

$computer = New-Object LibreHardwareMonitor.Hardware.Computer
$computer.IsCpuEnabled = $true
$computer.IsGpuEnabled = $true
$computer.Open()
try {
    $dir = Split-Path $Out
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
    $temp = "$Out.tmp"
    while ($true) {
        try {
            # write a temp file and swap it in, so a card never reads half a file
            [IO.File]::WriteAllLines($temp, (Get-Lines $computer), [Text.Encoding]::ASCII)
            Move-Item -LiteralPath $temp -Destination $Out -Force
        } catch {
            # a card may be reading the file this very moment: try again next time
            if ($Once) { throw }
        }
        if ($Once) { break }
        Start-Sleep -Seconds $Seconds
    }
} finally {
    $computer.Close()
    $mutex.ReleaseMutex()
}
