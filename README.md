# PC Cleaner by Temp

A free, open-source cleaner and gaming tweak tool for Windows 10 and 11, in one file.
It frees up space, applies the tweaks that really help, and shows you every change before it makes it.

**[Download the latest version](../../releases/latest)** (the `.zip` under Assets), extract it, and double-click `PC Cleaner.bat`.

## What it does

| Menu | What it does |
|---|---|
| **1 PC Cleanup** | Temp files, browser, Discord, Steam and launcher caches, crash dumps, Windows Update leftovers and old driver installer files. It shows what it found and asks before deleting. Fortnite auto-saved replays, the Recycle Bin and the deep Windows Update cleanup are each asked about separately. |
| **2 Shader Cleanup** | Removes GPU shader cache files (NVIDIA, AMD, Intel) that no game has used for 30+ days. Games you play keep theirs, so they load the same. |
| **3 Speed Tweaks** | A PC check first (RAM speed and XMP / EXPO, single RAM stick, monitor stuck at 60 Hz, old graphics driver, page file, almost-full C: drive), then tweaks you tick one by one. Shows "now -> after" for each and saves the old settings, so **R** reverts everything. |
| **4 Startup Apps** | Turn apps on or off at Windows startup: the same switch as Task Manager > Startup apps. Nothing is uninstalled. |
| **5 Remove Bloatware** | Lists the preinstalled apps it finds (Candy Crush, News, Weather, Solitaire, Clipchamp...). Only the ones you tick are removed, and **R** restores them. |
| **6 Tips** | What to run, and when. |

### The speed tweaks

| Tweak | Change |
|---|---|
| Power plan | High performance (not offered on laptops, or on X3D CPUs with two core chiplets) |
| Game Mode | On |
| Xbox background recording | Off |
| Mouse acceleration | Off ("Enhance pointer precision") |
| Sticky Keys, Filter Keys, Toggle Keys popups | Off (pressing Shift 5 times in a game no longer opens a popup) |
| Windows telemetry | The "Connected User Experiences and Telemetry" service off |
| GPU scheduling (HAGS) | On, only for graphics cards that support it |
| Animations and transparency | Off, ticked by default only on slower PCs |
| Page file | Back to "automatic" if it was turned off |

No "FPS boost" registry myths: only tweaks that really do something.

## Safe by design

- **Nothing changes until you say yes.** Every screen shows what it found or what it will change first.
- **It never touches your files:** Desktop, Documents, Downloads, Pictures, Videos, game saves, passwords, logins, browser history and bookmarks, Spotify songs.
- **Caches of open apps are skipped**, so close your browser, Discord, Steam and games first.
- **Everything can be undone:** Speed Tweaks > **R** restores the saved settings, Remove Bloatware > **R** reinstalls removed apps.
- **Some apps are never removed:** the Microsoft Store, Xbox apps (games need them), Photos, Paint, Notepad, Calculator, Media Player, Snipping Tool, Terminal and Windows Security.
- **Drivers, Windows Security and game anti-cheat** (Vanguard, FACEIT, EasyAntiCheat, BattlEye) are marked "keep on" in Startup Apps.
- **It's one plain text file.** Open `PC Cleaner.bat` in Notepad to read every line it runs.

## How to use

1. [Download the zip](../../releases/latest) and extract it anywhere (your Desktop is fine).
2. Double-click `PC Cleaner.bat` and click **Yes** when Windows asks for admin rights.
3. Press a number in the menu.

**"Windows protected your PC"?** Windows shows this for any script downloaded from the internet. Click **More info** > **Run anyway**. Some antivirus programs also flag scripts that ask for admin rights. Everything it runs is readable in this repository.

### When to run it

- **PC Cleanup:** once a month.
- **Shader Cleanup:** every 3 months, or after a big graphics driver update.
- **Speed Tweaks and Bloatware:** once, and again after a big Windows update.

The menu reminds you when it's time.

## Where it keeps its data

`%LOCALAPPDATA%\PC Cleaner by Temp\`: when each cleanup last ran (`state.json`), the settings saved before tweaking (`tweaks-backup.json`), and the apps you removed (`removed-apps.json`). Delete that folder to reset it.

## Requirements

Windows 10 or 11, admin rights. It uses the PowerShell that comes with Windows, so there's nothing to install.

## License

[MIT](LICENSE): free to use, change and share. Made by Temp.
