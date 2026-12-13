# Frosted Glass

A set of frosted glass widgets for [Rainmeter](https://www.rainmeter.net/), the desktop customization tool for Windows: each card blurs whatever is behind it, like frosted glass. Each card is a separate skin, so you can move, hide or rearrange any of them.

![Frosted Glass preview](screenshots/preview.png)

## What you get

- **Clock:** a large day name, the date and the time at the top center of the screen, with no background. The text turns light or dark to suit your wallpaper and follows a wallpaper slideshow. On busy pictures, like leaves or branches, it switches to a color that stands out, with an outline and a soft shade behind it. The `Round Clock` version brings back the round glass clock with a seconds ring.
- **Welcome:** your user name, the time and the date.
- **Weather:** the current condition with an icon, temperature, humidity, wind and "feels like". Your city is found automatically. Icons switch to night versions after sunset.
- **CPU:** CPU, RAM and swap (page file) usage with used and total GB, CPU cores and threads, RAM type and speed.
- **GPU:** GPU and video memory usage, the GPU name, and the temperature on NVIDIA cards.
- **Apps:** RAM and CPU used by one to three programs: Chrome, VS Code and Docker (WSL) unless you pick others. It can also show the size of Docker Desktop's disk.
- **Storage:** free space on your drives, found automatically.
- **Network:** public IP, upload and download speed. The full version adds the local IP and your internet provider. Click the public IP to hide or show it.

Everything is read from your own PC, so nothing needs to be typed in by hand.

## Install

1. Install [Rainmeter](https://www.rainmeter.net/) 4.5 or newer.
2. Download `Frosted Glass Widgets x.x.x.rmskin` from the [Releases](../../releases) page.
3. Double-click it and press **Install**.

The first time, every card and the clock load. When you install a newer version later, your cards stay as you set them up: the same versions in the same places, with your settings kept. Rainmeter moves the old skin folder to `Skins\@Backup`, so anything you added to it yourself, like the Anurati font, is found there.

The cards line up on the right side of the screen, 16 px from the edge, and the clock sits at the top center. Drag any of them wherever you like. When you drop a card, it lines up with the edges of the other cards, keeps an even 8 px gap next to a nearby card, and keeps 16 px from the screen edges. When you switch a card to a taller or shorter version or turn its graph on or off, the cards under it move to keep the gaps even. Otherwise cards never move on their own. To put the cards back in their column, right-click any card and choose **Custom skin actions > Reset card positions**.

## Card versions

Some cards come in more than one version. Right-click the card, open **Variants** and pick one. The card keeps its place, and **Reset card positions** stacks the column again with even gaps for whatever versions you use.

| Card | Versions |
| --- | --- |
| Clock | `Clock` (default, no plate), `Round Clock`: round glass plate with a seconds ring |
| CPU | `CPU` (default), `CPU sensors`: adds CPU temperature and RAM bus clock |
| GPU | `GPU` (default), `GPU sensors`: adds temperature, hot spot and power for any GPU brand |
| Storage | `Storage 1 drive`, `Storage` (2 drives, default), `Storage all drives` (up to 8) |
| Network | `Network` (default), `Network full`: adds local IP and internet provider |
| Apps | `Apps` (Chrome, default), `Apps 2 apps` (adds VS Code), `Apps 3 apps` (adds Docker) |

The sensors versions need a one-time setup (see below). The default versions need nothing extra.

Every card except Welcome and Weather can show a graph of the last few minutes under its title. Right-click the card and pick **Show/hide graph**, or set it in Settings.inc (see below). The graph has one line for each bar, so the bars hide while it shows. The rest of the card stays the same, and the cards below move down to make room.

| Card | Graph lines |
| --- | --- |
| CPU | CPU, RAM and swap, the same as the bars |
| GPU | GPU load and VRAM, the same as the bars |
| Storage | Used space of each drive shown |
| Network | Download and upload |
| Apps | RAM of each app shown |

## Right-click menu and clicks

Right-click any card and open **Custom skin actions** for quick settings: **Settings…** opens `Settings.inc`, and there are items to switch the clock between 12 and 24 hours, cycle the units (auto, metric, US) and, on the Network card, hide or show the public IP. The changes are saved and every card refreshes.

Clicks: the CPU, GPU and Apps cards open Task Manager, and each drive on the Storage card opens that drive in File Explorer.

The CPU and GPU cards need a few hardware facts (RAM type, cores, VRAM). The CPU card reads them once with PowerShell and saves them in `%TEMP%\FrostedGlass-sysinfo.txt`, and the GPU card reads that file, so PowerShell starts only once.

## Settings

Open `Documents\Rainmeter\Skins\FrostedGlass\@Resources\Settings.inc` in any text editor. Save the file, then right-click a card and choose **Refresh skin**.

| Setting | What it does |
| --- | --- |
| `WeatherLocation` | Weather city, like `London` or `New+York`. Empty means it is found from your IP address. |
| `Units` | Empty uses what your country uses, `m` is metric (°C, km/h), `u` is US (°F, mph). |
| `WeatherLanguage` | Language of the weather condition and city name: `en`, `bn`, `hi`, `ja`, `zh`, `ko`, `de`, `fr`, `es`, `pt`, `it`, `nl`, `ru`, `tr` or `ar`. |
| `Language` | Language of day and month names. Empty is English, `Local` follows Windows, or a code like `bn-BD`, `ja-JP`, `de-DE`. |
| `ClockColor` | Clock text color. Empty picks light or dark text from your wallpaper, and changes it when the wallpaper changes. Or set one, like `255,255,255`. |
| `GraphCPU`, `GraphGPU`, `GraphStorage`, `GraphNetwork`, `GraphApps` | 1 shows a graph of the last few minutes on that card, 0 hides it. Right-click a card > **Show/hide graph** changes it for you. |
| `FreshInstall` | Set by the widgets, leave it alone. The cards keep a copy of your settings in Rainmeter's settings folder (`%APPDATA%\Rainmeter\FrostedGlass-Settings.inc`). A newly installed Settings.inc has `FreshInstall=1`, so the cards copy your values back into it and new settings keep their defaults. |
| `TimeFormat` | `%#I:%M %p` shows 1:05 PM, `%H:%M` shows 13:05. |
| `App1Name`, `App1Label` | First program on the Apps card. Chrome by default. `Name` is the process name without `.exe`. |
| `App2Name`, `App2Label`, `App3Name`, `App3Label` | Second and third programs, shown by the 2 and 3 app versions. VS Code (`Code`) and Docker (`vmmemWSL`) by default. `vmmemWSL` is all of WSL, so other Linux distros count too. Leave one empty to hide its row. |
| `DockerDisk` | Path to Docker Desktop's disk file. Empty: the 3-app version finds it from Docker's own settings, and the other versions hide the line. |
| `HidePublicIP` | `1` hides your public IP and provider on the Network card, for screenshots. Clicking the IP switches it too. |
| `Drive1`, `Drive2` | Empty finds your drives automatically. Write a drive like `E:` to show it first. |
| `FontJapanese`, `FontChinese`, `FontKorean`, `FontIndic`, `FontThai`, `FontOther` | Fonts for text Comfortaa can't show (see below). |
| `FallbackWeight` | Weight of those fonts. 300 is light, close to Comfortaa's thin look. |

Colors and text sizes live in `@Resources\Card.inc` for the cards and in `Clock\Clock.ini` for the clock.

## Other languages

Comfortaa covers Latin, Greek and Cyrillic letters. When a city, weather condition, day name or ISP name uses another script, that card switches to a font that comes with Windows: Yu Gothic UI for Japanese, Microsoft YaHei UI for Chinese, Malgun Gothic for Korean, Nirmala UI for Bengali, Hindi and other Indian scripts, Leelawadee UI for Thai, and Segoe UI for the rest. If you install a rounded font for your language, such as M PLUS Rounded 1c, put its name in the matching `Font...` setting.

The clock's day name uses Bruno Ace (or Anurati), which only have English letters, so the clock uses the same fallback fonts for day names in other languages.

## Live blur

Each card has a real frosted blur of whatever is behind it, like macOS, with rounded corners. No plugin is needed: `@Resources\blur.ps1` starts a small background helper that turns on Windows' own blur for the cards, asks Windows 11 to round the card corners (so the blur is rounded too), and keeps them that way. On Windows 10 the blur works but the corners stay square. Only one copy runs, and it stops when Rainmeter closes.

The blur needs **Settings > Personalization > Colors > Transparency effects** to be on. When it's off, the cards switch to a darker frosted glass on their own, so text stays readable.

## Sensors versions of the CPU and GPU cards (optional)

Windows doesn't share CPU temperature or GPU power with other programs, so the `CPU sensors` and `GPU sensors` versions get them from a small reader that runs hidden in the background. It uses [LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor)'s open-source library and has no window, no tray icon and no network port.

Set it up once: right-click either card and pick **Set up sensors…**, then allow the admin prompt. Reading the CPU needs admin rights, so the setup:

1. Downloads LibreHardwareMonitor and [PawnIO](https://github.com/namazso/PawnIO), the signed driver it uses to read the CPU, and checks both against fixed checksums.
2. Installs PawnIO, and copies the library and `@Resources\sensors.ps1` to `C:\Program Files\Frosted Glass Sensors`, where only an admin can change them.
3. Adds a task called **Frosted Glass Sensors** that starts the reader at logon, and starts it now.

The reader writes the values to `%APPDATA%\Rainmeter\FrostedGlass-Sensors.txt` every 2 seconds, and the cards read that file. A value your PC doesn't have shows `--` (a GT 1030, for one, reports no power). The RAM bus clock is half the RAM speed Windows reports, so it needs no setup.

To remove it, run `@Resources\sensors-setup.ps1 -Uninstall`. That removes the task and the folder. PawnIO stays, as other programs may use it: remove it in **Settings > Apps** if you want.

The default GPU card reads the temperature of NVIDIA cards straight from the NVIDIA driver, with no setup.

## Day name font

The clock's day name uses [Bruno Ace](https://fonts.google.com/specimen/Bruno+Ace), which comes with the widgets. If you prefer the [Anurati](https://befonts.com/anurati-font.html) font by Emmeran Richard, download it yourself (free for personal use; its license doesn't allow sharing it, so it isn't included), put `Anurati.otf` in `@Resources\Fonts` and refresh the clock. The clock then uses Anurati instead. A new install replaces the skin folder, so copy the font back after each update.

## Tests

```powershell
.\tests\check.ps1
```

This checks file encodings, line endings, that every variable a skin uses is defined, that every setting is in this README, and that nothing personal ended up in the files. For every card and each of its versions (`tests\cards.ps1`) it checks the right-click menu, that every measure and meter it names exists, that the window and the glass are the same height, that the graph has a line and a color for each bar and hides the bars, that the rows move down under the graph, that the README lists the version and that the layout starts with the default one. It checks that your settings come back after a new install (`tests\keep.ps1`). It also runs the Lua unit tests in `tests\` (weather data and icons, Apps and Storage card layout, sensor values, card snapping, right-click settings, the hardware info cache) when [LuaJIT](https://luajit.org/) or Lua 5.1 is installed. To run only those: `luajit tests/run.lua`. GitHub Actions runs the same checks on every push (`.github/workflows/tests.yml`).

## Building the .rmskin

```powershell
.\build.ps1 -Version 1.0.0
```

The file is written to `dist\`.

To publish a release, push a tag with the version:

```powershell
git tag v1.0.0
git push origin v1.0.0
```

GitHub Actions (`.github/workflows/release.yml`) runs the checks, builds `Frosted Glass Widgets 1.0.0.rmskin` and attaches it to a new release on the Releases page.

## Credits

- [Comfortaa](https://github.com/alexeiva/comfortaa) font by Johan Aakerlund, under the SIL Open Font License (see `@Resources\Fonts\Comfortaa-OFL.txt`)
- [Bruno Ace](https://github.com/googlefonts/Bruno-ace) font by The Bruno Ace Project Authors, under the SIL Open Font License (see `@Resources\Fonts\BrunoAce-OFL.txt`)
- Weather data and city search from [Open-Meteo](https://open-meteo.com) (CC BY 4.0)
- Public IP and provider from [ipinfo.io](https://ipinfo.io)
- Weather icons were drawn for this project

## License

MIT, see [LICENSE](LICENSE). The Comfortaa and Bruno Ace fonts keep their own licenses.
