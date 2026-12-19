# PC Cleaner by Temp

A free, open-source cleaner and gaming tweak tool for Windows 10 and 11, in one file.
It frees up space, applies the tweaks that really help, and shows you every change before it makes it.

**[Download the latest version](../../releases/latest)** (the `.zip` under Assets), extract it, and double-click `PC Cleaner.bat`.

## What it does

| Menu | What it does |
|---|---|
| **1 PC Cleanup** | Temp files, browser, Discord, Steam and launcher caches, crash dumps, Windows Update leftovers and old driver installer files. It shows what it found and asks before deleting. Files from the last 24 hours in temp and installer folders are kept, at every folder depth. Apps that are open keep their caches: press **C** to let it close them first. Fortnite auto-saved replays, the Recycle Bin and the deep Windows Update cleanup are each asked about separately. |
| **2 Shader Cleanup** | Removes GPU shader cache files (NVIDIA, AMD, Intel) your games stopped using: every file a game opened in the last 30 days stays. If Windows does not record when files are opened (NTFS last-access tracking is off), it goes by when each file last changed instead, with a safer 90-day limit. |
| **3 Speed Tweaks** | A PC check first (RAM speed and XMP / EXPO, single RAM stick, monitor stuck at 60 Hz, old graphics driver, days since the last restart, drive health, page file, almost-full C: drive), then tweaks you tick one by one. Shows "now -> after" for each, offers a System Restore point, and saves the old settings, so **R** reverts everything. **G** opens the GPU guide, **D** saves a PC report. |
| **4 Startup Apps** | Turn apps on or off at Windows startup: the same switch as Task Manager > Startup apps. Nothing is uninstalled. |
| **5 Remove Bloatware** | Lists the preinstalled apps it finds (Candy Crush, News, Weather, Solitaire, Clipchamp...). Only the ones you tick are removed, and **R** restores them. |
| **6 Tips** | What to run and when. **U** lists app updates with winget (it only lists them, nothing is installed). |

Long lists (Startup Apps, Bloatware) come in pages: use the **Left / Right** arrow keys.

### The speed tweaks

| Tweak | Change |
|---|---|
| Power plan | High performance. Not ticked by default: it keeps the CPU awake, so it runs warmer and uses more power at idle, and on most modern desktops Balanced with Power mode "Best performance" games just as well. Not offered on laptops, or on X3D CPUs with two core chiplets. |
| Game Mode | On |
| Xbox background recording | Off |
| Mouse acceleration | Off ("Enhance pointer precision") |
| Sticky Keys, Filter Keys, Toggle Keys popups | Off (pressing Shift 5 times in a game no longer opens a popup) |
| Windows telemetry | The "Connected User Experiences and Telemetry" service off. Less background activity, not more FPS. Feedback Hub and Windows Insider builds may not work until you revert it. |
| GPU scheduling (HAGS) | On, only for graphics cards that support it (ticked for RTX 40 and 50: DLSS Frame Generation needs it) |
| Optimizations for windowed games | On (Windows 11): lower latency in windowed and borderless games. Only this setting changes: the other DirectX settings stored with it (Auto HDR, variable refresh rate) are kept. |
| Animations and transparency | Off, ticked by default only on slower PCs |
| Page file | Back to "automatic" if it was turned off |

No "FPS boost" registry myths and no hidden driver settings: only tweaks that really do something.

### GPU guide (Speed Tweaks > G)

It detects your graphics card and shows the driver settings worth changing for it, with what each one does and what it costs. Press **1-5** to see the other cards: GeForce GTX, GeForce RTX 20 / 30, GeForce RTX 40 / 50, AMD Radeon, Intel. The guide changes nothing itself: the settings live in the NVIDIA App, AMD Software: Adrenalin Edition or Intel Graphics Software, and **O** opens that app (**W** opens Windows graphics settings). Checked December 2026: drivers change, so if a setting moved, search for its name.

### PC report (Speed Tweaks > D)

