<# : RigCare - made by Temp
@echo off
setlocal
set "RIGCARE_SELF=%~f0"
title RigCare - made by Temp
fltmc >nul 2>&1 || (
    echo.
    echo   RigCare needs admin rights to clean Windows' own temp folders.
    echo   Click "Yes" on the Windows prompt.
    powershell -NoProfile -Command "try { Start-Process -FilePath $env:RIGCARE_SELF -Verb RunAs -ErrorAction Stop } catch { exit 1 }" || (
        echo.
        echo   Nothing was done, because admin rights were not given.
        echo   Run it again and click "Yes" on the Windows prompt.
        echo.
        pause
    )
    exit /b
)
powershell -NoProfile -ExecutionPolicy Bypass -Command "& ([ScriptBlock]::Create([IO.File]::ReadAllText($env:RIGCARE_SELF)))"
exit /b
#>

# =============================================================================
#  RIGCARE  -  made by Temp
#  Copyright (c) 2026 Temp. All rights reserved. See the LICENSE file.
#
#  The lines above only start this file as admin. Everything below is the
#  PowerShell that does the work. Open the file in Notepad to read all of it.
#
#  [Q] Quick Boost     cleanup, old shaders and the recommended tweaks in one
#                      go. Shows the list first and asks once.
#  [1] PC Cleanup      temp files, browser and app caches, crash dumps,
#                      Windows Update leftovers, old installer files.
#                      Shows what it found and asks before deleting. Can
#                      close open apps first (it asks, and warns you).
#                      H runs Windows' own health scan (DISM, then
#                      sfc /scannow) and then asks: restart now or later?
#  [2] Shader Cleanup  GPU shader cache files your games stopped using: kept
#                      if used in the last 30 days (90 days, by last change,
#                      when Windows does not record when files are opened).
#  [3] Speed Tweaks    PC check (RAM speed, refresh rate, drivers, restarts,
#                      drive health...) plus safe gaming tweaks you pick one
#                      by one, a GPU guide for your card and a PC report.
#                      The old values are saved first, so "Revert" puts them
#                      all back. A System Restore point is offered too.
#  [4] Startup Apps    choose what starts with Windows (same switch as
#                      Task Manager > Startup apps).
#  [5] Bloatware       removes preinstalled apps you tick. "Restore" puts
#                      them back.
#  [6] Game Check      what slows your PC down right now (it can close an app,
#                      after asking), an internet check (ping) and a game
#                      files check (Visual C++ and DirectX). Its F key
#                      installs missing Visual C++ from Microsoft with winget,
#                      after you say yes. DNS: flush it, or pick Automatic,
#                      Cloudflare, Google or Quad9 (it tests which is fastest).
#  [7] Tips            what to run and when, and an app update check.
#
#  Press ? (or F1) on a screen to see what each item does and its downside.
#  Internet: once a day it asks GitHub for RigCare's newest version number.
#  Nothing about you or your PC is sent.
#
#  Never touched: your own files, game saves, passwords, logins, browser
#  history and bookmarks, Spotify songs. Caches of open apps are skipped
#  (unless you let it close them), files in use are skipped, files newer than
#  24 hours in temp folders are kept, and folder links are never followed.
# =============================================================================

# Many checks below expect missing folders, apps or settings, so errors are
# quiet by default. Every change is checked after it is made (each tweak is
# read back, each deleted file is counted), so a failure is shown, not hidden.
$ErrorActionPreference = 'SilentlyContinue'
$ProgressPreference    = 'SilentlyContinue'

$script:Version = '1.3'
$script:IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
$script:Files = 0

# Drawing characters, made from their codes so this file stays plain text
$script:BLK = [string][char]0x2588
$script:SHD = [string][char]0x2591
$script:HL  = [string][char]0x2500
$script:HHL = [string][char]0x2501
$script:DHL = [string][char]0x2550
$script:ARW = [string][char]0x2192

$script:Font = @{
    'R' = @('#### ', '#   #', '#### ', '#  # ', '#   #')
    'I' = @('#####', '  #  ', '  #  ', '  #  ', '#####')
    'G' = @(' ####', '#    ', '#  ##', '#   #', ' ####')
    'C' = @(' ####', '#    ', '#    ', '#    ', ' ####')
    'A' = @(' ### ', '#   #', '#####', '#   #', '#   #')
    'E' = @('#####', '#    ', '#### ', '#    ', '#####')
}

$script:GroupOrder = @(
    'Temporary files', 'Windows Update leftovers', 'Crash dumps and error reports', 'Browser caches',
    'Discord cache', 'Game and launcher caches', 'App caches', 'Leftover installers')

# ----------------------------------------------------------------- screen --

function Say([string]$Text = '', [string]$Color = 'Gray') {
    Write-Host $Text -ForegroundColor $Color
}

# Say-Parts 'text' Color 'text' Color ...  (one line, several colors)
function Say-Parts {
    for ($i = 0; $i -lt $args.Count; $i += 2) {
        Write-Host $args[$i] -ForegroundColor $args[$i + 1] -NoNewline
    }
    Write-Host ''
}

function Show-Line([string]$Color = 'DarkGray') {
    Write-Host ('  ' + ($script:HL * 55)) -ForegroundColor $Color
}

function Show-Logo {
    Write-Host ''
    for ($r = 0; $r -lt 5; $r++) {
        $a = (@('R', 'I', 'G') | ForEach-Object { $script:Font[$_][$r] }) -join ' '
        $b = (@('C', 'A', 'R', 'E') | ForEach-Object { $script:Font[$_][$r] }) -join ' '
        Write-Host '  ' -NoNewline
        Write-Host ($a.Replace('#', $script:BLK)) -ForegroundColor Magenta -NoNewline
        Write-Host '   ' -NoNewline
        Write-Host ($b.Replace('#', $script:BLK)) -ForegroundColor Cyan
    }
    $left = 'v' + $script:Version
    Write-Host ('  ' + $left + (' ' * (55 - $left.Length - 12))) -ForegroundColor DarkGray -NoNewline
    Write-Host 'made by ' -ForegroundColor Gray -NoNewline
    Write-Host 'Temp' -ForegroundColor Magenta
}

function Show-Title([string]$Title) {
    Write-Host ''
    Write-Host ('  ' + ($script:DHL * 3) + ' ') -ForegroundColor Magenta -NoNewline
    Write-Host $Title -ForegroundColor White -NoNewline
    Write-Host (' ' + ($script:DHL * [math]::Max(3, 50 - $Title.Length))) -ForegroundColor Magenta
    Write-Host ''
}

# One-line logo, for the screens with long lists
function Show-SmallLogo {
    Write-Host ''
    Write-Host '  RIG' -ForegroundColor Magenta -NoNewline
    Write-Host 'CARE' -ForegroundColor Cyan -NoNewline
    $left = '  RIGCARE  v' + $script:Version
    Write-Host ('  v' + $script:Version + (' ' * (55 - $left.Length - 12))) -ForegroundColor DarkGray -NoNewline
    Write-Host 'made by ' -ForegroundColor Gray -NoNewline
    Write-Host 'Temp' -ForegroundColor Magenta
}

function Show-Screen([string]$Title, [bool]$Small = $false) {
    try { Clear-Host } catch {}
    if ($Small) { Show-SmallLogo } else { Show-Logo }
    if ($Title) { Show-Title $Title } else { Write-Host '' }
}

# A row like:   Browser caches ...................   730 MB
function Show-Row([string]$Label, [string]$Value, [string]$ValueColor = 'White', [string]$LabelColor = 'Gray', [int]$Width = 40) {
    $n = [math]::Max(2, $Width - $Label.Length)
    Write-Host ('   ' + $Label + ' ') -ForegroundColor $LabelColor -NoNewline
    Write-Host ('.' * $n) -ForegroundColor DarkGray -NoNewline
    Write-Host (' ' + $Value) -ForegroundColor $ValueColor
}

function Show-Box([string]$Big, [string]$Small, [string]$Color = 'Green') {
    $line = '  ' + ($script:DHL * 55)
    Write-Host ''
    Write-Host $line -ForegroundColor $Color
    Write-Host '     ' -NoNewline
    Write-Host $Big -ForegroundColor $Color -NoNewline
    Write-Host ('      ' + $Small) -ForegroundColor White
    Write-Host $line -ForegroundColor $Color
}

# Show-Keys 'Y' 'Clean now' 'N' 'Back'
function Show-Keys {
    Write-Host '   ' -NoNewline
    for ($i = 0; $i -lt $args.Count; $i += 2) {
        Write-Host (' ' + $args[$i] + ' ') -ForegroundColor Black -BackgroundColor DarkCyan -NoNewline
        Write-Host (' ' + $args[$i + 1] + '   ') -ForegroundColor White -NoNewline
    }
    Write-Host ''
}

function Show-Progress([int]$Done, [int]$Total, [string]$Label) {
    $w = 30
    $pct = $Done / [math]::Max(1, $Total)
    $f = [int][math]::Round($w * $pct)
    if ($Label.Length -gt 30) { $Label = $Label.Substring(0, 30) }
    Write-Host "`r   " -NoNewline
    Write-Host ($script:BLK * $f) -ForegroundColor Cyan -NoNewline
    Write-Host ($script:SHD * ($w - $f)) -ForegroundColor DarkGray -NoNewline
    Write-Host (' {0,3}%  {1,-30}' -f [int](100 * $pct), $Label) -ForegroundColor DarkGray -NoNewline
}

function Clear-ProgressLine {
    Write-Host ("`r" + (' ' * 78) + "`r") -NoNewline
}

function Read-Key {
    try { while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) } } catch {}
    return (Convert-Key ([Console]::ReadKey($true)))
}

# Turns a key press into the short name the menus use
function Convert-Key([ConsoleKeyInfo]$k) {
    if ($k.Key -eq [ConsoleKey]::Escape) { return 'esc' }
    if ($k.Key -eq [ConsoleKey]::Enter) { return 'enter' }
    if ($k.Key -eq [ConsoleKey]::LeftArrow -or $k.Key -eq [ConsoleKey]::PageUp) { return 'left' }
    if ($k.Key -eq [ConsoleKey]::RightArrow -or $k.Key -eq [ConsoleKey]::PageDown) { return 'right' }
    if ($k.Key -eq [ConsoleKey]::F1) { return '?' }
    $ch = [string]$k.KeyChar
    if ($ch -eq '?') { return '?' }
    if ($ch -match '^[0-9]$') { return $ch }
    # Number keys also count by the key itself, so they work without Shift on
    # AZERTY keyboards (where the top row types & e " ' ( first)
    $code = [int]$k.Key
    if ($code -ge 48 -and $code -le 57) { return [string]($code - 48) }     # 0-9 above the letters
    if ($code -ge 96 -and $code -le 105) { return [string]($code - 96) }    # 0-9 on the number pad
    # Letter keys on non-Latin keyboards (Russian, Greek...): go by the key
    if ([int][char]$k.KeyChar -gt 127 -and $code -ge 65 -and $code -le 90) { return ([string][char]$code).ToLower() }
    return $ch.ToLower()
}

function Read-Choice([string[]]$Keys) {
    while ($true) {
        $k = Read-Key
        if ($Keys -contains $k) { return $k }
    }
}

function Ask-YesNo([string]$Question) {
    Write-Host ''
    Write-Host ('   ' + $Question + '  ') -ForegroundColor White -NoNewline
    Write-Host '[Y/N] ' -ForegroundColor Cyan -NoNewline
    $k = Read-Choice @('y', 'n', 'esc')
    if ($k -eq 'y') { Write-Host 'Yes' -ForegroundColor Green; return $true }
    Write-Host 'No' -ForegroundColor DarkGray
    return $false
}

function Wait-Back([string]$Text = 'Press any key to go back to the menu') {
    Write-Host ''
    Write-Host ('   ' + $Text) -ForegroundColor DarkGray
    [void](Read-Key)
}

# After a job: what to expect from it, honestly (no "+50% FPS" promises)
function Show-Meaning([string[]]$Lines) {
    $Lines = @($Lines | Where-Object { $_ })
    if ($Lines.Count -eq 0) { return }
    Say ''
    Say '   WHAT THIS MEANS FOR YOU' Cyan
    foreach ($l in $Lines) { Say ('   ' + $l) }
}

# A "?" page: each item with what it does, what you notice, and the downside.
# $Items is a list of string lists: the first string is the title.
function Show-Help([string]$Title, [string[]]$Intro, $Items) {
    Show-Screen ('HELP: ' + $Title) $true
    foreach ($l in @($Intro)) { Say ('   ' + $l) }
    if (@($Intro).Count -gt 0) { Say '' }
    foreach ($it in $Items) {
        Say ('   ' + $it[0]) Cyan
        for ($i = 1; $i -lt $it.Count; $i++) { Say ('      ' + $it[$i]) }
    }
    Wait-Back 'Press any key to go back'
}

# ----------------------------------------------------------------- helpers --

function Format-Size([double]$Bytes) {
    if ($Bytes -ge 1TB) { return ('{0:N2} TB' -f ($Bytes / 1TB)) }
    if ($Bytes -ge 10GB) { return ('{0:N1} GB' -f ($Bytes / 1GB)) }
    if ($Bytes -ge 1GB) { return ('{0:N2} GB' -f ($Bytes / 1GB)) }
    if ($Bytes -ge 1MB) { return ('{0:N0} MB' -f ($Bytes / 1MB)) }
    if ($Bytes -gt 0) { return ('{0:N0} KB' -f [math]::Max(1, $Bytes / 1KB)) }
    return '0 MB'
}

function Format-Col([double]$Bytes) { '{0,9}' -f (Format-Size $Bytes) }

function Get-DateText([datetime]$Date) {
    $Date.ToString('d MMM yyyy', [Globalization.CultureInfo]::InvariantCulture)
}

function Get-FreeBytes {
    try { return [double](New-Object IO.DriveInfo $env:SystemDrive).TotalFreeSpace } catch { return 0.0 }
}

function Get-Drives {
    @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | Where-Object { $_.Size -gt 1GB } | Sort-Object DeviceID)
}

# Whose caches to clean: the person signed in to this desktop (even when an
# admin account had to approve the admin prompt).
function Get-TargetUser {
    $me = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $sid = $me
    $session = [Diagnostics.Process]::GetCurrentProcess().SessionId
    try {
        $explorer = @(Get-CimInstance Win32_Process -Filter "Name='explorer.exe'" | Where-Object { $_.SessionId -eq $session })[0]
        if ($explorer) {
            $owner = Invoke-CimMethod -InputObject $explorer -MethodName GetOwnerSid
            if ($owner.Sid) { $sid = $owner.Sid }
        }
    } catch {}
    if ($sid -ne $me) {
        $prof = $null
        try { $prof = (Get-ItemProperty -LiteralPath "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\$sid" -ErrorAction Stop).ProfileImagePath } catch {}
        if ($prof -and (Test-Path -LiteralPath $prof)) {
            $hive = "Registry::HKEY_USERS\$sid"
            $sf = $null
            try { $sf = Get-ItemProperty -LiteralPath "$hive\Software\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders" -ErrorAction Stop } catch {}
            $local = if ($sf -and $sf.'Local AppData') { $sf.'Local AppData' } else { Join-Path $prof 'AppData\Local' }
            $roam = if ($sf -and $sf.AppData) { $sf.AppData } else { Join-Path $prof 'AppData\Roaming' }
            $desk = if ($sf -and $sf.Desktop) { $sf.Desktop } else { Join-Path $prof 'Desktop' }
            return [pscustomobject]@{ Sid = $sid; Profile = $prof; Local = $local; Roaming = $roam; Desktop = $desk
                                      Temp = (Join-Path $local 'Temp'); Reg = $hive; Other = $true; Session = $session }
        }
    }
    return [pscustomobject]@{ Sid = $me; Profile = $env:USERPROFILE; Local = $env:LOCALAPPDATA; Roaming = $env:APPDATA
                              Desktop = [Environment]::GetFolderPath('Desktop')
                              Temp = $env:TEMP; Reg = 'HKCU:'; Other = $false; Session = $session }
}

# Remembers when each cleanup last ran, for the reminders in the menu.
# Where RigCare keeps its data. Before v1.3 it was called PC Cleaner: that folder
# is renamed once (nothing deleted), so the saved settings and undo backups come
# along. Directory.Move renames in one step: it moves everything or changes
# nothing (Move-Item can leave an empty new folder behind when it fails).
# If it cannot be renamed (a file in it is open), the old folder is used.
function Get-DataFolder([string]$Local) {
    $new = Join-Path $Local 'RigCare by Temp'
    $old = Join-Path $Local 'PC Cleaner by Temp'
    if (-not (Test-Path -LiteralPath $old)) { return $new }
    if (@(Get-ChildItem -LiteralPath $new -Force -ErrorAction SilentlyContinue).Count -gt 0) { return $new }
    try {
        # an empty new folder is in the way: Directory.Delete without -Recurse refuses one with files in it
        if (Test-Path -LiteralPath $new) { [IO.Directory]::Delete($new) }
        [IO.Directory]::Move($old, $new)
        return $new
    } catch { return $old }
}

function Get-State {
    $s = [ordered]@{ LastPc = ''; LastShader = ''; LastDeep = ''; LastTweaks = ''; TotalFreed = 0.0
                     LastUpdateCheck = ''; LatestVersion = ''; LastHealth = ''; DnsBackup = '' }
    try {
        $j = [IO.File]::ReadAllText($script:StateFile) | ConvertFrom-Json
        foreach ($k in @($s.Keys)) {
            if ($null -ne $j.$k -and '' -ne [string]$j.$k) { $s[$k] = $j.$k }
        }
    } catch {}
    return $s
}

function Save-State($State) {
    try {
        $dir = Split-Path -Parent $script:StateFile
        if (-not (Test-Path -LiteralPath $dir)) { [void](New-Item -ItemType Directory -Path $dir -Force) }
        [IO.File]::WriteAllText($script:StateFile, ([pscustomobject]$State | ConvertTo-Json))
    } catch {}
}

function Get-DaysSince($Value) {
    if (-not $Value) { return $null }
    try {
        $d = if ($Value -is [datetime]) { $Value } else { [datetime]::Parse([string]$Value, [Globalization.CultureInfo]::InvariantCulture) }
        return [int]((Get-Date).Date - $d.Date).TotalDays
    } catch { return $null }
}

function Get-AgoText($Days) {
    if ($null -eq $Days) { return 'never run' }
    if ($Days -le 0) { return 'today' }
    if ($Days -eq 1) { return 'yesterday' }
    return "$Days days ago"
}

# ------------------------------------------------------------ file walking --

