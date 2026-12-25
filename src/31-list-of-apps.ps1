# ---- apps: id | name | category | what it is | home page | flags
# (t = popular, u = installs without admin rights, b = has a paid version, x = free trial only)
$script:AppCats = @('Browsers', 'Game launchers', 'Gaming tools', 'Chat and calls', 'Music and video', 'Creative', 'Office and documents', 'AI apps', 'Utilities', 'PC check and drivers', 'Security', 'Coding', 'Files games need')
$script:AppText = @'
Google.Chrome|Google Chrome|Browsers|Google's web browser, the most used one|https://www.google.com/chrome/|t
Mozilla.Firefox|Firefox|Browsers|Independent web browser with strong tracking protection|https://www.firefox.com/|t
Brave.Brave|Brave|Browsers|Browser that blocks ads and trackers by default|https://brave.com/|t
Microsoft.Edge|Microsoft Edge|Browsers|Microsoft's web browser, for PCs where it is missing|https://www.microsoft.com/edge|
Opera.Opera|Opera|Browsers|Browser with a sidebar for chats and tools|https://www.opera.com/|
Opera.OperaGX|Opera GX|Browsers|Browser for gamers with CPU and RAM limits|https://www.opera.com/gx|t
Vivaldi.Vivaldi|Vivaldi|Browsers|Browser you can customize, with tab stacks and notes|https://vivaldi.com/|
LibreWolf.LibreWolf|LibreWolf|Browsers|Firefox version with stricter privacy settings|https://librewolf.net/|
Zen-Team.Zen-Browser|Zen Browser|Browsers|Calm Firefox-based browser with vertical tabs|https://zen-browser.app/|
Waterfox.Waterfox|Waterfox|Browsers|Firefox-based browser without telemetry|https://www.waterfox.com/|
Ablaze.Floorp|Floorp|Browsers|Flexible Firefox-based browser made in Japan|https://floorp.app/|
DuckDuckGo.DesktopBrowser|DuckDuckGo|Browsers|Simple private browser from the search engine|https://duckduckgo.com/windows|
TorProject.TorBrowser|Tor Browser|Browsers|Browses through the Tor network to hide who you are|https://www.torproject.org/|
MullvadVPN.MullvadBrowser|Mullvad Browser|Browsers|Tor-style privacy browser, without the Tor network|https://mullvad.net/browser|
eloston.ungoogled-chromium|Ungoogled Chromium|Browsers|Chromium without the links to Google services|https://github.com/ungoogled-software/ungoogled-chromium|
Perplexity.Comet|Comet|Browsers|Browser with the Perplexity AI built in|https://www.perplexity.ai/comet|
Discord.Discord|Discord|Chat and calls|Voice, video and text chat for friends and communities|https://discord.com/|tb
Telegram.TelegramDesktop|Telegram|Chat and calls|Fast cloud messenger with big groups and file sharing|https://desktop.telegram.org/|tb
OpenWhisperSystems.Signal|Signal|Chat and calls|Private encrypted messenger, needs the phone app|https://signal.org/|t
Zoom.Zoom|Zoom|Chat and calls|Video meetings and calls|https://www.zoom.com/|tb
SlackTechnologies.Slack|Slack|Chat and calls|Team chat with channels, for work|https://slack.com/|b
Microsoft.Teams|Microsoft Teams|Chat and calls|Chat, calls and meetings for work, school and home|https://www.microsoft.com/microsoft-teams/|b
Rakuten.Viber|Viber|Chat and calls|Messages and calls, linked to your phone number|https://www.viber.com/|
TeamSpeakSystems.TeamSpeakClient|TeamSpeak 3|Chat and calls|Low-delay voice chat on private servers|https://www.teamspeak.com/|
Mumble.Mumble.Client|Mumble|Chat and calls|Open-source voice chat with very low delay|https://www.mumble.info/|
Element.Element|Element|Chat and calls|Encrypted chat on the open Matrix network|https://element.io/|
Mozilla.Thunderbird|Thunderbird|Chat and calls|Email, calendar and contacts in one app|https://www.thunderbird.net/|t
Proton.ProtonMail|Proton Mail|Chat and calls|Encrypted email app, free accounts get a 14-day trial|https://proton.me/mail|x
Cisco.Webex|Webex|Chat and calls|Meetings, calls and messages from Cisco|https://www.webex.com/|b
Beeper.Beeper|Beeper|Chat and calls|Puts WhatsApp, Telegram and other chats in one inbox|https://www.beeper.com/|b
Ferdium.Ferdium|Ferdium|Chat and calls|Opens many web chat services in one window|https://ferdium.org/|
Pidgin.Pidgin|Pidgin|Chat and calls|One small app for many older chat networks|https://pidgin.im/|
CeruleanStudios.Trillian|Trillian|Chat and calls|Messenger that joins several chat accounts|https://trillian.im/|b
Vencord.Vesktop|Vesktop|Chat and calls|Lighter Discord app with plugins, made by fans|https://vesktop.dev/|
Tencent.WeChat|WeChat|Chat and calls|Messages and calls, used a lot in China|https://www.wechat.com/|
Jitsi.Meet|Jitsi Meet|Chat and calls|Free video meetings without an account|https://jitsi.org/|
Valve.Steam|Steam|Game launchers|The largest PC game store and library|https://store.steampowered.com/about/|t
EpicGames.EpicGamesLauncher|Epic Games Launcher|Game launchers|Epic's store, Fortnite and free games every week. This is the older (Legacy) launcher|https://store.epicgames.com/|t
ElectronicArts.EADesktop|EA app|Game launchers|Launcher and store for EA games|https://www.ea.com/ea-app|t
Ubisoft.Connect|Ubisoft Connect|Game launchers|Launcher and store for Ubisoft games|https://www.ubisoft.com/ubisoft-connect|t
GOG.Galaxy|GOG Galaxy|Game launchers|Store with DRM-free games and one shared library|https://www.gog.com/galaxy|t
RockstarGames.Launcher|Rockstar Games Launcher|Game launchers|Launcher for GTA and Red Dead games|https://www.rockstargames.com/downloads|
Amazon.Games|Amazon Games|Game launchers|Installs the PC games you claim with Amazon Prime|https://gaming.amazon.com/amazon-games-app|
Mojang.MinecraftLauncher|Minecraft Launcher|Game launchers|Official launcher, you need to own the game|https://www.minecraft.net/download|t
PrismLauncher.PrismLauncher|Prism Launcher|Game launchers|Minecraft launcher for many separate modded setups|https://prismlauncher.org/|t
Modrinth.ModrinthApp|Modrinth App|Game launchers|Finds and plays Minecraft mods and modpacks|https://modrinth.com/app|
Moonsworth.LunarClient|Lunar Client|Game launchers|Minecraft client with built-in mods for more FPS|https://www.lunarclient.com/|b
Playnite.Playnite|Playnite|Game launchers|One library for the games from all your launchers|https://playnite.link/|t
HeroicGamesLauncher.HeroicGamesLauncher|Heroic Games Launcher|Game launchers|Light launcher for Epic, GOG and Amazon games|https://heroicgameslauncher.com/|
ItchIo.Itch|itch|Game launchers|Store and launcher for indie games|https://itch.io/app|
Blizzard.BattleNet|Battle.net|Game launchers|Launcher for Call of Duty, Overwatch and Diablo|https://download.battle.net/|t
Wargaming.GameCenter|Wargaming Game Center|Game launchers|Launcher for World of Tanks and World of Warships|https://wargaming.net/wgc|
ppy.osu|osu!|Game launchers|Free rhythm game, the new version (lazer)|https://osu.ppy.sh/|
Guru3D.Afterburner|MSI Afterburner|Gaming tools|Graphics card tuning, fan curves and an FPS overlay|https://www.msi.com/Landing/afterburner/graphics-cards|t
Guru3D.RTSS|RivaTuner Statistics|Gaming tools|FPS limiter and on-screen FPS counter (RTSS)|https://www.guru3d.com/download/rtss-rivatuner-statistics-server-download/|t
CXWorld.CapFrameX|CapFrameX|Gaming tools|Records and compares FPS and frame times|https://www.capframex.com/|
Nvidia.GeForceNow|GeForce NOW|Gaming tools|Plays your games from NVIDIA's cloud servers|https://www.nvidia.com/geforce-now/|b
Parsec.Parsec|Parsec|Gaming tools|Low-delay remote desktop for playing with friends|https://parsec.app/|b
MoonlightGameStreamingProject.Moonlight|Moonlight|Gaming tools|Plays games streamed from your other PC|https://moonlight-stream.org/|
LizardByte.Sunshine|Sunshine|Gaming tools|Streams this PC's games to Moonlight devices|https://github.com/LizardByte/Sunshine|
Valve.SteamLink|Steam Link|Gaming tools|Plays games streamed from another PC with Steam|https://store.steampowered.com/remoteplay|
PlayStation.PSRemotePlay|PS Remote Play|Gaming tools|Plays your PS4 or PS5 games on this PC|https://www.playstation.com/en-us/remote-play/|
FACEITLTD.FACEITClient|FACEIT|Gaming tools|Matchmaking and tournaments for CS2 and more|https://www.faceit.com/|b
FACEITLTD.FACEITAC|FACEIT Anti-Cheat|Gaming tools|Needed for FACEIT matches, runs a system driver|https://www.faceit.com/|
NexusMods.Vortex|Vortex|Gaming tools|Mod manager from Nexus Mods|https://github.com/Nexus-Mods/Vortex|t
ModOrganizer2.modorganizer|Mod Organizer 2|Gaming tools|Mod manager for Skyrim, Fallout and similar games|https://github.com/ModOrganizer2/modorganizer|
ebkr.r2modman|r2modman|Gaming tools|Mod manager for Thunderstore games|https://github.com/ebkr/r2modmanPlus|
SteelSeries.GG|SteelSeries GG|Gaming tools|Settings for SteelSeries mice, keyboards and headsets|https://steelseries.com/gg|
Logitech.GHUB|Logitech G HUB|Gaming tools|Settings for Logitech G gaming gear|https://www.logitechg.com/en-us/software/ghub|t
Corsair.iCUE.5|Corsair iCUE|Gaming tools|Lights, fans and settings for Corsair gear|https://www.corsair.com/icue|
RazerInc.RazerInstaller.Synapse4|Razer Synapse 4|Gaming tools|Settings for Razer mice, keyboards and headsets|https://www.razer.com/synapse-4|
Elgato.StreamDeck|Elgato Stream Deck|Gaming tools|Sets up the buttons of an Elgato Stream Deck|https://www.elgato.com/downloads|
Libretro.RetroArch|RetroArch|Gaming tools|One app for many retro game systems|https://www.retroarch.com/|
PPSSPPTeam.PPSSPP|PPSSPP|Gaming tools|PSP emulator for games you own|https://www.ppsspp.org/|
JeffreyPfau.mGBA|mGBA|Gaming tools|Game Boy and GBA emulator for games you own|https://mgba.io/|
ScummVM.ScummVM|ScummVM|Gaming tools|Runs classic adventure games on modern PCs|https://www.scummvm.org/|
DOSBoxStaging.DOSBoxStaging|DOSBox Staging|Gaming tools|Runs old MS-DOS games on Windows|https://www.dosbox-staging.org/|
Overwolf.CurseForge|CurseForge|Gaming tools|Mods for Minecraft, WoW, Sims and more|https://www.curseforge.com/|t
SideQuestVR.SideQuest|SideQuest|Gaming tools|Extra apps and games for Meta Quest headsets|https://sidequestvr.com/|
OpenRGB.OpenRGB|OpenRGB|Gaming tools|One app for the RGB lights of many brands|https://openrgb.org/|
VideoLAN.VLC|VLC media player|Music and video|Plays almost any video or music file|https://www.videolan.org/vlc/|t
Spotify.Spotify|Spotify|Music and video|Music and podcast streaming|https://www.spotify.com/download/windows/|tub
OBSProject.OBSStudio|OBS Studio|Music and video|Records your screen and streams live|https://obsproject.com/|t
clsid2.mpc-hc|MPC-HC|Music and video|Light and simple classic video player|https://github.com/clsid2/mpc-hc|
mpv.net|mpv.net|Music and video|Video player based on mpv, with a normal menu|https://github.com/mpvnet-player/mpv.net|
CodecGuide.K-LiteCodecPack.Standard|K-Lite Codec Pack|Music and video|Video codecs plus the MPC-HC player|https://codecguide.com/|
CodecGuide.K-LiteCodecPack.Mega|K-Lite Mega Pack|Music and video|The biggest K-Lite pack, with extra codecs and tools|https://codecguide.com/|
PeterPawlowski.foobar2000|foobar2000|Music and video|Light music player you can customize|https://www.foobar2000.org/|
Apple.iTunes|iTunes|Music and video|Apple's music library, also backs up iPhones|https://www.apple.com/itunes/|
Deezer.Deezer|Deezer|Music and video|Music streaming with a free plan|https://www.deezer.com/|b
Audacity.Audacity|Audacity|Music and video|Records and edits sound|https://www.audacityteam.org/|t
HandBrake.HandBrake|HandBrake|Music and video|Converts videos and makes them smaller|https://handbrake.fr/|t
ByteDance.CapCut|CapCut|Music and video|Easy video editor for short clips and captions|https://www.capcut.com/|tb
KDE.Kdenlive|Kdenlive|Music and video|Full open-source video editor|https://kdenlive.org/|
Meltytech.Shotcut|Shotcut|Music and video|Free video editor for many formats|https://shotcut.org/|
OpenShot.OpenShot|OpenShot|Music and video|Simple video editor for beginners|https://www.openshot.org/|
Streamlabs.Streamlabs|Streamlabs Desktop|Music and video|Live streaming app with ready-made alerts and themes|https://streamlabs.com/|b
Plex.Plex|Plex|Music and video|Watches the movies and shows on your Plex server|https://www.plex.tv/media-server-downloads/|b
Plex.PlexMediaServer|Plex Media Server|Music and video|Shares your movies and music with your other devices|https://www.plex.tv/media-server-downloads/|b
Jellyfin.Server|Jellyfin Server|Music and video|Free media server for your own movies and music|https://jellyfin.org/|
XBMCFoundation.Kodi|Kodi|Music and video|Media center for the TV or big screen|https://kodi.tv/|
FlorianHeidenreich.Mp3tag|Mp3tag|Music and video|Edits song titles, covers and other tags|https://www.mp3tag.de/en/|
MusicBrainz.Picard|MusicBrainz Picard|Music and video|Finds song names and fixes tags automatically|https://picard.musicbrainz.org/|
MoritzBunkus.MKVToolNix|MKVToolNix|Music and video|Joins, splits and edits MKV video files|https://mkvtoolnix.download/|
MediaArea.MediaInfo.GUI|MediaInfo|Music and video|Shows the codec and quality of any media file|https://mediaarea.net/MediaInfo|
Nikse.SubtitleEdit|Subtitle Edit|Music and video|Creates, fixes and syncs subtitles|https://github.com/SubtitleEdit/subtitleedit|
Musescore.Musescore|MuseScore Studio|Music and video|Writes and plays sheet music|https://musescore.org/|
Cockos.REAPER|REAPER|Music and video|Music recording studio with a 60-day trial|https://www.reaper.fm/|x
VB-Audio.Voicemeeter.Banana|Voicemeeter Banana|Music and video|Virtual mixer for your mic, games and music|https://vb-audio.com/Voicemeeter/banana.htm|
FxSound.FxSound|FxSound|Music and video|Sound booster and equalizer for the whole PC|https://www.fxsound.com/|
File-New-Project.EarTrumpet|EarTrumpet|Music and video|Volume control for each app, from the taskbar|https://eartrumpet.app/|
AntoineAflalo.SoundSwitch|SoundSwitch|Music and video|Switches speakers or headset with a hotkey|https://soundswitch.aaflalo.me/|
AIMP.AIMP|AIMP|Music and video|Light music player with an equalizer|https://www.aimp.ru/|
Winamp.Winamp|Winamp|Music and video|The classic music player with skins|https://www.winamp.com/|
VentisMedia.MediaMonkey.5|MediaMonkey|Music and video|Sorts and plays very large music collections|https://www.mediamonkey.com/|b
LMMS.LMMS|LMMS|Music and video|Make your own music, beats and melodies|https://lmms.io/|
Mixxx.Mixxx|Mixxx|Music and video|Free DJ software for live mixing|https://mixxx.org/|
Gyan.FFmpeg|FFmpeg|Music and video|Converts any video, used by other programs|https://ffmpeg.org/|
7zip.7zip|7-Zip|Utilities|Opens and makes zip, 7z, rar and other archives|https://www.7-zip.org/|t
M2Team.NanaZip|NanaZip|Utilities|7-Zip with the Windows 11 right-click menu|https://github.com/M2Team/NanaZip|
RARLab.WinRAR|WinRAR|Utilities|Makes and opens RAR and ZIP archives|https://www.win-rar.com/|tx
Microsoft.PowerToys|PowerToys|Utilities|Extra Windows tools made by Microsoft|https://learn.microsoft.com/windows/powertoys/|t
voidtools.Everything|Everything|Utilities|Finds any file by name as you type|https://www.voidtools.com/|t
ShareX.ShareX|ShareX|Utilities|Screenshots, screen recording and quick sharing|https://getsharex.com/|t
Greenshot.Greenshot|Greenshot|Utilities|Simple screenshots with arrows, text and blur|https://getgreenshot.org/|
Rufus.Rufus|Rufus|Utilities|Makes a bootable USB stick from an ISO file|https://rufus.ie/|t
Ventoy.Ventoy|Ventoy|Utilities|One USB stick that can start many ISO files|https://www.ventoy.net/|
Balena.Etcher|balenaEtcher|Utilities|Writes system images to USB sticks and SD cards|https://etcher.balena.io/|
qBittorrent.qBittorrent|qBittorrent|Utilities|Torrent app with no ads|https://www.qbittorrent.org/|t
CodeSector.TeraCopy|TeraCopy|Utilities|Copies big files and checks them after|https://codesector.com/teracopy|b
RevoUninstaller.RevoUninstaller|Revo Uninstaller|Utilities|Removes apps and the files they leave behind|https://www.revouninstaller.com/|b
Klocman.BulkCrapUninstaller|BCUninstaller|Utilities|Removes many apps in one go|https://www.bcuninstaller.com/|
AntibodySoftware.WizTree|WizTree|Utilities|Shows what is filling up your drive|https://diskanalyzer.com/|t
Flow-Launcher.Flow-Launcher|Flow Launcher|Utilities|Start apps and find files from the keyboard|https://www.flowlauncher.com/|
AutoHotkey.AutoHotkey|AutoHotkey|Utilities|Make your own hotkeys and small scripts|https://www.autohotkey.com/|
Ditto.Ditto|Ditto|Utilities|Remembers the things you copied before|https://sabrogden.github.io/Ditto/|
QL-Win.QuickLook|QuickLook|Utilities|Press Space to preview a file|https://github.com/QL-Win/QuickLook|
LocalSend.LocalSend|LocalSend|Utilities|Send files to phones and PCs on the same network|https://localsend.org/|
flux.flux|f.lux|Utilities|Warmer screen colors in the evening|https://justgetflux.com/|
WinDirStat.WinDirStat|WinDirStat|Utilities|Shows what fills your drive, as colored blocks|https://windirstat.net/|
JAMSoftware.TreeSize.Free|TreeSize Free|Utilities|Shows which folders are the biggest|https://www.jam-software.com/treesize_free|b
Giorgiotani.Peazip|PeaZip|Utilities|Opens and makes zip, 7z and more than 200 others|https://peazip.github.io/|
Bandisoft.Bandizip|Bandizip|Utilities|Fast zip app, the free one shows some ads|https://www.bandisoft.com/bandizip/|b
LIGHTNINGUK.ImgBurn|ImgBurn|Utilities|Burns CDs, DVDs and Blu-rays|https://www.imgburn.com/|
AnyDesk.AnyDesk|AnyDesk|Utilities|Help someone on their PC from far away|https://anydesk.com/|b
TeamViewer.TeamViewer|TeamViewer|Utilities|Remote help and control, free for private use|https://www.teamviewer.com/|b
Microsoft.WindowsApp|Windows App|Utilities|Microsoft's remote desktop app|https://learn.microsoft.com/windows-app/overview|
GlavSoft.TightVNC|TightVNC|Utilities|Remote control inside your own network|https://www.tightvnc.com/|
ZeroTier.ZeroTierOne|ZeroTier One|Utilities|Joins PCs far apart into one private network|https://www.zerotier.com/|b
Famatech.AdvancedIPScanner|Advanced IP Scanner|Utilities|Finds every device in your network|https://www.advanced-ip-scanner.com/|
Open-Shell.Open-Shell-Menu|Open-Shell|Utilities|Brings back the classic Start menu|https://open-shell.github.io/Open-Shell-Menu/|
Rainmeter.Rainmeter|Rainmeter|Utilities|Clocks, meters and skins on your desktop|https://www.rainmeter.net/|t
rocksdanister.LivelyWallpaper|Lively Wallpaper|Utilities|Moving wallpapers from videos and websites|https://www.rocksdanister.com/lively/|t
CharlesMilette.TranslucentTB|TranslucentTB|Utilities|Makes the taskbar see-through|https://translucenttb.github.io/|
CrystalRich.LockHunter|LockHunter|Utilities|Shows what blocks a file, so you can delete it|https://lockhunter.com/|
Piriform.Recuva|Recuva|Utilities|Tries to bring back deleted files|https://www.ccleaner.com/recuva|b
Transmission.Transmission|Transmission|Utilities|Small and simple torrent app|https://transmissionbt.com/|
NVAccess.NVDA|NVDA|Utilities|Screen reader for people who are blind|https://www.nvaccess.org/|
CPUID.CPU-Z|CPU-Z|PC check and drivers|Shows CPU, board and RAM details|https://www.cpuid.com/softwares/cpu-z.html|t
TechPowerUp.GPU-Z|GPU-Z|PC check and drivers|Shows graphics card details and sensors|https://www.techpowerup.com/gpuz/|t
REALiX.HWiNFO|HWiNFO|PC check and drivers|All temperatures, speeds and PC part details|https://www.hwinfo.com/|tb
CPUID.HWMonitor|HWMonitor|PC check and drivers|Simple list of temperatures, fans and voltages|https://www.cpuid.com/softwares/hwmonitor.html|b
CrystalDewWorld.CrystalDiskInfo|CrystalDiskInfo|PC check and drivers|Health and temperature of your drives|https://crystalmark.info/en/software/crystaldiskinfo/|t
CrystalDewWorld.CrystalDiskMark|CrystalDiskMark|PC check and drivers|Tests how fast a drive reads and writes|https://crystalmark.info/en/software/crystaldiskmark/|
OCBase.OCCT.Personal|OCCT|PC check and drivers|Stress test for CPU, GPU, RAM and power supply|https://www.ocbase.com/|b
Maxon.CinebenchR23|Cinebench R23|PC check and drivers|CPU speed test with a score to compare|https://www.maxon.net/en/cinebench|
Geeks3D.FurMark.2|FurMark 2|PC check and drivers|Heavy graphics card heat and stability test|https://geeks3d.com/furmark/|
Rem0o.FanControl|FanControl|PC check and drivers|Set your own fan curves|https://getfancontrol.com/|
Resplendence.LatencyMon|LatencyMon|PC check and drivers|Finds drivers that cause sound crackle and stutter|https://www.resplendence.com/latencymon|b
Ookla.Speedtest.Desktop|Speedtest|PC check and drivers|Tests internet speed and ping|https://www.speedtest.net/apps/windows|
Microsoft.Sysinternals.Autoruns|Autoruns|PC check and drivers|Lists everything that starts with Windows|https://learn.microsoft.com/sysinternals/downloads/autoruns|
Microsoft.Sysinternals.ProcessExplorer|Process Explorer|PC check and drivers|A more detailed Task Manager from Microsoft|https://learn.microsoft.com/sysinternals/downloads/process-explorer|
Wagnardsoft.DisplayDriverUninstaller|DDU|PC check and drivers|Fully removes old graphics drivers|https://www.wagnardsoft.com/display-driver-uninstaller-ddu|t
TechPowerUp.NVCleanstall|NVCleanstall|PC check and drivers|Installs NVIDIA drivers without the extra parts|https://www.techpowerup.com/nvcleanstall/|
Intel.IntelDriverAndSupportAssistant|Intel Driver Assistant|PC check and drivers|Finds driver updates for Intel parts|https://www.intel.com/content/www/us/en/support/detect.html|
FinalWire.AIDA64.Extreme|AIDA64 Extreme|PC check and drivers|Every detail of your PC, 30-day trial|https://www.aida64.com/|x
Unigine.HeavenBenchmark|Heaven Benchmark|PC check and drivers|Older graphics card test, good for comparing|https://benchmark.unigine.com/heaven|b
Unigine.SuperpositionBenchmark|Superposition|PC check and drivers|Heavy graphics card test with a score|https://benchmark.unigine.com/superposition|b
NZXT.CAM|NZXT CAM|PC check and drivers|Fans, lights and temperatures for NZXT parts|https://nzxt.com/software/cam|
MSI.MSICenter|MSI Center|PC check and drivers|Settings and updates for MSI PCs and boards|https://www.msi.com/Landing/MSI-Center|
Asus.ArmouryCrate|Armoury Crate|PC check and drivers|Settings and drivers for ASUS and ROG|https://www.asus.com/supportonly/armoury%20crate/helpdesk_download/|
Lenovo.SystemUpdate|Lenovo System Update|PC check and drivers|Drivers and BIOS for Lenovo PCs|https://support.lenovo.com/solutions/ht003029|
Dell.CommandUpdate|Dell Command Update|PC check and drivers|Drivers and BIOS for Dell business PCs|https://www.dell.com/support/kbdoc/en-us/000177325|
MiniTool.PartitionWizard.Free|MiniTool Partition|PC check and drivers|Resizes and moves partitions. Back up first|https://www.partitionwizard.com/free-partition-manager.html|b
Bitwarden.Bitwarden|Bitwarden|Security|Password manager that syncs to all your devices|https://bitwarden.com/|tb
KeePassXCTeam.KeePassXC|KeePassXC|Security|Password manager that stays on your PC|https://keepassxc.org/|t
Malwarebytes.Malwarebytes|Malwarebytes|Security|Scans for and removes malware|https://www.malwarebytes.com/|tb
Malwarebytes.AdwCleaner|AdwCleaner|Security|Quick scan for adware and unwanted toolbars|https://www.malwarebytes.com/adwcleaner|
Proton.ProtonVPN|Proton VPN|Security|VPN with a free plan|https://protonvpn.com/|tb
Proton.ProtonPass|Proton Pass|Security|Password manager with email aliases|https://proton.me/pass|b
ente-io.auth-desktop|Ente Auth|Security|Two-step login codes with backup|https://ente.io/auth/|
WireGuard.WireGuard|WireGuard|Security|Connects to your own or work VPN server|https://www.wireguard.com/|
Tailscale.Tailscale|Tailscale|Security|Private network between your own devices|https://tailscale.com/|b
Cloudflare.Warp|Cloudflare WARP|Security|Encrypted 1.1.1.1 DNS and internet connection|https://one.one.one.one/|b
IDRIX.VeraCrypt|VeraCrypt|Security|Locks files, drives and USB sticks with a password|https://veracrypt.io/|
DominikReichl.KeePass|KeePass 2|Security|The classic password safe, kept on your PC|https://keepass.info/|
AgileBits.1Password|1Password|Security|Password manager for families, 14-day trial|https://1password.com/|x
Cryptomator.Cryptomator|Cryptomator|Security|Encrypts your files before they go to a cloud|https://cryptomator.org/|
OpenVPNTechnologies.OpenVPNConnect|OpenVPN Connect|Security|Connects to a VPN you were given a file for|https://openvpn.net/client/|
GlassWire.GlassWire|GlassWire|Security|Shows which apps use your internet|https://www.glasswire.com/|b
Henry++.simplewall|simplewall|Security|Lets you choose which apps may go online|https://github.com/henrypp/simplewall|
SUPERAntiSpyware.SUPERAntiSpyware|SUPERAntiSpyware|Security|Second scanner for spyware and adware|https://www.superantispyware.com/|b
Bitdefender.Bitdefender|Bitdefender Free|Security|Antivirus that takes over from Defender|https://www.bitdefender.com/solutions/free.html|b
TheDocumentFoundation.LibreOffice|LibreOffice|Office and documents|Free office: documents, sheets and slides|https://www.libreoffice.org/|t
ONLYOFFICE.DesktopEditors|ONLYOFFICE|Office and documents|Office apps that look like Microsoft Office|https://www.onlyoffice.com/|t
Notion.Notion|Notion|Office and documents|Notes, to-do lists and shared pages online|https://www.notion.com/|tb
Obsidian.Obsidian|Obsidian|Office and documents|Notes kept as plain files on your PC|https://obsidian.md/|t
SumatraPDF.SumatraPDF|SumatraPDF|Office and documents|Small, fast PDF and e-book reader|https://www.sumatrapdfreader.org/|t
Adobe.Acrobat.Reader.64-bit|Adobe Acrobat Reader|Office and documents|The standard PDF reader from Adobe|https://www.adobe.com/acrobat/pdf-reader.html|tb
Foxit.FoxitReader|Foxit PDF Reader|Office and documents|PDF reader with notes and form filling|https://www.foxit.com/pdf-reader/|b
geeksoftwareGmbH.PDF24Creator|PDF24 Creator|Office and documents|Merge, split, shrink and convert PDFs|https://www.pdf24.org/|
Google.GoogleDrive|Google Drive|Office and documents|Google cloud files in File Explorer|https://workspace.google.com/products/drive/|tb
Dropbox.Dropbox|Dropbox|Office and documents|Cloud folder that syncs between devices|https://www.dropbox.com/|b
calibre.calibre|calibre|Office and documents|Sort, convert and send e-books to a reader|https://calibre-ebook.com/|
TrackerSoftware.PDF-XChangeEditor|PDF-XChange Editor|Office and documents|Fast PDF reader with notes and text editing|https://www.pdf-xchange.com/|b
AcroSoftware.CutePDFWriter|CutePDF Writer|Office and documents|A printer that saves everything as PDF|https://www.cutepdf.com/|b
Apache.OpenOffice|OpenOffice|Office and documents|Older office suite, LibreOffice is newer|https://www.openoffice.org/|
JGraph.Draw|draw.io|Office and documents|Draw diagrams, plans and flowcharts|https://www.drawio.com/|
MiKTeX.MiKTeX|MiKTeX|Office and documents|LaTeX for papers and formulas|https://miktex.org/|
Evernote.Evernote|Evernote|Office and documents|Notes and web clips on all your devices|https://evernote.com/|b
Joplin.Joplin|Joplin|Office and documents|Open source notes with encrypted sync|https://joplinapp.org/|
Logseq.Logseq|Logseq|Office and documents|Notes that link to each other, kept on your PC|https://logseq.com/|
Doist.Todoist|Todoist|Office and documents|To-do lists and reminders|https://todoist.com/|b
Anki.Anki|Anki|Office and documents|Flash cards that help you remember|https://apps.ankiweb.net/|
DigitalScholar.Zotero|Zotero|Office and documents|Collects sources and writes your citations|https://www.zotero.org/|
GeoGebra.Classic|GeoGebra|Office and documents|Geometry, graphs and math for school|https://www.geogebra.org/|
Grammarly.Grammarly|Grammarly|Office and documents|Checks spelling and grammar while you type|https://www.grammarly.com/|b
Microsoft.OneDrive|OneDrive|Office and documents|Microsoft's cloud storage, 5 GB free|https://www.microsoft.com/microsoft-365/onedrive/|b
Nextcloud.NextcloudDesktop|Nextcloud|Office and documents|Syncs files with your own cloud server|https://nextcloud.com/|
Google.EarthPro|Google Earth Pro|Office and documents|The whole world in 3D|https://www.google.com/earth/about/|
OpenAI.ChatGPT|ChatGPT|AI apps|OpenAI's assistant for questions and writing|https://chatgpt.com/|tb
Anthropic.Claude|Claude|AI apps|Anthropic's assistant for questions and writing|https://claude.ai/|b
Microsoft.Copilot|Microsoft Copilot|AI apps|Microsoft's AI assistant|https://copilot.microsoft.com/|b
ElementLabs.LMStudio|LM Studio|AI apps|Runs AI models on your own PC, offline|https://lmstudio.ai/|
Ollama.Ollama|Ollama|AI apps|Runs AI models on your PC, for other apps too|https://ollama.com/|
BlenderFoundation.Blender|Blender|Creative|3D models, animation and rendering|https://www.blender.org/|t
GIMP.GIMP.3|GIMP|Creative|Photo and picture editor|https://www.gimp.org/|t
KDE.Krita|Krita|Creative|Digital painting and drawing|https://krita.org/|t
dotPDN.PaintDotNet|Paint.NET|Creative|Easy picture editor, a step up from Paint|https://getpaint.net/|t
Inkscape.Inkscape|Inkscape|Creative|Draws logos and other vector art|https://inkscape.org/|
Canva.Affinity|Affinity|Creative|Photo, design and page layout in one app|https://www.affinity.studio/|b
Figma.Figma|Figma|Creative|Design app and web screens as a team|https://www.figma.com/|b
IrfanSkiljan.IrfanView|IrfanView|Creative|Very small and fast picture viewer|https://www.irfanview.com/|t
XnSoft.XnViewMP|XnView MP|Creative|Views, sorts and converts pictures|https://www.xnview.com/|
FastStone.Viewer|FastStone Image Viewer|Creative|Picture viewer with quick edits|https://www.faststone.org/|
nomacs.nomacs|nomacs|Creative|Simple open source picture viewer|https://nomacs.org/|
darktable.darktable|darktable|Creative|Edits RAW photos, a free Lightroom alternative|https://www.darktable.org/|
RawTherapee.RawTherapee|RawTherapee|Creative|Detailed RAW photo editor|https://www.rawtherapee.com/|
Upscayl.Upscayl|Upscayl|Creative|Makes small pictures larger with AI, on your PC|https://upscayl.org/|t
Bambulab.Bambustudio|Bambu Studio|Creative|Prepares 3D prints for Bambu Lab printers|https://bambulab.com/|
Ultimaker.Cura|UltiMaker Cura|Creative|Prepares 3D prints for most printers|https://ultimaker.com/software/ultimaker-cura/|
Prusa3D.PrusaSlicer|PrusaSlicer|Creative|Prepares 3D prints, for Prusa and others|https://www.prusa3d.com/prusaslicer/|
SoftFever.OrcaSlicer|OrcaSlicer|Creative|3D print slicer with many tuning tests|https://www.orcaslicer.com/|
FreeCAD.FreeCAD|FreeCAD|Creative|Design parts and objects in 3D|https://www.freecad.org/|
Microsoft.VisualStudioCode|VS Code|Coding|Code editor with add-ons for every language|https://code.visualstudio.com/|t
Git.Git|Git|Coding|Keeps the history of your code|https://gitforwindows.org/|t
GitHub.GitHubDesktop|GitHub Desktop|Coding|Use Git and GitHub without typing commands|https://github.com/apps/desktop|t
Python.Python.3.15|Python 3.15|Coding|The Python language, newest version|https://www.python.org/|t
OpenJS.NodeJS.LTS|Node.js LTS|Coding|Runs JavaScript apps, long support version|https://nodejs.org/|t
Microsoft.WindowsTerminal|Windows Terminal|Coding|Command windows in tabs, by Microsoft|https://learn.microsoft.com/windows/terminal/|
Microsoft.PowerShell|PowerShell 7|Coding|The newer PowerShell, next to the built-in one|https://learn.microsoft.com/powershell/|
Notepad++.Notepad++|Notepad++|Coding|Fast text and code editor with tabs|https://notepad-plus-plus.org/|t
Docker.DockerDesktop|Docker Desktop|Coding|Runs apps in containers|https://www.docker.com/products/docker-desktop/|b
Microsoft.VisualStudio.Community|Visual Studio Community|Coding|Full tool for C#, C++ and game code, very large|https://visualstudio.microsoft.com/|
EclipseAdoptium.Temurin.25.JDK|Java 25 JDK (Temurin)|Coding|Tools for writing Java programs|https://adoptium.net/|
Postman.Postman|Postman|Coding|Send test requests to web services|https://www.postman.com/|b
Oracle.VirtualBox|VirtualBox|Coding|Run another system in a window|https://www.virtualbox.org/|
Anysphere.Cursor|Cursor|Coding|Code editor with AI built in|https://cursor.com/|b
SublimeHQ.SublimeText.4|Sublime Text 4|Coding|Very fast code editor, free to try|https://www.sublimetext.com/|x
VSCodium.VSCodium|VSCodium|Coding|VS Code without Microsoft's tracking|https://vscodium.com/|
JetBrains.Toolbox|JetBrains Toolbox|Coding|Gets PyCharm, IntelliJ and the others|https://www.jetbrains.com/toolbox-app/|b
Google.AndroidStudio|Android Studio|Coding|Makes Android apps|https://developer.android.com/studio|
Unity.UnityHub|Unity Hub|Coding|Gets Unity, to make your own games|https://unity.com/|b
ArduinoSA.IDE.stable|Arduino IDE|Coding|Programs Arduino boards|https://www.arduino.cc/|
RProject.R|R|Coding|Language for statistics and charts|https://www.r-project.org/|
GoLang.Go|Go|Coding|Google's programming language|https://go.dev/|
Rustlang.Rustup|Rust (rustup)|Coding|Installs the Rust language|https://rustup.rs/|
Microsoft.DotNet.SDK.10|.NET SDK 10|Coding|Tools for writing .NET and C# programs|https://dotnet.microsoft.com/|
EclipseAdoptium.Temurin.21.JDK|Java 21 JDK (Temurin)|Coding|Java tools, the version many projects use|https://adoptium.net/|
EclipseAdoptium.Temurin.17.JDK|Java 17 JDK (Temurin)|Coding|Java tools for older projects|https://adoptium.net/|
Amazon.Corretto.25.JDK|Amazon Corretto 25|Coding|Amazon's free Java JDK|https://aws.amazon.com/corretto/|
OpenJS.NodeJS|Node.js (newest)|Coding|Newest JavaScript features, LTS is steadier|https://nodejs.org/|
WinSCP.WinSCP|WinSCP|Coding|Copies files to servers (SFTP and FTP)|https://winscp.net/|
Iterate.Cyberduck|Cyberduck|Coding|Files on servers and in cloud storage|https://cyberduck.io/|
PuTTY.PuTTY|PuTTY|Coding|Connects to servers with SSH|https://www.chiark.greenend.org.uk/~sgtatham/putty/|
Mobatek.MobaXterm|MobaXterm|Coding|SSH, remote desktop and files in one window|https://mobaxterm.mobatek.net/|b
WinMerge.WinMerge|WinMerge|Coding|Shows what differs between two files or folders|https://winmerge.org/|
DBeaver.DBeaver.Community|DBeaver|Coding|Opens and edits almost any database|https://dbeaver.io/|b
Insomnia.Insomnia|Insomnia|Coding|Tests web APIs|https://insomnia.rest/|b
WiresharkFoundation.Wireshark|Wireshark|Coding|Shows everything that goes over your network|https://www.wireshark.org/|
Microsoft.VCRedist.2015+.x64|Visual C++ 2015+ x64|Files games need|Needed by most new games and apps|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|t
Microsoft.VCRedist.2015+.x86|Visual C++ 2015+ x86|Files games need|Needed by many 32-bit games and apps|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|t
Microsoft.VCRedist.2013.x64|Visual C++ 2013 x64|Files games need|For 64-bit games from around 2013 to 2015|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.VCRedist.2013.x86|Visual C++ 2013 x86|Files games need|For 32-bit games from around 2013 to 2015|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.VCRedist.2012.x64|Visual C++ 2012 x64|Files games need|For 64-bit games from around 2012|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.VCRedist.2012.x86|Visual C++ 2012 x86|Files games need|For 32-bit games from around 2012|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.VCRedist.2010.x64|Visual C++ 2010 x64|Files games need|For 64-bit games from around 2010|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.VCRedist.2010.x86|Visual C++ 2010 x86|Files games need|For 32-bit games from around 2010|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.DotNet.DesktopRuntime.10|.NET Desktop 10|Files games need|Runs apps made with .NET 10|https://dotnet.microsoft.com/|t
Microsoft.DotNet.DesktopRuntime.9|.NET Desktop 9|Files games need|Runs .NET 9 apps, updates ended Nov 2026|https://dotnet.microsoft.com/|
Microsoft.DotNet.DesktopRuntime.8|.NET Desktop 8|Files games need|Runs .NET 8 apps, updates ended Nov 2026|https://dotnet.microsoft.com/|t
Microsoft.DirectX|DirectX old game files|Files games need|DirectX 9, 10 and 11 files for older games|https://www.microsoft.com/en-us/download/details.aspx?id=35|t
Microsoft.XNARedist|XNA Framework 4.0|Files games need|Needed by some older indie games|https://www.microsoft.com/en-us/download/details.aspx?id=20914|
EclipseAdoptium.Temurin.21.JRE|Java 21 (Temurin)|Files games need|Runs Java apps and many Minecraft tools|https://adoptium.net/|
Microsoft.VCRedist.2008.x64|Visual C++ 2008 x64|Files games need|For 64-bit games from around 2008|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.VCRedist.2008.x86|Visual C++ 2008 x86|Files games need|For games from around 2008|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.VCRedist.2005.x64|Visual C++ 2005 x64|Files games need|For 64-bit games from around 2006|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.VCRedist.2005.x86|Visual C++ 2005 x86|Files games need|For games from around 2006|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.DotNet.AspNetCore.10|ASP.NET Core 10|Files games need|For server tools made with .NET 10|https://dotnet.microsoft.com/|
Microsoft.DotNet.AspNetCore.8|ASP.NET Core 8|Files games need|For server tools made with .NET 8|https://dotnet.microsoft.com/|
Microsoft.EdgeWebView2Runtime|Edge WebView2|Files games need|Many apps show their pages with it|https://developer.microsoft.com/microsoft-edge/webview2/|
Microsoft.VSTOR|Office tools runtime (VSTO)|Files games need|For add-ins in Word and Excel|https://learn.microsoft.com/visualstudio/vsto/|
EclipseAdoptium.Temurin.25.JRE|Java 25 (Temurin)|Files games need|Runs the newest Minecraft and Java apps|https://adoptium.net/|
EclipseAdoptium.Temurin.17.JRE|Java 17 (Temurin)|Files games need|For Minecraft 1.18 to 1.20.4|https://adoptium.net/|
EclipseAdoptium.Temurin.8.JRE|Java 8 (Temurin)|Files games need|For Minecraft 1.16 and older, and old Java apps|https://adoptium.net/|
'@

