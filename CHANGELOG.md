# Changes

Each version below becomes a download on the Releases page. The version number is `$script:Version` in `RigCare.bat` (`PC Cleaner.bat` up to v1.2).

## v2.4

A virus scan: it looks through the PC, tells you what it found, and you decide. And RigCare can update itself with one click.

- **Quick, full and custom scan.** Quick looks at what runs now, downloads, the desktop, temp files and small app folders, in some minutes. Full looks at every file on every drive, also inside zip files and installers. You can leave out drives, games or the Windows folder. Custom is for one folder, one file or a USB drive.
- **You decide, not the scanner.** Each find says what it is, what it does and where it is. Then you choose **Keep** or **Remove**. A mod or a game tool that you know can stay, and the next scan does not ask about it again until the file changes.
- **Remove means quarantine.** What you remove cannot start any more, and you can put it back from the same page.
- **It uses Microsoft's own virus engine,** the one that is part of Windows, with the newest virus list. A small script cannot know millions of viruses, so RigCare does not pretend to.
- **And it looks where viruses hide:** what starts by itself, scheduled tasks, services, browser settings, the hosts file, sign-in, and whether something switched your protection off or told it to look away.
- **Go easy on the PC:** a slower scan that leaves power for a game.
- **Scan before Windows starts:** for a virus that comes back. It is Microsoft Defender's own offline scan, one click away.

No scanner finds everything. Keep your normal antivirus on: this scan does not replace it.

- **Updates with one click.** RigCare looks for a newer version each time it opens. **Update** downloads it, checks it and puts it in place of the one you have, and your settings stay. **About and settings** shows your version and has **Check for updates**. It never updates without your click. With the one-line command you always have the newest version anyway.

## v2.3

A calmer look, an honest ping test, and a way back to Automatic DNS.

- **The connection test measures Europe.** Before, it pinged Cloudflare or Google, and those answer from the city closest to you, so the number always looked good. Now it measures the way to fixed servers in Frankfurt, Amsterdam, Paris, London and Madrid, the same ones for everyone, and shows them next to your router. It takes about 7 seconds.
- **DNS: back to Automatic works.** If a DNS was set for one network in Windows Settings, RigCare could not switch it off and sent you there to do it by hand. Now it does it itself, checks that names still work, and can put your own DNS back. For Wi-Fi, Windows also keeps a copy with the saved network and can bring it back the next time you connect: RigCare tells you when that is the case, and opens the right page. It also works on PCs with a fixed IP address on a cable, and it tells you when another program, like a VPN, sets the DNS.
- **Easier to read.** The app now uses the font Inter, softer black and white, and more space between the lines.
- **Simple line icons** in the sidebar, drawn for RigCare. Only the page you are on shows its color.
- **Lists instead of boxes.** The home page is one list: each job, how often to do it, and when it was last done. The other pages have shorter texts and less around them.

## v2.2

Fixes for what people told me, and a lot more apps.

- **Installing shows what is really going on.** The bar used to stand still until an app was completely done, so a big download like Chrome looked stuck. Now you see how much is downloaded ("45 MB of 169 MB") and when the app's own installer is running. If nothing comes in for a while, RigCare says so, and one click on Stop ends a download at once.
- **Installing works more often.** RigCare waits when Windows is busy with another install, tries a failed download once more, and has a second way to install Chrome for the days when Google's file is newer than winget's list.
- **Closing apps works better.** Browsers with many windows get more time to close. If an app stays open, RigCare offers to force it, ends the parts that start again, and tells you why if it still does not work.
- **Checking the drives takes seconds.** It reads what Windows already noted about each drive and the health the drive reports itself, and only scans a drive when Windows noted a problem on it. The full scan of every drive is still there as a choice.
- **The health scan is shorter.** It checks every Windows file as before, but the long DISM step only runs when it is needed. You can still choose the full scan. It also understands the result when Windows is not in English.
- **121 more apps, 315 in total.** New are AI apps, 3D printing, photo tools, remote help, notes and school apps, more tools for coding, and older Visual C++ and Java versions for games.

## v2.1

Faster, and easier to click.