# All files under a folder. Folder links (junctions) are not followed.
function Get-FilesSafe([IO.DirectoryInfo]$Dir) {
    $list = New-Object System.Collections.Generic.List[IO.FileInfo]
    $stack = New-Object System.Collections.Generic.Stack[IO.DirectoryInfo]
    $stack.Push($Dir)
    while ($stack.Count -gt 0) {
        $d = $stack.Pop()
        $kids = @()
        try { $kids = $d.GetFileSystemInfos() } catch {}
        foreach ($k in $kids) {
            if ($k.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
            if ($k -is [IO.DirectoryInfo]) { $stack.Push($k) } else { $list.Add($k) }
        }
    }
    return , $list
}

# Measures (or deletes) a file or folder tree and returns its size in bytes.
# A folder link is removed as a link only, never followed.
# With a cutoff time, every single file and folder made or changed after it is
# kept (an app may still need it), however deep it sits: a folder's own date
# does not always change when a file inside it changes.
function Invoke-Tree([IO.FileSystemInfo]$Item, [bool]$Delete, $Cutoff = $null) {
    if ($null -ne $Cutoff) {
        if ($Item.CreationTime -gt $Cutoff) { return 0.0 }                                  # made recently (a new folder too)
        if ($Item -is [IO.FileInfo] -and $Item.LastWriteTime -gt $Cutoff) { return 0.0 }   # changed recently
    }
    if ($Item -is [IO.DirectoryInfo]) {
        $bytes = 0.0
        if (-not ($Item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            $kids = @()
            try { $kids = $Item.GetFileSystemInfos() } catch {}
            foreach ($c in $kids) { $bytes += Invoke-Tree $c $Delete $Cutoff }
        }
        # Delete() without "recursive" only removes an EMPTY folder: a folder
        # that still holds a kept or locked file stays where it is.
        if ($Delete) { try { $Item.Delete() } catch {} }
        return $bytes
    }
    $len = [double]$Item.Length
    if (-not $Delete) { $script:Files++; return $len }
    try {
        if ($Item.Attributes -band [IO.FileAttributes]::ReadOnly) { $Item.Attributes = [IO.FileAttributes]::Normal }
        $Item.Delete()
        $script:Files++
        return $len
    } catch { return 0.0 }
}

# ---------------------------------------------------------- PC Cleanup list --

function New-Target {
    param([string]$Group, [string]$Name, [string[]]$Paths = @(), [string[]]$Procs = @(), [double]$MinAge = 0,
          [string[]]$Exclude = @(), [string]$Filter = '*', [string]$App = '', [string]$Special = '',
          [switch]$Admin, [switch]$Optional, [switch]$Game)
    if (-not $App) { $App = $Name }
    [pscustomobject]@{ Group = $Group; Name = $Name; Paths = $Paths; Procs = $Procs; MinAge = $MinAge
                       Exclude = $Exclude; Filter = $Filter; App = $App; Special = $Special; Game = [bool]$Game
                       Admin = [bool]$Admin; Optional = [bool]$Optional; Bytes = 0.0; Files = 0; Freed = 0.0; Open = $null }
}

function Get-CleanupTargets {
    $L = $script:U.Local
    $R = $script:U.Roaming
    $W = $env:SystemRoot
    $list = @()

    # Windows. Temp files newer than 24 hours are left alone (an app may still need them).
    # The "claude" folder holds the live work files of the Claude desktop app and
    # Claude Code (AI assistants); it is skipped so a running session never breaks.
    $list += New-Target 'Temporary files' 'Temp files (your account)' @($script:U.Temp) -MinAge 24 -Exclude @('claude')
    $list += New-Target 'Temporary files' 'Temp files (Windows)' @("$W\Temp") -MinAge 24 -Admin
    $list += New-Target 'Temporary files' 'Installer temp files' @("$L\SquirrelTemp") -MinAge 24
    $list += New-Target 'Windows Update leftovers' 'Windows Update downloads' @("$W\SoftwareDistribution\Download") -MinAge 24 -Admin
    $list += New-Target 'Windows Update leftovers' 'Delivery Optimization cache' -Special 'do' -Admin
    $list += New-Target 'Crash dumps and error reports' 'Crash dumps and error reports' @(
        "$L\CrashDumps", "$L\Microsoft\Windows\WER\ReportArchive", "$L\Microsoft\Windows\WER\ReportQueue",
        "$env:ProgramData\Microsoft\Windows\WER\ReportArchive", "$env:ProgramData\Microsoft\Windows\WER\ReportQueue",
        "$W\Minidump", "$W\MEMORY.DMP")

    # Browsers: cache only. History, passwords, logins (cookies) and bookmarks stay.
    $parts = @('Cache', 'Code Cache', 'GPUCache', 'DawnCache', 'DawnGraphiteCache', 'DawnWebGPUCache',
               'Service Worker\CacheStorage', 'Service Worker\ScriptCache')
    $chromium = @(
        @('Brave', "$L\BraveSoftware\Brave-Browser\User Data", 'brave'),
        @('Chrome', "$L\Google\Chrome\User Data", 'chrome'),
        @('Edge', "$L\Microsoft\Edge\User Data", 'msedge'),
        @('Vivaldi', "$L\Vivaldi\User Data", 'vivaldi'))
    foreach ($b in $chromium) {
        if (-not (Test-Path -LiteralPath $b[1])) { continue }
        $p = @($parts | ForEach-Object { Join-Path $b[1] "*\$_" }) + @(Join-Path $b[1] 'component_crx_cache')
        $list += New-Target 'Browser caches' "$($b[0]) cache" $p -Procs @($b[2]) -App $b[0]
    }
    foreach ($o in @(@('Opera', 'Opera Stable'), @('Opera GX', 'Opera GX Stable'))) {
        $roots = @("$R\Opera Software\$($o[1])", "$L\Opera Software\$($o[1])") | Where-Object { Test-Path -LiteralPath $_ }
        if (-not $roots) { continue }
        $p = foreach ($root in $roots) { foreach ($x in $parts) { Join-Path $root $x; Join-Path $root "*\$x" } }
        $list += New-Target 'Browser caches' "$($o[0]) cache" @($p) -Procs @('opera') -App $o[0]
    }
    if (Test-Path -LiteralPath "$L\Mozilla\Firefox\Profiles") {
        $list += New-Target 'Browser caches' 'Firefox cache' @("$L\Mozilla\Firefox\Profiles\*\cache2") -Procs @('firefox') -App 'Firefox'
    }

    foreach ($d in @(@('Discord', 'discord', 'Discord'), @('Discord PTB', 'discordptb', 'DiscordPTB'), @('Discord Canary', 'discordcanary', 'DiscordCanary'))) {
        $root = Join-Path $R $d[1]
        if (-not (Test-Path -LiteralPath $root)) { continue }
        $list += New-Target 'Discord cache' "$($d[0]) cache" @("$root\Cache", "$root\Code Cache", "$root\GPUCache") -Procs @($d[2]) -App $d[0]
    }

    # Games and launchers
    $steam = $null
    try { $steam = (Get-ItemProperty -LiteralPath ($script:U.Reg + '\Software\Valve\Steam') -ErrorAction Stop).SteamPath } catch {}
    $sp = @("$L\Steam\htmlcache")
    if ($steam) { $steam = $steam -replace '/', '\'; $sp += @("$steam\appcache\httpcache", "$steam\logs", "$steam\dumps") }
    $list += New-Target 'Game and launcher caches' 'Steam web cache and logs' $sp -Procs @('steam', 'steamwebhelper') -App 'Steam'
    $list += New-Target 'Game and launcher caches' 'Epic Games web cache' @("$L\EpicGamesLauncher\Saved\webcache*") -Procs @('EpicGamesLauncher', 'EpicWebHelper') -App 'Epic Games'
    $list += New-Target 'Game and launcher caches' 'Roblox update downloads' @("$L\Roblox\Downloads") -Procs @('RobloxPlayerBeta', 'RobloxStudioBeta') -App 'Roblox' -Game
    $list += New-Target 'Game and launcher caches' 'Minecraft launcher web cache' @("$R\.minecraft\webcache2") -Procs @('MinecraftLauncher', 'Minecraft') -App 'Minecraft Launcher' -Game
    $list += New-Target 'Game and launcher caches' 'Medal cache' @("$R\Medal\Cache", "$R\Medal\Code Cache", "$R\Medal\GPUCache") -Procs @('Medal*') -App 'Medal'
    $list += New-Target 'Game and launcher caches' 'Overwolf cache' @("$L\Overwolf\CefBrowserCache") -Procs @('Overwolf*') -App 'Overwolf'

    $list += New-Target 'App caches' 'VS Code cache' @("$R\Code\Cache", "$R\Code\CachedData", "$R\Code\Code Cache", "$R\Code\GPUCache", "$R\Code\CachedExtensionVSIXs", "$R\Code\logs") -Procs @('Code') -App 'VS Code'

    # Installers that already finished
    $list += New-Target 'Leftover installers' 'LM Studio update files' @("$L\lm-studio-updater\pending", "$L\lm-studio-updater\installer.exe") -MinAge 24 -Procs @('LM Studio') -App 'LM Studio'
    $list += New-Target 'Leftover installers' 'CurseForge update files' @("$L\curseforge-updater\pending", "$L\curseforge-updater\installer.exe") -MinAge 24 -Procs @('CurseForge') -App 'CurseForge'
    # Driver packages unpacked in the last 24 hours are kept: the install may not be finished
    $list += New-Target 'Leftover installers' 'AMD driver installer files' @("$env:SystemDrive\AMD") -MinAge 24 -Admin
    $list += New-Target 'Leftover installers' 'NVIDIA driver installer files' @("$env:SystemDrive\NVIDIA") -MinAge 24 -Admin

    # Asked separately
    $list += New-Target 'Fortnite' 'Fortnite auto-saved replays' @("$L\FortniteGame\Saved\Demos") -Filter 'UnsavedReplay-*' -Procs @('FortniteClient*', 'FortniteLauncher') -App 'Fortnite' -Special 'fortnite' -Optional -Game
    return $list
}

# Never closed by this tool, whatever a cleanup target lists: Windows itself,
# consoles (this window runs in one) and game anti-cheat.
$script:NeverClose = @('explorer', 'dwm', 'csrss', 'winlogon', 'lsass', 'services', 'svchost', 'sihost', 'ctfmon',
                       'powershell', 'pwsh', 'cmd', 'conhost', 'WindowsTerminal', 'OpenConsole', 'msedgewebview2',
                       'vgc', 'vgtray', 'EasyAntiCheat', 'EasyAntiCheat_EOS', 'BEService', 'FACEIT', 'faceitservice')

# The processes of a cleanup target that run on THIS desktop (the signed-in person's session)
function Get-AppProcs($Target) {
    if (@($Target.Procs).Count -eq 0) { return @() }
    @(Get-Process -Name $Target.Procs -ErrorAction SilentlyContinue |
      Where-Object { $_.SessionId -eq $script:U.Session -and $script:NeverClose -notcontains $_.ProcessName })
}

function Get-OpenApp($Target) {
    if (@(Get-AppProcs $Target).Count -gt 0) { return $Target.App }
    return $null
}

# This window and every program that started it (a terminal, VS Code...): never closed
function Get-ProtectedIds {
    $parent = @{}
    foreach ($p in @(Get-CimInstance Win32_Process)) { $parent[[int]$p.ProcessId] = [int]$p.ParentProcessId }
    $ids = @()
    $id = [int]$PID
    while ($id -gt 0 -and $ids -notcontains $id -and $ids.Count -lt 32) {
        $ids += $id
        if (-not $parent.ContainsKey($id)) { break }
        $id = $parent[$id]
    }
    return , $ids
}

# Closes the apps that kept caches from being cleaned: politely first, then
# (only if you say yes) by force for apps that stay in the tray. Returns the
# targets whose apps are closed now. Each step asks first.
function Close-OpenApps($Open) {
    Show-Screen 'CLOSE OPEN APPS'
    $protect = Get-ProtectedIds
    $todo = @(); $kept = @()
    foreach ($t in $Open) {
        $procs = @(Get-AppProcs $t)
        if (@($procs | Where-Object { $protect -contains $_.Id }).Count -gt 0) { $kept += $t.App } else { $todo += $t }
    }
    $apps = @($todo | Where-Object { -not $_.Game } | ForEach-Object { $_.App } | Select-Object -Unique)
    $games = @($todo | Where-Object { $_.Game } | ForEach-Object { $_.App } | Select-Object -Unique)
    if ($kept.Count -gt 0) {
        Say ('   Staying open: ' + (($kept | Select-Object -Unique) -join ', ') + ' (this RigCare window runs inside it).') DarkGray
        Say ''
    }
    if ($apps.Count + $games.Count -eq 0) {
        Say '   Nothing else to close.' Green
        Wait-Back
        return @()
    }
    Say '   These apps are open, so their caches were skipped:' White
    Say ('      ' + (@($apps) + @($games) -join ', ')) Cyan
    Say ''
    Say '   Closing an app can lose work you have not saved (in a browser or an' Yellow
    Say '   editor), stop downloads and updates (Steam, Epic) and end Discord calls.' Yellow
    Say '   Save your work first.' Yellow
    if ($games.Count -gt 0) {
        Say ''
        Say ('   ' + ($games -join ', ') + ' is running: closing it ends your match or session.') Red
    }
    $chosen = @()
    if ($apps.Count -gt 0 -and (Ask-YesNo ('Close ' + ($apps -join ', ') + ' now?'))) {
        $chosen += @($todo | Where-Object { -not $_.Game })
    }
    if ($games.Count -gt 0 -and (Ask-YesNo ('Close ' + ($games -join ', ') + ' too? A match in progress ends.'))) {
        $chosen += @($todo | Where-Object { $_.Game })
    }
    if ($chosen.Count -eq 0) { return @() }

    # 1. Ask each app to close, like clicking its X (it can still ask to save)
    Say ''
    Say '   Asking the apps to close...' DarkGray
    $until = (Get-Date).AddSeconds(6)
    while ((Get-Date) -lt $until) {
        $left = @($chosen | Where-Object { @(Get-AppProcs $_).Count -gt 0 })
        if ($left.Count -eq 0) { break }
        foreach ($t in $left) {
            foreach ($p in @(Get-AppProcs $t)) {
                if ($protect -notcontains $p.Id -and $p.MainWindowHandle -ne [IntPtr]::Zero) { try { [void]$p.CloseMainWindow() } catch {} }
            }
        }
        Start-Sleep -Milliseconds 700
    }

    # 2. Apps that only went to the tray: force them, if you say yes
    $left = @($chosen | Where-Object { @(Get-AppProcs $_).Count -gt 0 })
    if ($left.Count -gt 0) {
        Say ('   Still running (often in the tray next to the clock): ' + (($left | ForEach-Object { $_.App } | Select-Object -Unique) -join ', ')) Yellow
        if (Ask-YesNo 'Force them to close? Anything unsaved in them is lost.') {
            foreach ($t in $left) {
                foreach ($p in @(Get-AppProcs $t)) {
                    if ($protect -notcontains $p.Id) { try { Stop-Process -Id $p.Id -Force -ErrorAction Stop } catch {} }
                }
            }
        }
    }
    Start-Sleep -Seconds 2    # lets Windows release the files they had open

    $closed = @($chosen | Where-Object { @(Get-AppProcs $_).Count -eq 0 })
    $still = @($chosen | Where-Object { @(Get-AppProcs $_).Count -gt 0 } | ForEach-Object { $_.App } | Select-Object -Unique)
    $names = @($closed | ForEach-Object { $_.App } | Select-Object -Unique)
    $script:CloseNote = ''
    if ($names.Count -gt 0) { $script:CloseNote = 'Closed: ' + ($names -join ', ') + '. Their caches are counted below now.' }
    if ($still.Count -gt 0) { $script:CloseNote += ' Still open, so still skipped: ' + ($still -join ', ') + '.' }
    return $closed
}

# Clears the CONTENTS of each folder (the folder itself stays), or a single file.
function Invoke-Target($Target, [bool]$Delete) {
    if ($Target.Special -eq 'do') {
        $snap = $null
        try { $snap = Get-DeliveryOptimizationPerfSnap -ErrorAction Stop } catch {}
        if (-not $snap) { return 0.0 }
        $b = [double]$snap.CacheSizeBytes
        if (-not $Delete) { return $b }
        try { Delete-DeliveryOptimizationCache -Force -ErrorAction Stop } catch { return 0.0 }
        $after = 0.0
        try { $after = [double](Get-DeliveryOptimizationPerfSnap -ErrorAction Stop).CacheSizeBytes } catch {}
        return [math]::Max(0.0, $b - $after)
    }
    $filter = if ($Target.Filter) { $Target.Filter } else { '*' }
    $cutoff = $null
    if ([double]$Target.MinAge -gt 0) { $cutoff = (Get-Date).AddHours(-[double]$Target.MinAge) }
    $bytes = 0.0
    foreach ($pattern in @($Target.Paths)) {
        if (-not $pattern) { continue }
        if ($pattern -match '[\*\?]') { $items = @(Get-Item -Path $pattern -Force -ErrorAction SilentlyContinue) }
        else { $items = @(Get-Item -LiteralPath $pattern -Force -ErrorAction SilentlyContinue) }
        foreach ($it in $items) {
            if (-not $it) { continue }
            if ($it -is [IO.DirectoryInfo]) {
                $kids = @()
                try { $kids = $it.GetFileSystemInfos($filter) } catch {}
                foreach ($c in $kids) {
                    if ($Target.Exclude -contains $c.Name) { continue }
                    $bytes += Invoke-Tree $c $Delete $cutoff
                }
            } else {
                $bytes += Invoke-Tree $it $Delete $cutoff
            }
        }
    }
    return $bytes
}

function Get-RecycleFolders {
    foreach ($d in Get-Drives) {
        $p = Join-Path ($d.DeviceID + '\') ('$Recycle.Bin\' + $script:U.Sid)
        try { Get-Item -LiteralPath $p -Force -ErrorAction Stop } catch {}
    }
}

function Get-RecycleBytes {
    $sum = 0.0
    foreach ($dir in @(Get-RecycleFolders)) {
        foreach ($f in (Get-FilesSafe $dir)) { if ($f.Name -ne 'desktop.ini') { $sum += $f.Length } }
    }
    return $sum
}

function Clear-Recycle {
    if (-not $script:U.Other) {
        try { Clear-RecycleBin -Force -ErrorAction Stop; return } catch {}
    }
    foreach ($dir in @(Get-RecycleFolders)) {
        $kids = @()
        try { $kids = $dir.GetFileSystemInfos() } catch {}
        foreach ($c in $kids) { if ($c.Name -ne 'desktop.ini') { [void](Invoke-Tree $c $true) } }
    }
}

function Show-Groups($Items, [string]$Prop) {
    $shown = 0
    foreach ($g in $script:GroupOrder) {
        $grp = @($Items | Where-Object { $_.Group -eq $g })
        if ($grp.Count -eq 0) { continue }
        $b = 0.0
        foreach ($x in $grp) { $b += [double]$x.$Prop }
        $open = @($grp | Where-Object { $_.Open } | ForEach-Object { $_.App } | Select-Object -Unique)
        if ($b -le 0 -and $open.Count -eq 0) { continue }
        $col = if ($Prop -eq 'Freed') { 'Green' } else { 'White' }
        if ($b -le 0) { Show-Row $g ('{0,9}' -f 'skipped') DarkYellow }
        else { Show-Row $g (Format-Col $b) $col }
        if ($open.Count -gt 0) { Say ('      open right now: ' + ($open -join ', ')) DarkYellow }
        $shown++
    }
    if ($shown -eq 0) { Say '   Nothing here.' DarkGray }
}

# ------------------------------------------------------------- [1] cleanup --

function Show-CleanupHelp {
    Show-Help 'PC CLEANUP' @('Each kind of file it cleans, and what happens after.') @(
        @('Temporary files', 'Files Windows and apps leave behind while they install or work.',
          'Files from the last 24 hours are kept, in case an app still needs them.',
          'Downside: none. Apps make new ones when they need them.'),
        @('Windows Update leftovers', 'Update files Windows already installed, and its copies for sharing',
          'updates with other PCs. Downside: none, Windows gets what it needs again.'),
        @('Crash dumps and error reports', 'Reports Windows saved after an app or Windows crashed.',
          'Downside: those old reports can no longer be sent to Microsoft.'),
        @('Browser and Discord caches', 'Copies of pictures, videos and website code, kept to load faster.',
          'Logins, passwords, history, bookmarks, tabs and messages all stay.',
          'Downside: sites and chats load a little slower the first time.'),
        @('Game, launcher and app caches', 'Web pages, logs and update downloads of Steam, Epic, Roblox and',
          'other launchers. Your games, saves, clips and logins stay.'),
        @('Leftover installers', 'Installer files of updates that already finished. Files from the last',
          '24 hours are kept. Downside: to reinstall that version, download it again.'),
        @('Asked one by one', 'Fortnite auto-saved replays, the Recycle Bin (its files cannot come',
          'back after) and the deep Windows Update cleanup (5-15 minutes).'),
        @('Open apps', 'An open app is using its cache, so it is skipped. Press C to close',
          'apps first: it warns you about unsaved work and asks before closing.'))
}

# Honest notes for after a cleanup
function Get-CleanMeaning([double]$Freed) {
    $l = @()
    if ($Freed -gt 0) { $l += 'More free space: Windows needs room for updates and its page file.' }
    $l += 'Cleaning does not raise FPS by itself. Browsers and apps can open a little'
    $l += 'slower the first time, while they rebuild their caches.'
    try {
        $d = New-Object IO.DriveInfo $env:SystemDrive
        if ($d.TotalSize -gt 0 -and ([double]$d.TotalFreeSpace / [double]$d.TotalSize) -lt 0.15) {
            $l += ('{0} is still almost full: move big games or videos to another drive.' -f $env:SystemDrive)
        }
    } catch {}
    return $l
}

# Measures each target (or notes that its app is open), with a progress bar
function Measure-Targets($List, [string]$Verb = 'Scanning') {
    $i = 0
    foreach ($t in $List) {
        $i++
        Show-Progress $i @($List).Count ($Verb + ': ' + $t.Name)
        $t.Bytes = 0.0; $t.Files = 0; $t.Open = $null
        if ($t.Admin -and -not $script:IsAdmin) { continue }
        $t.Open = Get-OpenApp $t
        if ($t.Open) { continue }
        $script:Files = 0
        $t.Bytes = Invoke-Target $t $false
        $t.Files = $script:Files
    }
}

function Invoke-PcCleanup {
    $targets = $null; $rbBytes = 0.0; $script:CloseNote = ''
    while ($true) {
        Show-Screen 'PC CLEANUP'
        Say '   Cleans temp files, browser and app caches, crash dumps, Windows Update'
        Say '   leftovers and old installer files. It shows you what it found first.'
        Say '   Your files, game saves, passwords, logins and history are never touched.' DarkGray
        Say ''

        if ($null -eq $targets) {
            $targets = @(Get-CleanupTargets)
            Measure-Targets $targets
            $rbBytes = Get-RecycleBytes
            Clear-ProgressLine
        }

        $main = @($targets | Where-Object { -not $_.Optional })
        $fort = @($targets | Where-Object { $_.Special -eq 'fortnite' })[0]
        $state = Get-State
        $deepDays = Get-DaysSince $state.LastDeep
        $deepDue = $script:IsAdmin -and ($null -eq $deepDays -or $deepDays -ge 90)
        $hasFort = [bool]($fort -and $fort.Bytes -gt 0)
        $total = 0.0
        foreach ($t in $main) { $total += $t.Bytes }
        $openApps = @($targets | Where-Object { $_.Open } | ForEach-Object { $_.App } | Select-Object -Unique)

        Say '   Found on this PC' White
        Show-Groups $main 'Bytes'
        Show-Line
        Show-Row 'Ready to clean' (Format-Col $total) Green White

        if ($hasFort -or $rbBytes -gt 0 -or $deepDue) {
            Say ''
            Say '   Also found (you choose, one by one)' White
            if ($hasFort) { Show-Row ('Fortnite auto-saved replays ({0})' -f $fort.Files) (Format-Col $fort.Bytes) }
            if ($rbBytes -gt 0) { Show-Row 'Recycle Bin' (Format-Col $rbBytes) }
            if ($deepDue) { Show-Row 'Deep Windows Update cleanup' ('{0,9}' -f '5-15 min') }
        }
        if ($script:CloseNote) {
            Say ''
            Say ('   ' + $script:CloseNote) Green
            $script:CloseNote = ''
        }
        if ($openApps.Count -gt 0) {
            Say ''
            Say ('   Open right now, so skipped: ' + ($openApps -join ', ')) Yellow
            Say '   Press C to close them first (it asks before closing anything),' Yellow
            Say '   or Y to clean everything else.' Yellow
        }
        Say ''
        Say-Parts '   Windows crashing or acting strange? ' DarkGray 'H' Cyan ' runs Windows'' own health scan (SFC + DISM).' DarkGray
        Say ''
        $keys = @('r', 'h', 'n', 'esc', '?')
        $opts = @()
        if ($total -le 0 -and -not $hasFort -and $rbBytes -le 0 -and -not $deepDue) {
            if ($openApps.Count -eq 0) { Say '   Already clean. Nothing to delete right now.' Green; Say '' }
        } else {
            $keys += 'y'
            $opts += 'Y', 'Clean now'
        }
        if ($openApps.Count -gt 0) { $keys += 'c'; $opts += 'C', 'Close open apps' }
        $opts += 'H', 'Health scan', 'R', 'Scan again', '?', 'What gets cleaned?', 'N', 'Back'
        Show-Keys @opts
        $k = Read-Choice $keys
        if ($k -eq '?') { Show-CleanupHelp; continue }
        if ($k -eq 'h') { Invoke-HealthScan; continue }
        if ($k -eq 'r') { $targets = $null; continue }
        if ($k -eq 'c') {
            $closed = @(Close-OpenApps @($targets | Where-Object { $_.Open }))
            if ($closed.Count -gt 0) {
                # Only the apps that were just closed are scanned again
                Show-Screen 'PC CLEANUP'
                Measure-Targets $closed 'Scanning again'
                Clear-ProgressLine
            }
            continue
        }
        if ($k -ne 'y') { return }
        break
    }

    $doFort = $false; $doRb = $false; $doDeep = $false
    if ($hasFort) { $doFort = Ask-YesNo ('Delete the {0} Fortnite auto-saved replays ({1})?' -f $fort.Files, (Format-Size $fort.Bytes)) }
    if ($rbBytes -gt 0) { $doRb = Ask-YesNo ('Empty the Recycle Bin ({0})? Its files cannot be restored after.' -f (Format-Size $rbBytes)) }
    if ($deepDue) { $doDeep = Ask-YesNo 'Run the deep Windows Update cleanup too? It takes 5-15 min.' }

    Show-Screen 'PC CLEANUP'
    Say '   Cleaning...' White
    Say ''
    $run = @($main | Where-Object { $_.Bytes -gt 0 })
    if ($doFort) { $run += $fort }
    $freed = 0.0
    $i = 0
    foreach ($t in $run) {
        $i++
        Show-Progress $i $run.Count ('Cleaning: ' + $t.Name)
        $t.Open = Get-OpenApp $t
        if ($t.Open) { continue }
        $t.Freed = Invoke-Target $t $true
        $freed += $t.Freed
    }
    $rbFreed = 0.0
    if ($doRb) {
        Show-Progress 1 1 'Cleaning: Recycle Bin'
        Clear-Recycle
        $rbFreed = [math]::Max(0.0, $rbBytes - (Get-RecycleBytes))
        $freed += $rbFreed
    }
    Clear-ProgressLine

    $deepFreed = 0.0
    if ($doDeep) {
        Say '   Deep Windows Update cleanup is running. This takes 5-15 minutes.' Cyan
        Say '   Keep this window open.' Cyan
        Say ''
        $c0 = Get-FreeBytes
        try {
            Start-Process -FilePath "$env:SystemRoot\System32\Dism.exe" -NoNewWindow -Wait `
                -ArgumentList '/Online', '/Cleanup-Image', '/StartComponentCleanup', '/NoRestart'
        } catch {}
        $deepFreed = [math]::Max(0.0, (Get-FreeBytes) - $c0)
        $freed += $deepFreed
        $state.LastDeep = (Get-Date).ToString('s')
    }

    Show-Screen 'PC CLEANUP DONE'
    Show-Groups $run 'Freed'
    if ($doFort) { Show-Row 'Fortnite auto-saved replays' (Format-Col $fort.Freed) Green }
    if ($doRb) { Show-Row 'Recycle Bin' (Format-Col $rbFreed) Green }
    if ($doDeep) { Show-Row 'Deep Windows Update cleanup' (Format-Col $deepFreed) Green }
    Show-Box ('FREED ' + (Format-Size $freed)) ('{0} now has {1} free' -f $env:SystemDrive, (Format-Size (Get-FreeBytes)))

    if (Test-Path -LiteralPath "$env:SystemDrive\Windows.old") {
        Say ''
        Say '   Tip: an old copy of Windows (Windows.old) is still on this PC, often' Yellow
        Say '   10-30 GB. Remove it in Settings > System > Storage > Temporary files >' Yellow
        Say '   "Previous Windows installation(s)".' Yellow
    }
    Show-Meaning (Get-CleanMeaning $freed)
    Say ''
    Say-Parts '   Next PC Cleanup: ' White ('around ' + (Get-DateText ((Get-Date).AddDays(30)))) Cyan '   (once a month is perfect)' DarkGray

    $state.LastPc = (Get-Date).ToString('s')
    $state.TotalFreed = [double]$state.TotalFreed + $freed
    Save-State $state
    Wait-Back
}

# ------------------------------------------------------ [2] shader cleanup --

function Test-AccessTracking {
    # Is Windows recording when files are opened? (NtfsDisableLastAccessUpdate, lowest bit 0 = yes)
    try {
        $v = (Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' -ErrorAction Stop).NtfsDisableLastAccessUpdate
        if ($null -eq $v) { return $false }
        return (([int64]$v -band 1) -eq 0)
    } catch { return $false }
}

function Get-ShaderFolders {
    $L = $script:U.Local
    $LL = Join-Path $script:U.Profile 'AppData\LocalLow'
    $all = @(
        @('NVIDIA DirectX cache', "$L\NVIDIA\DXCache"),
        @('NVIDIA OpenGL/Vulkan cache', "$L\NVIDIA\GLCache"),
        @('NVIDIA DirectX cache', "$LL\NVIDIA\PerDriverVersion\DXCache"),
        @('NVIDIA OpenGL/Vulkan cache', "$LL\NVIDIA\PerDriverVersion\GLCache"),
        @('NVIDIA cache (old drivers)', "$L\NVIDIA Corporation\NV_Cache"),
        @('AMD DirectX cache', "$L\AMD\DxCache"),
        @('AMD DirectX 12 cache', "$L\AMD\DxcCache"),
        @('AMD Vulkan cache', "$L\AMD\VkCache"),
        @('AMD OpenGL cache', "$L\AMD\GLCache"),
        @('AMD OpenGL cache', "$L\AMD\OglCache"),
        @('Intel shader cache', "$LL\Intel\ShaderCache"))
    foreach ($a in $all) {
        if (Test-Path -LiteralPath $a[1]) { [pscustomobject]@{ Name = $a[0]; Path = $a[1] } }
    }
}

# Finds the shader files games stopped using. Kept: every file used in the
# last 30 days (90, by last change, when Windows does not record file use).
function Get-OldShaders {
    $track = Test-AccessTracking
    $days = if ($track) { 30 } else { 90 }
    $scan = [pscustomobject]@{ Track = $track; Days = $days; Cut = (Get-Date).AddDays(-$days)
                               Old = (New-Object System.Collections.Generic.List[IO.FileInfo])
                               OldBytes = 0.0; KeepFiles = 0; KeepBytes = 0.0; Rows = @(); Folders = 0 }
    $folders = @(Get-ShaderFolders)
    $scan.Folders = $folders.Count
    $i = 0
    foreach ($f in $folders) {
        $i++
        Show-Progress $i $folders.Count ('Scanning: ' + $f.Name)
        $files = Get-FilesSafe (Get-Item -LiteralPath $f.Path -Force)
        $fb = 0.0
        foreach ($x in $files) {
            $fb += $x.Length
            $used = $x.LastWriteTime
            if ($track -and $x.LastAccessTime -gt $used) { $used = $x.LastAccessTime }
            if ($used -lt $scan.Cut) { $scan.Old.Add($x); $scan.OldBytes += $x.Length }
            else { $scan.KeepFiles++; $scan.KeepBytes += $x.Length }
        }
        $scan.Rows += [pscustomobject]@{ Name = $f.Name; Files = @($files).Count; Bytes = $fb }
    }
    return $scan
}

# Deletes the files Get-OldShaders found. Each file is checked again first:
# if a game used it in the meantime, it stays. Files in use are skipped.
function Remove-OldShaders($Scan) {
    $res = [pscustomobject]@{ Files = 0; Bytes = 0.0; Busy = 0 }
    $total = $Scan.Old.Count
    $i = 0
    foreach ($x in $Scan.Old) {
        $i++
        if ($i % 20 -eq 0 -or $i -eq $total) { Show-Progress $i $total 'Removing old shader files' }
        try {
            $x.Refresh()
            if (-not $x.Exists) { continue }
            $used = $x.LastWriteTime
            if ($Scan.Track -and $x.LastAccessTime -gt $used) { $used = $x.LastAccessTime }
            if ($used -ge $Scan.Cut) { continue }
            $len = [double]$x.Length
            if ($x.Attributes -band [IO.FileAttributes]::ReadOnly) { $x.Attributes = [IO.FileAttributes]::Normal }
            $x.Delete()
            $res.Files++; $res.Bytes += $len
        } catch { $res.Busy++ }
    }
    return $res
}

function Get-ShaderMeaning {
    @('Games you played lately keep their shaders, so they load the same.',
      'A game you have not played for a while can stutter a little in its first',
      'minutes while it builds them again. It does not raise FPS by itself.')
}

function Invoke-ShaderCleanup {
    $track = Test-AccessTracking
    $days = if ($track) { 30 } else { 90 }

    Show-Screen 'SHADER CLEANUP'
    Say '   Games save compiled "shaders" so they load faster and stutter less.'
    Say ('   This keeps every file a game used in the last {0} days and removes the' -f $days)
    Say '   rest. A game you have not played in that time rebuilds its shaders'
    Say '   once, the next time you open it.'
    if (-not $track) {
        Say '   (This PC does not record when files are opened, so it goes by when' DarkGray
        Say '   each file last changed, with a safer 90-day limit.)' DarkGray
    }
    Say ''

    if (@(Get-ShaderFolders).Count -eq 0) {
        Say '   No GPU shader caches found on this PC.' Yellow
        Wait-Back
        return
    }
    $scan = Get-OldShaders
    Clear-ProgressLine

    Say '   Found on this PC' White
    foreach ($r in $scan.Rows) { Show-Row $r.Name ('{0,6} files {1}' -f $r.Files, (Format-Col $r.Bytes)) }
    Show-Line
    Show-Row ('Keep: used in the last {0} days' -f $days) ('{0,6} files {1}' -f $scan.KeepFiles, (Format-Col $scan.KeepBytes)) Green
    Show-Row ('Remove: not used for {0}+ days' -f $days) ('{0,6} files {1}' -f $scan.Old.Count, (Format-Col $scan.OldBytes)) Yellow

    $state = Get-State
    if ($scan.Old.Count -eq 0) {
        Say ''
        Say '   Nothing to remove: your games used all of these recently.' Green
        $state.LastShader = (Get-Date).ToString('s')
        Save-State $state
        Wait-Back
        return
    }
    Say ''
    Say '   Close your games first.' Yellow
    Say ''
    Show-Keys 'Y' 'Remove old files' 'N' 'Back'
    if ((Read-Choice @('y', 'n', 'esc')) -ne 'y') { return }

    Show-Screen 'SHADER CLEANUP'
    $res = Remove-OldShaders $scan
    Clear-ProgressLine

    Show-Screen 'SHADER CLEANUP DONE'
    Show-Row 'Old shader files removed' ('{0,6} files {1}' -f $res.Files, (Format-Col $res.Bytes)) Green
    Show-Row 'Kept, used by your games' ('{0,6} files {1}' -f $scan.KeepFiles, (Format-Col $scan.KeepBytes)) White
    if ($res.Busy -gt 0) { Show-Row 'In use right now, kept' ('{0,6} files' -f $res.Busy) DarkYellow }
    Show-Box ('FREED ' + (Format-Size $res.Bytes)) ('{0} now has {1} free' -f $env:SystemDrive, (Format-Size (Get-FreeBytes)))
    Show-Meaning (Get-ShaderMeaning)
    Say ''
    Say-Parts '   Next Shader Cleanup: ' White ('around ' + (Get-DateText ((Get-Date).AddDays(90)))) Cyan '   (or after a big GPU driver update)' DarkGray

    $state.LastShader = (Get-Date).ToString('s')
    $state.TotalFreed = [double]$state.TotalFreed + $res.Bytes
    Save-State $state
    Wait-Back
}

# ---------------------------------------------------------- [3] speed tweaks --

$script:GuidRx = '[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}'
$script:HighPerf = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$script:AccessKeys = @(@('StickyKeys', '510'), @('Keyboard Response', '126'), @('ToggleKeys', '62'))
$script:Backup = @{}

# Small Windows API helper: display refresh rates and the live mouse setting
$script:NativeSrc = @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public static class PccNative {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct DEVMODE {
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmDeviceName;
        public short dmSpecVersion, dmDriverVersion, dmSize, dmDriverExtra;
        public int dmFields, dmPositionX, dmPositionY, dmDisplayOrientation, dmDisplayFixedOutput;
        public short dmColor, dmDuplex, dmYResolution, dmTTOption, dmCollate;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmFormName;
        public short dmLogPixels;
        public int dmBitsPerPel, dmPelsWidth, dmPelsHeight, dmDisplayFlags, dmDisplayFrequency;
        public int dmICMMethod, dmICMIntent, dmMediaType, dmDitherType, dmReserved1, dmReserved2, dmPanningWidth, dmPanningHeight;
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct DISPLAY_DEVICE {
        public int cb;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string DeviceName;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceString;
        public int StateFlags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceID;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceKey;
    }

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern bool EnumDisplayDevices(string device, uint devNum, ref DISPLAY_DEVICE dd, uint flags);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern bool EnumDisplaySettings(string device, int modeNum, ref DEVMODE dm);
    [DllImport("user32.dll")]
    public static extern bool SystemParametersInfo(uint action, uint param, int[] data, uint winIni);

    // One line per active display: adapter|WIDTHxHEIGHT|current Hz|best Hz at that size
    public static string[] Displays() {
        var list = new List<string>();
        for (uint i = 0; ; i++) {
            var dd = new DISPLAY_DEVICE();
            dd.cb = Marshal.SizeOf(typeof(DISPLAY_DEVICE));
            if (!EnumDisplayDevices(null, i, ref dd, 0)) break;
            if ((dd.StateFlags & 1) == 0) continue;
            var cur = new DEVMODE();
            cur.dmSize = (short)Marshal.SizeOf(typeof(DEVMODE));
            if (!EnumDisplaySettings(dd.DeviceName, -1, ref cur)) continue;
            int best = cur.dmDisplayFrequency;
            var m = new DEVMODE();
            m.dmSize = cur.dmSize;
            for (int j = 0; EnumDisplaySettings(dd.DeviceName, j, ref m); j++) {
                if (m.dmPelsWidth == cur.dmPelsWidth && m.dmPelsHeight == cur.dmPelsHeight &&
                    (m.dmDisplayFlags & 2) == 0 && m.dmDisplayFrequency > best) best = m.dmDisplayFrequency;
            }
            list.Add(dd.DeviceString + "|" + cur.dmPelsWidth + "x" + cur.dmPelsHeight + "|" + cur.dmDisplayFrequency + "|" + best);
        }
        return list.ToArray();
    }
}
'@

function Initialize-Native {
    if ('PccNative' -as [type]) { return $true }
    try { Add-Type -TypeDefinition $script:NativeSrc -ErrorAction Stop; return $true } catch { return $false }
}

function Get-RegValue([string]$Path, [string]$Name) {
    try { return (Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction Stop).$Name } catch { return $null }
}

function Get-PcInfo {
    $cpu = @(Get-CimInstance Win32_Processor)[0]
    $gpus = @(Get-CimInstance Win32_VideoController | Where-Object { $_.Name -notmatch 'Parsec|Virtual|Remote|Basic|Meta|Citrix|Mirage|Indirect' })
    $mem = @(Get-CimInstance Win32_PhysicalMemory)
    $chassis = @((Get-CimInstance Win32_SystemEnclosure).ChassisTypes)
    # A battery alone is not enough: a desktop on a UPS reports one too
    $portable = @($chassis | Where-Object { $_ -in 8, 9, 10, 11, 12, 14, 18, 21, 30, 31, 32 }).Count -gt 0
    $desktop = @($chassis | Where-Object { $_ -in 3, 4, 5, 6, 7, 13, 15, 16, 24, 34, 35, 36 }).Count -gt 0
    $laptop = $portable -or ((-not $desktop) -and @(Get-CimInstance Win32_Battery).Count -gt 0)
    $name = ([string]$cpu.Name -replace '\(R\)|\(TM\)', '' -replace '\s+\d+-Core Processor.*$', '' -replace '\s+CPU\s+@.*$', '' -replace '\s+(w/|with)\s.*$', '' -replace '\s{2,}', ' ').Trim()
    [pscustomobject]@{
        Cpu = $name; Cores = [int]$cpu.NumberOfCores; Gpus = $gpus; Mem = $mem; Laptop = $laptop
        RamGB = [int][math]::Round((($mem | Measure-Object Capacity -Sum).Sum) / 1GB)
    }
}

function Get-ShortGpu([string]$Name) { ($Name -replace '\(R\)|\(TM\)', '' -replace '\s{2,}', ' ').Trim() }

function Test-PagefileOff {
    try {
        $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
        return (-not $cs.AutomaticManagedPagefile -and @(Get-CimInstance Win32_PageFileUsage).Count -eq 0)
    } catch { return $false }
}

function New-Check([string]$Kind, [string]$Text, [string]$Hint = '') {
    [pscustomobject]@{ Kind = $Kind; Text = $Text; Hint = $Hint }
}

# Things worth knowing that a setting can't fix: shown as a list, nothing is changed
function Get-PcChecks($Pc) {
    $c = @()
    $mem = @($Pc.Mem)
    if ($mem.Count -gt 0) {
        $cfg = [int](($mem | Measure-Object ConfiguredClockSpeed -Minimum).Minimum)
        $rated = [int](($mem | Measure-Object Speed -Maximum).Maximum)
        $type = [int]$mem[0].SMBIOSMemoryType
        $kind = if ($type -eq 26) { 'DDR4' } elseif ($type -eq 34) { 'DDR5' } elseif ($type -eq 24) { 'DDR3' } else { '' }
        $text = ('RAM: {0} GB {1} at {2} MT/s' -f $Pc.RamGB, $kind, $cfg) -replace '\s{2,}', ' '
        $slow = ($rated -gt $cfg + 100) -or ((-not $Pc.Laptop) -and (($type -eq 26 -and $cfg -le 2666) -or ($type -eq 34 -and $cfg -le 4800)))
        if ($cfg -gt 0 -and $slow) {
            $c += New-Check 'warn' ($text + ', slower than gaming RAM usually runs.') 'If the sticker on your RAM says faster, turn on XMP / EXPO in the BIOS (often +5-15% FPS).'
        } elseif ($cfg -gt 0) { $c += New-Check 'ok' $text }
        if (-not $Pc.Laptop -and $mem.Count -eq 1) {
            $c += New-Check 'warn' 'Only 1 RAM stick, so the RAM runs in single channel.' 'A 2nd matching stick (dual channel) can raise FPS a lot.'
        }
        if ($Pc.RamGB -gt 0 -and $Pc.RamGB -lt 16) {
            $c += New-Check 'warn' ('{0} GB RAM: most new games want 16 GB.' -f $Pc.RamGB) 'Close your browser and other apps while gaming.'
        }
    }
    if (Initialize-Native) {
        $n = 0
        foreach ($line in @([PccNative]::Displays())) {
            $p = $line -split '\|'
            if ($p[0] -match 'Parsec|Virtual|Remote|Meta|Citrix|Mirage|Indirect') { continue }
            $n++
            $cur = [int]$p[2]; $best = [int]$p[3]
            if ($cur -le 1) { continue }
            if ($best -gt $cur + 1) {
                $c += New-Check 'warn' ('Display {0} runs at {1} Hz but can do {2} Hz.' -f $n, $cur, $best) 'Settings > System > Display > Advanced display > Choose a refresh rate.'
            } else { $c += New-Check 'ok' ('Display {0}: {1} at {2} Hz, its best' -f $n, $p[1], $cur) }
        }
    }
    foreach ($g in @($Pc.Gpus)) {
        $d = $g.DriverDate
        if (-not $d) { continue }
        $short = Get-ShortGpu $g.Name
        if ($d -lt (Get-Date).AddDays(-180)) {
            $how = if ($g.Name -match 'NVIDIA') { 'Update it in the NVIDIA App.' } elseif ($g.Name -match 'AMD|Radeon') { 'Update it in AMD Software: Adrenalin Edition.' } else { 'Update it with Intel Driver & Support Assistant.' }
            $c += New-Check 'warn' ('{0} driver is from {1}, over 6 months old.' -f $short, (Get-DateText $d)) $how
        } else { $c += New-Check 'ok' ('{0} driver: {1}' -f $short, (Get-DateText $d)) }
    }
    $script:PagefileOff = Test-PagefileOff
    if ($script:PagefileOff) {
        $c += New-Check 'warn' 'The page file is off, so games can crash when RAM fills up.' 'The "Page file back on" tweak below fixes it.'
    }
    $sys = @(Get-Drives | Where-Object { $_.DeviceID -eq $env:SystemDrive })[0]
    if ($sys -and ([double]$sys.FreeSpace / [double]$sys.Size) -lt 0.15) {
        $c += New-Check 'warn' ('{0} is almost full ({1} free).' -f $env:SystemDrive, (Format-Size ([double]$sys.FreeSpace))) 'Run PC Cleanup, and keep big games on another drive.'
    }
    # Restarts: with Fast Startup on, "Shut down" does not reset Windows, only Restart does
    try {
        $days = [int][math]::Floor(((Get-Date) - (Get-CimInstance Win32_OperatingSystem).LastBootUpTime).TotalDays)
        $fast = (Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled') -eq 1
        if ($days -gt 7) {
            $hint = 'Use Restart (not Shut down) about once a week.'
            if ($fast) { $hint += ' Fast Startup is on: Shut down does not reset Windows.' }
            $c += New-Check 'warn' ('Windows has run for {0} days without a restart.' -f $days) $hint
        } else {
            $when = if ($days -le 0) { 'today' } elseif ($days -eq 1) { 'yesterday' } else { "$days days ago" }
            $c += New-Check 'ok' ('Windows restarted ' + $when)
        }
    } catch {}
    # Drive health, as the drives report it themselves (S.M.A.R.T.)
    foreach ($d in @(Get-PhysicalDisk -ErrorAction SilentlyContinue | Sort-Object DeviceId)) {
        $name = ([string]$d.FriendlyName).Trim()
        $health = [string]$d.HealthStatus
        $rel = $null
        try { $rel = $d | Get-StorageReliabilityCounter -ErrorAction Stop } catch {}
        $wear = if ($rel -and $null -ne $rel.Wear) { [int]$rel.Wear } else { 0 }
        $extra = @()
        if ($wear -gt 0) { $extra += ('{0}% of its rated life used' -f $wear) }
        if ($rel -and [int]$rel.Temperature -gt 0) { $extra += ('{0} C' -f [int]$rel.Temperature) }
        $text = ('Drive {0}: {1}' -f $name, $health.ToLower()) + $(if ($extra.Count) { ', ' + ($extra -join ', ') } else { '' })
        if ($health -eq 'Healthy' -and $wear -lt 80) { $c += New-Check 'ok' $text }
        elseif ($health -eq 'Healthy') { $c += New-Check 'warn' $text 'This SSD is near the end of its rated life: back up your files and plan a new one.' }
        elseif ($health -eq 'Unknown' -or -not $health) { $c += New-Check 'info' ('Drive {0}: health not reported' -f $name) }
        else { $c += New-Check 'warn' $text 'Windows reports a problem with this drive: back up your files from it soon.' }
    }
    $tier = Get-GpuTier $Pc
    if ($tier) { $c += New-Check 'info' ('Best driver settings for your {0}: press G for the GPU guide.' -f $script:TierNames[$tier]) }
    if (-not $Pc.Laptop -and $Pc.Cpu -match 'X3D' -and $Pc.Cores -gt 8) {
        $c += New-Check 'info' 'Power plan stays on Balanced: your X3D CPU needs it to pick the right cores.'
    }
    if ($Pc.Laptop) {
        $c += New-Check 'info' 'Laptop: plug it in while gaming and set Power mode to "Best performance".' 'Settings > System > Power & battery.'
    }
    return $c
}

function Get-ActivePlan {
    [regex]::Match(((& powercfg.exe /getactivescheme 2>$null) -join ' '), $script:GuidRx).Value
}

function Get-ActivePlanName {
    $m = [regex]::Match(((& powercfg.exe /getactivescheme 2>$null) -join ' '), '\(([^)]+)\)\s*$')
    if ($m.Success) { return $m.Groups[1].Value }
    return 'current plan'
}

# True when the active plan keeps the CPU at full speed (minimum processor state 100% when plugged in)
function Test-PerformancePlan {
    $g = Get-ActivePlan
    if (-not $g) { return $false }
    if ($g -in @($script:HighPerf, 'e9a42b02-d5df-448d-aa00-03f14749eb61')) { return $true }
    $q = (& powercfg.exe /q $g 54533251-82be-4824-96c1-47b60b740d00 893dee8e-2bef-41e0-89c6-b55d0929964c 2>$null) -join "`n"
    $hex = @([regex]::Matches($q, '0x[0-9a-fA-F]{8}') | ForEach-Object { $_.Value })
    if ($hex.Count -lt 2) { return $false }
    return ([Convert]::ToInt32($hex[$hex.Count - 2], 16) -ge 100)
}

function Test-Tweak([string]$Id) {
    $HK = $script:U.Reg
    switch ($Id) {
        'power' { return (Test-PerformancePlan) }
        'gamemode' {
            $a = Get-RegValue "$HK\Software\Microsoft\GameBar" 'AutoGameModeEnabled'
            $b = Get-RegValue "$HK\Software\Microsoft\GameBar" 'AllowAutoGameMode'
            return (($null -eq $a -or $a -ne 0) -and ($null -eq $b -or $b -ne 0))
        }
        'recording' { return ((Get-RegValue "$HK\System\GameConfigStore" 'GameDVR_Enabled') -eq 0) }
        'mouse' { return ([string](Get-RegValue "$HK\Control Panel\Mouse" 'MouseSpeed') -eq '0') }
        'sticky' {
            foreach ($k in $script:AccessKeys) {
                $f = Get-RegValue "$HK\Control Panel\Accessibility\$($k[0])" 'Flags'
                if ($null -eq $f) { $f = $k[1] }
                if (([int]$f -band 4) -ne 0) { return $false }
            }
            return $true
        }
        'telemetry' {
            $s = Get-Service -Name DiagTrack -ErrorAction SilentlyContinue
            return [bool]($s -and [string]$s.StartType -eq 'Disabled')
        }
        'hags' { return ((Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode') -eq 2) }
        'windowed' { return ((Get-DxSettings)['SwapEffectUpgradeEnable'] -eq '1') }
        'animations' {
            return ((Get-RegValue "$HK\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" 'EnableTransparency') -eq 0 -and
                    (Get-RegValue "$HK\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" 'TaskbarAnimations') -eq 0)
        }
        'pagefile' { try { return [bool](Get-CimInstance Win32_ComputerSystem).AutomaticManagedPagefile } catch { return $false } }
    }
    return $false
}

# What a tweak changes, as "now -> after", for the preview before anything is applied
function Get-TweakChange([string]$Id) {
    $a = ' ' + $script:ARW + ' '
    switch ($Id) {
        'power' { return ('Power plan: ' + (Get-ActivePlanName) + $a + 'High performance') }
        'gamemode' { return ('Game Mode: off' + $a + 'on') }
        'recording' { return ('Xbox Game Bar recording: on' + $a + 'off') }
        'mouse' { return ('Enhance pointer precision: on' + $a + 'off') }
        'sticky' { return ('Shift x5 / hold Shift / hold Num Lock shortcuts: on' + $a + 'off') }
        'telemetry' {
            $s = Get-Service -Name DiagTrack -ErrorAction SilentlyContinue
            return ('Service "Connected User Experiences and Telemetry": ' + [string]$s.StartType + $a + 'Disabled')
        }
        'hags' { return ('Hardware-accelerated GPU scheduling: off' + $a + 'on') }
        'windowed' {
            $v = (Get-DxSettings)['SwapEffectUpgradeEnable']
            $now = if ($null -eq $v) { 'Windows default' } elseif ($v -eq '0') { 'off' } else { $v }
            return ('Optimizations for windowed games: ' + $now + $a + 'on')
        }
        'animations' { return ('Transparency, taskbar and window animations: on' + $a + 'off') }
        'pagefile' { return ('Page file: off' + $a + 'managed by Windows') }
    }
    return ''
}

# What each tweak does, what you notice, and the downside (the "?" page)
$script:TweakHelp = @{
    power      = @('Does: switches to the High performance power plan, so the CPU stays at',
                   'higher speeds instead of slowing down to save power.',
                   'You notice: steadier FPS in some CPU-heavy games. On many modern PCs,',
                   'no difference at all.',
                   'Downside: more heat, fan noise and power use when the PC is idle.')
    gamemode   = @('Does: turns on Windows Game Mode. While a game runs, Windows gives it',
                   'priority and holds back updates and background work.',
                   'You notice: fewer random stutters from Windows working in the background.',
                   'Downside: none. It is already on for most PCs.')
    recording  = @('Does: turns off Xbox Game Bar captures, including the background',
                   'recording that keeps the last minutes of your game.',
                   'You notice: a few more FPS, mostly on weaker PCs.',
                   'Downside: Game Bar cannot record clips until you undo it. NVIDIA, AMD',
                   'and Medal clipping still work.')
    mouse      = @('Does: turns off "Enhance pointer precision", which moves the pointer',
                   'farther when you move the mouse faster.',
                   'You notice: aim feels the same every time: the same hand move always',
                   'moves the same distance.',
                   'Downside: the pointer can feel slower on the desktop at first.')
    sticky     = @('Does: turns off the shortcuts that open Sticky Keys, Filter Keys and',
                   'Toggle Keys (Shift 5 times, holding Shift, holding Num Lock).',
                   'You notice: no popup in the middle of a game when you spam Shift.',
                   'Downside: none for most people. The features still work from',
                   'Settings > Accessibility > Keyboard.')
    telemetry  = @('Does: stops the "Connected User Experiences and Telemetry" service,',
                   'which sends usage data to Microsoft.',
                   'You notice: a bit less background activity. It does not add FPS.',
                   'Downside: Feedback Hub and Windows Insider builds may not work until',
                   'you undo it.')
    hags       = @('Does: turns on Hardware-accelerated GPU scheduling: the graphics card',
                   'manages its own work instead of Windows doing it.',
                   'You notice: RTX 40 and 50 need it for DLSS Frame Generation. Other',
                   'cards: little difference, sometimes a bit less lag.',
                   'Downside: needs a restart. If a game or recording app acts up after,',
                   'undo it.')
    windowed   = @('Does: turns on "Optimizations for windowed games" (Windows 11), so',
                   'windowed and borderless games use the fast full-screen path.',
                   'You notice: less input lag in windowed and borderless games.',
                   'Downside: none for most games. Other DirectX settings are kept.')
    animations = @('Does: turns off transparency and window and taskbar animations.',
                   'You notice: Windows feels quicker on slower PCs.',
                   'Downside: Windows looks plainer. Needs a restart to fully apply.')
    pagefile   = @('Does: turns the page file back on, sized by Windows. It is extra memory',
                   'on your drive that Windows uses when RAM is full.',
                   'You notice: games stop crashing or closing when RAM fills up.',
                   'Downside: uses some drive space. Needs a restart.')
}

function Show-TweakHelp($Tweaks) {
    $items = @(foreach ($t in $Tweaks) { , (@($t.Name) + @($script:TweakHelp[$t.Id])) })
    Show-Help 'SPEED TWEAKS' @('Each tweak on this PC. Speed Tweaks > R puts back every setting it changed.') $items
}

# Honest notes for after tweaks are applied
function Get-TweakMeaning($Done) {
    $l = @()
    foreach ($t in @($Done)) { $l += ('- ' + $t.Name + ': ' + $t.Why) }
    if ($l.Count -gt 0) {
        $l += 'Each tweak is a small gain. The big wins are in the PC check: RAM speed'
        $l += '(XMP / EXPO), the right refresh rate and an up-to-date graphics driver.'
    }
    return $l
}

function New-Tweak([string]$Id, [string]$Name, [string]$Why, [string]$DoneText, [bool]$Default, [bool]$Restart) {
    [pscustomobject]@{ Id = $Id; Name = $Name; Why = $Why; DoneText = $DoneText; Selected = $Default; Restart = $Restart; Done = (Test-Tweak $Id) }
}

function Get-Tweaks($Pc) {
    $dgpu = @($Pc.Gpus | Where-Object { $_.Name -match 'GeForce|Quadro|RTX|Radeon RX|Radeon Pro|Arc\(TM\) [AB]\d' })
    $weak = ($Pc.RamGB -gt 0 -and $Pc.RamGB -le 8) -or $dgpu.Count -eq 0
    $t = @()
    if (-not $Pc.Laptop -and -not ($Pc.Cpu -match 'X3D' -and $Pc.Cores -gt 8)) {
        # Not ticked by default: on most modern desktops Balanced games just as well
        $t += New-Tweak 'power' 'High performance power plan' 'steadier clocks, more heat and power at idle' 'already on' $false $false
    }
    $t += New-Tweak 'gamemode' 'Game Mode on' 'Windows gives the game priority' 'already on' $true $false
    $t += New-Tweak 'recording' 'Xbox background recording off' 'more FPS (keep it if you clip with Win+Alt+G)' 'already off' $true $false
    $t += New-Tweak 'mouse' 'Mouse acceleration off' 'same hand move = same aim, every time' 'already off' $true $false
    $t += New-Tweak 'sticky' 'Sticky Keys popup off' 'no popup when you spam Shift in a game' 'already off' $true $true
    if (Get-Service -Name DiagTrack -ErrorAction SilentlyContinue) {
        $t += New-Tweak 'telemetry' 'Windows telemetry service off' 'less background activity, not more FPS' 'already off' $true $false
    }
    if (@($Pc.Gpus | Where-Object { $_.Name -match 'RTX|GTX 1[06]\d\d|Radeon RX [5-9]\d{3}|Arc\(TM\) [AB]\d' }).Count -gt 0) {
        $fg = @($Pc.Gpus | Where-Object { $_.Name -match 'RTX [45]0\d\d' }).Count -gt 0
        $t += New-Tweak 'hags' 'GPU scheduling on (HAGS)' 'needed for DLSS Frame Generation' 'already on' $fg $true
    }
    if ([Environment]::OSVersion.Version.Build -ge 22000) {
        $t += New-Tweak 'windowed' 'Optimizations for windowed games' 'lower lag in windowed and borderless games' 'already on' $true $false
    }
    $t += New-Tweak 'animations' 'Animations and transparency off' 'helps slower PCs; Windows looks plainer' 'already off' $weak $true
    if ($script:PagefileOff) {
        $t += New-Tweak 'pagefile' 'Page file back on' 'stops crashes when RAM fills up' 'already on' $true $true
    }
    return $t
}

# ---- saving the old values, so every tweak can be reverted
function Get-BackupFile { Join-Path (Split-Path -Parent $script:StateFile) 'tweaks-backup.json' }

function Read-Backup {
    $script:Backup = @{}
    try {
        $parsed = [IO.File]::ReadAllText((Get-BackupFile)) | ConvertFrom-Json
        foreach ($e in $parsed) { if ($e.Key) { $script:Backup[[string]$e.Key] = $e } }
    } catch {}
}

function Write-Backup {
    try {
        $f = Get-BackupFile
        $dir = Split-Path -Parent $f
        if (-not (Test-Path -LiteralPath $dir)) { [void](New-Item -ItemType Directory -Path $dir -Force) }
        [IO.File]::WriteAllText($f, (ConvertTo-Json -InputObject @($script:Backup.Values) -Depth 4))
    } catch {}
}

# Only the FIRST original is kept, so applying twice never loses the real old value
function Save-Original([string]$Key, $Entry) {
    if (-not $script:Backup.ContainsKey($Key)) { $script:Backup[$Key] = $Entry }
}

function Set-Reg([string]$Path, [string]$Name, $Value, [string]$Type) {
    $key = "reg|$Path|$Name"
    if (-not $script:Backup.ContainsKey($key)) {
        $existed = $false; $old = $null; $kind = $null
        try {
            $item = Get-Item -LiteralPath $Path -ErrorAction Stop
            if ($item.GetValueNames() -contains $Name) {
                $existed = $true
                $old = $item.GetValue($Name, $null, 'DoNotExpandEnvironmentNames')
                $kind = [string]$item.GetValueKind($Name)
                if ($old -is [byte[]]) { $old = [Convert]::ToBase64String($old) }
            }
        } catch {}
        $script:Backup[$key] = [pscustomobject]@{ Key = $key; Kind = 'reg'; Path = $Path; Name = $Name; Existed = $existed; Type = $kind; Value = $old }
    }
    if (-not (Test-Path -LiteralPath $Path)) { [void](New-Item -Path $Path -Force -ErrorAction Stop) }
    [void](New-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -PropertyType $Type -Force -ErrorAction Stop)
}

# "Optimizations for windowed games" lives in one text value shared with other
# Windows graphics settings ("Key=Value;Key=Value;"). Read it as a list so a
# change keeps every other setting in it (Auto HDR, VRR...).
function Get-DxSettings {
    $raw = Get-RegValue "$($script:U.Reg)\Software\Microsoft\DirectX\UserGpuPreferences" 'DirectXUserGlobalSettings'
    $map = [ordered]@{}
    foreach ($part in ([string]$raw -split ';')) {
        $kv = $part.Split([char[]]@('='), 2)
        if ($kv.Count -eq 2 -and $kv[0].Trim()) { $map[$kv[0].Trim()] = $kv[1].Trim() }
    }
    return $map
}

function Set-DxSetting([string]$Name, [string]$Value) {
    $map = Get-DxSettings
    $map[$Name] = $Value
    $text = (@($map.Keys | ForEach-Object { $_ + '=' + $map[$_] }) -join ';') + ';'
    # Set-Reg saves the exact old text (or that there was none), so Revert puts it back as it was
    Set-Reg "$($script:U.Reg)\Software\Microsoft\DirectX\UserGpuPreferences" 'DirectXUserGlobalSettings' $text 'String'
}

function Update-MouseNow {
    if ($script:U.Other -or -not (Initialize-Native)) { return }
    $p = "$($script:U.Reg)\Control Panel\Mouse"
    $v = [int[]]@([int](Get-RegValue $p 'MouseThreshold1'), [int](Get-RegValue $p 'MouseThreshold2'), [int](Get-RegValue $p 'MouseSpeed'))
    try { [void][PccNative]::SystemParametersInfo(4, 0, $v, 2) } catch {}
}

function Invoke-Tweak($Tweak) {
    $HK = $script:U.Reg
    Save-Original "tweak|$($Tweak.Id)" ([pscustomobject]@{ Key = "tweak|$($Tweak.Id)"; Kind = 'tweak'; Name = $Tweak.Name })
    switch ($Tweak.Id) {
        'power' {
            Save-Original 'power' ([pscustomobject]@{ Key = 'power'; Kind = 'power'; Guid = (Get-ActivePlan) })
            & powercfg.exe /setactive $script:HighPerf 2>$null | Out-Null
            if ((Get-ActivePlan) -ne $script:HighPerf) {
                # High performance was removed from this PC: restore it from Windows' defaults
                $g = [regex]::Match(((& powercfg.exe /duplicatescheme $script:HighPerf 2>$null) -join ' '), $script:GuidRx).Value
                if ($g) { & powercfg.exe /setactive $g 2>$null | Out-Null }
            }
        }
        'gamemode' {
            Set-Reg "$HK\Software\Microsoft\GameBar" 'AutoGameModeEnabled' 1 'DWord'
            Set-Reg "$HK\Software\Microsoft\GameBar" 'AllowAutoGameMode' 1 'DWord'
        }
        'recording' {
            Set-Reg "$HK\System\GameConfigStore" 'GameDVR_Enabled' 0 'DWord'
            Set-Reg "$HK\Software\Microsoft\Windows\CurrentVersion\GameDVR" 'AppCaptureEnabled' 0 'DWord'
            Set-Reg "$HK\Software\Microsoft\Windows\CurrentVersion\GameDVR" 'HistoricalCaptureEnabled' 0 'DWord'
        }
        'mouse' {
            foreach ($n in @('MouseSpeed', 'MouseThreshold1', 'MouseThreshold2')) { Set-Reg "$HK\Control Panel\Mouse" $n '0' 'String' }
            Update-MouseNow
        }
        'sticky' {
            foreach ($k in $script:AccessKeys) {
                $p = "$HK\Control Panel\Accessibility\$($k[0])"
                $f = Get-RegValue $p 'Flags'
                if ($null -eq $f) { $f = $k[1] }
                Set-Reg $p 'Flags' ([string]([int]$f -band (-bnot 4))) 'String'
            }
        }
        'telemetry' {
            $s = Get-Service -Name DiagTrack
            Save-Original 'svc|DiagTrack' ([pscustomobject]@{ Key = 'svc|DiagTrack'; Kind = 'svc'; Name = 'DiagTrack'
                                                              StartType = [string]$s.StartType; Running = ([string]$s.Status -eq 'Running') })
            Stop-Service -Name DiagTrack -Force -ErrorAction SilentlyContinue
            Set-Service -Name DiagTrack -StartupType Disabled -ErrorAction Stop
        }
        'hags' { Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 2 'DWord' }
        'windowed' { Set-DxSetting 'SwapEffectUpgradeEnable' '1' }
        'animations' {
            Set-Reg "$HK\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" 'EnableTransparency' 0 'DWord'
            Set-Reg "$HK\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" 'TaskbarAnimations' 0 'DWord'
            Set-Reg "$HK\Control Panel\Desktop\WindowMetrics" 'MinAnimate' '0' 'String'
        }
        'pagefile' {
            $cs = Get-CimInstance Win32_ComputerSystem
            Save-Original 'pagefile' ([pscustomobject]@{ Key = 'pagefile'; Kind = 'pagefile'; Auto = [bool]$cs.AutomaticManagedPagefile })
            Set-CimInstance -InputObject $cs -Property @{ AutomaticManagedPagefile = $true } -ErrorAction Stop
        }
    }
}

# Puts every saved original value back, then forgets the backup
function Invoke-Revert {
    Read-Backup
    foreach ($e in @($script:Backup.Values)) {
        try {
            if ($e.Kind -eq 'reg') {
                if ($e.Existed) {
                    $v = $e.Value
                    if ($e.Type -eq 'Binary') { $v = [Convert]::FromBase64String([string]$v) }
                    elseif ($e.Type -eq 'MultiString') { $v = [string[]]@($v) }
                    if (-not (Test-Path -LiteralPath $e.Path)) { [void](New-Item -Path $e.Path -Force) }
                    [void](New-ItemProperty -LiteralPath $e.Path -Name $e.Name -Value $v -PropertyType $e.Type -Force)
                } else {
                    Remove-ItemProperty -LiteralPath $e.Path -Name $e.Name -ErrorAction SilentlyContinue
                }
            } elseif ($e.Kind -eq 'power' -and $e.Guid) {
                & powercfg.exe /setactive $e.Guid 2>$null | Out-Null
            } elseif ($e.Kind -eq 'svc') {
                Set-Service -Name $e.Name -StartupType $e.StartType
                if ($e.Running) { Start-Service -Name $e.Name -ErrorAction SilentlyContinue }
            } elseif ($e.Kind -eq 'pagefile') {
                $cs = Get-CimInstance Win32_ComputerSystem
                Set-CimInstance -InputObject $cs -Property @{ AutomaticManagedPagefile = [bool]$e.Auto }
            }
        } catch {}
    }
    Update-MouseNow
    try { Remove-Item -LiteralPath (Get-BackupFile) -Force -ErrorAction Stop } catch {}
    $script:Backup = @{}
}

function Get-AppliedNames {
    $names = @($script:Backup.Values | Where-Object { $_.Kind -eq 'tweak' } | ForEach-Object { $_.Name })
    # Values saved by a tweak that did not fully apply have no name: still say they are there
    if ($names.Count -eq 0 -and $script:Backup.Count -gt 0) {
        $names = @('{0} saved setting(s) from tweaks that did not fully apply' -f $script:Backup.Count)
    }
    return $names
}

function Show-TweakList($Pc, $Checks, $Tweaks, $Keys, [string]$Message) {
    Show-Screen 'SPEED TWEAKS' $true
    $gpuText = (@($Pc.Gpus | ForEach-Object { Get-ShortGpu $_.Name }) -join ' + ')
    $kind = if ($Pc.Laptop) { 'laptop' } else { 'desktop' }
    Say-Parts '   This PC   ' DarkGray ('{0}  |  {1}  |  {2} GB RAM  |  {3}' -f $Pc.Cpu, $gpuText, $Pc.RamGB, $kind) White
    Say ''
    Say '   PC CHECK' Cyan
    foreach ($c in $Checks) {
        if ($c.Kind -eq 'ok') { Write-Host '   OK  ' -ForegroundColor Green -NoNewline; Write-Host $c.Text -ForegroundColor Gray }
        elseif ($c.Kind -eq 'warn') { Write-Host '   !   ' -ForegroundColor Yellow -NoNewline; Write-Host $c.Text -ForegroundColor White }
        else { Write-Host '   i   ' -ForegroundColor Cyan -NoNewline; Write-Host $c.Text -ForegroundColor Gray }
        if ($c.Hint) { Write-Host ('       ' + $c.Hint) -ForegroundColor DarkGray }
    }
    Say ''
    Say-Parts '   TWEAKS' Cyan '   press a number to tick or untick' DarkGray
    for ($i = 0; $i -lt $Tweaks.Count; $i++) {
        $t = $Tweaks[$i]
        Write-Host '   [' -ForegroundColor DarkGray -NoNewline
        Write-Host $Keys[$i].ToUpper() -ForegroundColor Cyan -NoNewline
        Write-Host '] ' -ForegroundColor DarkGray -NoNewline
        if ($t.Done) { Write-Host ' ok ' -ForegroundColor Green -NoNewline }
        elseif ($t.Selected) { Write-Host '[x] ' -ForegroundColor Cyan -NoNewline }
        else { Write-Host '[ ] ' -ForegroundColor DarkGray -NoNewline }
        $nameColor = if ($t.Done) { 'DarkGray' } else { 'White' }
        Write-Host ('{0,-34}' -f $t.Name) -ForegroundColor $nameColor -NoNewline
        $note = if ($t.Done) { $t.DoneText } else { $t.Why }
        Write-Host $note -ForegroundColor DarkGray
    }
    if (@($Tweaks | Where-Object { $_.Id -eq 'power' -and -not $_.Done }).Count -gt 0) {
        Say ''
        Say '   About the power plan: High performance keeps the CPU awake, so it runs' DarkGray
        Say '   warmer and uses more power at idle. On most modern desktops, Balanced with' DarkGray
        Say '   Power mode "Best performance" (Settings > System > Power) games as well.' DarkGray
    }
    $applied = @(Get-AppliedNames)
    if ($applied.Count -gt 0) {
        Say ''
        Say ('   Applied by this tool (Revert puts them back): ' + ($applied -join ', ')) DarkCyan
    }
    if ($Message) { Say ''; Say ('   ' + $Message) Yellow }
    Say ''
}

function Invoke-SpeedTweaks {
    Show-Screen 'SPEED TWEAKS' $true
    Say '   Checking this PC...' DarkGray
    $pc = Get-PcInfo
    $checks = @(Get-PcChecks $pc)
    $tweaks = @(Get-Tweaks $pc)
    $keys = Get-ItemKeys @('a', 'd', 'g', 'n', 'r')
    Read-Backup
    $msg = ''
    while ($true) {
        Show-TweakList $pc $checks $tweaks $keys $msg
        $msg = ''
        $todo = @($tweaks | Where-Object { $_.Selected -and -not $_.Done })
        $opts = @()
        if ($todo.Count -gt 0) { $opts += 'A', ('Apply ' + $todo.Count + ' ticked') }
        if ($script:Backup.Count -gt 0) { $opts += 'R', 'Revert all tweaks' }
        $opts += 'N', 'Back'
        Show-Keys @opts
        Show-Keys 'G' 'GPU guide for your card' 'D' 'Save a PC report to the Desktop' '?' 'What each tweak does'
        $k = Read-Key
        if ($k -eq 'n' -or $k -eq 'esc') { return }
        if ($k -eq '?') { Show-TweakHelp $tweaks; continue }
        if ($k -eq 'g') { Show-GpuGuide $pc; continue }
        if ($k -eq 'd') {
            $path = Save-Report $pc $checks
            if ($path) { $msg = 'Report saved: ' + $path + '  (no names, passwords or files in it)' }
            else { $msg = 'The report could not be saved to the Desktop.' }
            continue
        }
        if ($k -eq 'a' -and $todo.Count -gt 0) {
            if (Confirm-Tweaks $todo) { Invoke-ApplyTweaks $todo; return }
            continue
        }
        if ($k -eq 'r' -and $script:Backup.Count -gt 0) {
            $names = @(Get-AppliedNames)
            Say ''
            Say ('   This puts back: ' + ($names -join ', ')) White
            if (Ask-YesNo 'Revert all tweaks to how they were before?') {
                Invoke-Revert
                $s = Get-State; $s.LastTweaks = ''; Save-State $s
                Show-Box 'REVERTED' 'Everything is back to how it was.' Cyan
                Say ''
                Say '   Restart your PC to finish.' Yellow
                Wait-Back
                return
            }
            continue
        }
        $idx = [array]::IndexOf($keys, $k)
        if ($idx -ge 0 -and $idx -lt $tweaks.Count) {
            $t = $tweaks[$idx]
            if ($t.Done) { $msg = '"' + $t.Name + '" is already done on this PC.' }
            else { $t.Selected = -not $t.Selected }
        }
    }
}

# Shows exactly what will change, and asks
function Confirm-Tweaks($Todo) {
    Show-Screen 'SPEED TWEAKS' $true
    Say '   These changes will be made:' White
    Say ''
    foreach ($t in $Todo) {
        Write-Host ('   {0,-34}' -f $t.Name) -ForegroundColor White -NoNewline
        Write-Host (Get-TweakChange $t.Id) -ForegroundColor Cyan
    }
    if (@($Todo | Where-Object { $_.Id -eq 'telemetry' }).Count -gt 0) {
        Say ''
        Say '   Telemetry off means less background activity, not more FPS. Feedback Hub' DarkGray
        Say '   and Windows Insider builds may not work until you Revert it.' DarkGray
    }
    Say ''
    Say '   The old settings are saved first. If you do not notice a difference,' DarkGray
    Say '   open Speed Tweaks again and press R to revert everything.' DarkGray
    Say ''
    Show-Keys 'Y' 'Apply' 'N' 'Back'
    return ((Read-Choice @('y', 'n', 'esc')) -eq 'y')
}

# A Windows System Restore point. Returns ok, recent (Windows allows one a day) or off.
function New-RestorePoint {
    $last = { [int](@(Get-ComputerRestorePoint -ErrorAction SilentlyContinue | ForEach-Object { [int]$_.SequenceNumber }) + 0 | Measure-Object -Maximum).Maximum }
    $before = & $last
    $w = @()
    try {
        Checkpoint-Computer -Description 'RigCare before tweaks' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop -WarningAction SilentlyContinue -WarningVariable w
    } catch { return 'off' }
    if ((& $last) -gt $before) { return 'ok' }
    if (@($w).Count -gt 0) { return 'recent' }
    return 'off'
}

function Invoke-RestorePoint {
    Say '   Making a System Restore point (up to a minute)...' DarkGray
    switch (New-RestorePoint) {
        'ok' { Say-Parts '   OK  ' Green 'Restore point made: "RigCare before tweaks"' White }
        'recent' { Say '   Windows made a restore point in the last 24 hours, so it did not make another' Yellow
                   Say '   (it allows one a day). Revert in Speed Tweaks still works.' Yellow }
        default { Say '   No restore point: System Restore is off on this PC, or Windows could not make' Yellow
                  Say '   one right now. Revert in Speed Tweaks still works without it.' Yellow }
    }
}

# Applies each tweak, then reads it back to check it really changed. The old
# values are saved before anything changes, so Revert can put them back.
function Invoke-TweakList($Todo) {
    Read-Backup
    $res = [pscustomobject]@{ Good = 0; Restart = $false; Done = @() }
    foreach ($t in $Todo) {
        $change = Get-TweakChange $t.Id
        try { Invoke-Tweak $t } catch {}
        if (Test-Tweak $t.Id) {
            $res.Good++
            $res.Done += $t
            if ($t.Restart) { $res.Restart = $true }
            Say-Parts '   OK  ' Green $t.Name White
            Say ('       ' + $change) DarkGray
        } else {
            # Not listed as applied, but any value it did change is still saved for Revert
            $script:Backup.Remove("tweak|$($t.Id)")
            Say-Parts '   !!  ' Red $t.Name White '   could not be changed on this PC' DarkGray
        }
        Write-Backup
    }
    if ($res.Good -gt 0) {
        $s = Get-State
        $s.LastTweaks = (Get-Date).ToString('s')
        Save-State $s
    }
    return $res
}

function Invoke-ApplyTweaks($Todo) {
    Show-Screen 'SPEED TWEAKS' $true
    Say '   Extra safety: a System Restore point lets Windows undo these changes too,'
    Say '   even if something else goes wrong later. It takes up to a minute.'
    if (Ask-YesNo 'Make a System Restore point first?') { Invoke-RestorePoint }
    Say ''
    Say '   Applying...' White
    Say ''
    $res = Invoke-TweakList $Todo
    Show-Box ('{0} TWEAKS APPLIED' -f $res.Good) 'Revert any time: Speed Tweaks > R' Cyan
    if ($res.Restart) { Say ''; Say '   Restart your PC to finish.' Yellow }
    Show-Meaning (Get-TweakMeaning $res.Done)
    Wait-Back
}

# ---- GPU guide: driver settings for each kind of card. Nothing is changed
# here: the settings live in the vendor's own app, the guide says what to pick.

$script:TierNames = @{ gtx = 'GeForce GTX'; rtx2030 = 'GeForce RTX 20 / 30'; rtx4050 = 'GeForce RTX 40 / 50'
                       amd = 'AMD Radeon'; intel = 'Intel graphics' }

function Get-GpuTier($Pc) {
    $names = @($Pc.Gpus | ForEach-Object { [string]$_.Name })
    if ($names -match 'GeForce RTX\s*[45]0\d\d') { return 'rtx4050' }
    if ($names -match 'GeForce RTX\s*[23]0\d\d') { return 'rtx2030' }
    if ($names -match 'GeForce GTX') { return 'gtx' }
    if ($names -match 'Radeon') { return 'amd' }
    if ($names -match 'Intel|Arc') { return 'intel' }
    return ''
}

# Windows shows NVIDIA drivers as e.g. 32.0.16.2140: the last 5 digits are the version NVIDIA uses (621.40)
function Get-NvidiaVersion([string]$DriverVersion) {
    $d = $DriverVersion -replace '\D', ''
    if ($d.Length -lt 5) { return $DriverVersion }
    $x = $d.Substring($d.Length - 5)
    return ($x.Substring(0, 3) + '.' + $x.Substring(3))
}

function Find-StartShortcut([string[]]$Patterns) {
    $dirs = @("$env:ProgramData\Microsoft\Windows\Start Menu\Programs", "$($script:U.Roaming)\Microsoft\Windows\Start Menu\Programs")
    $all = @(Get-ChildItem -LiteralPath $dirs -Recurse -Filter '*.lnk' -ErrorAction SilentlyContinue)
    foreach ($p in $Patterns) {
        $hit = @($all | Where-Object { $_.BaseName -like $p })[0]
        if ($hit) { return $hit.FullName }
    }
    return $null
}

function Get-VendorApp([string]$Tier) {
    $name = ''; $pats = @()
    if ($Tier -in @('gtx', 'rtx2030', 'rtx4050')) { $name = 'NVIDIA App'; $pats = @('NVIDIA App') }
    elseif ($Tier -eq 'amd') { $name = 'AMD Software'; $pats = @('AMD Software*', 'AMD Radeon Software*') }
    elseif ($Tier -eq 'intel') { $name = 'Intel graphics app'; $pats = @('Intel*Graphics Software*', 'Intel*Arc*', 'Intel*Graphics Command*') }
    $path = Find-StartShortcut $pats
    if (-not $path) { return $null }
    return [pscustomobject]@{ Name = $name; Path = $path }
}

# Opened through Explorer, so the app runs as you and not as admin
function Open-ForUser([string]$Target) {
    try { Start-Process -FilePath (Join-Path $env:SystemRoot 'explorer.exe') -ArgumentList ('"' + $Target + '"') -ErrorAction Stop } catch {}
}

function Show-Set([string]$Name, [string]$Value) { Show-Row $Name $Value 'White' 'Gray' 32 }
function Say-Note([string]$Text) { Say ('      ' + $Text) DarkGray }

function Write-GpuTier([string]$Tier, [bool]$Mine) {
    $tag = if ($Mine) { '   (your card)' } else { '' }
    Say-Parts '   ' White $script:TierNames[$Tier] Cyan $tag Green
    Say '   Checked December 2026. Drivers change: if a setting moved, search its name.' DarkGray
    Say ''
    switch ($Tier) {
        'gtx' {
            Say '   WHERE: NVIDIA App > Graphics > Global Settings (with older drivers:'
            Say '   NVIDIA Control Panel > Manage 3D settings).'
            Say ''
            Say '   GTX 900 and GTX 10: the 580 driver series was the last with Game Ready' Yellow
            Say '   updates. Keep the newest driver NVIDIA offers for your card. GTX 16 is' Yellow
            Say '   still supported. No DLSS, Frame Generation or Smooth Motion (they need' Yellow
            Say '   RTX): use FSR or XeSS in your games instead.' Yellow
            Say ''
            Show-Set 'Power management mode' 'Normal'
            Say-Note '"Prefer maximum performance" only on a desktop with stutter: it keeps'
            Say-Note 'the card at full clocks, so more heat and power at idle.'
            Show-Set 'Low Latency Mode' 'On'
            Say-Note 'Ultra only in games without NVIDIA Reflex. Off when a game has Reflex on.'
            Show-Set 'Shader Cache Size' '10 GB'
            Say-Note 'Unlimited if your SSD has room. Less stutter in DirectX 12 games.'
            Show-Set 'Vertical sync' 'Off'
            Say-Note 'With G-SYNC: On, plus an FPS cap 3 below your refresh rate, in-game V-Sync off.'
            Show-Set 'Texture filtering - Quality' 'High performance'
            Say-Note 'A small gain on older cards. Quality if you prefer the looks.'
            Show-Set 'Threaded optimization' 'Auto'
            Show-Set 'Triple buffering' 'Off'
        }
        'rtx2030' {
            Say '   WHERE: NVIDIA App > Graphics. NVIDIA retired the old Control Panel in'
            Say '   driver 610.47 (May 2026): its settings are in the NVIDIA App now.'
            Say ''
            Show-Set 'Low Latency Mode' 'On'
            Say-Note 'Ultra in games without NVIDIA Reflex. In games with Reflex, turn Reflex on.'
            Show-Set 'Power management mode' 'Normal'
            Say-Note '"Prefer maximum performance" per game, if a desktop stutters in CPU-heavy'
            Say-Note 'games. It means more heat and power at idle.'
            Show-Set 'Shader Cache Size' '10 GB or more'
            Show-Set 'Auto Shader Compilation' 'On'
            Say-Note 'Beta. Global Settings > Shader Cache (driver 595.97 or newer). It rebuilds'
            Say-Note 'DirectX 12 shaders while the PC is idle after a driver update.'
            Show-Set 'DLSS Super Resolution' 'Preset K'
            Say-Note 'DLSS Override - Model Presets > Custom. The newer DLSS 4.5 model (Preset M'
            Say-Note 'or L) looks sharper but costs about 20% FPS or more on RTX 20 / 30.'
            Show-Set 'DLSS Ray Reconstruction' 'newest model'
            Say-Note 'DLSS 4.5 Ray Reconstruction works on every RTX card, in ray-traced games that have it.'
            Show-Set 'HAGS (GPU scheduling)' 'your choice'
            Say-Note 'Test it per game: RTX 20 / 30 have no DLSS Frame Generation that needs it.'
            Show-Set 'G-SYNC' 'On (System > Displays)'
            Say-Note 'Driver V-Sync On, in-game V-Sync Off, FPS cap 3 below your refresh rate.'
            Say ''
            Say '   Not on RTX 20 / 30: DLSS Frame Generation and Smooth Motion.' DarkGray
        }
        'rtx4050' {
            Say '   WHERE: NVIDIA App > Graphics. NVIDIA retired the old Control Panel in'
            Say '   driver 610.47 (May 2026): its settings are in the NVIDIA App now.'
            Say ''
            Show-Set 'HAGS (GPU scheduling)' 'On'
            Say-Note 'DLSS Frame Generation needs it (the HAGS tweak in Speed Tweaks).'
            Show-Set 'Low Latency Mode' 'On'
            Say-Note 'In games with NVIDIA Reflex, turn Reflex on: it takes over from this.'
            Show-Set 'DLSS Super Resolution' 'Recommended'
            Say-Note 'DLSS 4.5: Preset M for Performance mode, Preset L for Ultra Performance.'
            Show-Set 'DLSS Frame Generation' 'newest model'
            Say-Note 'Pick the newest Frame Generation model in DLSS Override (RTX 40 and 50).'
            Show-Set 'DLSS Ray Reconstruction' 'newest model'
            Say-Note 'DLSS 4.5 Ray Reconstruction, in ray-traced games that have it.'
            Show-Set 'Smooth Motion' 'Off, turn on per game'
            Say-Note 'Driver frame generation for games without their own. Single-player games'
            Say-Note 'only: it adds lag, so keep it off in competitive shooters.'
            Show-Set 'Multi Frame Generation (RTX 50)' 'Dynamic, single-player'
            Say-Note 'Up to 6X, it picks the multiplier to match your screen. Best on high'
            Say-Note 'refresh rate screens in single-player games. Off in competitive shooters.'
            Show-Set 'Shader Cache Size' '10 GB or more'
            Show-Set 'Auto Shader Compilation' 'On'
            Say-Note 'Beta. Global Settings > Shader Cache (driver 595.97 or newer).'
            Show-Set 'Power management mode' 'Normal'
            Show-Set 'G-SYNC' 'On (System > Displays)'
            Say-Note 'Driver V-Sync On, in-game V-Sync Off, FPS cap 3 below your refresh rate.'
            Say ''
            Say '   In a game, Alt+R shows FPS and latency: check what each change does.' DarkGray
        }
        'amd' {
            Say '   WHERE: AMD Software: Adrenalin Edition > Gaming > Graphics. Its Reset'
            Say '   button puts every setting back if something feels worse.'
            Say ''
            Show-Set 'Radeon Anti-Lag' 'On'
            Say-Note 'Use Anti-Lag 2 in games that support it: the lowest input lag.'
            Show-Set 'Radeon Chill' 'Off'
            Show-Set 'Radeon Boost' 'Off'
            Say-Note 'It lowers the resolution during fast motion.'
            Show-Set 'Wait for Vertical Refresh' 'Off, unless app specifies'
            Show-Set 'FreeSync' 'On'
            Say-Note 'In the monitor menu and in Adrenalin (Display tab). Cap FPS 3 below your'
            Say-Note 'refresh rate in the game, with in-game V-Sync off.'
            Show-Set 'Surface Format Optimization' 'On'
            Show-Set 'Tessellation Mode' 'AMD optimized'
            Show-Set 'Texture Filtering Quality' 'Standard'
            Say-Note 'Performance for a few more FPS.'
            Show-Set 'Radeon Image Sharpening' 'On, to taste'
            Show-Set 'Radeon Super Resolution' 'Off, turn on per game'
            Say-Note 'Only for old games without FSR. FSR inside the game looks better.'
            Show-Set 'HYPR-RX' 'Off for competitive games'
            Say-Note 'It turns on several features at once (Boost, Super Resolution, Frames).'
            Show-Set 'Fluid Motion Frames (AFMF)' 'Per game'
            Say-Note 'Single-player games only: it adds lag.'
            Show-Set 'FSR 4.1' 'In games that have it'
            Say-Note 'RX 9000 (driver 26.3.1 or newer) and RX 7000 (26.6.2 or newer).'
            Say-Note 'Adrenalin can upgrade games with FSR 3.1 to it.'
            Say ''
            Say '   BIOS: turn on Smart Access Memory (Resizable BAR) and EXPO / XMP. With' DarkGray
            Say '   an AMD CPU, get chipset drivers from amd.com, not Windows Update.' DarkGray
        }
        'intel' {
            Say '   WHERE: Intel Graphics Software (Arc cards and new laptops), or Intel'
            Say '   Graphics Command Center on older laptops.'
            Say ''
            Say '   Keep the driver up to date with the Intel Driver & Support Assistant'
            Say '   app. Use XeSS or FSR in the games that have them.'
            Say '   Built-in graphics: two RAM sticks (dual channel) make a big difference.'
            Say '   Laptops with two GPUs: Windows graphics settings (W) can set a game to'
            Say '   "High performance" so it runs on the stronger GPU.'
        }
    }
    Say ''
    Say '   Windows: "Optimizations for windowed games" (Windows 11) is a tweak in Speed' DarkGray
    Say '   Tweaks. Per-game GPU choice: Settings > System > Display > Graphics.' DarkGray
}

function Show-GpuGuide($Pc) {
    $mine = Get-GpuTier $Pc
    $tier = if ($mine) { $mine } else { 'rtx4050' }
    $picks = @{ '1' = 'gtx'; '2' = 'rtx2030'; '3' = 'rtx4050'; '4' = 'amd'; '5' = 'intel' }
    while ($true) {
        Show-Screen 'GPU GUIDE' $true
        if (-not $mine) { Say '   Your graphics card was not recognized: press 1-5 to pick yours.' Yellow; Say '' }
        Write-GpuTier $tier ($tier -eq $mine)
        Say ''
        Say '   Other cards:  [1] GTX   [2] RTX 20/30   [3] RTX 40/50   [4] AMD Radeon   [5] Intel' DarkGray
        $app = Get-VendorApp $tier
        $opts = @()
        if ($app) { $opts += 'O', ('Open ' + $app.Name) }
        $opts += 'W', 'Windows graphics settings', 'Esc', 'Back'
        Show-Keys @opts
        $k = Read-Key
        if ($k -eq 'esc' -or $k -eq 'n') { return }
        if ($picks.ContainsKey($k)) { $tier = $picks[$k] }
        elseif ($k -eq 'o' -and $app) { Open-ForUser $app.Path }
        elseif ($k -eq 'w') { Open-ForUser 'ms-settings:display-advancedgraphics' }
    }
}

# ---- PC report: hardware and settings in a text file, to paste when asking
# for help on Discord or Reddit. No names, accounts, passwords or files.
function Save-Report($Pc, $Checks) {
    try {
        $L = New-Object System.Collections.Generic.List[string]
        $inv = [Globalization.CultureInfo]::InvariantCulture
        $os = Get-CimInstance Win32_OperatingSystem
        $cv = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
        $cpu = @(Get-CimInstance Win32_Processor)[0]
        $days = [int][math]::Floor(((Get-Date) - $os.LastBootUpTime).TotalDays)
        $fast = if ((Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled') -eq 1) { 'on' } else { 'off' }
        $L.Add('RigCare by Temp v' + $script:Version + ' - PC report, ' + (Get-Date).ToString('d MMM yyyy HH:mm', $inv))
        $L.Add('Hardware and settings only: no names, accounts, passwords or files.')
        $L.Add('')
        $L.Add(('Windows    {0} {1} (build {2}.{3}), restarted {4} day(s) ago, Fast Startup {5}' -f ([string]$os.Caption -replace '^Microsoft\s+', ''), $cv.DisplayVersion, $cv.CurrentBuild, $cv.UBR, $days, $fast))
        $L.Add(('CPU        {0}, {1} cores / {2} threads' -f $Pc.Cpu, $cpu.NumberOfCores, $cpu.NumberOfLogicalProcessors))
        $mem = @($Pc.Mem)
        if ($mem.Count -gt 0) {
            $type = [int]$mem[0].SMBIOSMemoryType
            $kind = if ($type -eq 26) { 'DDR4' } elseif ($type -eq 34) { 'DDR5' } elseif ($type -eq 24) { 'DDR3' } else { 'RAM' }
            $cfg = [int](($mem | Measure-Object ConfiguredClockSpeed -Minimum).Minimum)
            $rated = [int](($mem | Measure-Object Speed -Maximum).Maximum)
            $L.Add(('RAM        {0} GB {1}, {2} stick(s), running at {3} MT/s (stick rating {4} MT/s)' -f $Pc.RamGB, $kind, $mem.Count, $cfg, $rated))
        }
        foreach ($g in @($Pc.Gpus)) {
            $ver = if ($g.Name -match 'NVIDIA') { Get-NvidiaVersion ([string]$g.DriverVersion) } else { [string]$g.DriverVersion }
            $date = if ($g.DriverDate) { Get-DateText $g.DriverDate } else { 'unknown date' }
            $L.Add(('GPU        {0}, driver {1} ({2})' -f (Get-ShortGpu $g.Name), $ver, $date))
        }
        if (Initialize-Native) {
            $n = 0
            foreach ($line in @([PccNative]::Displays())) {
                $p = $line -split '\|'
                if ($p[0] -match 'Parsec|Virtual|Remote|Meta|Citrix|Mirage|Indirect') { continue }
                $n++
                $L.Add(('Display {0}  {1} at {2} Hz (best at this size: {3} Hz)' -f $n, $p[1], $p[2], $p[3]))
            }
        }
        foreach ($d in Get-Drives) {
            $L.Add(('Drive {0}   {1} free of {2}' -f $d.DeviceID, (Format-Size ([double]$d.FreeSpace)), (Format-Size ([double]$d.Size))))
        }
        $L.Add(('Power plan {0}' -f (Get-ActivePlanName)))
        $applied = @(Get-AppliedNames)
        $L.Add(('Tweaks     ' + $(if ($applied.Count -gt 0) { 'applied by RigCare: ' + ($applied -join ', ') } else { 'none applied by RigCare' })))
        $L.Add('')
        $L.Add('PC check')
        foreach ($c in $Checks) {
            $mark = if ($c.Kind -eq 'ok') { 'OK ' } elseif ($c.Kind -eq 'warn') { '!  ' } else { 'i  ' }
            $L.Add('  ' + $mark + $c.Text)
            if ($c.Hint) { $L.Add('       ' + $c.Hint) }
        }
        $path = Join-Path $script:U.Desktop 'RigCare-Report.txt'
        [IO.File]::WriteAllText($path, (($L -join "`r`n") + "`r`n"))
        return $path
    } catch { return $null }
}

# ---------------------------------------------------------- [4] startup apps --

# Keys for picking items in a list: 1-9, then letters. Each screen leaves out
# the letters it uses for its own commands (N = back, R = restore...). Longer
# lists get pages (Left / Right arrow).
$script:AllKeys = @('1', '2', '3', '4', '5', '6', '7', '8', '9') + @('abcdefghijklmnopqrstuvwxyz'.ToCharArray() | ForEach-Object { [string]$_ })

function Get-ItemKeys([string[]]$Reserved) {
    return , @($script:AllKeys | Where-Object { $Reserved -notcontains $_ })
}

function Get-ExePath([string]$Command) {
    if (-not $Command) { return $null }
    $c = [Environment]::ExpandEnvironmentVariables($Command.Trim())
    if ($c.StartsWith('"')) {
        $e = $c.IndexOf('"', 1)
        if ($e -gt 1) { return $c.Substring(1, $e - 1) }
    }
    $m = [regex]::Match($c, '^(.+?\.exe)\b', 'IgnoreCase')
    if ($m.Success) { return $m.Groups[1].Value }
    return ($c -split ' ')[0]
}

function New-StartupApp([string]$Name, [string]$Command, [string]$Approved, [string]$Display = '') {
    $on = $true
    try {
        $v = (Get-Item -LiteralPath $Approved -ErrorAction Stop).GetValue($Name)
        if ($v -is [byte[]] -and $v.Length -gt 0) { $on = (($v[0] -band 1) -eq 0) }
    } catch {}
    $exe = Get-ExePath $Command
    $desc = ''; $company = ''
    try {
        $vi = (Get-Item -LiteralPath $exe -ErrorAction Stop).VersionInfo
        $desc = ([string]$vi.FileDescription).Trim(); $company = [string]$vi.CompanyName
    } catch {}
    $note = ''
    if ($Name -eq 'SecurityHealth' -or ($exe -and $exe -like "$env:SystemRoot\*") -or
        $company -match 'Realtek|NVIDIA|Advanced Micro Devices|Intel|Synaptics|ELAN|Dolby|Waves|Conexant|Cirrus') {
        $note = 'keep on: Windows / driver'
    } elseif ("$Name $desc $company" -match 'Vanguard|FACEIT|EasyAntiCheat|Easy Anti-Cheat|BattlEye|ESEA') {
        $note = 'keep on: game anti-cheat'
    } elseif ($company -match 'Logitech|Razer|SteelSeries|Corsair|HyperX|ASUSTeK|Micro-Star|GIGABYTE|NZXT|Wooting|Glorious') {
        $note = 'mouse / keyboard / RGB app'
    }
    if (-not $Display) { $Display = $Name }
    # Long ids like "MicrosoftEdgeAutoLaunch_8237AE..." read better as their description
    if ($Display.Length -gt 24 -and $desc) { $Display = $desc; $desc = '' }
    [pscustomobject]@{ Name = $Name; Display = $Display; Desc = $desc; Note = $note; Approved = $Approved; On = $on; New = $on
                       AllUsers = ($Approved -like 'HKLM:*') }
}

function Get-StartupApps {
    $apps = @(Get-StartupEntries)
    # The same app can start from two places: say which one is for all users
    foreach ($g in @($apps | Group-Object Display | Where-Object { $_.Count -gt 1 })) {
        foreach ($a in $g.Group) { if ($a.AllUsers) { $a.Display = $a.Display + ' (all users)' } }
    }
    return $apps
}

function Get-StartupEntries {
    $ua = $script:U.Reg + '\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved'
    $ma = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved'
    $runs = @(
        @(($script:U.Reg + '\Software\Microsoft\Windows\CurrentVersion\Run'), "$ua\Run"),
        @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run', "$ma\Run"),
        @('HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run', "$ma\Run32"))
    foreach ($r in $runs) {
        $key = $null
        try { $key = Get-Item -LiteralPath $r[0] -ErrorAction Stop } catch { continue }
        foreach ($n in $key.GetValueNames()) {
            if ($n) { New-StartupApp $n ([string]$key.GetValue($n)) $r[1] }
        }
    }
    $folders = @(
        @("$($script:U.Roaming)\Microsoft\Windows\Start Menu\Programs\Startup", "$ua\StartupFolder"),
        @("$env:ProgramData\Microsoft\Windows\Start Menu\Programs\StartUp", "$ma\StartupFolder"))
    $shell = $null
    try {
        $shell = New-Object -ComObject WScript.Shell
        foreach ($f in $folders) {
            foreach ($file in @(Get-ChildItem -LiteralPath $f[0] -File -Force -ErrorAction SilentlyContinue)) {
                if ($file.Name -eq 'desktop.ini') { continue }
                $target = $file.FullName
                if ($file.Extension -eq '.lnk' -and $shell) {
                    $lnk = $null
                    try { $lnk = $shell.CreateShortcut($file.FullName); $target = $lnk.TargetPath } catch {}
                    finally { if ($lnk) { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($lnk) } }
                }
                New-StartupApp $file.Name ('"' + $target + '"') $f[1] ([IO.Path]::GetFileNameWithoutExtension($file.Name))
            }
        }
    } finally {
        if ($shell) { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($shell) }
    }
}

# Draws one page of a long list (Startup Apps, Bloatware). Returns the index
# of the first item on the page. Left / Right arrow (or Page Up / Down) flip pages.
function Get-PageStart([int]$Count, [int]$Per, [ref]$Page) {
    $pages = [math]::Max(1, [int][math]::Ceiling($Count / [double]$Per))
    if ($Page.Value -ge $pages) { $Page.Value = $pages - 1 }
    if ($Page.Value -lt 0) { $Page.Value = 0 }
    return ($Page.Value * $Per)
}

function Show-PageLine([int]$Count, [int]$Per, [int]$Page, [string]$What) {
    $pages = [math]::Max(1, [int][math]::Ceiling($Count / [double]$Per))
    if ($pages -le 1) { return }
    $from = $Page * $Per + 1
    $to = [math]::Min($Count, ($Page + 1) * $Per)
    Say ''
    Say ('   Page {0} of {1}: {2} {3}-{4} of {5}. Left / Right arrow for the other page(s).' -f ($Page + 1), $pages, $What, $from, $to, $Count) Cyan
}

function Save-StartupChanges($Changed) {
    $off = @(); $on = @()
    foreach ($a in $Changed) {
        try {
            if (-not (Test-Path -LiteralPath $a.Approved)) { [void](New-Item -Path $a.Approved -Force) }
            # Same format Task Manager uses: 02 = on, 03 = off + when it was turned off
            $bytes = New-Object byte[] 12
            if ($a.New) { $bytes[0] = 2 }
            else { $bytes[0] = 3; [Array]::Copy([BitConverter]::GetBytes((Get-Date).ToFileTime()), 0, $bytes, 4, 8) }
            [void](New-ItemProperty -LiteralPath $a.Approved -Name $a.Name -Value $bytes -PropertyType Binary -Force)
            $a.On = $a.New
            if ($a.New) { $on += $a.Display } else { $off += $a.Display }
        } catch {}
    }
    Show-Screen 'STARTUP APPS' $true
    if ($off.Count -gt 0) { Say-Parts '   Turned off:  ' White ($off -join ', ') Gray }
    if ($on.Count -gt 0) { Say-Parts '   Turned on:   ' White ($on -join ', ') Green }
    Say ''
    Say '   This takes effect the next time you start your PC.' Cyan
    Say '   Changed your mind? Switch them back here, or in Task Manager > Startup apps.' DarkGray
    if ($off.Count -gt 0) {
        Show-Meaning @('Windows starts faster and has more free RAM after the next restart.',
                       'The apps you turned off do not open by themselves: open them when you need',
                       'them. Until then they do not show messages or download updates.')
    }
    Wait-Back
}

function Show-StartupHelp {
    Show-Help 'STARTUP APPS' @('Turning an app off here only stops it from starting with Windows.',
                               'It stays installed, and you can still open it yourself.') @(
        @('Usually fine to turn off', 'Game launchers (Steam, Epic, EA, Ubisoft, Battle.net), Discord, Spotify,',
          'Teams, Skype, and app updaters. You open them when you need them.'),
        @('Better to keep on', 'Your antivirus, sound and graphics card apps (Realtek, NVIDIA, AMD),',
          'game anti-cheat (Vanguard, FACEIT), the touchpad, mouse or keyboard app',
          'you use, and your cloud backup. The list marks many of these "keep on".'),
        @('What you notice', 'Windows starts faster and has more free RAM, after the next restart.',
          'An app that is off does not show messages or update until you open it.'),
        @('Undo', 'Switch it back ON here, or in Task Manager > Startup apps.'))
}

function Show-StartupApps {
    Show-Screen 'STARTUP APPS' $true
    Say '   Looking for startup apps...' DarkGray
    $apps = @(Get-StartupApps | Sort-Object @{ Expression = { $_.Note -like 'keep*' } }, Display)
    $keys = Get-ItemKeys @('n')
    $per = [math]::Min($keys.Count, 24)
    $page = 0
    while ($true) {
        Show-Screen 'STARTUP APPS' $true
        if ($apps.Count -eq 0) { Say '   No startup apps found.' Green; Wait-Back; return }
        $onCount = @($apps | Where-Object { $_.New }).Count
        Say ('   {0} apps can start with Windows, {1} are on. Each one slows down startup' -f $apps.Count, $onCount)
        Say '   and uses RAM in the background. Turning one off does not uninstall it:'
        Say '   you can still open it yourself, and turn it back on here any time.'
        Say ''
        $start = Get-PageStart $apps.Count $per ([ref]$page)
        $end = [math]::Min($apps.Count, $start + $per) - 1
        for ($i = $start; $i -le $end; $i++) {
            $a = $apps[$i]
            Write-Host '   [' -ForegroundColor DarkGray -NoNewline
            Write-Host $keys[$i - $start].ToUpper() -ForegroundColor Cyan -NoNewline
            Write-Host '] ' -ForegroundColor DarkGray -NoNewline
            if ($a.New) { Write-Host 'ON ' -ForegroundColor Green -NoNewline } else { Write-Host 'OFF' -ForegroundColor DarkGray -NoNewline }
            $mark = if ($a.New -ne $a.On) { '* ' } else { '  ' }
            Write-Host $mark -ForegroundColor Yellow -NoNewline
            $nm = $a.Display; if ($nm.Length -gt 24) { $nm = $nm.Substring(0, 23) + '~' }
            Write-Host ('{0,-25}' -f $nm) -ForegroundColor White -NoNewline
            $d = $a.Desc; if ($d -eq $a.Display) { $d = '' }; if ($d.Length -gt 30) { $d = $d.Substring(0, 29) + '~' }
            Write-Host ('{0,-31}' -f $d) -ForegroundColor DarkGray -NoNewline
            Write-Host $a.Note -ForegroundColor DarkYellow
        }
        Show-PageLine $apps.Count $per $page 'apps'
        $changed = @($apps | Where-Object { $_.New -ne $_.On })
        Say ''
        Say '   Press a number or letter to switch an app ON or OFF.  * = not saved yet' DarkGray
        Say '   Store apps (like Spotify from the Store) are only in Task Manager > Startup apps.' DarkGray
        Say ''
        if ($changed.Count -gt 0) { Show-Keys 'Enter' ('Save ' + $changed.Count + ' change(s)') '?' 'Which can I turn off?' 'Esc' 'Back' }
        else { Show-Keys '?' 'Which can I turn off?' 'Esc' 'Back' }
        $k = Read-Key
        if ($k -eq '?') { Show-StartupHelp; continue }
        if ($k -eq 'enter' -and $changed.Count -gt 0) { Save-StartupChanges $changed; return }
        if ($k -eq 'esc' -or $k -eq 'n') {
            if ($changed.Count -gt 0 -and (Ask-YesNo ('Save your {0} change(s) first?' -f $changed.Count))) { Save-StartupChanges $changed }
            return
        }
        if ($k -eq 'left') { $page--; continue }
        if ($k -eq 'right') { $page++; continue }
        $idx = [array]::IndexOf($keys, $k)
        if ($idx -ge 0 -and $idx -lt $per -and ($start + $idx) -le $end) { $apps[$start + $idx].New = -not $apps[$start + $idx].New }
    }
}

# ------------------------------------------------------------- [5] bloatware --

# Package name, the name people know it by, ticked by default (1) or your call (0).
# Never listed: Store, Xbox apps (games need them), Photos, Paint, Notepad,
# Calculator, Media Player, Snipping Tool, Terminal, codecs, Windows Security.
$script:BloatList = @(
    @('Microsoft.BingNews', 'Microsoft News', 1), @('Microsoft.BingWeather', 'Weather', 1),
    @('Microsoft.Getstarted', 'Tips', 1), @('Microsoft.MicrosoftSolitaireCollection', 'Solitaire Collection', 1),
    @('Microsoft.People', 'People', 1), @('Microsoft.WindowsFeedbackHub', 'Feedback Hub', 1),
    @('Microsoft.WindowsMaps', 'Maps', 1), @('Microsoft.ZuneVideo', 'Movies & TV', 1),
    @('Microsoft.MicrosoftOfficeHub', 'Microsoft 365 (Office) hub', 1), @('Microsoft.PowerAutomateDesktop', 'Power Automate', 1),
    @('Microsoft.549981C3F5F10', 'Cortana', 1), @('Clipchamp.Clipchamp', 'Clipchamp', 1),
    @('Microsoft.Windows.DevHome', 'Dev Home', 1), @('microsoft.windowscommunicationsapps', 'Mail and Calendar (old)', 1),
    @('Microsoft.SkypeApp', 'Skype', 1), @('MicrosoftTeams', 'Teams (personal)', 1),
    @('Microsoft.MixedReality.Portal', 'Mixed Reality Portal', 1), @('Microsoft.3DBuilder', '3D Builder', 1),
    @('Microsoft.Microsoft3DViewer', '3D Viewer', 1), @('Microsoft.Print3D', 'Print 3D', 1),
    @('Microsoft.MSPaint', 'Paint 3D', 1), @('Microsoft.OneConnect', 'Mobile Plans', 1),
    @('Microsoft.Wallet', 'Microsoft Pay', 1), @('Microsoft.Messaging', 'Messaging', 1),
    @('MicrosoftCorporationII.MicrosoftFamily', 'Microsoft Family', 1),
    # Store apps are named Publisher.AppName: these match the app name right after
    # the publisher, so an unrelated app with the same word in it is never picked up.
    @('king.com.CandyCrush*', 'Candy Crush', 1), @('king.com.BubbleWitch*', 'Bubble Witch', 1), @('*.MarchofEmpires', 'March of Empires', 1),
    @('*.RoyalRevolt*', 'Royal Revolt', 1), @('*.HiddenCity*', 'Hidden City', 1), @('*.FarmVille*', 'FarmVille', 1),
    @('*.CaesarsSlots*', 'Caesars Slots', 1),
    @('Microsoft.BingSearch', 'Microsoft Bing', 0), @('Microsoft.GetHelp', 'Get Help', 0),
    @('Microsoft.Todos', 'Microsoft To Do', 0), @('Microsoft.OutlookForWindows', 'Outlook (new)', 0),
    @('MSTeams', 'Teams (work or school)', 0), @('Microsoft.YourPhone', 'Phone Link', 0),
    @('MicrosoftCorporationII.QuickAssist', 'Quick Assist', 0), @('Microsoft.Copilot', 'Copilot', 0),
    @('Disney.*', 'Disney+', 0), @('*.Netflix', 'Netflix', 0), @('AmazonVideo.PrimeVideo', 'Prime Video', 0),
    @('*.TikTok', 'TikTok', 0), @('Facebook.Facebook', 'Facebook', 0), @('Facebook.Instagram*', 'Instagram', 0),
    @('*.Twitter', 'Twitter / X', 0), @('7EE7776C.LinkedInforWindows', 'LinkedIn', 0),
    @('*.Duolingo*', 'Duolingo', 0), @('*.PicsArt*', 'Picsart', 0), @('HULULLC.*', 'Hulu', 0))

function Get-UserApps {
    try {
        if ($script:U.Other) { return @(Get-AppxPackage -User $script:U.Sid -ErrorAction Stop) }
        return @(Get-AppxPackage -ErrorAction Stop)
    } catch { return @() }
}

function Get-BloatApps($Installed) {
    $all = @($Installed | Where-Object { -not $_.IsFramework -and -not $_.NonRemovable })
    foreach ($b in $script:BloatList) {
        $pk = @($all | Where-Object { $_.Name -like $b[0] })
        if ($pk.Count -gt 0) {
            [pscustomobject]@{ Name = $b[1]; Packages = $pk; Selected = [bool]$b[2]; Junk = [bool]$b[2] }
        }
    }
}

# ---- the list of removed apps, so they can be put back
function Get-RemovedFile { Join-Path (Split-Path -Parent $script:StateFile) 'removed-apps.json' }

function Read-Removed {
    $list = @()
    try { $list = @([IO.File]::ReadAllText((Get-RemovedFile)) | ConvertFrom-Json | ForEach-Object { $_ }) } catch {}
    return @($list | Where-Object { $_.Pkg })
}

function Write-Removed($List) {
    try {
        $f = Get-RemovedFile
        if (@($List).Count -eq 0) { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue; return }
        $dir = Split-Path -Parent $f
        if (-not (Test-Path -LiteralPath $dir)) { [void](New-Item -ItemType Directory -Path $dir -Force) }
        [IO.File]::WriteAllText($f, (ConvertTo-Json -InputObject @($List)))
    } catch {}
}

function Show-BloatHelp {
    Show-Help 'REMOVE BLOATWARE' @('It uninstalls apps that came with Windows or the PC, for your account.',
                                   'Windows itself and the Microsoft Store are never removed.') @(
        @('Ticked', 'Trial games, ads and old apps nobody needs, like Candy Crush, Tips,',
          'Mixed Reality Portal, Skype or Teams (personal).'),
        @('Not ticked', 'Apps some people do use, like Phone Link, Copilot, Outlook, Netflix',
          'or Teams for work or school. Tick one only if you never open it.'),
        @('What you notice', 'A cleaner Start menu and fewer apps updating in the background. It frees',
          'a little space. It does not raise FPS.'),
        @('Undo', 'Remove Bloatware > R puts them back. If Windows no longer has a copy, get',
          'the app again for free from the Microsoft Store.'))
}

function Show-Bloatware {
    Show-Screen 'REMOVE BLOATWARE' $true
    Say '   Looking for preinstalled apps...' DarkGray
    $installed = @(Get-UserApps)
    $apps = @(Get-BloatApps $installed)
    # Apps put back from the Store since they were removed are taken off the "removed" list
    $names = @($installed | ForEach-Object { $_.Name })
    $before = @(Read-Removed)
    $after = @($before | Where-Object { $names -notcontains $_.Pkg })
    if ($installed.Count -gt 0 -and $after.Count -ne $before.Count) { Write-Removed $after }
    $keys = Get-ItemKeys @('n', 'r')
    $per = [math]::Min($keys.Count, 24)
    $page = 0
    while ($true) {
        $removed = @(Read-Removed)
        $removedNames = @($removed | ForEach-Object { $_.Name } | Select-Object -Unique)
        Show-Screen 'REMOVE BLOATWARE' $true
        $start = 0; $end = -1
        if ($apps.Count -eq 0) {
            Say '   No bloatware found. This PC is clean.' Green
        } else {
            Say '   Preinstalled apps found on this PC. Ticked = pure junk, the rest is your call.'
            Say '   Nothing is removed until you press Enter and say Yes.' DarkGray
            Say ''
            $start = Get-PageStart $apps.Count $per ([ref]$page)
            $end = [math]::Min($apps.Count, $start + $per) - 1
            for ($i = $start; $i -le $end; $i++) {
                $a = $apps[$i]
                Write-Host '   [' -ForegroundColor DarkGray -NoNewline
                Write-Host $keys[$i - $start].ToUpper() -ForegroundColor Cyan -NoNewline
                Write-Host '] ' -ForegroundColor DarkGray -NoNewline
                if ($a.Selected) { Write-Host '[x] ' -ForegroundColor Cyan -NoNewline } else { Write-Host '[ ] ' -ForegroundColor DarkGray -NoNewline }
                Write-Host ('{0,-30}' -f $a.Name) -ForegroundColor White -NoNewline
                $note = if ($a.Junk) { 'preinstalled, nobody needs it' } else { 'remove only if you never use it' }
                Write-Host $note -ForegroundColor DarkGray
            }
            Show-PageLine $apps.Count $per $page 'apps'
            Say ''
            Say '   Press a number or letter to tick or untick.' DarkGray
        }
        if ($removedNames.Count -gt 0) {
            Say ''
            Say ('   Removed by this tool: ' + ($removedNames -join ', ')) DarkCyan
        }
        $sel = @($apps | Where-Object { $_.Selected })
        Say ''
        $opts = @()
        if ($sel.Count -gt 0) { $opts += 'Enter', ('Remove ' + $sel.Count + ' app(s)') }
        if ($removedNames.Count -gt 0) { $opts += 'R', 'Restore removed apps' }
        $opts += '?', 'What is safe to remove?', 'Esc', 'Back'
        Show-Keys @opts
        $k = Read-Key
        if ($k -eq 'esc' -or $k -eq 'n') { return }
        if ($k -eq '?') { Show-BloatHelp; continue }
        if ($k -eq 'enter' -and $sel.Count -gt 0) {
            Say ''
            Say ('   Will remove: ' + (($sel | ForEach-Object { $_.Name }) -join ', ')) White
            if (-not (Ask-YesNo ('Remove these {0} app(s)?' -f $sel.Count))) { continue }
            Remove-BloatApps $sel
            return
        }
        if ($k -eq 'r' -and $removedNames.Count -gt 0) {
            Say ''
            Say ('   Will put back: ' + ($removedNames -join ', ')) White
            if (-not (Ask-YesNo 'Restore these apps?')) { continue }
            Restore-BloatApps $removed
            return
        }
        if ($k -eq 'left') { $page--; continue }
        if ($k -eq 'right') { $page++; continue }
        $idx = [array]::IndexOf($keys, $k)
        if ($idx -ge 0 -and $idx -lt $per -and ($start + $idx) -le $end) { $apps[$start + $idx].Selected = -not $apps[$start + $idx].Selected }
    }
}

function Remove-BloatApps($Sel) {
    Show-Screen 'REMOVE BLOATWARE' $true
    $removed = @(Read-Removed)
    $done = 0; $i = 0
    foreach ($a in $Sel) {
        $i++
        Show-Progress $i $Sel.Count ('Removing: ' + $a.Name)
        $ok = $true
        foreach ($p in $a.Packages) {
            try {
                if ($script:U.Other) { Remove-AppxPackage -Package $p.PackageFullName -User $script:U.Sid -ErrorAction Stop }
                else { Remove-AppxPackage -Package $p.PackageFullName -ErrorAction Stop }
                $removed += [pscustomobject]@{ Name = $a.Name; Pkg = $p.Name; Family = $p.PackageFamilyName }
            } catch { $ok = $false }
        }
        if ($ok) { $done++ }
        $a | Add-Member -NotePropertyName Ok -NotePropertyValue $ok -Force
    }
    Write-Removed $removed
    Clear-ProgressLine
    foreach ($a in $Sel) {
        if ($a.Ok) { Say-Parts '   OK  ' Green $a.Name White }
        else { Say-Parts '   !!  ' Red $a.Name White '   Windows would not remove it' DarkGray }
    }
    Show-Box ('{0} APPS REMOVED' -f $done) 'Changed your mind? Remove Bloatware > R' Cyan
    if ($done -gt 0) {
        Show-Meaning @('A cleaner Start menu and fewer apps updating in the background.',
                       'It frees a little space. It does not raise FPS.')
    }
    Wait-Back
}

# A bundle (several packages in one) lists its app package for each kind of
# CPU. The app package Windows installed sits next to the bundle folder, named
# Name_Version_Arch__PublisherId: that folder holds the AppxManifest.xml.
function Resolve-BundleManifest([string]$BundleManifest) {
    try {
        [xml]$x = [IO.File]::ReadAllText($BundleManifest)
        $bundleDir = Split-Path -Parent (Split-Path -Parent $BundleManifest)   # ...\Name_Ver_neutral_~_Id
        $root = Split-Path -Parent $bundleDir
        $pubId = ((Split-Path -Leaf $bundleDir) -split '_')[-1]
        $name = [string]$x.Bundle.Identity.Name
        $arch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
        $arch = switch ($arch) { 'AMD64' { 'x64' } 'ARM64' { 'arm64' } default { 'x86' } }
        $pkgs = @($x.Bundle.Packages.Package | Where-Object { $_.Type -eq 'application' } |
                  Sort-Object @{ Expression = { if ($_.Architecture -eq $arch) { 0 } elseif ($_.Architecture -eq 'neutral') { 1 } else { 2 } } })
        foreach ($p in $pkgs) {
            $m = Join-Path $root ('{0}_{1}_{2}__{3}\AppxManifest.xml' -f $name, $p.Version, $p.Architecture, $pubId)
            if (Test-Path -LiteralPath $m -PathType Leaf) { return $m }
        }
    } catch {}
    return $null
}

# Windows' own copy of an app can be given as the manifest file, its folder or
# a bundle manifest: returns the AppxManifest.xml to register, if it exists.
function Resolve-Manifest([string]$Location) {
    if (-not $Location) { return $null }
    $loc = [Environment]::ExpandEnvironmentVariables($Location)
    if (Test-Path -LiteralPath $loc -PathType Leaf) {
        $leaf = Split-Path -Leaf $loc
        if ($leaf -eq 'AppxManifest.xml') { return $loc }
        if ($leaf -eq 'AppxBundleManifest.xml') { return (Resolve-BundleManifest $loc) }
        $loc = Split-Path -Parent $loc
    }
    if (Test-Path -LiteralPath $loc -PathType Container) {
        $m = Join-Path $loc 'AppxManifest.xml'
        if (Test-Path -LiteralPath $m -PathType Leaf) { return $m }
        $b = Join-Path $loc 'AppxMetadata\AppxBundleManifest.xml'
        if (Test-Path -LiteralPath $b -PathType Leaf) { return (Resolve-BundleManifest $b) }
    }
    return $null
}

# Puts removed apps back from the copy Windows keeps, or sends you to the Store
function Restore-BloatApps($Removed) {
    Show-Screen 'REMOVE BLOATWARE' $true
    $installed = @(Get-UserApps | ForEach-Object { $_.Name })
    $left = @(); $i = 0
    if (-not $script:U.Other) {
        $prov = @()
        try { $prov = @(Get-AppxProvisionedPackage -Online -ErrorAction Stop) } catch {}
    }
    foreach ($r in $Removed) {
        $i++
        Show-Progress $i @($Removed).Count ('Restoring: ' + $r.Name)
        $ok = $installed -contains $r.Pkg
        # Windows puts an app back only for the account that asks. When this window
        # runs as a separate admin account, that would be the wrong account.
        if (-not $ok -and -not $script:U.Other) {
            $manifests = @()
            try { $manifests += @(Get-AppxPackage -AllUsers -Name $r.Pkg -ErrorAction Stop | ForEach-Object { Resolve-Manifest ([string]$_.InstallLocation) }) } catch {}
            $manifests += @($prov | Where-Object { $_.DisplayName -eq $r.Pkg } | ForEach-Object { Resolve-Manifest ([string]$_.InstallLocation) })
            foreach ($m in @($manifests | Where-Object { $_ } | Select-Object -Unique)) {
                try { Add-AppxPackage -Register $m -DisableDevelopmentMode -ErrorAction Stop; $ok = $true; break } catch {}
            }
        }
        $r | Add-Member -NotePropertyName Ok -NotePropertyValue $ok -Force
        if (-not $ok) { $left += $r }
    }
    Clear-ProgressLine
    $back = @($Removed | Where-Object { $_.Ok } | ForEach-Object { $_.Name } | Select-Object -Unique)
    $store = @($left | ForEach-Object { $_.Name } | Select-Object -Unique)
    foreach ($n in $back) { Say-Parts '   OK  ' Green $n White }
    foreach ($n in $store) { Say-Parts '   >>  ' Yellow $n White '   get it from the Microsoft Store' DarkGray }
    # Only the apps that are back come off the list: the rest can still be restored later
    Write-Removed $left
    $sub = if ($back.Count -gt 0) { 'They are back in the Start menu.' } else { 'See below for the others.' }
    Show-Box ('{0} APPS RESTORED' -f $back.Count) $sub Cyan
    if ($store.Count -gt 0) {
        Say ''
        if ($script:U.Other) {
            Say '   This window runs as the admin account, and Windows only puts an app back' DarkGray
            Say '   for the account that asks. Sign in to this PC as the person who uses it,' DarkGray
            Say '   open the Microsoft Store, search for the ones marked >> and click Get.' DarkGray
        } else {
            Say '   Windows no longer had a copy of the ones marked >>. Search for them in' DarkGray
            Say '   the Microsoft Store app and click Get: they install for free.' DarkGray
        }
        Say '   Once installed from the Store, they leave this list by themselves.' DarkGray
        if (Ask-YesNo 'Forget them here instead (the list of removed apps is cleared)?') { Write-Removed @() }
    }
    Wait-Back
}

# ------------------------------------------------------------- [Q] quick boost --

function Show-QuickHelp {
    Show-Help 'QUICK BOOST' @('The safe basics in one go. It shows the list first and changes nothing',
                              'until you press Y.') @(
        @('1. Cleanup', 'The same as PC Cleanup: temp files, caches, crash dumps and leftovers.',
          'Your files, game saves, passwords, logins and history are never touched.',
          'Apps that are open are skipped (press C to close them first).'),
        @('2. Old shader files', 'The same as Shader Cleanup: only shader files your games have not',
          'used for 30 days or more (90 on some PCs). Recent ones stay.'),
        @('3. Recommended tweaks', 'The tweaks Speed Tweaks ticks for this PC. The old settings are saved',
          'first, and Speed Tweaks > R puts them all back. A System Restore point',
          'is made first too, when Windows allows one.'),
        @('Not in Quick Boost', 'The Recycle Bin, Fortnite replays, the deep Windows Update cleanup, the',
          'telemetry and power plan tweaks, startup apps and bloatware. Those are',
          'your choice, so they stay in their own menus.'))
}

function Get-QuickMeaning($Freed, $Tweaks) {
    $l = @()
    if ($Freed -gt 0) { $l += 'More free space, so Windows has room for updates and its page file.' }
    if (@($Tweaks).Count -gt 0) { $l += 'The tweaks remove small slowdowns and make aim and input more steady.' }
    $l += 'None of this raises FPS by a lot by itself. Browsers and games can load a'
    $l += 'little slower the first time, while they rebuild their caches and shaders.'
    $l += 'The big wins are in Speed Tweaks > PC check: RAM speed (XMP / EXPO), the'
    $l += 'right refresh rate and an up-to-date graphics driver.'
    if (@($Tweaks).Count -gt 0) { $l += 'Undo the tweaks any time: Speed Tweaks > R.' }
    return $l
}

function Invoke-QuickBoost {
    $targets = $null; $shaders = $null; $tweaks = @(); $script:CloseNote = ''
    while ($true) {
        Show-Screen 'QUICK BOOST' $true
        Say '   The safe basics in one go: cleanup, old shader files and the recommended'
        Say '   tweaks for this PC. It shows the list first. Nothing changes until you press Y.'
        Say ''

        if ($null -eq $targets) {
            $targets = @(Get-CleanupTargets)
            Measure-Targets $targets
            $shaders = $null
            if (@(Get-ShaderFolders).Count -gt 0) { $shaders = Get-OldShaders }
            Clear-ProgressLine
            $script:PagefileOff = Test-PagefileOff
            # Telemetry and the power plan stay a choice in Speed Tweaks
            $tweaks = @(Get-Tweaks (Get-PcInfo) | Where-Object { $_.Selected -and -not $_.Done -and $_.Id -ne 'telemetry' -and $_.Id -ne 'power' })
        }

        $main = @($targets | Where-Object { -not $_.Optional })
        $clean = 0.0
        foreach ($t in $main) { $clean += $t.Bytes }
        $shBytes = 0.0; $shDays = 30
        if ($shaders) { $shBytes = $shaders.OldBytes; $shDays = $shaders.Days }
        $openApps = @($main | Where-Object { $_.Open } | ForEach-Object { $_.App } | Select-Object -Unique)

        Say '   What it will do' White
        $c = if ($clean -gt 0) { 'Green' } else { 'DarkGray' }
        Show-Row '1. Clean temp files, caches and leftovers' (Format-Col $clean) $c 'Gray' 46
        $c = if ($shBytes -gt 0) { 'Green' } else { 'DarkGray' }
        Show-Row ('2. Old shader files (not used {0}+ days)' -f $shDays) (Format-Col $shBytes) $c 'Gray' 46
        if ($tweaks.Count -gt 0) {
            Show-Row '3. Recommended tweaks' ('{0,9}' -f ('{0} to do' -f $tweaks.Count)) Cyan 'Gray' 46
            foreach ($t in $tweaks) {
                Write-Host ('      {0,-34}' -f $t.Name) -ForegroundColor White -NoNewline
                Write-Host $t.Why -ForegroundColor DarkGray
            }
            Say ''
            Say '   The old settings are saved first (Speed Tweaks > R puts them back), and' DarkGray
            Say '   a System Restore point is made first when Windows allows one.' DarkGray
            if (@($tweaks | Where-Object { $_.Restart }).Count -gt 0) { Say '   Some of these tweaks need a restart to finish.' DarkGray }
        } else {
            Show-Row '3. Recommended tweaks' ('{0,9}' -f 'all done') DarkGray 'Gray' 46
        }
        if ($script:CloseNote) {
            Say ''
            Say ('   ' + $script:CloseNote) Green
            $script:CloseNote = ''
        }
        if ($openApps.Count -gt 0) {
            Say ''
            Say ('   Open right now, so their caches are skipped: ' + ($openApps -join ', ')) Yellow
            Say '   Press C to close them first (it asks before closing anything).' Yellow
        }
        Say ''
        $keys = @('n', 'esc', '?')
        $opts = @()
        if ($clean -le 0 -and $shBytes -le 0 -and $tweaks.Count -eq 0) {
            if ($openApps.Count -eq 0) { Say '   Nothing to do: this PC is already boosted.' Green; Say '' }
        } else {
            $keys += 'y'
            $opts += 'Y', 'Boost now'
        }
        if ($openApps.Count -gt 0) { $keys += 'c'; $opts += 'C', 'Close open apps' }
        $opts += '?', 'What does this do?', 'N', 'Back'
        Show-Keys @opts
        $k = Read-Choice $keys
        if ($k -eq '?') { Show-QuickHelp; continue }
        if ($k -eq 'c') {
            $closed = @(Close-OpenApps @($main | Where-Object { $_.Open }))
            if ($closed.Count -gt 0) {
                Show-Screen 'QUICK BOOST' $true
                Measure-Targets $closed 'Scanning again'
                Clear-ProgressLine
            }
            continue
        }
        if ($k -ne 'y') { return }
        break
    }

    Show-Screen 'QUICK BOOST' $true
    if ($tweaks.Count -gt 0) { Invoke-RestorePoint; Say '' }

    # 1. Cleanup (each app is checked again: one opened since the scan is skipped)
    $run = @($main | Where-Object { $_.Bytes -gt 0 })
    $cleanFreed = 0.0
    $i = 0
    foreach ($t in $run) {
        $i++
        Show-Progress $i $run.Count ('Cleaning: ' + $t.Name)
        $t.Open = Get-OpenApp $t
        if ($t.Open) { continue }
        $t.Freed = Invoke-Target $t $true
        $cleanFreed += $t.Freed
    }
    Clear-ProgressLine

    # 2. Old shader files
    $sh = $null
    if ($shaders -and $shaders.Old.Count -gt 0) {
        $sh = Remove-OldShaders $shaders
        Clear-ProgressLine
    }

    # 3. Tweaks
    $tw = $null
    if ($tweaks.Count -gt 0) {
        Say '   Applying the tweaks...' White
        Say ''
        $tw = Invoke-TweakList $tweaks
    }

    Show-Screen 'QUICK BOOST DONE' $true
    Show-Row 'Cleanup' (Format-Col $cleanFreed) Green 'Gray' 46
    $shFreed = 0.0
    if ($sh) {
        $shFreed = $sh.Bytes
        Show-Row 'Old shader files' (Format-Col $shFreed) Green 'Gray' 46
    }
    $small = ('{0} now has {1} free' -f $env:SystemDrive, (Format-Size (Get-FreeBytes)))
    if ($tw) {
        Say ''
        foreach ($t in $tweaks) {
            if ($tw.Done -contains $t) { Say-Parts '   OK  ' Green $t.Name White }
            else { Say-Parts '   !!  ' Red $t.Name White '   could not be changed on this PC' DarkGray }
        }
        $small = ('{0} tweaks applied' -f $tw.Good)
    }
    $freed = $cleanFreed + $shFreed
    Show-Box ('FREED ' + (Format-Size $freed)) $small
    if ($tw -and $tw.Restart) { Say ''; Say '   Restart your PC to finish the tweaks.' Yellow }
    $doneTweaks = @()
    if ($tw) { $doneTweaks = $tw.Done }
    Show-Meaning (Get-QuickMeaning $freed $doneTweaks)

    # Read after the tweaks, which save their own date
    $state = Get-State
    $state.LastPc = (Get-Date).ToString('s')
    if ($shaders) { $state.LastShader = (Get-Date).ToString('s') }
    $state.TotalFreed = [double]$state.TotalFreed + $freed
    Save-State $state
    Wait-Back
}

# ------------------------------------------------------------ [6] game check --

function Show-GameCheck {
    while ($true) {
        Show-Screen 'GAME CHECK'
        Say '   Quick checks for when games run badly. They only look: nothing is'
        Say '   changed unless you ask for it.'
        Say ''
        Say-Parts '   [' DarkGray '1' Cyan ']  ' DarkGray 'What is slowing me down   ' White 'apps using the CPU, RAM and graphics card now' DarkGray
        Say-Parts '   [' DarkGray '2' Cyan ']  ' DarkGray 'Internet check            ' White 'ping, lag spikes, lost packets, Wi-Fi or cable' DarkGray
        Say-Parts '   [' DarkGray '3' Cyan ']  ' DarkGray 'Game files check          ' White 'Visual C++ and DirectX files that games need' DarkGray
        Say-Parts '   [' DarkGray '4' Cyan ']  ' DarkGray 'DNS                       ' White 'flush it, or pick Cloudflare, Google or Quad9' DarkGray
        Say-Parts '   [' DarkGray '0' Cyan ']  ' DarkGray 'Back' White
        Say ''
        Say '   Press a number' DarkGray
        $k = Read-Choice @('1', '2', '3', '4', '0', 'n', 'esc')
        try {
            if ($k -eq '1') { Show-SlowApps }
            elseif ($k -eq '2') { Show-NetCheck }
            elseif ($k -eq '3') { Show-GameFiles }
            elseif ($k -eq '4') { Show-Dns }
            else { return }
        } catch {
            Say ''
            Say ('   Something went wrong: ' + $_.Exception.Message) Red
            Wait-Back 'Press any key to go back'
        }
    }
}

# ---- what is slowing me down: CPU, RAM and graphics card use per app

# GPU use per process id: the busiest engine of each process, like Task Manager.
# Also returns the busiest engine of the whole card as 'total'.
function Get-GpuUse {
    $byPid = @{}; $byEngine = @{}
    try {
        foreach ($e in @(Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine -Property Name, UtilizationPercentage -ErrorAction Stop)) {
            $m = [regex]::Match([string]$e.Name, '^pid_(\d+)_(luid_\w+?_phys_\d+_eng_\d+)')
            if (-not $m.Success) { continue }
            $id = [int]$m.Groups[1].Value
            $v = [double]$e.UtilizationPercentage
            if (-not $byPid.ContainsKey($id) -or $v -gt $byPid[$id]) { $byPid[$id] = $v }
            $eng = $m.Groups[2].Value
            if ($byEngine.ContainsKey($eng)) { $byEngine[$eng] += $v } else { $byEngine[$eng] = $v }
        }
    } catch { return $null }
    $total = 0.0
    foreach ($v in $byEngine.Values) { if ($v -gt $total) { $total = $v } }
    return [pscustomobject]@{ ByPid = $byPid; Total = [math]::Min(100.0, $total) }
}

# Private memory per process id (what Task Manager shows as Memory)
function Get-PrivateRam {
    $r = @{}
    try {
        foreach ($x in @(Get-CimInstance Win32_PerfRawData_PerfProc_Process -Property Name, IDProcess, WorkingSetPrivate -ErrorAction Stop)) {
            if ($x.Name -eq '_Total' -or [int]$x.IDProcess -eq 0) { continue }
            $r[[int]$x.IDProcess] = [double]$x.WorkingSetPrivate
        }
    } catch {}
    return $r
}

# Windows parts, this window and anti-cheat are never offered for closing
function Test-Closable($Group, $Protect) {
    if ($script:NeverClose -contains $Group.Name) { return $false }
    $mine = @($Group.Procs | Where-Object { $_.SessionId -eq $script:U.Session })
    if ($mine.Count -eq 0) { return $false }
    if (@($Group.Procs | Where-Object { $Protect -contains $_.Id }).Count -gt 0) { return $false }
    $path = ''
    foreach ($p in $mine) { if ($p.Path) { $path = [string]$p.Path; break } }
    if (-not $path) { return $false }
    $win = $env:SystemRoot.TrimEnd('\') + '\'
    return -not $path.StartsWith($win, [StringComparison]::OrdinalIgnoreCase)
}

function Get-SlowApps {
    $cores = [Environment]::ProcessorCount
    $t0 = Get-Date
    $cpu0 = @{}
    foreach ($p in @(Get-Process)) { $c = $p.TotalProcessorTime; if ($null -ne $c) { $cpu0[$p.Id] = $c.TotalMilliseconds } }
    [void](Get-GpuUse)                    # the first reading only warms the counters up
    $ram = Get-PrivateRam
    $left = 1500 - ((Get-Date) - $t0).TotalMilliseconds
    if ($left -gt 0) { Start-Sleep -Milliseconds ([int]$left) }
    $gpu = Get-GpuUse
    $procs = @(Get-Process)
    $ms = ((Get-Date) - $t0).TotalMilliseconds

    $groups = @{}
    $cpuAll = 0.0
    foreach ($p in $procs) {
        if ($p.Id -eq 0 -or $p.Id -eq $PID) { continue }
        $c = 0.0
        $now = $p.TotalProcessorTime
        if ($null -ne $now -and $cpu0.ContainsKey($p.Id)) { $c = [math]::Max(0.0, ($now.TotalMilliseconds - $cpu0[$p.Id]) / $ms / $cores * 100) }
        $cpuAll += $c
        $g = 0.0
        if ($gpu -and $gpu.ByPid.ContainsKey($p.Id)) { $g = $gpu.ByPid[$p.Id] }
        $r = if ($ram.ContainsKey($p.Id)) { $ram[$p.Id] } else { [double]$p.WorkingSet64 }
        $n = $p.ProcessName
        if (-not $groups.ContainsKey($n)) { $groups[$n] = [pscustomobject]@{ Name = $n; Procs = @(); Cpu = 0.0; Ram = 0.0; Gpu = 0.0; Display = $n; Closable = $false; Score = 0.0 } }
        $x = $groups[$n]
        $x.Procs += $p; $x.Cpu += $c; $x.Ram += $r; $x.Gpu += $g
    }
    $os = $null
    try { $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop } catch {}
    $total = 16GB; $used = 0.0
    if ($os) { $total = [double]$os.TotalVisibleMemorySize * 1KB; $used = $total - [double]$os.FreePhysicalMemory * 1KB }
    foreach ($x in $groups.Values) {
        $x.Cpu = [math]::Min(100.0, $x.Cpu); $x.Gpu = [math]::Min(100.0, $x.Gpu)
        $x.Score = $x.Cpu + $x.Gpu + ($x.Ram / $total * 100)
    }
    $top = @($groups.Values | Sort-Object Score -Descending | Select-Object -First 8)
    $protect = Get-ProtectedIds
    foreach ($x in $top) {
        foreach ($p in $x.Procs) { $d = [string]$p.Description; if ($d.Trim()) { $x.Display = $d.Trim(); break } }
        if ($x.Display.Length -gt 30) { $x.Display = $x.Display.Substring(0, 30) }
        $x.Closable = Test-Closable $x $protect
    }
    $gpuTotal = $null
    if ($gpu) { $gpuTotal = $gpu.Total }
    [pscustomobject]@{ Top = $top; Cpu = [math]::Min(100.0, $cpuAll); RamUsed = $used; RamTotal = $total; Gpu = $gpuTotal }
}

function Show-SlowHelp {
    Show-Help 'WHAT IS SLOWING ME DOWN' @('It measures for 2 seconds what each app uses right now.') @(
        @('CPU', 'How busy the processor is. Near 100 % causes stutters and low FPS,',
          'mostly in games with many players or units.'),
        @('RAM', 'Memory in use. When RAM is almost full, Windows moves data to the',
          'drive, which causes stutters. Browsers with many tabs use a lot.'),
        @('GPU', 'How busy the graphics card is. Your game using most of it is normal.',
          'Another app using it takes FPS away from the game.'),
        @('Closing an app', 'Press its number. It asks first, then asks the app to close, like',
          'clicking its X, so it can still ask you to save. Only if it stays open',
          'does it ask to force it. Windows parts, anti-cheat and this window are',
          'never closed. To stop an app from starting with Windows, use Startup Apps.'))
}

function Close-SlowApp($App) {
    Show-Screen 'CLOSE AN APP' $true
    Say ('   ' + $App.Display) Cyan
    Say ''
    Say '   Closing an app can lose work you have not saved, stop downloads and' Yellow
    Say '   updates, and end calls or matches. Save your work first.' Yellow
    if (-not (Ask-YesNo ('Close ' + $App.Display + ' now?'))) { return }
    $protect = Get-ProtectedIds
    $name = $App.Name
    $get = { @(Get-Process -Name $name -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $script:U.Session -and $protect -notcontains $_.Id }) }
    Say ''
    Say '   Asking it to close...' DarkGray
    $until = (Get-Date).AddSeconds(6)
    while ((Get-Date) -lt $until) {
        $left = & $get
        if ($left.Count -eq 0) { break }
        foreach ($p in $left) { if ($p.MainWindowHandle -ne [IntPtr]::Zero) { try { [void]$p.CloseMainWindow() } catch {} } }
        Start-Sleep -Milliseconds 700
    }
    $left = & $get
    if ($left.Count -gt 0) {
        Say '   It is still running (often in the tray next to the clock).' Yellow
        if (Ask-YesNo 'Force it to close? Anything unsaved in it is lost.') {
            foreach ($p in $left) { try { Stop-Process -Id $p.Id -Force -ErrorAction Stop } catch {} }
            Start-Sleep -Seconds 1
        }
    }
    Say ''
    if (@(& $get).Count -eq 0) { Say-Parts '   OK  ' Green ($App.Display + ' is closed.') White }
    else { Say ('   ' + $App.Display + ' is still open.') Yellow }
    Wait-Back 'Press any key to go back'
}

function Show-SlowApps {
    while ($true) {
        Show-Screen 'WHAT IS SLOWING ME DOWN' $true
        Say '   Measuring for 2 seconds...' DarkGray
        $m = Get-SlowApps
        Show-Screen 'WHAT IS SLOWING ME DOWN' $true
        $ramPct = 0
        if ($m.RamTotal -gt 0) { $ramPct = [int]($m.RamUsed / $m.RamTotal * 100) }
        $gpuText = if ($null -eq $m.Gpu) { 'unknown' } else { '{0} %' -f [int]$m.Gpu }
        Say-Parts '   Whole PC   ' DarkGray ('CPU {0} %     RAM {1} of {2} ({3} %)     GPU {4}' -f [int]$m.Cpu, (Format-Size $m.RamUsed), (Format-Size $m.RamTotal), $ramPct, $gpuText) White
        Say ''
        Say ('   {0,-3}{1,-31}{2,6}{3,10}{4,7}' -f '', 'App', 'CPU', 'RAM', 'GPU') DarkGray
        $keys = @(); $byKey = @{}; $n = 0
        foreach ($x in $m.Top) {
            $key = ''
            if ($x.Closable) { $n++; $key = [string]$n; $keys += $key; $byKey[$key] = $x }
            $label = $x.Display
            if (-not $x.Closable) { $label = $label + ' *' }
            $col = if ($x.Closable) { 'White' } else { 'Gray' }
            Write-Host ('   {0,-3}' -f $key) -ForegroundColor Cyan -NoNewline
            Write-Host ('{0,-31}' -f $label) -ForegroundColor $col -NoNewline
            Write-Host ('{0,4} %{1,10}{2,5} %' -f [int]$x.Cpu, (Format-Size $x.Ram), [int]$x.Gpu) -ForegroundColor $col
        }
        Say '   * not closed here: part of Windows, protected (like games with anti-cheat) or this window' DarkGray
        Say ''
        $v = @()
        if ($m.Cpu -ge 85) { $v += 'The CPU is almost fully busy. Close apps at the top of the list that you do not need.' }
        if ($ramPct -ge 85) { $v += 'RAM is almost full, which causes stutters. Close apps you do not need, like browsers.' }
        if ($null -ne $m.Gpu -and $m.Gpu -ge 90) { $v += 'The graphics card is fully busy. If that is your game, it is normal: for more FPS,'
                                                   $v += 'lower the graphics settings or turn on DLSS / FSR in the game.' }
        if ($v.Count -eq 0) {
            Say '   Nothing is using a lot right now. If games still stutter, try the Internet' Green
            Say '   check (online games) and the PC check in Speed Tweaks.' Green
        } else { foreach ($l in $v) { Say ('   ' + $l) Yellow } }
        Say ''
        $opts = @()
        if ($n -eq 1) { $opts += '1', 'Close that app' }
        elseif ($n -gt 1) { $opts += ('1-' + $n), 'Close that app' }
        $opts += 'R', 'Measure again', '?', 'What do these mean?', 'N', 'Back'
        Show-Keys @opts
        $k = Read-Choice (@($keys) + @('r', '?', 'n', 'esc'))
        if ($k -eq 'r') { continue }
        if ($k -eq '?') { Show-SlowHelp; continue }
        if ($byKey.ContainsKey($k)) { Close-SlowApp $byKey[$k]; continue }
        return
    }
}

# ---- internet check: Wi-Fi or cable, ping, jitter and lost packets

function Get-NetLink {
    $r = [pscustomobject]@{ Kind = 'unknown'; Name = ''; Mbps = 0.0; Gateway = ''; Signal = $null; Band = ''; Adapter = ''; V6 = $false
                            IfIndex = 0; Guid = '' }
    try {
        $up = @{}
        foreach ($a in @(Get-NetAdapter -ErrorAction Stop | Where-Object { $_.Status -eq 'Up' })) { $up[[int]$a.ifIndex] = $a }
        $route = @(Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction Stop | Where-Object { $up.ContainsKey([int]$_.ifIndex) } |
                   Sort-Object { [int]$_.RouteMetric + [int]$_.InterfaceMetric })[0]
        if (-not $route) {
            # No IPv4 internet route: some networks use only IPv6
            $route = @(Get-NetRoute -DestinationPrefix '::/0' -ErrorAction Stop | Where-Object { $up.ContainsKey([int]$_.ifIndex) } |
                       Sort-Object { [int]$_.RouteMetric + [int]$_.InterfaceMetric })[0]
            if (-not $route) { return $r }
            $r.V6 = $true
        }
        $a = $up[[int]$route.ifIndex]
        $r.Adapter = [string]$a.Name
        $r.IfIndex = [int]$a.ifIndex
        $r.Guid = [string]$a.InterfaceGuid
        $r.Name = [string]$a.InterfaceDescription
        $r.Mbps = [double]$a.ReceiveLinkSpeed / 1e6
        if (-not $r.V6 -and $route.NextHop -and $route.NextHop -ne '0.0.0.0') { $r.Gateway = [string]$route.NextHop }
        $media = [string]$a.PhysicalMediaType
        if ($media -match '802\.11') { $r.Kind = 'wifi' } elseif ($media -match '802\.3') { $r.Kind = 'cable' } else { $r.Kind = 'other' }
    } catch {}
    if ($r.Kind -eq 'wifi') {
        $w = Read-WifiText ((& netsh.exe wlan show interfaces 2>$null) -join "`n")
        $r.Signal = $w.Signal; $r.Band = $w.Band
    }
    return $r
}

# The labels netsh prints are in the language of Windows, so this reads the values
function Read-WifiText([string]$Text) {
    $r = [pscustomobject]@{ Signal = $null; Band = '' }
    $m = [regex]::Match($Text, ':\s*(\d{1,3})\s*%')
    if ($m.Success) { $r.Signal = [int]$m.Groups[1].Value }
    $m = [regex]::Match($Text, ':\s*(2[.,]4|5|6)\s*GHz', 'IgnoreCase')
    if ($m.Success) { $r.Band = $m.Groups[1].Value -replace ',', '.' }
    return $r
}

function Get-PingStats([string]$Target, [int]$Count, [string]$Label) {
    $ping = New-Object System.Net.NetworkInformation.Ping
    $times = New-Object System.Collections.Generic.List[double]
    $lost = 0
    try {
        for ($i = 1; $i -le $Count; $i++) {
            Show-Progress $i $Count $Label
            try {
                $res = $ping.Send($Target, 1000)
                if ($res.Status -eq [System.Net.NetworkInformation.IPStatus]::Success) { $times.Add([double]$res.RoundtripTime) } else { $lost++ }
            } catch { $lost++ }
            # No answer at all after 4 tries: stop waiting, the rest count as lost
            if ($i -ge 4 -and $times.Count -eq 0) { $lost += $Count - $i; break }
            Start-Sleep -Milliseconds 150
        }
    } finally { $ping.Dispose() }
    return (Measure-Ping @($times) $lost $Count $Target)
}

function Measure-Ping([double[]]$Times, [int]$Lost, [int]$Count, [string]$Target) {
    $r = [pscustomobject]@{ Target = $Target; Ok = $false; Avg = 0.0; Min = 0.0; Max = 0.0; Jitter = 0.0; Loss = 100.0 }
    $Times = @($Times)
    if ($Times.Count -eq 0) { return $r }
    $r.Ok = $true
    $r.Loss = [math]::Round($Lost / [math]::Max(1, $Count) * 100, 1)
    $s = $Times | Measure-Object -Average -Minimum -Maximum
    $r.Avg = [double]$s.Average; $r.Min = [double]$s.Minimum; $r.Max = [double]$s.Maximum
    if ($Times.Count -gt 1) {
        $d = 0.0
        for ($i = 1; $i -lt $Times.Count; $i++) { $d += [math]::Abs($Times[$i] - $Times[$i - 1]) }
        $r.Jitter = $d / ($Times.Count - 1)
    }
    return $r
}

# Plain verdicts from the numbers: a list of (kind, text) pairs
function Get-NetVerdicts($Link, $Gw, $Net, [double]$Rate) {
    $v = @()
    $gwBad = $false
    if ($Gw -and $Gw.Ok) {
        $gwBad = $Gw.Loss -gt 0 -or $Gw.Avg -gt 10 -or $Gw.Jitter -gt 8
        if ($gwBad -and $Link.Kind -eq 'wifi') {
            $v += , @('warn', 'Wi-Fi is the problem: even the short trip to your router is slow or unsteady.')
            $v += , @('hint', 'Use a cable if you can, move closer to the router, or use 5 GHz Wi-Fi.')
        } elseif ($gwBad) {
            $v += , @('warn', 'The connection to your router is unsteady. Try another cable or router port.')
        } else {
            $v += , @('ok', 'The connection from this PC to your router is good.')
        }
    } elseif ($Gw -and -not $Gw.Ok -and $Net.Ok) {
        $v += , @('info', 'Your router does not answer ping (some do not). That is fine.')
    }
    if ($Net.Ok) {
        if ($Net.Avg -le 40) { $v += , @('ok', 'Ping is good for online games.') }
        elseif ($Net.Avg -le 80) { $v += , @('info', 'Ping is OK. Fast shooters can feel a little delayed.') }
        else { $v += , @('warn', 'Ping is high: online games will feel delayed.') }
        if ($Net.Jitter -gt 15) { $v += , @('warn', 'Ping jumps around a lot (jitter): this causes lag spikes and rubber-banding.') }
        if ($Net.Loss -gt 2) { $v += , @('warn', 'Packets are lost: this causes teleporting players and missed shots.') }
        elseif ($Net.Loss -gt 0) { $v += , @('info', 'A few packets were lost. Run the check again to see if it repeats.') }
        $netBad = $Net.Avg -gt 80 -or $Net.Jitter -gt 15 -or $Net.Loss -gt 2
        if ($netBad -and $Gw -and $Gw.Ok -and -not $gwBad) {
            $v += , @('hint', 'The delay is after your router: your internet line or provider. Restart the')
            $v += , @('hint', 'router, and check if someone else is downloading or streaming.')
        }
    } else {
        $v += , @('warn', 'The internet test servers did not answer. The internet may be down, or your')
        $v += , @('hint', 'network blocks ping. If games and sites work, it is only the ping that is blocked.')
    }
    if ($Rate -ge 1MB) {
        $v += , @('warn', ('This PC was downloading at {0}/s during the test (Steam, Windows Update or a' -f (Format-Size $Rate)))
        $v += , @('hint', 'browser). Downloads raise ping: pause them while you play.')
    }
    if ($Link.Kind -eq 'wifi' -and $null -ne $Link.Signal -and $Link.Signal -lt 60) {
        $v += , @('warn', ('The Wi-Fi signal is weak ({0} %). Move closer to the router or use a cable.' -f $Link.Signal))
    }
    if ($Link.Kind -eq 'wifi' -and $Link.Band -eq '2.4') {
        $v += , @('hint', '2.4 GHz Wi-Fi is slower and busier. Use 5 GHz if your router has it.')
    }
    if ($Link.Kind -eq 'cable' -and $Link.Mbps -gt 0 -and $Link.Mbps -le 100) {
        $v += , @('hint', 'The cable runs at 100 Mbps or less. If your internet is faster, try a Cat 5e or')
        $v += , @('hint', 'better cable and another port.')
    }
    return , $v
}

function Show-NetCheck {
    while ($true) {
        Show-Screen 'INTERNET CHECK' $true
        Say '   Sends small test messages (ping) to your router and to the internet for'
        Say '   about 10 seconds. Nothing about you or your PC is sent.'
        Say ''
        $link = Get-NetLink
        $kind = switch ($link.Kind) { 'wifi' { 'Wi-Fi' } 'cable' { 'Cable (Ethernet)' } 'other' { 'Other (VPN or mobile)' } default { 'Not connected' } }
        $rx0 = $null
        try { $rx0 = [double](Get-NetAdapterStatistics -Name $link.Adapter -ErrorAction Stop).ReceivedBytes } catch {}
        $t0 = Get-Date
        $gw = $null
        if ($link.Gateway) { $gw = Get-PingStats $link.Gateway 20 'Testing your router' }
        $hosts = if ($link.V6) { @('2606:4700:4700::1111', '2001:4860:4860::8888') } else { @('1.1.1.1', '8.8.8.8') }
        $net = Get-PingStats $hosts[0] 20 'Testing the internet'
        if (-not $net.Ok) { $net = Get-PingStats $hosts[1] 10 'Testing the internet' }
        $rate = 0.0
        try {
            $rx1 = [double](Get-NetAdapterStatistics -Name $link.Adapter -ErrorAction Stop).ReceivedBytes
            if ($null -ne $rx0) { $rate = [math]::Max(0.0, ($rx1 - $rx0) / [math]::Max(1.0, ((Get-Date) - $t0).TotalSeconds)) }
        } catch {}
        Clear-ProgressLine

        Show-Screen 'INTERNET CHECK' $true
        $extra = ''
        if ($link.Kind -eq 'wifi' -and $null -ne $link.Signal) { $extra = '   signal {0} %' -f $link.Signal }
        if ($link.Kind -eq 'wifi' -and $link.Band) { $extra += ('   {0} GHz' -f $link.Band) }
        Show-Set 'Connection' ($kind + $extra)
        if ($link.Name) { Show-Set 'Adapter' $link.Name }
        if ($link.Mbps -gt 0) { Show-Set 'Link speed' ('{0} Mbps' -f [math]::Round($link.Mbps)) }
        Say ''
        foreach ($p in @(@($gw, 'To your router'), @($net, 'To the internet'))) {
            $s = $p[0]
            if (-not $s) { continue }
            $label = '{0} ({1})' -f $p[1], $s.Target
            if ($s.Ok) {
                Show-Set $label ('{0} ms   jitter {1} ms   lost {2} %' -f [math]::Round($s.Avg), [math]::Round($s.Jitter), $s.Loss)
            } else { Show-Row $label 'no answer' 'Yellow' 'Gray' 32 }
        }
        Say ''
        foreach ($l in (Get-NetVerdicts $link $gw $net $rate)) {
            switch ($l[0]) {
                'ok' { Say-Parts '   OK  ' Green $l[1] Gray }
                'warn' { Say-Parts '   !   ' Yellow $l[1] White }
                'info' { Say-Parts '   i   ' Cyan $l[1] Gray }
                default { Say ('       ' + $l[1]) DarkGray }
            }
        }
        Say ''
        $who = if ($net.Target -eq $hosts[1]) { 'Google' } else { 'Cloudflare' }
        Say '   Ping in a game also depends on where its server is. This test uses a' DarkGray
        Say ('   nearby ' + $who + ' server.') DarkGray
        Say ''
        Show-Keys 'R' 'Test again' 'D' 'DNS: flush or change' 'N' 'Back'
        $k = Read-Choice @('r', 'd', 'n', 'esc')
        if ($k -eq 'd') { Show-Dns; return }
        if ($k -ne 'r') { return }
    }
}

# ---- game files check: Visual C++ and the older DirectX files

$script:VcUrl = 'https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist'
$script:DxUrl = 'https://www.microsoft.com/download/details.aspx?id=35'
# Every file of Microsoft's DirectX End-User Runtime (June 2010): older games load one of these
$script:DxFiles = @((24..43 | ForEach-Object { "d3dx9_$_.dll" }) + @('d3dx10.dll') + (33..43 | ForEach-Object { "d3dx10_$_.dll" }) +
                    @('d3dx11_42.dll', 'd3dx11_43.dll', 'd3dcsx_42.dll', 'd3dcsx_43.dll') + (33..43 | ForEach-Object { "d3dcompiler_$_.dll" }) +
                    @('xinput1_1.dll', 'xinput1_2.dll', 'xinput1_3.dll') + (0..7 | ForEach-Object { "XAudio2_$_.dll" }) +
                    (0..7 | ForEach-Object { "X3DAudio1_$_.dll" }) + (0..5 | ForEach-Object { "XAPOFX1_$_.dll" }) +
                    (0..10 | ForEach-Object { "xactengine2_$_.dll" }) + (0..7 | ForEach-Object { "xactengine3_$_.dll" }))
# Older Visual C++ versions some games still need, and a file that shows each is there
$script:OldVc = @(@('2013', 'msvcr120.dll', 'msvcp120.dll'), @('2012', 'msvcr110.dll', 'msvcp110.dll'), @('2010', 'msvcr100.dll', 'msvcp100.dll'))

# Visual C++ 2008 lives in WinSxS, not in System32: look there, then in the list of installed programs
function Test-Vc2008([string]$Arch) {
    $pre = if ($Arch -eq 'x64') { 'amd64_' } else { 'x86_' }
    foreach ($d in @(Get-ChildItem -LiteralPath "$env:SystemRoot\WinSxS" -Directory -Filter ($pre + 'microsoft.vc90.crt_*') -ErrorAction SilentlyContinue)) {
        if (Test-Path -LiteralPath (Join-Path $d.FullName 'msvcr90.dll')) { return $true }
    }
    $keys = @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*')
    return @(Get-ItemProperty -Path $keys -ErrorAction SilentlyContinue | Where-Object { [string]$_.DisplayName -match ('Visual C\+\+ 2008 .*' + $Arch) }).Count -gt 0
}

# One older Visual C++ version: which kinds (64-bit, 32-bit) are missing
function Get-OldVcMissing($Dirs, [string]$Year, [string[]]$Files) {
    $miss = @()
    foreach ($k in @(@('64-bit', $Dirs.X64, 'x64'), @('32-bit', $Dirs.X86, 'x86'))) {
        if (-not $k[1]) { continue }
        $ok = $true
        if ($Year -eq '2008') { $ok = Test-Vc2008 $k[2] }
        else { foreach ($f in $Files) { if (-not (Test-Path -LiteralPath (Join-Path $k[1] $f))) { $ok = $false } } }
        if (-not $ok) { $miss += $k[0] }
    }
    return , $miss
}

# The 64-bit and 32-bit system folders, as seen from this PowerShell
function Get-SysDirs {
    $w = $env:SystemRoot
    if (-not [Environment]::Is64BitOperatingSystem) { return [pscustomobject]@{ X64 = $null; X86 = "$w\System32" } }
    $native = if ([Environment]::Is64BitProcess) { "$w\System32" } else { "$w\Sysnative" }
    return [pscustomobject]@{ X64 = $native; X86 = "$w\SysWOW64" }
}

# Visual C++ 2015-2026 for one kind of PC (x64 or x86): its version, or why not
function Get-VcState([string]$Dir, [string[]]$Files) {
    $r = [pscustomobject]@{ Ok = $false; Version = ''; Missing = @() }
    foreach ($f in $Files) { if (-not (Test-Path -LiteralPath (Join-Path $Dir $f))) { $r.Missing += $f } }
    if ($r.Missing.Count -gt 0) { return $r }
    $r.Ok = $true
    try {
        $v = (Get-Item -LiteralPath (Join-Path $Dir 'vcruntime140.dll')).VersionInfo.FileVersionRaw
        $r.Version = '{0}.{1}' -f $v.Major, $v.Minor
    } catch {}
    return $r
}

# What Fix would install: Microsoft's own Visual C++ package in winget for each
# missing (or too old) one. Only these fixed Microsoft package names are used.
function Get-VcFixList($Dirs) {
    $l = @()
    $kinds = @()
    if ($Dirs.X64) { $kinds += , @('x64', '64-bit', $Dirs.X64, @('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')) }
    $kinds += , @('x86', '32-bit', $Dirs.X86, @('msvcp140.dll', 'vcruntime140.dll'))
    foreach ($k in $kinds) {
        $s = Get-VcState $k[2] $k[3]
        if (-not $s.Ok -or ($s.Version -and [version]$s.Version -lt [version]'14.40')) {
            $l += [pscustomobject]@{ Id = ('Microsoft.VCRedist.2015+.' + $k[0]); Name = ('Visual C++ 2015-2026 ' + $k[1]) }
        }
    }
    foreach ($v in @(@($script:OldVc) + , @('2008'))) {
        foreach ($m in (Get-OldVcMissing $Dirs $v[0] @($v | Select-Object -Skip 1))) {
            $arch = if ($m -eq '64-bit') { 'x64' } else { 'x86' }
            $l += [pscustomobject]@{ Id = ('Microsoft.VCRedist.{0}.{1}' -f $v[0], $arch); Name = ('Visual C++ {0} {1}' -f $v[0], $m) }
        }
    }
    # Callers wrap this in @(): an empty list must give an empty array, not one empty item
    return $l
}

# Installs the missing Visual C++ packages from Microsoft through winget, after
# showing the list and asking. Then it checks the files again: only what is
# really on the PC counts as fixed.
function Install-VcFix($List) {
    Show-Screen 'FIX GAME FILES' $true
    $wg = Get-Command winget.exe -ErrorAction SilentlyContinue
    if (-not $wg) {
        Say '   winget (the app installer built into Windows) is not available for this' Yellow
        Say '   account. Press V on the last screen and install them from Microsoft''s page.' Yellow
        Wait-Back 'Press any key to go back'
        return
    }
    Say '   These will be installed from Microsoft''s own servers, through winget (the'
    Say '   app installer built into Windows). winget checks each download before it'
    Say '   runs it. Nothing else is installed or changed.'
    Say ''
    foreach ($p in $List) { Show-Row ('   ' + $p.Name) $p.Id 'Cyan' 'White' 34 }
    Say ''
    Say '   Saying Yes accepts Microsoft''s license terms for these packages. It takes' DarkGray
    Say '   a few minutes. Close your games first. Apps you have keep working.' DarkGray
    if (-not (Ask-YesNo ('Install {0} package(s) from Microsoft now?' -f $List.Count))) { return }
    $wgArgs = '--exact --source winget --silent --accept-package-agreements --accept-source-agreements --disable-interactivity'
    foreach ($p in $List) {
        Say ''
        Say-Parts '   Installing ' White $p.Name Cyan
        try { & $wg.Source install --id $p.Id @($wgArgs -split ' ') } catch { Say '   winget could not start.' Yellow }
    }
    $left = @(Get-VcFixList (Get-SysDirs))
    Show-Screen 'FIX GAME FILES' $true
    $good = 0
    foreach ($p in $List) {
        if (@($left | Where-Object { $_.Id -eq $p.Id }).Count -eq 0) { $good++; Say-Parts '   OK  ' Green $p.Name White }
        else { Say-Parts '   !!  ' Red $p.Name White '   still missing' DarkGray }
    }
    $color = if ($good -eq $List.Count) { 'Green' } else { 'Yellow' }
    Show-Box ('{0} OF {1} INSTALLED' -f $good, $List.Count) 'Checked on the PC after installing' $color
    if ($good -lt $List.Count) {
        Say ''
        Say '   For the ones still missing: restart the PC and check again. If they are' Yellow
        Say '   still missing, press V and install them from Microsoft''s page.' Yellow
    }
    if ($good -gt 0) {
        Show-Meaning @('Games that said a file like MSVCP140.dll or MSVCR120.dll was missing',
                       'should start now. If one still does not, restart the PC and try again.')
    }
    Wait-Back 'Press any key to go back'
}

function Show-GameFiles {
    while ($true) {
        Show-Screen 'GAME FILES CHECK' $true
        Say '   Games need some Microsoft files to start. When one is missing, a game'
        Say '   says a file like MSVCP140.dll or d3dx9_43.dll is missing, or just crashes.'
        Say ''
        $dirs = Get-SysDirs
        Say '   Visual C++ 2015-2026 (most games and apps need it)' White
        $kinds = @()
        if ($dirs.X64) { $kinds += , @('64-bit', $dirs.X64, @('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')) }
        $kinds += , @('32-bit', $dirs.X86, @('msvcp140.dll', 'vcruntime140.dll'))
        foreach ($k in $kinds) {
            $s = Get-VcState $k[1] $k[2]
            if (-not $s.Ok) {
                Show-Row ('   ' + $k[0]) ('missing: ' + ($s.Missing -join ', ')) Yellow 'Gray' 32
            } elseif ($s.Version -and [version]$s.Version -lt [version]'14.40') {
                Show-Row ('   ' + $k[0]) ('version {0}, old: newer games may need the latest' -f $s.Version) Yellow 'Gray' 32
            } else {
                $ver = if ($s.Version) { 'version ' + $s.Version } else { 'installed' }
                Show-Row ('   ' + $k[0]) ('OK, ' + $ver) Green 'Gray' 32
            }
        }
        Say ''
        Say '   Older Visual C++ (only some older games need these)' White
        $oldBad = $false
        foreach ($v in @(@($script:OldVc) + , @('2008'))) {
            $miss = Get-OldVcMissing $dirs $v[0] @($v | Select-Object -Skip 1)
            if ($miss.Count -eq 0) { Show-Row ('   ' + $v[0]) 'OK' Green 'Gray' 32 }
            else { $oldBad = $true; Show-Row ('   ' + $v[0]) ('missing: ' + ($miss -join ' and ')) DarkYellow 'Gray' 32 }
        }
        if ($oldBad) {
            Say '      They matter only if a game says a file like MSVCR120.dll or MSVCP100.dll' DarkGray
            Say '      is missing (120 = 2013, 110 = 2012, 100 = 2010).' DarkGray
        }
        Say ''
        Say '   DirectX files for older games (DirectX 9, 10 and 11 era)' White
        $dxMissing = 0; $dxAll = 0
        foreach ($d in @($dirs.X64, $dirs.X86)) {
            if (-not $d) { continue }
            foreach ($f in $script:DxFiles) { $dxAll++; if (-not (Test-Path -LiteralPath (Join-Path $d $f))) { $dxMissing++ } }
        }
        if ($dxMissing -eq 0) {
            Show-Row '   Older DirectX files' ('OK, all {0} files' -f $dxAll) Green 'Gray' 32
        } else {
            $txt = if ($dxMissing -eq $dxAll) { 'not installed' } else { 'partly installed ({0} of {1} files missing)' -f $dxMissing, $dxAll }
            Show-Row '   Older DirectX files' $txt Yellow 'Gray' 32
            Say '      Only older games need these, and many install them by themselves. Get' DarkGray
            Say '      them (press D) if a game says a file like d3dx9_43.dll or xinput1_3.dll' DarkGray
            Say '      is missing. It adds the old files and does not change DirectX 12.' DarkGray
        }
        Show-Row '   DirectX 12' 'part of Windows, updated by Windows Update' Green 'Gray' 32
        Say ''
        $fix = @(Get-VcFixList $dirs)
        if ($fix.Count -gt 0) {
            Say ('   F installs the {0} missing Visual C++ package(s) from Microsoft, after you say yes.' -f $fix.Count) Cyan
        }
        Say '   V and D open Microsoft''s own pages in your browser. Download only from there.' DarkGray
        Say ''
        $opts = @(); $keys = @('v', 'd', 'n', 'esc')
        if ($fix.Count -gt 0) { $opts += 'F', 'Fix Visual C++'; $keys += 'f' }
        $opts += 'V', 'Visual C++ page', 'D', 'DirectX page', 'N', 'Back'
        $redraw = $false
        while (-not $redraw) {
            Show-Keys @opts
            $k = Read-Choice $keys
            if ($k -eq 'f') { Install-VcFix $fix; $redraw = $true }
            elseif ($k -eq 'v') { Open-ForUser $script:VcUrl; Say '   Opened in your browser.' DarkGray }
            elseif ($k -eq 'd') { Open-ForUser $script:DxUrl; Say '   Opened in your browser.' DarkGray }
            else { return }
        }
    }
}

# ------------------------------------------------------------- look helpers --

$script:ARW = [string][char]0x25BA    # a step that is running
$script:CIR = [string][char]0x25CB    # a step that is waiting

# A small colored label, like  OK  or  FIXED
function Show-Badge([string]$Text, [string]$Color = 'Green') {
    Write-Host (' ' + $Text + ' ') -ForegroundColor Black -BackgroundColor $Color -NoNewline
}

# One step of a job: waiting, running, or done with a badge
function Show-Step([string]$State, [string]$Name, [string]$Text, [string]$Badge = '', [string]$Color = 'Green') {
    Write-Host '   ' -NoNewline
    switch ($State) {
        'run'  { Write-Host ('   ' + $script:ARW + '    ') -ForegroundColor Cyan -NoNewline; $tc = 'White' }
        'wait' { Write-Host ('   ' + $script:CIR + '    ') -ForegroundColor DarkGray -NoNewline; $tc = 'DarkGray' }
        default {
            $b = $Badge.PadLeft([int][math]::Ceiling((5 + $Badge.Length) / 2)).PadRight(5)
            Show-Badge $b $Color; Write-Host ' ' -NoNewline; $tc = 'Gray'
        }
    }
    Write-Host ('{0,-6}' -f $Name) -ForegroundColor White -NoNewline
    Write-Host $Text -ForegroundColor $tc
}

# Long text from Windows, cut into lines that fit the window
function Format-Wrap([string]$Text, [int]$Width = 72) {
    $out = @(); $line = ''
    foreach ($w in ($Text -split '\s+' | Where-Object { $_ })) {
        if ($line.Length -gt 0 -and ($line.Length + 1 + $w.Length) -gt $Width) { $out += $line; $line = $w }
        elseif ($line.Length -gt 0) { $line += ' ' + $w }
        else { $line = $w }
    }
    if ($line) { $out += $line }
    return , $out
}

# ------------------------------------------------------------------- [6] DNS --

# The DNS servers you can pick. Automatic = the router or internet provider.
$script:DnsList = @(
    [pscustomobject]@{ Id = 'auto'; Name = 'Automatic'; V4 = @(); V6 = @()
                       Note = 'your router or internet provider (Windows default)' },
    [pscustomobject]@{ Id = 'cloudflare'; Name = 'Cloudflare'; V4 = @('1.1.1.1', '1.0.0.1'); V6 = @('2606:4700:4700::1111', '2606:4700:4700::1001')
                       Note = 'fast, and does not sell what you look up' },
    [pscustomobject]@{ Id = 'google'; Name = 'Google'; V4 = @('8.8.8.8', '8.8.4.4'); V6 = @('2001:4860:4860::8888', '2001:4860:4860::8844')
                       Note = 'fast and reliable' },
    [pscustomobject]@{ Id = 'quad9'; Name = 'Quad9'; V4 = @('9.9.9.9', '149.112.112.112'); V6 = @('2620:fe::fe', '2620:fe::9')
                       Note = 'also blocks known malware and scam sites' }
)
$script:DnsNames = @('www.microsoft.com', 'www.wikipedia.org', 'store.steampowered.com')

function Split-Servers([string]$Text) { return , @(($Text -split '[ ,;]+') | Where-Object { $_ }) }

# The DNS of the adapter that reaches the internet: what it uses, and whether
# it was set by hand or comes automatically from the router
function Get-DnsInfo($Link) {
    $r = [pscustomobject]@{ IfIndex = $Link.IfIndex; Alias = $Link.Adapter; V4 = @(); V6 = @(); Hand4 = @(); Hand6 = @()
                            Dhcp4 = @(); Id = 'auto'; Label = '' }
    if (-not $Link.IfIndex) { return $r }
    try { $r.V4 = @((Get-DnsClientServerAddress -InterfaceIndex $Link.IfIndex -AddressFamily IPv4 -ErrorAction Stop).ServerAddresses) } catch {}
    try { $r.V6 = @((Get-DnsClientServerAddress -InterfaceIndex $Link.IfIndex -AddressFamily IPv6 -ErrorAction Stop).ServerAddresses) } catch {}
    if ($Link.Guid) {
        $k4 = Get-ItemProperty -LiteralPath ('HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\' + $Link.Guid) -ErrorAction SilentlyContinue
        $k6 = Get-ItemProperty -LiteralPath ('HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters\Interfaces\' + $Link.Guid) -ErrorAction SilentlyContinue
        if ($k4) { $r.Hand4 = Split-Servers ([string]$k4.NameServer); $r.Dhcp4 = Split-Servers ([string]$k4.DhcpNameServer) }
        if ($k6) { $r.Hand6 = Split-Servers ([string]$k6.NameServer) }
    }
    $hand = @($r.Hand4 + $r.Hand6)
    if ($hand.Count -eq 0) {
        $r.Id = 'auto'
        $from = if ($r.V4.Count -gt 0 -and $Link.Gateway -and $r.V4 -contains $Link.Gateway) { 'your router' } elseif ($r.V4.Count -gt 0) { $r.V4 -join ', ' } else { 'your router' }
        $r.Label = 'Automatic (' + $from + ')'
    } else {
        $r.Id = 'hand'
        foreach ($p in $script:DnsList) { if ($p.Id -ne 'auto' -and (($hand -contains $p.V4[0]) -or ($hand -contains $p.V6[0]))) { $r.Id = $p.Id } }
        if ($r.Id -eq 'hand') { $r.Label = 'Set by hand: ' + ($hand -join ', ') }
        else { $r.Label = (@($script:DnsList | Where-Object { $_.Id -eq $r.Id })[0]).Name + ', set by hand' }
    }
    return $r
}

# A DNS question for one name, as the bytes that go over the network
function Get-DnsQueryBytes([string]$Name, [int]$Id) {
    $b = New-Object System.Collections.Generic.List[byte]
    $b.Add([byte](($Id -shr 8) -band 0xFF)); $b.Add([byte]($Id -band 0xFF))
    $b.AddRange([byte[]](0x01, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00))
    foreach ($part in $Name.Split('.')) { $b.Add([byte]$part.Length); $b.AddRange([Text.Encoding]::ASCII.GetBytes($part)) }
    $b.AddRange([byte[]](0x00, 0x00, 0x01, 0x00, 0x01))
    return , $b.ToArray()
}

# How fast one DNS server answers from this PC: the middle of 3 answers, in ms.
# $null when it does not answer within 1.5 seconds.
function Measure-DnsServer([string]$Server) {
    $ip = $null
    if (-not [Net.IPAddress]::TryParse($Server, [ref]$ip)) { return $null }
    $times = @()
    foreach ($n in $script:DnsNames) {
        $u = $null
        try {
            $u = New-Object Net.Sockets.UdpClient($ip.AddressFamily)
            $u.Client.ReceiveTimeout = 1500
            $id = Get-Random -Minimum 1 -Maximum 65535
            $q = Get-DnsQueryBytes $n $id
            $any = if ($ip.AddressFamily -eq [Net.Sockets.AddressFamily]::InterNetworkV6) { [Net.IPAddress]::IPv6Any } else { [Net.IPAddress]::Any }
            $ep = New-Object Net.IPEndPoint($any, 0)
            $sw = [Diagnostics.Stopwatch]::StartNew()
            [void]$u.Send($q, $q.Length, (New-Object Net.IPEndPoint($ip, 53)))
            $a = $u.Receive([ref]$ep)
            $sw.Stop()
            $ok = $a.Length -ge 4 -and $a[0] -eq $q[0] -and $a[1] -eq $q[1] -and ($a[3] -band 0x0F) -eq 0
            if (-not $ok) { break }
            $times += $sw.Elapsed.TotalMilliseconds
        } catch { break } finally { if ($u) { $u.Close() } }
    }
    if ($times.Count -eq 0) { return $null }
    $s = @($times | Sort-Object)
    return [double]$s[[int][math]::Floor(($s.Count - 1) / 2)]
}

# Forgets the addresses Windows remembered. Returns how many there were.
function Clear-DnsCache {
    $n = 0
    try { $n = @(Get-DnsClientCache -ErrorAction Stop).Count } catch {}
    try { Clear-DnsClientCache -ErrorAction Stop }
    catch { [void](& "$env:SystemRoot\System32\ipconfig.exe" /flushdns) }
    return $n
}

# Do names still work through the DNS Windows uses now?
function Test-DnsWorks {
    foreach ($n in @('www.wikipedia.org', 'www.microsoft.com')) {
        try { [void](Resolve-DnsName -Name $n -Type A -DnsOnly -QuickTimeout -ErrorAction Stop); return $true } catch {}
    }
    return $false
}

# Sets the DNS of one adapter: Automatic, or a list of servers (IPv4 and IPv6)
function Set-DnsServers([int]$IfIndex, [string[]]$V4, [string[]]$V6) {
    Set-DnsClientServerAddress -InterfaceIndex $IfIndex -ResetServerAddresses -ErrorAction Stop
    if (@($V4).Count -gt 0) { Set-DnsClientServerAddress -InterfaceIndex $IfIndex -ServerAddresses @($V4) -ErrorAction Stop }
    if (@($V6).Count -gt 0) {
        # An adapter with IPv6 turned off may refuse: then only IPv4 is set
        try { Set-DnsClientServerAddress -InterfaceIndex $IfIndex -ServerAddresses @($V6) -ErrorAction Stop } catch {}
    }
}

# Switches to $V4 / $V6, checks that names still work, and puts the old
# setting back by itself if they do not. Returns ok, reverted or an error.
# Is the IPv4 DNS what was just asked for?
function Test-DnsSet([int]$IfIndex, [string[]]$V4) {
    if (@($V4).Count -eq 0) { return $true }
    $now = @()
    try { $now = @((Get-DnsClientServerAddress -InterfaceIndex $IfIndex -AddressFamily IPv4 -ErrorAction Stop).ServerAddresses) } catch { return $false }
    return ($now -contains @($V4)[0])
}

function Switch-Dns($Info, [string[]]$V4, [string[]]$V6) {
    try {
        Set-DnsServers $Info.IfIndex $V4 $V6
        if (-not (Test-DnsSet $Info.IfIndex $V4)) { Set-DnsServers $Info.IfIndex $V4 @() }
        if (-not (Test-DnsSet $Info.IfIndex $V4)) { throw 'the new DNS did not stick' }
    }
    catch {
        try { Set-DnsServers $Info.IfIndex $Info.Hand4 $Info.Hand6 } catch {}
        return ('error: ' + $_.Exception.Message)
    }
    [void](Clear-DnsCache)
    if (Test-DnsWorks) { return 'ok' }
    try { Set-DnsServers $Info.IfIndex $Info.Hand4 $Info.Hand6 } catch {}
    [void](Clear-DnsCache)
    return 'reverted'
}

function Show-DnsHelp {
    Show-Help 'DNS' @('DNS turns a name like store.steampowered.com into the address of the server.') @(
        @('Your ping in games', 'DNS is only used to find a server, not to play on it. Changing it does',
          'not change your ping in a match. It can make sites and launchers start a bit sooner.'),
        @('Automatic', 'The DNS of your router or internet provider: the Windows default. Pick it',
          'if a site, a work or school network, or your router''s parental control stops working.'),
        @('Cloudflare, Google, Quad9', 'Free public DNS servers. Pick the fastest one in the list. Quad9 also',
          'blocks sites known for malware and scams.'),
        @('Flush DNS (F)', 'Forgets the addresses Windows remembered. Fixes a site or game server that',
          'moved and will not load. Downside: none, the next visit looks it up again.'),
        @('Safety', 'After a change it checks that names still work. If not, it puts the old setting',
          'back by itself. Press 1 (Automatic) to undo at any time.'),
        @('Only this connection', 'It changes the adapter you use now (cable or Wi-Fi). If you switch to the',
          'other one, set it there too. A VPN uses its own DNS: change it in the VPN app.'))
}

function Show-Dns {
    $speed = $null
    $msg = @()
    while ($true) {
        $link = Get-NetLink
        $info = Get-DnsInfo $link
        $state = Get-State
        $old = $null
        try { if ($state.DnsBackup) { $old = [string]$state.DnsBackup | ConvertFrom-Json } } catch {}
        if ($old -and ([string]$old.Alias -ne $info.Alias -or $info.Id -eq 'hand')) { $old = $null }
        $canSet = $script:IsAdmin -and $info.IfIndex -and $link.Kind -ne 'other'

        if ($null -eq $speed -and $info.IfIndex) {
            Show-Screen 'DNS' $true
            Say '   Testing how fast each DNS answers from this PC...' DarkGray
            $speed = @{}
            $i = 0
            foreach ($p in $script:DnsList) {
                $i++
                Show-Progress $i $script:DnsList.Count ('Testing ' + $p.Name)
                $srv = if ($p.Id -eq 'auto') { if ($link.V6) { $null } elseif (@($info.Dhcp4).Count) { @($info.Dhcp4)[0] } elseif ($info.Id -eq 'auto') { @($info.V4)[0] } else { $null } }
                       elseif ($link.V6) { $p.V6[0] } else { $p.V4[0] }
                $speed[$p.Id] = if ($srv) { Measure-DnsServer $srv } else { $null }
            }
            Clear-ProgressLine
        }

        Show-Screen 'DNS' $true
        Say '   DNS finds the address of a site or game server. A faster one makes sites'
        Say '   and launchers start a bit sooner. It does not change your ping in a match.' DarkGray
        Say ''
        if (-not $info.IfIndex) {
            Say '   Not connected to a network right now.' Yellow
        } else {
            Show-Set 'Connection' ('{0} ({1})' -f $info.Alias, $link.Name)
            Write-Host '   DNS now ' -ForegroundColor Gray -NoNewline
            Write-Host ('.' * 25 + ' ') -ForegroundColor DarkGray -NoNewline
            $tag = if ($info.Id -eq 'hand') { 'CUSTOM' } else { (@($script:DnsList | Where-Object { $_.Id -eq $info.Id })[0]).Name.ToUpper() }
            Show-Badge $tag $(if ($info.Id -eq 'hand') { 'Yellow' } else { 'Cyan' })
            Write-Host ('  ' + $info.Label) -ForegroundColor White
            Say ''
            Say '   PICK A DNS        SPEED FROM THIS PC (lower is faster)' Cyan
            $fast = $null
            foreach ($p in $script:DnsList) { $v = $speed[$p.Id]; if ($null -ne $v -and ($null -eq $fast -or $v -lt $speed[$fast])) { $fast = $p.Id } }
            $max = 0.0
            foreach ($v in $speed.Values) { if ($null -ne $v -and $v -gt $max) { $max = $v } }
            $n = 0
            foreach ($p in $script:DnsList) {
                $n++
                $now = $p.Id -eq $info.Id
                Write-Host '   [' -ForegroundColor DarkGray -NoNewline
                Write-Host $n -ForegroundColor Cyan -NoNewline
                Write-Host '] ' -ForegroundColor DarkGray -NoNewline
                Write-Host ('{0,-12}' -f $p.Name) -ForegroundColor $(if ($now) { 'Green' } else { 'White' }) -NoNewline
                $v = $speed[$p.Id]
                if ($null -eq $v) {
                    Write-Host ('{0,-17}' -f '') -NoNewline
                    Write-Host ('{0,8}' -f $(if ($p.Id -eq 'auto' -and $link.V6) { 'not tested' } else { 'no answer' })) -ForegroundColor DarkYellow -NoNewline
                } else {
                    $w = [int][math]::Max(1, [math]::Round(16 * $v / [math]::Max(1.0, $max)))
                    Write-Host ($script:BLK * $w) -ForegroundColor $(if ($p.Id -eq $fast) { 'Green' } else { 'DarkCyan' }) -NoNewline
                    Write-Host ($script:SHD * (16 - $w) + ' ') -ForegroundColor DarkGray -NoNewline
                    Write-Host ('{0,5} ms' -f [math]::Round($v)) -ForegroundColor White -NoNewline
                }
                if ($now) { Write-Host '  ' -NoNewline; Show-Badge 'NOW' Green }
                if ($p.Id -eq $fast) { Write-Host '  fastest' -ForegroundColor Green -NoNewline }
                Write-Host ''
                Say ('       ' + $p.Note) DarkGray
            }
            if ($old) { Say-Parts '   [' DarkGray 'O' Cyan '] ' DarkGray 'Your old DNS' White ('  ' + ((@($old.V4) + @($old.V6)) -join ', ')) DarkGray }
            Say ''
            if (-not $script:IsAdmin) { Say '   Changing DNS needs admin: start RigCare with the .bat file.' Yellow }
            elseif ($link.Kind -eq 'other') { Say '   You are on a VPN or mobile connection: change DNS in that app instead.' Yellow }
            Say '   Numbers jump a little between tests: press T to test again.' DarkGray
        }
        foreach ($m in $msg) { Say-Parts '   ' White $m[1] $m[0] }
        $msg = @()
        Say ''
        $keys = @('f', 'n', 'esc', '?')
        $opts = @()
        if ($canSet) { $keys += '1', '2', '3', '4'; $opts += '1-4', 'Use this DNS' }
        if ($canSet -and $old) { $keys += 'o' }
        $opts += 'F', 'Flush DNS'
        if ($info.IfIndex) { $keys += 't'; $opts += 'T', 'Test again' }
        $opts += '?', 'Help', 'N', 'Back'
        Show-Keys @opts
        $k = Read-Choice $keys
        if ($k -eq '?') { Show-DnsHelp; continue }
        if ($k -eq 't') { $speed = $null; continue }
        if ($k -eq 'f') {
            $c = Clear-DnsCache
            $msg += , @('Green', ('DNS cache flushed: Windows forgot {0} remembered addresses.' -f $c))
            continue
        }
        if ($k -eq 'n' -or $k -eq 'esc') { return }

        # Change the DNS
        if ($k -eq 'o') { $name = 'your old DNS'; $v4 = @($old.V4); $v6 = @($old.V6) }
        else {
            $p = $script:DnsList[[int]$k - 1]
            $name = $p.Name; $v4 = @($p.V4); $v6 = @($p.V6)
            if ($p.Id -eq $info.Id) { $msg += , @('Green', ($p.Name + ' is already in use.')); continue }
        }
        if (-not (Ask-YesNo ('Switch the DNS of {0} to {1}?' -f $info.Alias, $name))) { continue }
        # A DNS you set by hand yourself (not one of these) is kept, so O can put it back
        if ($info.Id -eq 'hand' -and $k -ne 'o') {
            $s = Get-State
            $s.DnsBackup = ConvertTo-Json -Compress -InputObject ([pscustomobject]@{ Alias = $info.Alias; V4 = @($info.Hand4); V6 = @($info.Hand6) })
            Save-State $s
        }
        $res = Switch-Dns $info $v4 $v6
        if ($res -eq 'ok') {
            if ($k -eq 'o') { $s = Get-State; $s.DnsBackup = ''; Save-State $s }
            $msg += , @('Green', ('Done: {0} now uses {1}. Names work, checked just now.' -f $info.Alias, $name))
            $msg += , @('DarkGray', 'Already open apps and games pick it up when they connect again.')
        } elseif ($res -eq 'reverted') {
            $msg += , @('Yellow', ('{0} did not work on this network, so the old setting was put back.' -f $name))
        } else {
            $msg += , @('Yellow', ('Windows did not accept the change, nothing was changed. ' + $res))
        }
    }
}

# ----------------------------------------------------- Windows health scan --

# Windows is waiting for a restart to finish a repair or update: SFC cannot work until then
function Test-RepairPending {
    return (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending')
}

# What a tool printed: SFC writes UTF-16, DISM the console code page
function ConvertFrom-ToolBytes([byte[]]$Bytes) {
    if (-not $Bytes -or $Bytes.Length -eq 0) { return '' }
    $look = [math]::Min($Bytes.Length, 400); $zero = 0
    for ($i = 1; $i -lt $look; $i += 2) { if ($Bytes[$i] -eq 0) { $zero++ } }
    if ($zero -gt $look / 4) { return [Text.Encoding]::Unicode.GetString($Bytes).Replace([string][char]0, '') }
    $enc = [Text.Encoding]::Default
    try { $enc = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage) } catch {}
    return $enc.GetString($Bytes)
}

# Runs a Windows tool, shows its progress as a bar, and returns its exit code and text
function Invoke-ToolRun([string]$Exe, [string]$ArgLine, [string]$Label) {
    $r = [pscustomobject]@{ Code = $null; Text = '' }
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe; $psi.Arguments = $ArgLine
    $psi.UseShellExecute = $false; $psi.RedirectStandardOutput = $true
    try { $p = [Diagnostics.Process]::Start($psi) } catch { $r.Text = $_.Exception.Message; return $r }
    $ms = New-Object IO.MemoryStream
    $buf = New-Object byte[] 8192
    $stream = $p.StandardOutput.BaseStream
    $t0 = Get-Date; $pct = 0.0
    $task = $stream.ReadAsync($buf, 0, $buf.Length)
    while ($true) {
        $got = $false
        try { $got = $task.Wait(500) } catch { break }
        if ($got) {
            $n = $task.Result
            if ($n -le 0) { break }
            $ms.Write($buf, 0, $n)
            $m = [regex]::Matches((ConvertFrom-ToolBytes $ms.ToArray()), '(\d{1,3}(?:[.,]\d+)?)\s?%')
            if ($m.Count -gt 0) {
                $v = 0.0
                if ([double]::TryParse($m[$m.Count - 1].Groups[1].Value.Replace(',', '.'), [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$v) -and $v -le 100) { $pct = $v }
            }
            $task = $stream.ReadAsync($buf, 0, $buf.Length)
        }
        Show-Progress ([int]($pct * 10)) 1000 ('{0}, {1} min' -f $Label, [int]((Get-Date) - $t0).TotalMinutes)
    }
    $p.WaitForExit()
    $r.Code = $p.ExitCode
    $r.Text = ConvertFrom-ToolBytes $ms.ToArray()
    Clear-ProgressLine
    return $r
}

# The result a tool printed after its progress (its first sentences), to show as-is
function Get-ToolLastWords([string]$Text, [int]$MaxChars = 160) {
    $lines = @($Text -split "[`r`n]+" | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $last = -1
    for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '\d{1,3}([.,]\d+)?\s?%') { $last = $i } }
    $tail = @($lines | Select-Object -Skip ($last + 1))
    if ($tail.Count -eq 0) { return }
    $out = @(); $len = 0
    foreach ($s in ((($tail -join ' ') -replace '\s+', ' ') -split '(?<=\.)\s+')) {
        if ($out.Count -gt 0 -and $len + $s.Length -gt $MaxChars) { break }
        $out += $s; $len += $s.Length
    }
    return $out
}

# What DISM's result means: ok, source (no repair files), admin, or fail
function Get-DismVerdict($Run) {
    if ($null -eq $Run.Code) { return 'fail' }
    $c = [int]$Run.Code
    if ($c -eq 0 -or $c -eq 3010) { return 'ok' }
    if ($c -eq 740) { return 'admin' }
    # 0x800F081F, 0x800F0906, 0x800F0907, 0x800F0950: no repair files (internet, or a policy)
    if (@(-2146498529, -2146498298, -2146498297, -2146498224) -contains $c) { return 'source' }
    return 'fail'
}

# What SFC's result means. Its own sentence is read, because its exit code does
# not say. On Windows in another language, unknown: then its words are shown.
function Get-SfcVerdict($Run) {
    $t = [string]$Run.Text
    if ($t -match 'did not find any integrity violations') { return 'clean' }
    if ($t -match 'successfully repaired') { return 'repaired' }
    if ($t -match 'unable to fix some') { return 'notfixed' }
    if ($t -match 'requires reboot|pending') { return 'pending' }
    if ($t -match 'must be an administrator') { return 'admin' }
    if ($t -match 'could not perform the requested operation') { return 'fail' }
    if ($null -eq $Run.Code) { return 'fail' }
    return 'unknown'
}

# Asks Windows to restart in 30 seconds (A cancels), or cancels a restart
function Invoke-Shutdown([string[]]$ToolArgs) {
    & "$env:SystemRoot\System32\shutdown.exe" @ToolArgs 2>$null | Out-Null
    return $LASTEXITCODE
}

# Waits up to $Ms for a key. True if A was pressed.
function Wait-CancelKey([int]$Ms) {
    $until = (Get-Date).AddMilliseconds($Ms)
    while ((Get-Date) -lt $until) {
        $ready = $false
        try { $ready = [Console]::KeyAvailable } catch {}
        if ($ready -and (Read-Key) -eq 'a') { return $true }
        Start-Sleep -Milliseconds 100
    }
    return $false
}

function Start-Restart([string]$Why) {
    $code = Invoke-Shutdown @('/r', '/t', '30', '/c', ('RigCare: ' + $Why))
    if ($code -ne 0) {
        Say ''
        Say ('   Windows did not start the restart (code {0}). Restart from Start > Power.' -f $code) Yellow
        return
    }
    Say ''
    for ($s = 30; $s -gt 0; $s--) {
        Write-Host ("`r   Restarting in {0,2} seconds. Save your work now. Press A to cancel. " -f $s) -ForegroundColor Yellow -NoNewline
        if (Wait-CancelKey 1000) {
            [void](Invoke-Shutdown @('/a'))
            Clear-ProgressLine
            Say '   Restart canceled. Restart later from Start > Power > Restart.' Green
            return
        }
    }
    Say ''
}

# "Restart now or later?" R starts a 30-second countdown that A can cancel.
function Ask-Restart([string]$Question, [string]$Why) {
    Say ''
    Say ('   ' + $Question) White
    Show-Keys 'R' 'Restart now' 'L' 'Later'
    $k = Read-Choice @('r', 'l', 'n', 'esc')
    if ($k -eq 'r') { Start-Restart $Why; return }
    Say '   OK. Restart when you are ready: Start > Power > Restart.' DarkGray
}

function Show-HealthHelp {
    Show-Help 'WINDOWS HEALTH SCAN' @('Two repair tools that come with Windows, run one after the other.') @(
        @('1. DISM', 'Checks the copy Windows keeps to repair itself, and fixes it with files from',
          'Windows Update. Needs internet. SFC uses this copy, so it runs first.'),
        @('2. SFC (sfc /scannow)', 'Checks every Windows system file and replaces the damaged ones with good',
          'copies.'),
        @('When to run it', 'When Windows crashes, freezes, shows errors, or an update keeps failing.',
          'Not needed on a PC that works fine: it does not make a healthy PC faster.'),
        @('Safe', 'Only Windows'' own files are checked. Your files, apps, games and settings',
          'are not touched. You can keep using the PC while it runs.'),
        @('Restart', 'After a repair, a restart finishes it. It asks you: now or later.'))
}

function Invoke-HealthScan {
  while ($true) {
    Show-Screen 'WINDOWS HEALTH SCAN' $true
    Say '   Checks Windows'' own system files and repairs the damaged ones, with two'
    Say '   tools built into Windows. Your files, apps, games and settings are not touched.'
    Say ''
    Show-Step 'wait' 'DISM' 'repairs the copy Windows fixes itself from     5-15 min'
    Show-Step 'wait' 'SFC' 'checks every Windows file, fixes broken ones    5-15 min'
    Say ''
    if (-not $script:IsAdmin) {
        Say '   This needs admin rights: start RigCare with the .bat file.' Yellow
        Wait-Back 'Press any key to go back'
        return
    }
    if (Test-RepairPending) {
        Say '   Windows is waiting for a restart to finish an update or repair. Restart' Yellow
        Say '   first, then run the scan: until then SFC cannot repair anything.' Yellow
        Ask-Restart 'Restart now or later?' 'restarting to finish a Windows update.'
        Wait-Back 'Press any key to go back'
        return
    }
    Say '   You can keep using the PC. Do not turn it off. Laptops: plug in the charger.' DarkGray
    Say '   Closing this window stops the scan: that is safe, it just repairs nothing.' DarkGray
    Say ''
    Show-Keys 'Y' 'Start the scan' '?' 'Help' 'N' 'Back'
    $k = Read-Choice @('y', '?', 'n', 'esc')
    if ($k -eq '?') { Show-HealthHelp; continue }
    if ($k -ne 'y') { return }
    break
  }

    $sys = "$env:SystemRoot\System32"
    Show-Screen 'WINDOWS HEALTH SCAN' $true
    Show-Step 'run' 'DISM' 'repairs the copy Windows fixes itself from     5-15 min'
    Show-Step 'wait' 'SFC' 'checks every Windows file, fixes broken ones    5-15 min'
    Say ''
    $dism = Invoke-ToolRun "$sys\dism.exe" '/Online /Cleanup-Image /RestoreHealth' 'Step 1 of 2: DISM'
    $dv = Get-DismVerdict $dism

    Show-Screen 'WINDOWS HEALTH SCAN' $true
    $dText = switch ($dv) { 'ok' { 'OK: the repair copy is healthy' } 'source' { 'could not get repair files from Windows Update' } default { 'did not finish' } }
    Show-Step 'done' 'DISM' $dText $(if ($dv -eq 'ok') { 'OK' } else { '!' }) $(if ($dv -eq 'ok') { 'Green' } else { 'Yellow' })
    Show-Step 'run' 'SFC' 'checks every Windows file, fixes broken ones    5-15 min'
    Say ''
    $sfc = Invoke-ToolRun "$sys\sfc.exe" '/scannow' 'Step 2 of 2: SFC'
    $sv = Get-SfcVerdict $sfc

    $s = Get-State; $s.LastHealth = (Get-Date).ToString('s'); Save-State $s

    # The result
    Show-Screen 'WINDOWS HEALTH SCAN' $true
    Show-Step 'done' 'DISM' $dText $(if ($dv -eq 'ok') { 'OK' } else { '!' }) $(if ($dv -eq 'ok') { 'Green' } else { 'Yellow' })
    switch ($sv) {
        'clean'    { Show-Step 'done' 'SFC' 'OK: no damaged Windows files' 'OK' Green }
        'repaired' { Show-Step 'done' 'SFC' 'found damaged Windows files and repaired them' 'FIXED' Cyan }
        'notfixed' { Show-Step 'done' 'SFC' 'found damaged files it could not repair' '!' Red }
        'pending'  { Show-Step 'done' 'SFC' 'Windows needs a restart before it can repair' '!' Yellow }
        'unknown'  { Show-Step 'done' 'SFC' 'finished: see what Windows says below' 'DONE' Cyan }
        default    { Show-Step 'done' 'SFC' 'could not run the check' '!' Yellow }
    }
    $words = @(Get-ToolLastWords $sfc.Text)
    if ($words.Count -gt 0) {
        Say ''
        Say '   Windows says:' DarkGray
        foreach ($w in $words) { foreach ($l in (Format-Wrap $w 72)) { Say ('      ' + $l) DarkGray } }
    }
    $big = switch ($sv) { 'clean' { if ($dv -eq 'ok') { 'HEALTHY' } else { 'MOSTLY OK' } } 'repaired' { 'REPAIRED' } 'unknown' { 'SCAN DONE' } default { 'NEEDS A LOOK' } }
    $small = switch ($sv) { 'clean' { 'Windows files are fine' } 'repaired' { 'restart to finish the repair' } 'unknown' { 'read Windows'' message above' } default { 'see the steps below' } }
    $col = switch ($sv) { 'clean' { if ($dv -eq 'ok') { 'Green' } else { 'Yellow' } } 'repaired' { 'Cyan' } 'unknown' { 'Cyan' } default { 'Yellow' } }
    Show-Box $big $small $col

    $tips = @()
    if ($dv -eq 'source') { $tips += 'DISM needs the internet to get repair files. Check the connection and run the scan again.' }
    elseif ($dv -ne 'ok') { $code = if ($null -ne $dism.Code) { '0x{0:X8}' -f [int]$dism.Code } else { 'none' }; $tips += ('DISM stopped (code {0}). Restart the PC and run the scan again.' -f $code) }
    switch ($sv) {
        'clean'    { $tips += 'No repair was needed. If Windows still has problems, they come from a driver or an app, not from damaged Windows files.' }
        'repaired' { $tips += 'Windows replaced the damaged files with good copies. Restart to finish, then run the scan once more to confirm.' }
        'notfixed' { $tips += 'Restart, then run the scan again: the second run often repairs the rest. If it still cannot, Settings > System > Recovery > "Fix problems using Windows Update" reinstalls Windows and keeps your files and apps.' }
        'pending'  { $tips += 'Restart the PC, then run the scan again.' }
        'unknown'  { $tips += 'Windows is not in English here, so read its message above.' }
        default    { $tips += 'Restart the PC and run the scan again.' }
    }
    Say ''
    Say '   WHAT THIS MEANS FOR YOU' Cyan
    foreach ($t in $tips) { foreach ($l in (Format-Wrap $t 76)) { Say ('   ' + $l) } }

    $need = $sv -in 'repaired', 'pending', 'notfixed' -or (Test-RepairPending)
    $q = if ($need) { 'A restart is needed to finish. Restart now or later?' } else { 'No restart is needed, but you can. Restart now or later?' }
    Ask-Restart $q 'restarting to finish the Windows repair.'
    Wait-Back
}

# ------------------------------------------------------------- update check --

$script:RepoApi = 'https://api.github.com/repos/iTempzy/pc-cleaner-and-optimizer/releases/latest'
$script:RepoPage = 'https://github.com/iTempzy/pc-cleaner-and-optimizer/releases/latest'

# Asks GitHub for the newest version number, at most once a day. Only the
# version number is read; nothing about you or your PC is sent. It runs in the
# background, so a slow or missing internet never holds up the menu. Any
# problem (no internet, GitHub down) is ignored: the menu just shows no update line.
$script:UpdJob = $null
function Start-UpdateCheck {
    if ($script:UpdJob) { return }
    $days = Get-DaysSince (Get-State).LastUpdateCheck
    if ($null -ne $days -and $days -lt 1) { return }
    $code = {
        param([string]$Url)
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            $req = [Net.HttpWebRequest]::Create($Url)
            $req.UserAgent = 'RigCare-by-Temp'
            $req.Accept = 'application/vnd.github+json'
            $req.Timeout = 8000
            $req.ReadWriteTimeout = 8000
            $resp = $req.GetResponse()
            try {
                $sr = New-Object IO.StreamReader($resp.GetResponseStream())
                $text = $sr.ReadToEnd()
            } finally { $resp.Close() }
            $m = [regex]::Match($text, '"tag_name"\s*:\s*"[^"0-9]*(\d+(\.\d+){1,3})')
            if ($m.Success) { return $m.Groups[1].Value }
        } catch {}
        return ''
    }
    $ps = [PowerShell]::Create()
    [void]$ps.AddScript($code.ToString()).AddArgument($script:RepoApi)
    $script:UpdJob = [pscustomobject]@{ Ps = $ps; Handle = $ps.BeginInvoke() }
}

# Takes the answer once it is there (waits at most $WaitMs) and saves it
function Receive-UpdateCheck([int]$WaitMs = 0) {
    $j = $script:UpdJob
    if (-not $j) { return }
    if (-not $j.Handle.IsCompleted -and $WaitMs -gt 0) { [void]$j.Handle.AsyncWaitHandle.WaitOne($WaitMs) }
    if (-not $j.Handle.IsCompleted) { return }
    $script:UpdJob = $null
    $v = ''
    try { $v = [string](@($j.Ps.EndInvoke($j.Handle)) | Select-Object -Last 1) } catch {}
    try { $j.Ps.Dispose() } catch {}
    $s = Get-State
    $s.LastUpdateCheck = (Get-Date).ToString('s')
    if ($v -match '^\d+(\.\d+){1,3}$') { $s.LatestVersion = $v }
    Save-State $s
}

function Update-LatestVersion([int]$WaitMs = 9000) {
    Start-UpdateCheck
    Receive-UpdateCheck $WaitMs
}

# '1.3' and '1.3.0' are the same version: fill the missing parts with 0
function ConvertTo-Version4([string]$V) {
    $p = @($V.Split('.') | ForEach-Object { [int]$_ })
    while ($p.Count -lt 4) { $p += 0 }
    return New-Object Version $p[0], $p[1], $p[2], $p[3]
}

# The newer version's number, or '' when this one is the newest
function Get-NewerVersion {
    $v = [string](Get-State).LatestVersion
    if (-not $v) { return '' }
    try { if ((ConvertTo-Version4 $v) -gt (ConvertTo-Version4 $script:Version)) { return $v } } catch {}
    return ''
}

# ------------------------------------------------------------------ [7] tips --

function Show-Tips {
    Show-Screen 'TIPS'
    Say '   WHEN TO RUN WHAT' Cyan
    Show-Row 'Quick Boost' 'once a month: cleanup, shaders and tweaks in one' White Gray 18
    Show-Row 'Game Check' 'when a game stutters, lags or will not start' White Gray 18
    Show-Row 'PC Cleanup' 'once a month, or when a drive is almost full' White Gray 18
    Show-Row 'Shader Cleanup' 'every 3 months, or after a big GPU driver update' White Gray 18
    Show-Row 'Speed Tweaks' 'once, and again after a big Windows update' White Gray 18
    Show-Row 'Startup Apps' 'when your PC starts slowly' White Gray 18
    Show-Row 'Bloatware' 'once, on a new PC or after a big Windows update' White Gray 18
    Show-Row 'Health scan' 'when Windows crashes or acts strange (PC Cleanup > H)' White Gray 18
    Show-Row 'Flush DNS' 'when a site or game server will not load (Game Check > 4)' White Gray 18
    Show-Row 'Restart your PC' 'once a week. Use Restart, not Shut down:' White Gray 18
    Say '                       Shut down does not fully reset Windows.' DarkGray
    Say ''
    Say '   BEFORE YOU CLEAN' Cyan
    Say '   Save your work. Open apps keep their caches locked: PC Cleanup can'
    Say '   close them for you (press C there), or close them yourself, also from'
    Say '   the tray next to the clock.'
    Say ''
    Say "   DON'T" Cyan
    Say-Parts '   x  ' Red 'Use "RAM cleaner", "registry cleaner" or "PC booster" apps:' Gray
    Say '      they make PCs slower or less stable.'
    Say-Parts '   x  ' Red 'Clean every day: caches help apps open faster. Monthly is perfect.' Gray
    Say-Parts '   x  ' Red 'Delete things inside the Windows folder by hand.' Gray
    Say-Parts '   x  ' Red 'Copy "FPS boost" registry tweaks from videos: most do nothing,' Gray
    Say '      some break things. The ones in Speed Tweaks are the ones that work.'
    Say ''
    Say '   NEVER TOUCHED BY THIS TOOL' Cyan
    Say '   Your files (Desktop, Documents, Downloads, Pictures, Videos), game'
    Say '   saves, passwords, logins, browser history and bookmarks, Spotify songs.'
    Say ''
    Show-Keys 'U' 'Check for app updates (only lists them)' 'Esc' 'Back'
    if ((Read-Choice @('u', 'n', 'esc', 'enter', ' ')) -eq 'u') { Show-AppUpdates }
}

# Lists app updates with winget (built into Windows 10 and 11). Read-only:
# nothing is downloaded or installed.
function Show-AppUpdates {
    Show-Screen 'APP UPDATES' $true
    $wg = Get-Command winget.exe -ErrorAction SilentlyContinue
    if (-not $wg) {
        Say '   winget is not available for this account. Install "App Installer" from' Yellow
        Say '   the Microsoft Store, or update apps from inside each app.' Yellow
        Wait-Back
        return
    }
    Say '   Asking winget which apps have a newer version (this only lists them)...' DarkGray
    if ($script:U.Other) { Say '   This window runs as the admin account: apps installed only for your own' DarkGray
                           Say '   account may not show here.' DarkGray }
    Say ''
    try { & $wg.Source upgrade --source winget --disable-interactivity } catch { Say '   winget could not check right now.' Yellow }
    Say ''
    Say '   Nothing was installed. To update an app: open it and use its own update' DarkGray
    Say '   button, or type  winget upgrade "App Name"  in a terminal.' DarkGray
    Wait-Back
}

# ------------------------------------------------------------------ menu --

function Show-Status([string]$Label, $Days, [int]$Every, [string]$Key) {
    Write-Host ('   {0,-17}' -f $Label) -ForegroundColor Gray -NoNewline
    if ($null -eq $Days) {
        Write-Host ('{0,-13}' -f 'never run') -ForegroundColor Yellow -NoNewline
        Write-Host ('press ' + $Key + ' to start') -ForegroundColor DarkGray
        return
    }
    if ($Days -gt $Every) {
        Write-Host ('{0,-13}' -f (Get-AgoText $Days)) -ForegroundColor Red -NoNewline
        Write-Host 'time to run it again' -ForegroundColor Red
        return
    }
    Write-Host ('{0,-13}' -f (Get-AgoText $Days)) -ForegroundColor Green -NoNewline
    Write-Host ('next: around ' + (Get-DateText ((Get-Date).AddDays($Every - $Days)))) -ForegroundColor DarkGray
}

function Show-Menu {
    # Kept short (under 30 lines), so it fits a normal window without scrolling
    try { Clear-Host } catch {}
    Show-Logo
    Show-Line
    foreach ($d in Get-Drives) {
        $size = [double]$d.Size; $free = [double]$d.FreeSpace
        $w = 24
        $f = [int][math]::Round($w * ($size - $free) / $size)
        $col = if ($free / $size -lt 0.10) { 'Red' } elseif ($free / $size -lt 0.20) { 'Yellow' } else { 'Green' }
        Write-Host ('   ' + $d.DeviceID + '  ') -ForegroundColor White -NoNewline
        Write-Host ($script:BLK * $f) -ForegroundColor $col -NoNewline
        Write-Host ($script:SHD * ($w - $f)) -ForegroundColor DarkGray -NoNewline
        Write-Host ('  {0} free' -f (Format-Size $free)) -ForegroundColor White -NoNewline
        Write-Host (' of {0}' -f (Format-Size $size)) -ForegroundColor DarkGray
    }
    Show-Line
    $s = Get-State
    Show-Status 'PC Cleanup' (Get-DaysSince $s.LastPc) 30 '1'
    Show-Status 'Shader Cleanup' (Get-DaysSince $s.LastShader) 90 '2'
    Write-Host ('   {0,-17}' -f 'Speed Tweaks') -ForegroundColor Gray -NoNewline
    $td = Get-DaysSince $s.LastTweaks
    if ($null -eq $td) {
        Write-Host ('{0,-13}' -f 'not applied') -ForegroundColor Yellow -NoNewline
        Write-Host 'press 3 for the PC check and tweaks' -ForegroundColor DarkGray
    } else {
        Write-Host ('{0,-13}' -f (Get-AgoText $td)) -ForegroundColor Green -NoNewline
        Write-Host 'applied (revert any time in 3)' -ForegroundColor DarkGray
    }
    if ([double]$s.TotalFreed -gt 0) {
        Write-Host ('   {0,-17}' -f 'Freed so far') -ForegroundColor Gray -NoNewline
        Write-Host (Format-Size ([double]$s.TotalFreed)) -ForegroundColor Cyan
    }
    Show-Line
    Say-Parts '   [' DarkGray 'Q' Cyan ']  ' DarkGray 'Quick Boost       ' Green 'not sure? start here: the safe basics in one go' DarkGray
    Say-Parts '   [' DarkGray '1' Cyan ']  ' DarkGray 'PC Cleanup        ' White 'temp files, caches, leftovers + Windows health scan' DarkGray
    Say-Parts '   [' DarkGray '2' Cyan ']  ' DarkGray 'Shader Cleanup    ' White 'old GPU shader files your games stopped using' DarkGray
    Say-Parts '   [' DarkGray '3' Cyan ']  ' DarkGray 'Speed Tweaks      ' White 'PC check + gaming tweaks (revert any time)' DarkGray
    Say-Parts '   [' DarkGray '4' Cyan ']  ' DarkGray 'Startup Apps      ' White 'choose what starts with Windows' DarkGray
    Say-Parts '   [' DarkGray '5' Cyan ']  ' DarkGray 'Remove Bloatware  ' White 'preinstalled apps you never use' DarkGray
    Say-Parts '   [' DarkGray '6' Cyan ']  ' DarkGray 'Game Check        ' White 'slow apps, internet + DNS, game files' DarkGray
    Say-Parts '   [' DarkGray '7' Cyan ']  ' DarkGray 'Tips              ' White 'what to run and when, app update check' DarkGray
    Say-Parts '   [' DarkGray '0' Cyan ']  ' DarkGray 'Exit' White
    try { Receive-UpdateCheck } catch {}
    $newer = Get-NewerVersion
    if ($newer) {
        Say ''
        Say-Parts '   New: RigCare v' Yellow $newer Yellow ' is out. Press ' White 'U' Cyan ' to open the download page.' White
    }
}

function Start-Main {
    $script:U = Get-TargetUser
    $script:StateFile = Join-Path (Get-DataFolder $script:U.Local) 'state.json'
    try { $Host.UI.RawUI.WindowTitle = 'RigCare - made by Temp' } catch {}
    try { [Console]::CursorVisible = $false } catch {}
    try { Update-LatestVersion 1500 } catch {}
    while ($true) {
        Show-Menu
        $keys = @('q', '1', '2', '3', '4', '5', '6', '7', '0', 'esc')
        if (Get-NewerVersion) { $keys += 'u' }
        $k = Read-Choice $keys
        if ($k -eq '0' -or $k -eq 'esc') { return }
        try {
            if ($k -eq 'q') { Invoke-QuickBoost }
            elseif ($k -eq 'u') { Open-ForUser $script:RepoPage }
            elseif ($k -eq '1') { Invoke-PcCleanup }
            elseif ($k -eq '2') { Invoke-ShaderCleanup }
            elseif ($k -eq '3') { Invoke-SpeedTweaks }
            elseif ($k -eq '4') { Show-StartupApps }
            elseif ($k -eq '5') { Show-Bloatware }
            elseif ($k -eq '6') { Show-GameCheck }
            elseif ($k -eq '7') { Show-Tips }
        } catch {
            Say ''
            Say ('   Something went wrong: ' + $_.Exception.Message) Red
            Wait-Back
        }
    }
}

# ------------------------------------------------------------------ start --
try {
    Start-Main
} catch {
    Write-Host ''
    Write-Host ('  Something went wrong: ' + $_.Exception.Message) -ForegroundColor Red
    Write-Host '  Press any key to close.' -ForegroundColor DarkGray
    try { [void][Console]::ReadKey($true) } catch {}
}
