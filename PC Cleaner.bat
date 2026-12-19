<# : PC Cleaner - made by Temp
@echo off
setlocal
set "PCC_SELF=%~f0"
title PC Cleaner - made by Temp
fltmc >nul 2>&1 || (
    echo.
    echo   PC Cleaner needs admin rights to clean Windows' own temp folders.
    echo   Click "Yes" on the Windows prompt.
    powershell -NoProfile -Command "try { Start-Process -FilePath $env:PCC_SELF -Verb RunAs -ErrorAction Stop } catch { exit 1 }" || (
        echo.
        echo   Nothing was done, because admin rights were not given.
        echo   Run it again and click "Yes" on the Windows prompt.
        echo.
        pause
    )
    exit /b
)
powershell -NoProfile -ExecutionPolicy Bypass -Command "& ([ScriptBlock]::Create([IO.File]::ReadAllText($env:PCC_SELF)))"
exit /b
#>

# =============================================================================
#  PC CLEANER  -  made by Temp
#
#  The lines above only start this file as admin. Everything below is the
#  PowerShell that does the work. Open the file in Notepad to read all of it.
#
#  [1] PC Cleanup      temp files, browser and app caches, crash dumps,
#                      Windows Update leftovers, old installer files.
#                      Shows what it found and asks before deleting. Can
#                      close open apps first (it asks, and warns you).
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
#  [6] Tips            what to run and when, and an app update check.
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

$script:Version = '1.2'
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
    'P' = @('#### ', '#   #', '#### ', '#    ', '#    ')
    'C' = @(' ####', '#    ', '#    ', '#    ', ' ####')
    'L' = @('#    ', '#    ', '#    ', '#    ', '#####')
    'E' = @('#####', '#    ', '#### ', '#    ', '#####')
    'A' = @(' ### ', '#   #', '#####', '#   #', '#   #')
    'N' = @('#   #', '##  #', '# # #', '#  ##', '#   #')
    'R' = @('#### ', '#   #', '#### ', '#  # ', '#   #')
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
        $a = (@('P', 'C') | ForEach-Object { $script:Font[$_][$r] }) -join ' '
        $b = (@('C', 'L', 'E', 'A', 'N', 'E', 'R') | ForEach-Object { $script:Font[$_][$r] }) -join ' '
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
    Write-Host '  PC' -ForegroundColor Magenta -NoNewline
    Write-Host ' CLEANER' -ForegroundColor Cyan -NoNewline
    $left = '  PC CLEANER  v' + $script:Version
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
        Write-Host '[' -ForegroundColor DarkGray -NoNewline
        Write-Host $args[$i] -ForegroundColor Cyan -NoNewline
        Write-Host '] ' -ForegroundColor DarkGray -NoNewline
        Write-Host ($args[$i + 1] + '     ') -ForegroundColor White -NoNewline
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
    $k = [Console]::ReadKey($true)
    if ($k.Key -eq [ConsoleKey]::Escape) { return 'esc' }
    if ($k.Key -eq [ConsoleKey]::Enter) { return 'enter' }
    if ($k.Key -eq [ConsoleKey]::LeftArrow -or $k.Key -eq [ConsoleKey]::PageUp) { return 'left' }
    if ($k.Key -eq [ConsoleKey]::RightArrow -or $k.Key -eq [ConsoleKey]::PageDown) { return 'right' }
    return ([string]$k.KeyChar).ToLower()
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