- **Faster:** the Apps page opens about ten times faster than in v2.0, and so does the first letter of a search. Long lists scroll smoothly, because RigCare only draws what is on the screen, and it gets the big pages ready while nothing else is going on.
- **Select all:** one button ticks every update, a whole category of apps, everything a search found, or a group on Clean up and Bloatware. Click it again to untick them.
- **Click anywhere on a card:** you no longer have to hit the small box. This works for apps, for Clean up and for Bloatware.
- **Smaller app cards:** more of them fit on the screen, most of all in full screen.
- **The mouse wheel goes further:** one step is about one row of cards, as in other programs. Before, it was less than half of that.
- **Short animations:** pages, switches, ticks and the progress bar move a little, so you see what changed. They follow Windows: if animations are off there, RigCare only fades softly. **About and settings > Animations** has your own choice.
- **The source code is in smaller files:** the folder `src` has one PowerShell file per page or job, and `RigCare.bat` is joined from them. For you nothing changes: `RigCare.bat` is still the only file you need.

## v2.0

RigCare is a real app now, with a window. Everything from v1.3 is still in it, and there is a lot more.

- **Two ways to start it:** download it and double-click `RigCare.bat` as before, or paste one command into PowerShell: `irm https://github.com/iTempzy/RigCare/releases/latest/download/RigCare.bat | iex`. It is the same app, and nothing has to be installed. If you like it, **About and settings > Keep RigCare on this PC** adds it to the Start menu.
- **New: Apps.** Install, update and uninstall apps without hunting for download pages: browsers, game launchers, chat, music, creative apps, office, tools and more, 194 in total. Each one has its logo, so you find it fast. Tick what you want and install it all in one go. There are ready-made sets, and you can save your own list for the next PC. Apps come through winget, the installer built into Windows, which checks each file before it runs.
- **More tweaks:** over 60 switches instead of 10, now also for ads and suggestions, privacy, search, AI features, the taskbar and File Explorer. Each switch shows how your PC is set right now and says what it does, what you will notice, the downside, and exactly what it changes. Switch one off and your old setting is back. **Put everything back** undoes them all.
- **New: Repair.** The Windows health scan plus 13 more helpers: fix Windows Update, the network, the Start menu and search, icons, the clock, the print queue, the Store and winget, check the drives, test the memory, or restart into the recovery screen or the BIOS.
- **New: Windows.** Choose how updates arrive (normal, security first, or a pause that ends by itself), switch Windows features like Sandbox and WSL on or off, and open the classic panels.
- **New home page:** it shows what is due and when each job was last done, with the PC check and your drives below it.
- **Look-only mode:** click No on the admin prompt and RigCare still opens. It can check things, but not change them.
- **A clean, bright look:** every page has its own color and icon, so you always see where you are. Prefer dark? The Light and Dark switch sits above About and settings, and RigCare remembers what you pick.
- Search boxes for apps and tweaks, and long jobs run in the background with a progress bar and a Stop button.
- **Safer cleaning:** the caches of Steam, Epic, Minecraft and Overwolf are cleaned without the website logins kept next to them, update downloads from the last 10 days stay, and a cleanup folder that is a link to another place is left alone.
- **See what was deleted:** the details of a cleanup list every deleted file with its full path and size, and you can open that list as a text file.
- **Game files, all in one place:** the Games page now checks Visual C++ from 2005 to 2026 and all older DirectX files, and one button installs what is missing straight from Microsoft.
- **Better undo:** putting a setting back keeps what you changed yourself in the same place since then, such as Auto HDR or VRR. The file with your old settings is written in one step, so a crash or a power cut can not damage it.
- Maps, Paint 3D, 3D Viewer and 3D Builder are no longer ticked on the bloatware list, because Microsoft took them out of its Store.
- **The text version is still there:** `RigCare.bat /text`.

Your saved settings and undo backups from older versions keep working.

## v1.3.1

Fixes for v1.3:

- **Speed Tweaks** shows "off -> on" with an arrow again, not a triangle.
- **Restart after the health scan:** a line now says that closing the window or Ctrl+C does not cancel it. Press **A** (or run `shutdown /a`).
- **DNS:** a DNS you set yourself that mixes a known one (like 1.1.1.1) with your own second server is now saved before a switch, so **O** can put it back. One lost answer no longer ends a server's speed test, and on IPv6-only networks the check after a switch also looks up IPv6 addresses.
- **Health scan:** error text from SFC and DISM is read too, so it never prints over the progress bar.
- **Update check:** after a start without internet, the next start tries again instead of waiting a day.
- **App updates (Tips > U):** says so when winget cannot check.
- **Menu:** on the exact day a cleanup is due, it says "time to run it again". Intel Arc graphics cards are found also when Windows leaves "(TM)" out of the name. The cursor comes back when RigCare closes, and a few lines fit 80-column windows better.
- **License wording:** the all-rights-reserved notice applies to v1.3 and later. Copies of v1.1 and v1.2 keep the MIT License they were released under.

