# Prints hardware facts for the Frosted Glass cards, one line: VRAM bytes|RAM MT/s|RAM type|logical cores|CPU name|GPU name|physical cores|swap bytes
$vram = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0*' -ErrorAction SilentlyContinue |
    Where-Object { $_.'HardwareInformation.qwMemorySize' } |
    Measure-Object -Property 'HardwareInformation.qwMemorySize' -Maximum).Maximum
$ram = Get-CimInstance Win32_PhysicalMemory
$speed = ($ram | Measure-Object -Property ConfiguredClockSpeed -Maximum).Maximum
$types = @{ 20 = 'DDR'; 21 = 'DDR2'; 24 = 'DDR3'; 26 = 'DDR4'; 34 = 'DDR5'; 35 = 'LPDDR5' }
$type = $types[[int]($ram | Select-Object -First 1).SMBIOSMemoryType]
if (-not $type) { $type = 'RAM' }
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
$gpu = (Get-CimInstance Win32_VideoController | Sort-Object AdapterRAM -Descending | Select-Object -First 1).Name
$phys = (Get-CimInstance Win32_Processor | Measure-Object -Property NumberOfCores -Sum).Sum
$swap = [int64](Get-CimInstance Win32_PageFileUsage | Measure-Object -Property AllocatedBaseSize -Sum).Sum * 1MB
$line = "{0}|{1}|{2}|{3}|{4}|{5}|{6}|{7}" -f [int64]$vram, $speed, $type, $cpu.NumberOfLogicalProcessors, $cpu.Name.Trim(), $gpu, $phys, $swap
# saved so other cards can read it without starting PowerShell again (see sysinfo.lua)
Set-Content -Path (Join-Path $env:TEMP 'FrostedGlass-sysinfo.txt') -Value $line -Encoding ASCII
$line


