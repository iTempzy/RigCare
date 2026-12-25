# RigCare by Temp

One free app to set up, tune, clean, scan and repair a Windows 10 or 11 PC.
Install your apps in one go, switch on the tweaks that really help, free up space, and fix Windows when it acts up. You see every change before it happens, and you can undo it.

## Start it with one command

1. Right-click the Start button and choose **Terminal** (or **PowerShell**).
2. Copy this line, paste it there and press Enter:

```powershell
irm https://github.com/iTempzy/RigCare/releases/latest/download/RigCare.bat | iex
```

3. Click **Yes** when Windows asks for admin rights. RigCare opens:

![RigCare's home page: what is due on the PC, and what was done when](images/home.png)

The command always gets the newest version, and nothing has to be installed.

## Or download it

[Get the latest version](../../releases/latest) (the `.zip` under Assets), extract it, and double-click `RigCare.bat`. It is the same app.

If you click No when Windows asks for admin rights, RigCare still opens, but it can only look and not change anything.

Want to keep it? **About and settings > Keep RigCare on this PC** adds it to the Start menu like any other app. Nothing runs in the background, and you can remove it in the same place.

## What is in it

| Page | What you can do there |
|---|---|
| **Home** | What is due on your PC, and when each job was last done. Below it a check of the RAM speed (is XMP or EXPO on?), the monitor's refresh rate, the graphics driver, the drives and more. **Quick Boost** does the safe basics in one go, after it shows you the list. |
| **Apps** | 315 apps in one list: browsers, game launchers, chat, music, creative apps, office, AI apps, tools, security, coding. Tick what you want and install it all in one go (you see how much is downloaded), update everything at once (**Select all**), or uninstall. Ready-made sets (Everyday, Gaming, Creator, Office and school, Coding, Check this PC), and you can save your own list for the next PC. |
| **Tweaks** | Over 60 switches that show how your PC is set right now. Each one says what it does, what you will notice, the downside, and exactly what it changes. Switching one off puts your old setting back. |
| **Clean up** | Temp files, browser, Discord, Steam and launcher caches, crash dumps, Windows Update leftovers and old shader files. Afterwards you can see every deleted file with its full path and size, and open the list as a text file. |
| **Virus scan** | A quick, full or custom scan with Microsoft's own virus engine, plus a look at the places where viruses hide. Each find says what it is and what it does, and you choose **Keep** or **Remove**. Removed files go into quarantine and can be put back. |
| **Startup apps** | Choose what starts with Windows. The same switch as in Task Manager. |
| **Bloatware** | Remove preinstalled apps you do not use. Most can be put back from the same page. |
| **Games** | What is slowing the PC down right now, a check of the files games need (Visual C++ from 2005 to 2026 and all older DirectX files) with one button that installs what is missing straight from Microsoft, and the best driver settings for your graphics card. |
| **Internet** | Is it the Wi-Fi, the router or the provider? A ping test to five European cities, the same servers for everyone, with plain answers. Pick a DNS (Cloudflare, Google, Quad9) by its real speed from your PC, go back to Automatic, or flush it. |
| **Repair** | The Windows health scan (`sfc /scannow`, and DISM when it is needed) and 13 fixes: Windows Update, network, Start menu, icons, clock, printer, Store, winget, drives, memory test, and restarting into the recovery screen or the BIOS. |
| **Windows** | How updates arrive (normal, security first, or a pause), Windows features like Sandbox and WSL, and shortcuts to the classic panels. |

![The Apps page](images/apps.png)

![The Tweaks page](images/tweaks.png)

![The Virus scan page: two finds, each with Keep and Remove](images/scan.png)

Prefer dark? The **Light / Dark** switch sits above **About and settings**. RigCare opens in light the first time and then remembers what you pick. Its short animations follow the setting of Windows; you can switch them on or off yourself in **About and settings**.

![The home page in dark](images/dark.png)

## Safe by design

- **Nothing changes until you say so.** Every list is shown before anything starts, and changes with a real downside ask first.
- **Your old settings are saved first.** Each tweak can be switched off on its own, and **Put everything back** undoes all of them. A System Restore point is offered too.
- **It never touches your files:** Desktop, Documents, Downloads, Pictures, Videos, game saves, passwords, logins, browser history and bookmarks. The virus scan only looks. A file goes when you click **Remove** on it.
- **The virus scan is honest.** It works with Microsoft Defender, not against it, and it never switches it off or tells it to look away. No scanner finds everything, so keep your normal antivirus on.
- **Apps come from winget,** the installer built into Windows. It downloads each app from its own maker and checks the file before running it.
- **No myths.** No "secret FPS" registry hacks, no lists of services to switch off. If a tweak does not raise FPS, RigCare says so.
- **It does not break Windows.** It never switches Windows updates off for good, never removes Edge, the Microsoft Store, the Xbox apps or Windows Security, and never turns off security features.
- **Open apps are only closed if you say so,** and Windows itself and game anti-cheat never are.
- **It never restarts the PC by itself.** A restart you choose counts down 30 seconds, and you can cancel it.
- **It is one plain text file.** Open `RigCare.bat` in Notepad and read every line it runs, or read it here in smaller PowerShell files: [src](src).

**"Windows protected your PC", or an antivirus warning?** SmartScreen warns about any new file from the internet that few people have run yet. Some antivirus programs also flag any script that asks for admin rights. Click **More info > Run anyway**, or read the file first: every line is in this repository.

## When to use it

- **New PC, or Windows freshly installed:** Apps, then Tweaks, then Bloatware.
- **Once a month:** Quick Boost and app updates.
- **After a big Windows update:** Tweaks again. Windows sometimes sets things back.
- **A game stutters or does not start:** Games, then Internet.
- **Windows crashes or acts strange:** Repair, starting with the health scan.
- **Something looks like a virus, or a download was strange:** Virus scan. Once a month is good too.
- **Once a week:** restart the PC. Use Restart, not Shut down: with Fast Startup on, Shut down does not fully reset Windows.

## The text version

The old menu is still there, for a PC where the window does not open, or if you like it better:

```powershell
.\RigCare.bat /text
```

It has everything from version 1.3: Quick Boost, cleanup, tweaks, startup apps, bloatware, Game Check and DNS.

## Updates

RigCare looks for a newer version each time it opens. When there is one, **Update** shows up at the bottom left. One click downloads it, checks that it is complete and exactly the file from this page, and puts it in place of the `RigCare.bat` you opened. Your settings stay.

**About and settings** shows the version you have, and **Check for updates** looks right away. With the one-line command there is nothing to update: it always gets the newest version.

This works from v2.4 on. For v2.3 and older, download the zip once more.

## Where it keeps its data

In `%LOCALAPPDATA%\RigCare by Temp\`: when each job last ran and your settings for RigCare (`state.json`), your old Windows settings (`tweaks-backup.json`) and the apps you removed (`removed-apps.json`), what the last cleanup deleted (`last-clean.txt`), the picture with the app logos (`app-icons.png`) and the font of the window (`font\inter.ttc`). What you removed with the virus scan (packed, so it cannot start) and the list of what you keep are in `%PROGRAMDATA%\RigCare by Temp\`, where only admins can change them. If you keep RigCare on the PC, the app itself is in Program Files. Settings and backups from older versions, also from PC Cleaner, keep working. Each time it starts, it runs from a copy in `%TEMP%\RigCare`, so it also works from a zip or a USB stick.

## What it sends over the internet

Nothing about you or your PC. These are the only times it goes online:

- **Update check:** each time it opens it asks GitHub for RigCare's newest version number. When you click **Update**, it downloads the new version from this page. It never updates by itself.
- **Apps:** winget asks its own app list which of your apps have an update, and downloads what you choose from each app's maker.
- **Font and app logos:** the zip has both. If you have only `RigCare.bat` (from the command, or after an update), it gets its font from this GitHub page the first time it starts, and one picture with all the logos when you first open Apps, Clean up or Startup apps.
- **Connection test and DNS:** only when you start them. The test pings your router and public test servers in Frankfurt, Amsterdam, Paris, London and Madrid (from Vultr; if none answers, from Hetzner and OVH, then Cloudflare and Google). The DNS speed test times how fast each DNS answers for three well-known sites.
- **Virus scan:** it gets Microsoft's newest virus list, as Windows also does by itself. Microsoft Defender can ask Microsoft about a file it does not know, the way it is set in your Windows Security. RigCare itself sends no files. If you click **Look it up on VirusTotal**, your browser opens the page for that file's checksum.
- **Repairs:** the health scan can get good copies of damaged files from Microsoft, and the clock fix asks Windows' time server.

## Requirements

Windows 10 or 11. RigCare uses the PowerShell that comes with Windows, so there is nothing else to install. The Apps page needs winget, which is part of Windows 11 and recent versions of Windows 10; if it is missing, **Repair > Fix winget** helps.

## Making a release

1. Change the files in [src](src), never `RigCare.bat` itself. Raise `$script:Version` in `src/10-settings-and-screen.ps1` and add a `## vX.Y` section to `CHANGELOG.md`: it becomes the release notes. Then run `powershell -ExecutionPolicy Bypass -File src\build.ps1`: it joins the files into a new `RigCare.bat`.
2. Keep Windows line endings (CRLF) in `RigCare.bat` and `READ ME.txt`. `.gitattributes` and `build.ps1` take care of the `.bat`; `git ls-files --eol` should show `w/crlf` for both.
3. Keep the files in `src` ASCII only, and keep the last line of the last one: the one-line command uses it to notice a download that was cut off.
4. When the list of apps changes, `images/app-icons.png` and `$script:IconHash` in `src/31-list-of-apps.ps1` have to change with it: the logos are in the order of the list, and RigCare shows them only when the picture matches. The same goes for the font: `images/inter.ttc` and `$script:FontHash`.
5. Push to `main`: the workflow checks that `RigCare.bat` fits the files in `src`, then publishes the release with four files: the zip, the bare `RigCare.bat`, `app-icons.png` and `inter.ttc`. The one-line command and the Update button download the bare file, so the names must stay the same.

## License

Copyright (c) 2026 Temp. All rights reserved. You can download RigCare here, use it for free on your own PCs, and read every line of it. You may not change it, reuse its code in your own projects, or upload, share or sell copies of it anywhere else: share the link to this page instead. This applies to v1.3 and later releases. It does not revoke the MIT License for copies of v1.1 and v1.2 (released as PC Cleaner) already distributed under it. See [LICENSE](LICENSE).

The font is [Inter](https://github.com/rsms/inter) by The Inter Project Authors. It is not part of RigCare's license: it has its own, the SIL Open Font License ([images/inter-license.txt](images/inter-license.txt)).

The names and logos of the apps on the Apps page belong to their makers. RigCare shows them only so you can see which app is which, and is not connected to those makers.
