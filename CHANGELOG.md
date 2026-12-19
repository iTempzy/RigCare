# Changes

Each version below becomes a download on the Releases page. The version number is `$script:Version` in `PC Cleaner.bat`.

## v1.2

- **PC Cleanup can close open apps for you (C):** it lists them, warns about unsaved work, downloads and Discord calls, asks separately when a game is running, asks the apps to close normally, and only forces the ones left in the tray if you say yes again. Then it scans just those apps again. Windows, game anti-cheat and the window PC Cleaner runs in are never closed.
- **GPU guide (Speed Tweaks > G):** the driver settings worth changing for your card (GeForce GTX, RTX 20 / 30, RTX 40 / 50, AMD Radeon, Intel), with what each one costs, and shortcuts to the NVIDIA App / AMD Software and to Windows graphics settings. Checked December 2026.
- **New tweak: Optimizations for windowed games** (Windows 11). The other DirectX settings stored with it are kept.
- **PC check:** days since the last restart (and whether Fast Startup is on), and the health of each drive, with SSD wear.
- **PC report (Speed Tweaks > D):** a text file on your Desktop with your hardware and settings, to paste when you ask for help. No names, accounts or files in it.
- **System Restore point** offered before tweaks are applied.
- **App update check (Tips > U):** lists app updates with winget. It installs nothing.
- The power plan tweak is no longer ticked by default, with a note about idle heat and power. The telemetry tweak now says what it does (less background activity, not more FPS) and what it can affect.

### Fixes

- Temp and installer files from the last 24 hours are now kept at every folder depth (before, only the top level was checked). The AMD and NVIDIA driver installer folders keep files from the last 24 hours too.
- Startup Apps and Bloatware show every item, in pages (Left / Right arrow), instead of stopping at 34. In Bloatware, the 26th item no longer clashes with R (Restore).
- Restore keeps the apps it could not put back on the list (you can clear them), finds Windows' copy of more apps, and explains what to do when PC Cleaner runs as a separate admin account. Apps installed again from the Store leave the list by themselves.
- Bloatware names are matched more exactly, so an unrelated app with a similar name can't be picked up.
- PC Cleanup no longer flushes the DNS cache: it was not a cleanup and was not shown.
- "Applied by this tool" no longer shows an empty list after a tweak that failed halfway.
- Speed Tweaks handles more than 9 tweaks, and Startup Apps releases the Windows shortcut reader when it's done.

## v1.1

- **Speed Tweaks:** a PC check (RAM speed and XMP / EXPO, single RAM stick, monitor refresh rate, old graphics driver, page file, almost-full C: drive), then gaming tweaks you tick one by one: power plan, Game Mode, Xbox background recording, mouse acceleration, Sticky Keys popup, telemetry, GPU scheduling, animations, page file.
- Shows "now -> after" for every tweak before applying it, saves the old settings, and **R** reverts everything.
- **Startup Apps:** turn apps on or off at Windows startup, with "keep on" notes for drivers, Windows Security and game anti-cheat.
- **Remove Bloatware:** removes only the preinstalled apps you tick, and **R** restores them.
- **Tips** now cover the new options.

## v1.0

- **PC Cleanup:** temp files, browser, Discord, Steam and launcher caches, crash dumps, Windows Update leftovers and old driver installer files, with optional Fortnite replays, Recycle Bin and deep Windows Update cleanup.
- **Shader Cleanup:** removes GPU shader cache files that no game has used for 30+ days.
- A menu that reminds you when each cleanup is due.