function Wait-Back {
    Write-Host ''
    Write-Host '   Press any key to go back to the menu' -ForegroundColor DarkGray
    [void](Read-Key)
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
function Get-State {
    $s = [ordered]@{ LastPc = ''; LastShader = ''; LastDeep = ''; LastTweaks = ''; TotalFreed = 0.0 }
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
    $list += New-Target 'Temporary files' 'Installer temp files' @("$L\SquirrelTemp")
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
    $list += New-Target 'Leftover installers' 'LM Studio update files' @("$L\lm-studio-updater\pending", "$L\lm-studio-updater\installer.exe") -Procs @('LM Studio') -App 'LM Studio'
    $list += New-Target 'Leftover installers' 'CurseForge update files' @("$L\curseforge-updater\pending", "$L\curseforge-updater\installer.exe") -Procs @('CurseForge') -App 'CurseForge'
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
                       'powershell', 'pwsh', 'cmd', 'conhost', 'WindowsTerminal', 'OpenConsole',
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
        Say ('   Staying open: ' + (($kept | Select-Object -Unique) -join ', ') + ' (this PC Cleaner window runs inside it).') DarkGray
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
        $keys = @('r', 'n', 'esc')
        if ($openApps.Count -gt 0) { $keys += 'c' }
        if ($total -le 0 -and -not $hasFort -and $rbBytes -le 0 -and -not $deepDue) {
            if ($openApps.Count -eq 0) { Say '   Already clean. Nothing to delete right now.' Green; Say '' }
            if ($openApps.Count -gt 0) { Show-Keys 'C' 'Close open apps' 'R' 'Scan again' 'N' 'Back' }
            else { Show-Keys 'R' 'Scan again' 'N' 'Back' }
        } else {
            $keys += 'y'
            if ($openApps.Count -gt 0) { Show-Keys 'Y' 'Clean now' 'C' 'Close open apps' 'R' 'Scan again' 'N' 'Back' }
            else { Show-Keys 'Y' 'Clean now' 'R' 'Scan again' 'N' 'Back' }
        }
        $k = Read-Choice $keys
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

    $folders = @(Get-ShaderFolders)
    if ($folders.Count -eq 0) {
        Say '   No GPU shader caches found on this PC.' Yellow
        Wait-Back
        return
    }

    $cut = (Get-Date).AddDays(-$days)
    $old = New-Object System.Collections.Generic.List[IO.FileInfo]
    $oldB = 0.0; $keepN = 0; $keepB = 0.0
    $rows = @()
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
            if ($used -lt $cut) { $old.Add($x); $oldB += $x.Length } else { $keepN++; $keepB += $x.Length }
        }
        $rows += [pscustomobject]@{ Name = $f.Name; Files = $files.Count; Bytes = $fb }
    }
    Clear-ProgressLine

    Say '   Found on this PC' White
    foreach ($r in $rows) { Show-Row $r.Name ('{0,6} files {1}' -f $r.Files, (Format-Col $r.Bytes)) }
    Show-Line
    Show-Row ('Keep: used in the last {0} days' -f $days) ('{0,6} files {1}' -f $keepN, (Format-Col $keepB)) Green
    Show-Row ('Remove: not used for {0}+ days' -f $days) ('{0,6} files {1}' -f $old.Count, (Format-Col $oldB)) Yellow

    $state = Get-State
    if ($old.Count -eq 0) {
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
    $n = 0; $b = 0.0; $busy = 0; $i = 0
    foreach ($x in $old) {
        $i++
        if ($i % 20 -eq 0 -or $i -eq $old.Count) { Show-Progress $i $old.Count 'Removing old shader files' }
        try {
            $x.Refresh()
            if (-not $x.Exists) { continue }
            $used = $x.LastWriteTime
            if ($track -and $x.LastAccessTime -gt $used) { $used = $x.LastAccessTime }
            if ($used -ge $cut) { continue }    # a game used it in the meantime: keep
            $len = [double]$x.Length
            if ($x.Attributes -band [IO.FileAttributes]::ReadOnly) { $x.Attributes = [IO.FileAttributes]::Normal }
            $x.Delete()
            $n++; $b += $len
        } catch { $busy++ }
    }
    Clear-ProgressLine

    Show-Screen 'SHADER CLEANUP DONE'
    Show-Row 'Old shader files removed' ('{0,6} files {1}' -f $n, (Format-Col $b)) Green
    Show-Row 'Kept, used by your games' ('{0,6} files {1}' -f $keepN, (Format-Col $keepB)) White
    if ($busy -gt 0) { Show-Row 'In use right now, kept' ('{0,6} files' -f $busy) DarkYellow }
    Show-Box ('FREED ' + (Format-Size $b)) ('{0} now has {1} free' -f $env:SystemDrive, (Format-Size (Get-FreeBytes)))
    Say ''
    Say-Parts '   Next Shader Cleanup: ' White ('around ' + (Get-DateText ((Get-Date).AddDays(90)))) Cyan '   (or after a big GPU driver update)' DarkGray

    $state.LastShader = (Get-Date).ToString('s')
    $state.TotalFreed = [double]$state.TotalFreed + $b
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
    $script:PagefileOff = $false
    try {
        $cs = Get-CimInstance Win32_ComputerSystem
        if (-not $cs.AutomaticManagedPagefile -and @(Get-CimInstance Win32_PageFileUsage).Count -eq 0) {
            $script:PagefileOff = $true
            $c += New-Check 'warn' 'The page file is off, so games can crash when RAM fills up.' 'The "Page file back on" tweak below fixes it.'
        }
    } catch {}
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
        Show-Keys 'G' 'GPU guide for your card' 'D' 'Save a PC report to the Desktop'
        $k = Read-Key
        if ($k -eq 'n' -or $k -eq 'esc') { return }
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
        Checkpoint-Computer -Description 'PC Cleaner before tweaks' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop -WarningAction SilentlyContinue -WarningVariable w
    } catch { return 'off' }
    if ((& $last) -gt $before) { return 'ok' }
    if (@($w).Count -gt 0) { return 'recent' }
    return 'off'
}