Saves `PC-Cleaner-Report.txt` to your Desktop: Windows version and days since the last restart, CPU, RAM speed and sticks, graphics card and driver, displays and refresh rates, drive space and health, power plan, the tweaks applied, and the PC check. Handy to paste when you ask for help on Discord or Reddit. It has no names, accounts, passwords or files in it.

## Safe by design

- **Nothing changes until you say yes.** Every screen shows what it found or what it will change first.
- **It never touches your files:** Desktop, Documents, Downloads, Pictures, Videos, game saves, passwords, logins, browser history and bookmarks, Spotify songs.
- **Open apps are only closed if you say so.** PC Cleanup lists them, warns about unsaved work, downloads and Discord calls, asks separately when a game is running, asks the apps to close normally, and only forces the ones still running in the tray if you say yes again. Windows itself, game anti-cheat and the window PC Cleaner runs in are never closed, and only apps on your own desktop are touched.
- **Everything can be undone:** Speed Tweaks > **R** restores the saved settings (plus an optional System Restore point), Remove Bloatware > **R** reinstalls removed apps.
- **Some apps are never removed:** the Microsoft Store, Xbox apps (games need them), Photos, Paint, Notepad, Calculator, Media Player, Snipping Tool, Terminal and Windows Security.
- **Drivers, Windows Security and game anti-cheat** (Vanguard, FACEIT, EasyAntiCheat, BattlEye) are marked "keep on" in Startup Apps.
- **It's one plain text file.** Open `PC Cleaner.bat` in Notepad to read every line it runs.

## How to use

1. [Download the zip](../../releases/latest) and extract it anywhere (your Desktop is fine).
2. Double-click `PC Cleaner.bat` and click **Yes** when Windows asks for admin rights.
3. Press a number in the menu.

**"Windows protected your PC", or an antivirus warning?** SmartScreen warns about any new file from the internet that few people have run yet. Some antivirus programs also flag any script that asks for admin rights and starts PowerShell with `-ExecutionPolicy Bypass`. That is how a one-file tool runs its PowerShell part without changing your PC's script settings, but malware uses the same tricks, so scanners play it safe. Click **More info** > **Run anyway**, or open the file in Notepad first and read it: every line is in this repository.

### When to run it

- **PC Cleanup:** once a month.
- **Shader Cleanup:** every 3 months, or after a big graphics driver update.
- **Speed Tweaks and Bloatware:** once, and again after a big Windows update.
- **Restart your PC** about once a week. Use Restart, not Shut down: with Fast Startup on (the Windows default), Shut down does not fully reset Windows.

The menu reminds you when it's time.

## Where it keeps its data

`%LOCALAPPDATA%\PC Cleaner by Temp\`: when each cleanup last ran (`state.json`), the settings saved before tweaking (`tweaks-backup.json`), and the apps you removed (`removed-apps.json`). Delete that folder to reset it. The PC report is only written when you press **D**, to your Desktop.

## Requirements

Windows 10 or 11, admin rights. It uses the PowerShell that comes with Windows, so there's nothing to install. "Optimizations for windowed games" needs Windows 11, and the app update check needs winget (App Installer, built into Windows 11 and recent Windows 10).

## Making a release

1. Raise `$script:Version` in `PC Cleaner.bat` and add a `## vX.Y` section to `CHANGELOG.md`: it becomes the release notes.
2. Keep Windows line endings (CRLF) in `PC Cleaner.bat` and `READ ME.txt`. A `.bat` with Unix (LF) line endings can break when cmd.exe runs it. `.gitattributes` stores both files exactly as they are (`-text`); `git ls-files --eol` should show `i/crlf` for both.
3. Keep `PC Cleaner.bat` ASCII only (the box lines are built from character codes), so it reads the same on every Windows language.
4. Push to `main`: the workflow builds the zip and publishes the release.

## License

[MIT](LICENSE): free to use, change and share. Made by Temp.
