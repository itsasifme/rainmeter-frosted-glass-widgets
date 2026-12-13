# Sets up the sensor reader for the "sensors" versions of the CPU and GPU cards
# (right-click one of them > Set up sensors). Asks for admin rights once.
#
# 1. Downloads LibreHardwareMonitor (open source) and PawnIO, the signed driver it uses to read
#    CPU temperatures, and checks both against the checksums below.
# 2. Installs PawnIO, and copies the library and sensors.ps1 to Program Files, where only an
#    admin can change them.
# 3. Adds a task that starts sensors.ps1 hidden at logon (with admin rights, which reading the
#    CPU needs) and starts it now. No window, no tray icon, no network port.
#
# -Uninstall removes the task and the Program Files folder. PawnIO stays, as other programs may
# use it: remove it in Settings > Apps if you want.
param(
    [string]$Out = "$env:APPDATA\Rainmeter\FrostedGlass-Sensors.txt",
    [switch]$Uninstall
)

$ErrorActionPreference = 'Stop'
$TaskName = 'FrostedGlass Sensors'
$Folder = Join-Path $env:ProgramFiles 'FrostedGlass Sensors'
# the name version 1.0.0 used; setting up again or uninstalling removes it too
$OldName = 'Frosted Glass Sensors'
$LhmUrl = 'https://github.com/LibreHardwareMonitor/LibreHardwareMonitor/releases/download/v0.9.6/LibreHardwareMonitor.zip'
$LhmHash = '086d9f1b5a99e643edc2cfaaac16051685b551e4c5ac0b32a57c58c0e529c001'
$PawnUrl = 'https://github.com/namazso/PawnIO.Setup/releases/download/2.2.0/PawnIO_setup.exe'
$PawnHash = '1f519a22e47187f70a1379a48ca604981c4fcf694f4e65b734aaa74a9fba3032'

# Ask for admin rights by starting again elevated, for the same user
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
    $argList = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Out `"$Out`""
    if ($Uninstall) { $argList += ' -Uninstall' }
    try { Start-Process powershell.exe -Verb RunAs -ArgumentList $argList -Wait } catch { }
    exit
}

function Write-Step($text) { Write-Host "  $text" }

function Get-Checked($url, $hash, $file) {
    Write-Step "Downloading $(Split-Path $url -Leaf)"
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest $url -OutFile $file -UseBasicParsing
    if ((Get-FileHash $file -Algorithm SHA256).Hash -ne $hash) {
        throw "$(Split-Path $file -Leaf) does not match its checksum. Nothing was installed."
    }
}

function Remove-Reader {
    foreach ($name in $TaskName, $OldName) {
        if (Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue) {
            Stop-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue
            Unregister-ScheduledTask -TaskName $name -Confirm:$false
        }
    }
    foreach ($dir in $Folder, (Join-Path $env:ProgramFiles $OldName)) {
        # the task may still be closing the script
        Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" |
            Where-Object { $_.CommandLine -like "*$dir*sensors.ps1*" } |
            ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
        if (Test-Path $dir) { Remove-Item $dir -Recurse -Force }
    }
}

try {
    Write-Host 'FrostedGlass sensors'
    if ($Uninstall) {
        Remove-Reader
        Remove-Item $Out -ErrorAction SilentlyContinue
        Write-Host 'Removed. PawnIO is still installed: remove it in Settings > Apps if you want.'
        exit 0
    }

    $temp = Join-Path ([IO.Path]::GetTempPath()) ('FrostedGlassSensors-' + [guid]::NewGuid())
    New-Item -ItemType Directory $temp | Out-Null
    try {
        # PawnIO driver, unless a recent one is already there
        $pawn = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\PawnIO' -ErrorAction SilentlyContinue
        if (-not $pawn -or [version]$pawn.DisplayVersion -lt [version]'2.0.0') {
            $setup = Join-Path $temp 'PawnIO_setup.exe'
            Get-Checked $PawnUrl $PawnHash $setup
            if ((Get-AuthenticodeSignature $setup).Status -ne 'Valid') {
                throw 'PawnIO_setup.exe is not signed. Nothing was installed.'
            }
            Write-Step 'Installing the PawnIO driver'
            $p = Start-Process $setup -ArgumentList '-install -silent' -Wait -PassThru
            if ($p.ExitCode -notin 0, 3010) { throw "PawnIO setup failed (code $($p.ExitCode))." }
        } else {
            Write-Step "PawnIO $($pawn.DisplayVersion) is already installed"
        }

        # The library, its DLLs and the reader script, in a folder only admins can change
        $zip = Join-Path $temp 'LibreHardwareMonitor.zip'
        Get-Checked $LhmUrl $LhmHash $zip
        Expand-Archive $zip -DestinationPath (Join-Path $temp 'lhm')
        Remove-Reader
        New-Item -ItemType Directory -Force $Folder | Out-Null
        Copy-Item (Join-Path $temp 'lhm\*.dll') $Folder
        Copy-Item (Join-Path $PSScriptRoot 'sensors.ps1') $Folder
        Write-Step "Installed to $Folder"
    } finally {
        Remove-Item $temp -Recurse -Force -ErrorAction SilentlyContinue
    }

    # Start hidden at logon. conhost --headless keeps even the console from flashing up.
    $script = Join-Path $Folder 'sensors.ps1'
    $action = New-ScheduledTaskAction -Execute 'conhost.exe' -WorkingDirectory $Folder -Argument (
        "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$script`" -Out `"$Out`"")
    $user = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    $trigger = New-ScheduledTaskTrigger -AtLogOn -User $user
    $principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Highest
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
        -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1)
    Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Principal $principal `
        -Settings $settings -Description 'Reads CPU and GPU sensors for the FrostedGlass Rainmeter cards.' | Out-Null
    Start-ScheduledTask -TaskName $TaskName
    Write-Host 'Done. The cards show the values within a few seconds.'
} catch {
    Write-Host ''
    Write-Host "Setup stopped: $($_.Exception.Message)" -ForegroundColor Red
}
Start-Sleep -Seconds 4