# Sets: one click ticks these apps. You still see the list and choose before anything installs.
$script:AppSets = @(
    @{ Name = 'Everyday'; Text = 'A browser, music, video, files and documents'
       Ids = @('Google.Chrome', 'VideoLAN.VLC', '7zip.7zip', 'Spotify.Spotify', 'SumatraPDF.SumatraPDF', 'voidtools.Everything', 'Telegram.TelegramDesktop') },
    @{ Name = 'Gaming'; Text = 'Launchers, voice chat and the files games need'
       Ids = @('Valve.Steam', 'EpicGames.EpicGamesLauncher', 'Discord.Discord', 'Guru3D.Afterburner', 'Guru3D.RTSS', 'Microsoft.VCRedist.2015+.x64', 'Microsoft.VCRedist.2015+.x86', 'Microsoft.DirectX') },
    @{ Name = 'Creator'; Text = 'Recording, editing and drawing'
       Ids = @('OBSProject.OBSStudio', 'Audacity.Audacity', 'HandBrake.HandBrake', 'KDE.Kdenlive', 'GIMP.GIMP.3', 'BlenderFoundation.Blender', 'ShareX.ShareX') },
    @{ Name = 'Office and school'; Text = 'Documents, notes and PDFs'
       Ids = @('TheDocumentFoundation.LibreOffice', 'Obsidian.Obsidian', 'SumatraPDF.SumatraPDF', 'Zoom.Zoom', '7zip.7zip', 'geeksoftwareGmbH.PDF24Creator') },
    @{ Name = 'Coding'; Text = 'Editor, Git and languages'
       Ids = @('Microsoft.VisualStudioCode', 'Git.Git', 'GitHub.GitHubDesktop', 'OpenJS.NodeJS.LTS', 'Python.Python.3.15', 'Microsoft.WindowsTerminal') },
    @{ Name = 'Check this PC'; Text = 'Temperatures, drive health and part details'
       Ids = @('REALiX.HWiNFO', 'CPUID.CPU-Z', 'TechPowerUp.GPU-Z', 'CrystalDewWorld.CrystalDiskInfo', 'OCBase.OCCT.Personal') })

# The logos of the apps above, in one picture: 14 in a row, 64 x 64 each, in the order of the list.
# It is used only when it is exactly this picture.
$script:IconHash = 'd623ee14efc01cf6af2834f650378274615dc7c44f3153fa0aa627a9af45e8c5'
$script:IconUrl = 'https://github.com/iTempzy/RigCare/releases/download/v{0}/app-icons.png'
# The font of the window: Inter, free for everybody (SIL Open Font License, images/inter-license.txt)
$script:FontHash = 'dc04d6b65f58e20b4a08e51df0e8c91c1f3decc9aaf7c6c92ff6c128531637ec'
$script:FontUrl = 'https://github.com/iTempzy/RigCare/releases/download/v{0}/inter.ttc'