function Invoke-ApplyTweaks($Todo) {
    Show-Screen 'SPEED TWEAKS' $true
    Say '   Extra safety: a System Restore point lets Windows undo these changes too,'
    Say '   even if something else goes wrong later. It takes up to a minute.'
    if (Ask-YesNo 'Make a System Restore point first?') {
        Say '   Making the restore point...' DarkGray
        switch (New-RestorePoint) {
            'ok' { Say-Parts '   OK  ' Green 'Restore point made: "PC Cleaner before tweaks"' White }
            'recent' { Say '   Windows made a restore point in the last 24 hours, so it did not make another' Yellow
                       Say '   (it allows one a day). Revert in Speed Tweaks still works.' Yellow }
            default { Say '   No restore point: System Restore is off on this PC. Revert in Speed Tweaks' Yellow
                      Say '   still works, it does not need one.' Yellow }
        }
    }
    Say ''
    Say '   Applying...' White
    Say ''
    Read-Backup
    $restart = $false; $good = 0
    foreach ($t in $Todo) {
        $change = Get-TweakChange $t.Id
        try { Invoke-Tweak $t } catch {}
        if (Test-Tweak $t.Id) {
            $good++
            if ($t.Restart) { $restart = $true }
            Say-Parts '   OK  ' Green $t.Name White
            Say ('       ' + $change) DarkGray
        } else {
            # Not listed as applied, but any value it did change is still saved for Revert
            $script:Backup.Remove("tweak|$($t.Id)")
            Say-Parts '   !!  ' Red $t.Name White '   could not be changed on this PC' DarkGray
        }
        Write-Backup
    }
    Show-Box ('{0} TWEAKS APPLIED' -f $good) 'Revert any time: Speed Tweaks > R' Cyan
    if ($restart) { Say ''; Say '   Restart your PC to finish.' Yellow }
    $s = Get-State
    $s.LastTweaks = (Get-Date).ToString('s')
    Save-State $s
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
        $L.Add('PC Cleaner by Temp v' + $script:Version + ' - PC report, ' + (Get-Date).ToString('d MMM yyyy HH:mm', $inv))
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
        $L.Add(('Tweaks     ' + $(if ($applied.Count -gt 0) { 'applied by PC Cleaner: ' + ($applied -join ', ') } else { 'none applied by PC Cleaner' })))
        $L.Add('')
        $L.Add('PC check')
        foreach ($c in $Checks) {
            $mark = if ($c.Kind -eq 'ok') { 'OK ' } elseif ($c.Kind -eq 'warn') { '!  ' } else { 'i  ' }
            $L.Add('  ' + $mark + $c.Text)
            if ($c.Hint) { $L.Add('       ' + $c.Hint) }
        }
        $path = Join-Path $script:U.Desktop 'PC-Cleaner-Report.txt'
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
    Wait-Back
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
        if ($changed.Count -gt 0) { Show-Keys 'Enter' ('Save ' + $changed.Count + ' change(s)') 'Esc' 'Back' }
        else { Show-Keys 'Esc' 'Back' }
        $k = Read-Key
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
        $opts += 'Esc', 'Back'
        Show-Keys @opts
        $k = Read-Key
        if ($k -eq 'esc' -or $k -eq 'n') { return }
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

# ------------------------------------------------------------------ [6] tips --

function Show-Tips {
    Show-Screen 'TIPS'
    Say '   WHEN TO RUN WHAT' Cyan
    Show-Row 'PC Cleanup' 'once a month, or when a drive is almost full' White Gray 18
    Show-Row 'Shader Cleanup' 'every 3 months, or after a big GPU driver update' White Gray 18
    Show-Row 'Speed Tweaks' 'once, and again after a big Windows update' White Gray 18
    Show-Row 'Startup Apps' 'when your PC starts slowly' White Gray 18
    Show-Row 'Bloatware' 'once, on a new PC or after a big Windows update' White Gray 18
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
    Show-Screen ''
    Show-Line
    foreach ($d in Get-Drives) {
        $size = [double]$d.Size; $free = [double]$d.FreeSpace
        $w = 24
        $f = [int][math]::Round($w * ($size - $free) / $size)
        $col = if ($free / $size -lt 0.10) { 'Red' } elseif ($free / $size -lt 0.20) { 'Yellow' } else { 'Green' }
        Write-Host ('   ' + $d.DeviceID + '  ') -ForegroundColor White -NoNewline
        Write-Host ($script:HHL * $f) -ForegroundColor $col -NoNewline
        Write-Host ($script:HL * ($w - $f)) -ForegroundColor DarkGray -NoNewline
        Write-Host ('  {0} free of {1}' -f (Format-Size $free), (Format-Size $size)) -ForegroundColor Gray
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
    Say ''
    Say-Parts '   [' DarkGray '1' Cyan ']  ' DarkGray 'PC Cleanup        ' White 'temp files, caches, crash dumps, leftovers' DarkGray
    Say-Parts '   [' DarkGray '2' Cyan ']  ' DarkGray 'Shader Cleanup    ' White 'old GPU shader files your games stopped using' DarkGray
    Say-Parts '   [' DarkGray '3' Cyan ']  ' DarkGray 'Speed Tweaks      ' White 'PC check + gaming tweaks (revert any time)' DarkGray
    Say-Parts '   [' DarkGray '4' Cyan ']  ' DarkGray 'Startup Apps      ' White 'choose what starts with Windows' DarkGray
    Say-Parts '   [' DarkGray '5' Cyan ']  ' DarkGray 'Remove Bloatware  ' White 'preinstalled apps you never use' DarkGray
    Say-Parts '   [' DarkGray '6' Cyan ']  ' DarkGray 'Tips              ' White 'what to run and when, app update check' DarkGray
    Say-Parts '   [' DarkGray '0' Cyan ']  ' DarkGray 'Exit' White
    Say ''
    Say '   Press a number' DarkGray
}

function Start-Main {
    $script:U = Get-TargetUser
    $script:StateFile = Join-Path $script:U.Local 'PC Cleaner by Temp\state.json'
    try { $Host.UI.RawUI.WindowTitle = 'PC Cleaner - made by Temp' } catch {}
    try { [Console]::CursorVisible = $false } catch {}
    while ($true) {
        Show-Menu
        $k = Read-Choice @('1', '2', '3', '4', '5', '6', '0', 'esc')
        if ($k -eq '0' -or $k -eq 'esc') { return }
        try {
            if ($k -eq '1') { Invoke-PcCleanup }
            elseif ($k -eq '2') { Invoke-ShaderCleanup }
            elseif ($k -eq '3') { Invoke-SpeedTweaks }
            elseif ($k -eq '4') { Show-StartupApps }
            elseif ($k -eq '5') { Show-Bloatware }
            elseif ($k -eq '6') { Show-Tips }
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
