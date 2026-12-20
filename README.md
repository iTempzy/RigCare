# RigCare by Temp

A free PC care tool for Windows 10 and 11, in one file: it cleans, tunes, checks and repairs.
It frees up space, applies the tweaks that really help, and shows you every change before it makes it. Up to v1.2 it was called PC Cleaner.

**[Download the latest version](../../releases/latest)** (the `.zip` under Assets), extract it, and double-click `RigCare.bat`.

## What it does

| Menu | What it does |
|---|---|
| **Q Quick Boost** | Not sure where to start? It does the safe basics in one go: PC Cleanup, old shader files and the tweaks Speed Tweaks recommends for your PC. It shows the whole list first and asks once. It leaves out the things that are your call (Recycle Bin, Fortnite replays, the deep Windows Update cleanup, the telemetry and power plan tweaks, startup apps and bloatware). |
| **1 PC Cleanup** | Temp files, browser, Discord, Steam and launcher caches, crash dumps, Windows Update leftovers and old driver installer files. It shows what it found and asks before deleting. Files from the last 24 hours in temp and installer folders are kept, at every folder depth. Apps that are open keep their caches: press **C** to let it close them first. Fortnite auto-saved replays, the Recycle Bin and the deep Windows Update cleanup are each asked about separately. **H** runs the Windows health scan: Windows' own repair tools, DISM and then `sfc /scannow`, check the Windows system files and replace the damaged ones (about 5-15 minutes each). Your files, apps and settings are not touched. It then says in plain words what they found and asks: restart now or later. |
| **2 Shader Cleanup** | Removes GPU shader cache files (NVIDIA, AMD, Intel) your games stopped using: every file a game opened in the last 30 days stays. If Windows does not record when files are opened (NTFS last-access tracking is off), it goes by when each file last changed instead, with a safer 90-day limit. |
| **3 Speed Tweaks** | A PC check first (RAM speed and XMP / EXPO, single RAM stick, monitor stuck at 60 Hz, old graphics driver, days since the last restart, drive health, page file, almost-full C: drive), then tweaks you tick one by one. Shows "now -> after" for each, offers a System Restore point, and saves the old settings, so **R** reverts everything. **G** opens the GPU guide, **D** saves a PC report. |
| **4 Startup Apps** | Turn apps on or off at Windows startup: the same switch as Task Manager > Startup apps. Nothing is uninstalled. |
| **5 Remove Bloatware** | Lists the preinstalled apps it finds (Candy Crush, News, Weather, Solitaire, Clipchamp...). Only the ones you tick are removed, and **R** restores them. |
| **6 Game Check** | For when games run badly. It only looks, and changes nothing unless you ask. **What is slowing me down:** the apps using the most CPU, RAM and graphics card right now, with a number key to close one (it asks first). **Internet check:** Wi-Fi or cable, Wi-Fi signal, and ping, jitter and lost packets to your router and to the internet, with a plain verdict (for example "Wi-Fi is the problem"). **Game files check:** whether Visual C++ 2015-2026, the older Visual C++ 2008-2013 and all 91 files per architecture (182 total on 64-bit Windows) of the older DirectX runtime (June 2010) are installed. **F** installs the missing Visual C++ versions from Microsoft with winget: it shows the list and asks first. For DirectX it opens Microsoft's own download page. **DNS:** which DNS your connection uses, and how fast your router, Cloudflare, Google and Quad9 answer from your PC. **F** flushes the DNS cache. **1-4** switches DNS (it asks first), then checks that sites still load: if they do not, it puts the old setting back by itself. A DNS you had set yourself is saved first, and **O** puts it back. DNS only finds servers: it can make sites and launchers start a bit sooner, but it does not change your ping in a match. |
| **7 Tips** | What to run and when. **U** lists app updates with winget (it only lists them, nothing is installed). |

Not sure what something does? Press **?** (or F1) on the Quick Boost, PC Cleanup, Speed Tweaks, Startup Apps and Bloatware screens, in Game Check's app list and DNS, and before the health scan: each item gets a few plain lines on what it does, what you will notice and the downside. After each job, a "What this means for you" note says honestly what to expect. Freeing space or turning on Game Mode does not raise FPS by itself, and it says so.

Long lists (Startup Apps, Bloatware) come in pages: use the **Left / Right** arrow keys. Number keys work without Shift on AZERTY keyboards.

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

Saves `RigCare-Report.txt` to your Desktop: Windows version and days since the last restart, CPU, RAM speed and sticks, graphics card and driver, displays and refresh rates, drive space and health, power plan, the tweaks applied, and the PC check. Handy to paste when you ask for help on Discord or Reddit. It has no names, accounts, passwords or files in it.

## Safe by design

- **Nothing changes until you say yes.** Every screen shows what it found or what it will change first.
- **It never touches your files:** Desktop, Documents, Downloads, Pictures, Videos, game saves, passwords, logins, browser history and bookmarks, Spotify songs.
- **Open apps are only closed if you say so.** PC Cleanup lists them, warns about unsaved work, downloads and Discord calls, asks separately when a game is running, asks the apps to close normally, and only forces the ones still running in the tray if you say yes again. Windows itself, game anti-cheat and the window RigCare runs in are never closed, and only apps on your own desktop are touched. Game Check works the same way, and never offers to close a part of Windows or an app that protects itself (like a game with anti-cheat).
- **It installs nothing by itself.** The only thing it can install is missing Visual C++ (Game Check > Game files > **F**): straight from Microsoft through winget, the app installer built into Windows, and only after it shows you the list and you say yes. For everything else it opens Microsoft's own pages; you decide what to download there.
- **Everything can be undone:** Speed Tweaks > **R** restores the saved settings (plus an optional System Restore point), Remove Bloatware > **R** reinstalls removed apps, and in DNS **1** goes back to Automatic (or **O** to the DNS you had set yourself).
- **It never restarts your PC by itself.** After the health scan it asks: restart now or later. Restart now counts down 30 seconds first, and **A** cancels it.
- **Some apps are never removed:** the Microsoft Store, Xbox apps (games need them), Photos, Paint, Notepad, Calculator, Media Player, Snipping Tool, Terminal and Windows Security.
- **Drivers, Windows Security and game anti-cheat** (Vanguard, FACEIT, EasyAntiCheat, BattlEye) are marked "keep on" in Startup Apps.
- **It's one plain text file.** Open `RigCare.bat` in Notepad to read every line it runs.

