<div align="center">

# Frosted Glass

[![tests](https://github.com/itsasifme/rainmeter-frosted-glass-widgets/actions/workflows/tests.yml/badge.svg)](https://github.com/itsasifme/rainmeter-frosted-glass-widgets/actions/workflows/tests.yml)
[![release](https://img.shields.io/github/v/release/itsasifme/rainmeter-frosted-glass-widgets)](../../releases/latest)
[![Rainmeter](https://img.shields.io/badge/Rainmeter-4.5%2B-1e90ff)](https://www.rainmeter.net/)
[![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-0078d4)](#live-blur)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

Frosted glass widgets for [Rainmeter](https://www.rainmeter.net/) on Windows.<br>
Each card blurs whatever is behind it and is a separate skin, so you can move, hide or rearrange any of them.

![Frosted Glass preview: the cards with bars, then with graphs on the CPU and Network cards](screenshots/preview.gif)

</div>

## What you get

- **Clock:** a large day name, the date and the time at the top center, with no background. The text turns light or dark to suit your wallpaper (slideshows too), and on busy pictures it switches to a color that stands out, with an outline and a soft shade.
- **Welcome:** your user name, the time and the date.
- **Weather:** condition with an icon, temperature, humidity, wind and "feels like". Your city is found automatically, and icons switch to night versions after sunset.
- **CPU:** CPU, RAM and swap usage with used and total GB, cores and threads, RAM type and speed.
- **GPU:** GPU and video memory usage, the GPU name, and the temperature on NVIDIA cards.
- **Apps:** RAM and CPU of up to three programs (Chrome, VS Code and Docker by default). It can also show the size of Docker Desktop's disk.
- **Storage:** free space on your drives, found automatically. Click a drive to open it.
- **Network:** public IP, upload and download speed. Click the public IP to hide or show it.

Everything is read from your own PC, so there is nothing to type in.

## Install

1. Install [Rainmeter](https://www.rainmeter.net/) 4.5 or newer.
2. Download `FrostedGlass-Widgets-x.x.x.rmskin` from [Releases](../../releases) and double-click it.
3. Press **Install**.

The first install loads every card and the clock. Later updates keep your cards as they are (same versions, same places) and keep your settings. Rainmeter moves the old skin folder to `Skins\@Backup`, so anything you added yourself, like the Anurati font, is there.

**Moving cards:** the cards start in a column on the right, 16 px from the edge. Drag them anywhere. A dropped card lines up with nearby cards, keeps an even 8 px gap and stays 16 px from the screen edges. When a card gets taller or shorter (a new version, or its graph turned on or off), the cards under it move to keep the gaps. Otherwise nothing moves on its own. Right-click a card > **Custom skin actions > Reset card positions** puts them back in a column.

## Card versions

Right-click a card > **Variants** to switch. The card keeps its place.

| Card | Versions |
| --- | --- |
| Clock | `Clock` (default, no plate), `Round Clock` (round glass plate with a seconds ring) |
| CPU | `CPU` (default), `CPU sensors` (adds CPU temperature and RAM bus clock) |
| GPU | `GPU` (default), `GPU sensors` (adds temperature, hot spot and power for any GPU brand) |
| Storage | `Storage 1 drive`, `Storage` (2 drives, default), `Storage all drives` (up to 8) |
| Network | `Network` (default), `Network full` (adds local IP and internet provider) |
| Apps | `Apps` (Chrome, default), `Apps 2 apps` (adds VS Code), `Apps 3 apps` (adds Docker) |

The sensors versions need a [one-time setup](#sensors-versions-optional). The rest need nothing extra.

**Graphs:** every card except Welcome and Weather can show a graph of the last few minutes in place of its bars. Right-click > **Show/hide graph**. The graph has one line per bar: CPU/RAM/swap, GPU/VRAM, used space per drive, download/upload, and RAM per app.

## Right-click menu and clicks

**Custom skin actions** has **Settings…** (opens `Settings.inc`), 12/24-hour clock, units (auto, metric, US) and, on the Network card, hide/show public IP. Changes are saved and every card refreshes.

The CPU, GPU and Apps cards open Task Manager on click.

## Settings

Edit `Documents\Rainmeter\Skins\FrostedGlass\@Resources\Settings.inc`, save, then right-click a card > **Refresh skin**.

| Setting | What it does |
| --- | --- |
| `WeatherLocation` | Weather city, like `London` or `New+York`. Empty finds it from your IP. |
| `Units` | Empty follows your country, `m` is metric (°C, km/h), `u` is US (°F, mph). |
| `WeatherLanguage` | Weather text language: `en`, `bn`, `hi`, `ja`, `zh`, `ko`, `de`, `fr`, `es`, `pt`, `it`, `nl`, `ru`, `tr` or `ar`. |
| `Language` | Day and month names. Empty is English, `Local` follows Windows, or a code like `bn-BD`. |
| `TimeFormat` | `%#I:%M %p` shows 1:05 PM (default), `%H:%M` shows 13:05. |
| `ClockColor` | Empty picks light or dark text from your wallpaper. Or set one, like `255,255,255`. |
| `GraphCPU`, `GraphGPU`, `GraphStorage`, `GraphNetwork`, `GraphApps` | 1 shows the graph on that card, 0 hides it. |
| `App1Name`, `App1Label` | First program on the Apps card (Chrome). `Name` is the process name without `.exe`. |
| `App2Name`, `App2Label`, `App3Name`, `App3Label` | Second and third programs: VS Code (`Code`) and Docker (`vmmemWSL`, which counts all of WSL). Empty hides the row. |
| `DockerDisk` | Path to Docker Desktop's disk. Empty finds it from Docker's settings. |
| `HidePublicIP` | `1` hides your public IP and provider, for screenshots. |
| `Drive1`, `Drive2` | Empty finds your drives. Write one like `E:` to show it first. |
| `FontJapanese`, `FontChinese`, `FontKorean`, `FontIndic`, `FontThai`, `FontOther` | Fonts for scripts Comfortaa can't show (see below). |
| `FallbackWeight` | Weight of those fonts. 300 is close to Comfortaa's thin look. |
| `FreshInstall` | Used by the widgets, leave it alone. Your settings are copied to `%APPDATA%\Rainmeter\FrostedGlass-Settings.inc`, and a new install (`FreshInstall=1`) copies them back. |

Colors and text sizes are in `@Resources\Card.inc` (cards) and `Clock\Clock.ini` (clock).

## Other languages

Comfortaa covers Latin, Greek and Cyrillic. For other scripts the cards switch to a Windows font: Yu Gothic UI (Japanese), Microsoft YaHei UI (Chinese), Malgun Gothic (Korean), Nirmala UI (Indian scripts), Leelawadee UI (Thai) and Segoe UI for the rest. The clock's day name does the same, since its font only has English letters. To use a rounded font such as M PLUS Rounded 1c, put its name in the matching `Font...` setting.

## Live blur

The blur is Windows' own, so no plugin is needed. `@Resources\blur.ps1` runs a small hidden helper that turns it on for each card and, on Windows 11, rounds the corners (Windows 10 keeps square corners). Only one copy runs, and it stops when Rainmeter closes.

It needs **Settings > Personalization > Colors > Transparency effects** on. When it's off, the cards switch to a darker glass so text stays readable.

## Sensors versions (optional)

Windows doesn't share CPU temperature or GPU power, so `CPU sensors` and `GPU sensors` read them from a hidden background reader built on [LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor)'s library. It has no window, no tray icon and no network port.

Right-click either card > **Set up sensors…** and allow the admin prompt. The setup:

1. Downloads LibreHardwareMonitor and [PawnIO](https://github.com/namazso/PawnIO) (the signed driver it uses to read the CPU) and checks both against fixed checksums.
2. Installs PawnIO and copies the library and `@Resources\sensors.ps1` to `C:\Program Files\Frosted Glass Sensors`, where only an admin can change them.
3. Adds a **Frosted Glass Sensors** task that starts the reader at logon, and starts it now.

The reader writes `%APPDATA%\Rainmeter\FrostedGlass-Sensors.txt` every 2 seconds. A value your PC doesn't report shows `--`. The RAM bus clock is half the RAM speed, so it needs no setup. To remove the reader, run `@Resources\sensors-setup.ps1 -Uninstall` (PawnIO stays, as other programs may use it).

The default GPU card reads NVIDIA temperatures from the driver, with no setup.

## Day name font

The clock's day name uses [Bruno Ace](https://fonts.google.com/specimen/Bruno+Ace), which is included. To use [Anurati](https://befonts.com/anurati-font.html) by Emmeran Richard instead, download it yourself (its license doesn't allow sharing it), put `Anurati.otf` in `@Resources\Fonts` and refresh the clock. Copy it back after each update.

## Development

```powershell
.\tests\check.ps1           # all checks and tests
luajit tests/run.lua        # only the Lua unit tests
.\build.ps1 -Version 1.0.0  # writes dist\FrostedGlass-Widgets-1.0.0.rmskin
```

`check.ps1` checks file encodings and line endings, that every variable is defined, that every setting and card version is in this README, and that nothing personal is in the files. For every card version (`tests\cards.ps1`) it checks the menu, measures, meters, window size, graph and layout. It also checks that your settings come back after an install (`tests\keep.ps1`) and runs the Lua tests when [LuaJIT](https://luajit.org/) or Lua 5.1 is installed. GitHub Actions runs it on every push.

To publish a release, push a version tag. GitHub Actions (`release.yml`) runs the checks, builds the `.rmskin` and attaches it to a new release. The description comes from `.github\release-template.md`, with a "What's new" list made from the Feature, Add, Update, Fix and Remove commits since the last tag (`.github\release-notes.ps1`):

```powershell
git tag v1.0.0
git push origin v1.0.0
```

The CPU card saves hardware facts (RAM type, cores, VRAM) once in `%TEMP%\FrostedGlass-sysinfo.txt` and the GPU card reads that file, so PowerShell starts only once.

## Credits

- [Comfortaa](https://github.com/alexeiva/comfortaa) by Johan Aakerlund and [Bruno Ace](https://github.com/googlefonts/Bruno-ace) by The Bruno Ace Project Authors, both under the SIL Open Font License (see `@Resources\Fonts`)
- Weather and city search from [Open-Meteo](https://open-meteo.com) (CC BY 4.0)
- Public IP and provider from [ipinfo.io](https://ipinfo.io)
- Weather icons drawn for this project

## License

MIT, see [LICENSE](LICENSE). The fonts keep their own licenses.