## v1.3

- **New name: RigCare.** It does much more than clean now, so PC Cleaner is now called RigCare, and the file is `RigCare.bat`. Your saved settings and undo backups come along by themselves: on its first start it renames its data folder from `PC Cleaner by Temp` to `RigCare by Temp`. Use `RigCare.bat` from now on; you can delete the old `PC Cleaner.bat`.
- **License:** from v1.3, RigCare is all rights reserved instead of MIT. You can use it for free on your own PCs and read every line of it, but not change it, reuse its code or upload copies elsewhere. This applies to v1.3 and later releases; it does not revoke the MIT License for copies of v1.1 and v1.2 already distributed under it. See `LICENSE`.
- **Quick Boost (Q):** not sure where to start? One key does the safe basics: PC Cleanup, old shader files and the tweaks Speed Tweaks recommends for your PC. It shows the whole list first and asks once. The choices that are yours (Recycle Bin, Fortnite replays, deep Windows Update cleanup, telemetry, power plan, startup apps, bloatware) stay in their own menus.
- **Press ? to explain:** Quick Boost, PC Cleanup, Speed Tweaks, Startup Apps, Bloatware, Game Check's app list, DNS and the Windows health scan each have a help page: what each item does, what you will notice, and the downside. F1 works too.
- **Honest results:** after each job, a "What this means for you" note says what to expect. For example, freeing space does not raise FPS by itself, and games rebuild shaders once after a Shader Cleanup.
- **Game Check (6):**
  - **What is slowing me down:** the apps using the most CPU, RAM and graphics card right now. Press an app's number to close it: it asks first, asks the app to close normally, and only forces it if you say yes again. Windows parts, apps that protect themselves (like games with anti-cheat) and RigCare's own window are never offered.
  - **Internet check:** Wi-Fi or cable, Wi-Fi signal and band, and ping, jitter and lost packets to your router and to the internet, with plain verdicts like "Wi-Fi is the problem" or "the delay is after your router". It also spots downloads running during the test.
  - **Game files check:** whether Visual C++ 2015-2026 (64-bit and 32-bit), the older Visual C++ 2008, 2010, 2012 and 2013, and all 91 files of the DirectX June 2010 runtime (DirectX 9 / 10 / 11 era, in the 64-bit and 32-bit folders) are installed. **F** installs the missing Visual C++ versions from Microsoft with winget, after showing the list and asking. It then checks the files again, so the result is what is really on the PC. For DirectX it opens Microsoft's own download page.
- **DNS (Game Check > 4, or D in the Internet check):** shows which DNS your PC uses and how fast your router, Cloudflare, Google and Quad9 answer from your PC. **F** flushes the DNS cache. **1-4** switches DNS after asking, then checks that names still work, and puts the old setting back by itself if they do not. A DNS you had set yourself is saved first, and **O** puts it back.
- **Windows health scan (PC Cleanup > H):** runs Windows' own repair tools, DISM and then `sfc /scannow`, with a progress bar, then says in plain words what they found (healthy, repaired, or needs a look) and what to do next. It then asks: restart now or later. Restart now counts down 30 seconds, and **A** cancels it.
- **New look:** colored key hints, status badges (OK, FIXED, NOW) and clearer drive bars.
- **Update check:** once a day the menu asks GitHub for the latest version number, in the background, so a slow internet never holds up the menu. When there is a newer one, the menu says so and **U** opens the download page. Nothing about you or your PC is sent, and nothing is downloaded by itself.
- Tips moved to **7**. The menu is shorter, so it fits a normal window.
- Number keys work without Shift on AZERTY keyboards, and letter keys work on non-Latin keyboard layouts.
- PC Cleanup now keeps files from the last 24 hours in every temp and installer folder. Before, the installer temp folder and the LM Studio and CurseForge update files had no such limit.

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
