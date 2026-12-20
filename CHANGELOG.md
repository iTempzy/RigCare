# Changes

Each version below becomes a download on the Releases page. The version number is `$script:Version` in `RigCare.bat` (`PC Cleaner.bat` up to v1.2).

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