## How to use

1. [Download the zip](../../releases/latest) and extract it anywhere (your Desktop is fine).
2. Double-click `RigCare.bat` and click **Yes** when Windows asks for admin rights.
3. Press a key in the menu. Not sure? Press **Q** for Quick Boost.

**"Windows protected your PC", or an antivirus warning?** SmartScreen warns about any new file from the internet that few people have run yet. Some antivirus programs also flag any script that asks for admin rights and starts PowerShell with `-ExecutionPolicy Bypass`. That is how a one-file tool runs its PowerShell part without changing your PC's script settings, but malware uses the same tricks, so scanners play it safe. Click **More info** > **Run anyway**, or open the file in Notepad first and read it: every line is in this repository.

### When to run it

- **Quick Boost:** once a month. It covers PC Cleanup, Shader Cleanup and the recommended tweaks.
- **Game Check:** when a game stutters, lags or will not start.
- **Health scan (PC Cleanup > H):** when Windows crashes, freezes, shows errors or an update keeps failing. A PC that works fine does not need it.
- **PC Cleanup:** once a month.
- **Shader Cleanup:** every 3 months, or after a big graphics driver update.
- **Speed Tweaks and Bloatware:** once, and again after a big Windows update.
- **Restart your PC** about once a week. Use Restart, not Shut down: with Fast Startup on (the Windows default), Shut down does not fully reset Windows.

The menu reminds you when it's time.

## Where it keeps its data

`%LOCALAPPDATA%\RigCare by Temp\`: when each cleanup and the health scan last ran, the newest version number it saw, and the DNS you had set yourself before switching, so **O** can put it back (`state.json`), the settings saved before tweaking (`tweaks-backup.json`), and the apps you removed (`removed-apps.json`). Up to v1.2 (when it was called PC Cleaner) the folder was `PC Cleaner by Temp`: v1.3 renames it on its first start, so your saved settings and undo backups come along. Delete that folder to reset it. The PC report is only written when you press **D**, to your Desktop.

## What it sends over the internet

- **Update check:** once a day, when the menu opens, it asks GitHub for the version number of the latest release. If there is a newer one, the menu shows it and **U** opens the download page. Nothing is downloaded or installed by itself, and nothing about you or your PC is sent. Without internet it just skips the check.
- **Internet check (Game Check > 2):** only when you start it, it pings your router and Cloudflare's 1.1.1.1 (Google's 8.8.8.8 if that does not answer; on an IPv6-only network, their IPv6 addresses). A ping carries no data about you.
- **DNS (Game Check > 4):** only when you open it or press **T**, it asks your router, Cloudflare (1.1.1.1), Google (8.8.8.8) and Quad9 (9.9.9.9) for the address of three well-known sites (www.microsoft.com, www.wikipedia.org, store.steampowered.com) and times the answers. After a switch it looks up a site to check that names still work.
- **Health scan (PC Cleanup > H):** DISM may download good copies of damaged Windows files from Windows Update, Microsoft's own servers.
- **Fix Visual C++ (Game Check > 3 > F):** only when you say yes, winget downloads the missing Visual C++ packages from Microsoft's servers and installs them.
- **App update check (Tips > U):** only when you press it, winget asks its own source for app updates.

RigCare itself sends nothing else. (Pages and apps it opens for you, like your browser or the NVIDIA App, work as they always do.)

## Requirements

Windows 10 or 11, admin rights. It uses the PowerShell that comes with Windows, so there's nothing to install. "Optimizations for windowed games" needs Windows 11, and the app update check and the Visual C++ fix need winget (App Installer, built into Windows 11 and recent Windows 10). The update check, the internet check, the DNS test and the Visual C++ fix need an internet connection, and DISM in the health scan uses it to download repair files; everything else works offline.

## Making a release

1. Raise `$script:Version` in `RigCare.bat` and add a `## vX.Y` section to `CHANGELOG.md`: it becomes the release notes.
2. Keep Windows line endings (CRLF) in `RigCare.bat` and `READ ME.txt`. A `.bat` with Unix (LF) line endings can break when cmd.exe runs it. `.gitattributes` makes Git check out every `.bat` with CRLF (`text eol=crlf`: inside the repository Git stores it with LF) and keeps `READ ME.txt` exactly as it is (`-text`). `git ls-files --eol` should show `w/crlf` for both.
3. Keep `RigCare.bat` ASCII only (the box lines are built from character codes), so it reads the same on every Windows language.
4. Push to `main`: the workflow builds the zip and publishes the release.

## License

Copyright (c) 2026 Temp. All rights reserved. You can download RigCare here, use it for free on your own PCs, and read every line of it. You may not change it, reuse its code in your own projects, or upload, share or sell copies of it anywhere else: share the link to this page instead. This applies to v1.3 and later releases. It does not revoke the MIT License for copies of v1.1 and v1.2 (released as PC Cleaner) already distributed under it. See [LICENSE](LICENSE).
