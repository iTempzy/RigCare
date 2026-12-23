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
    $list += New-Target 'Windows Update leftovers' 'Windows Update downloads' @("$W\SoftwareDistribution\Download") -MinAge 240 -Admin    # 10 days: a newer one may still wait to install
    $list += New-Target 'Windows Update leftovers' 'Delivery Optimization cache' -Special 'do' -Admin
    # The Windows Update repair sets its old files aside. After 10 days they can go.
    $aside = @('SoftwareDistribution.rigcare-*', 'System32\catroot2.rigcare-*' | ForEach-Object { Get-Item -Path (Join-Path $W $_) -Force -ErrorAction SilentlyContinue })
    if ($aside.Count -gt 0) {
        $list += New-Target 'Windows Update leftovers' 'Old update files set aside by a repair' @($W, "$W\System32") -Filter '*.rigcare-2*' -Special 'aside' -Admin
    }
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
    # The small browser inside a launcher keeps site logins next to its cache: only the cache folders go
    $web = { param([string]$Root) foreach ($x in $parts + @('GrShaderCache', 'ShaderCache', 'GraphiteDawnCache')) { "$Root\$x"; "$Root\*\$x" } }
    $sp = @(& $web "$L\Steam\htmlcache")
    if ($steam) { $steam = $steam -replace '/', '\'; $sp += @("$steam\appcache\httpcache", "$steam\logs", "$steam\dumps") }
    $list += New-Target 'Game and launcher caches' 'Steam web cache and logs' $sp -Procs @('steam', 'steamwebhelper') -App 'Steam'
    $list += New-Target 'Game and launcher caches' 'Epic Games web cache' @(& $web "$L\EpicGamesLauncher\Saved\webcache*") -Procs @('EpicGamesLauncher', 'EpicWebHelper') -App 'Epic Games'
    $list += New-Target 'Game and launcher caches' 'Roblox update downloads' @("$L\Roblox\Downloads") -Procs @('RobloxPlayerBeta', 'RobloxStudioBeta') -App 'Roblox' -Game
    $list += New-Target 'Game and launcher caches' 'Minecraft launcher web cache' @(& $web "$R\.minecraft\webcache2") -Procs @('MinecraftLauncher', 'Minecraft') -App 'Minecraft Launcher' -Game
    $list += New-Target 'Game and launcher caches' 'Medal cache' @("$R\Medal\Cache", "$R\Medal\Code Cache", "$R\Medal\GPUCache") -Procs @('Medal*') -App 'Medal'
    $list += New-Target 'Game and launcher caches' 'Overwolf cache' @(& $web "$L\Overwolf\CefBrowserCache") -Procs @('Overwolf*') -App 'Overwolf'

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
      Where-Object { $_.SessionId -eq $script:U.Session -and $script:NeverClose -notcontains $_.ProcessName -and -not (Test-OtherChrome $_) })
}

# Other programs bring a chrome.exe of their own (Chromium, test browsers). Only Google's
# own one uses Chrome's cache. When Windows does not say where it is, it counts as Chrome.
function Test-OtherChrome($Proc) {
    if ($Proc.ProcessName -ne 'chrome') { return $false }
    $f = ''; try { $f = [string]$Proc.Path } catch {}
    return [bool]($f -and $f -notmatch '\\Google\\Chrome')
}

function Get-OpenApp($Target) {
    if (@(Get-AppProcs $Target).Count -gt 0) { return $Target.App }
    return $null
}

# These can start RigCare (a click on the download), but it never runs inside of them
$script:OnlyStarters = @('chrome', 'msedge', 'brave', 'opera', 'vivaldi', 'firefox', 'librewolf', 'waterfox', 'zen', 'steam', 'Discord')

# This window and every program it runs inside of (a terminal, VS Code...): never closed.
# Windows gives the number of a closed program to a new one. So a "parent" that is younger
# than its child is some other program, and is not protected.
function Get-ProtectedIds {
    $all = @{}
    foreach ($p in @(Get-CimInstance Win32_Process)) { $all[[int]$p.ProcessId] = $p }
    $ids = @([int]$PID)
    $at = $all[[int]$PID]
    while ($at -and $ids.Count -lt 32) {
        $up = $all[[int]$at.ParentProcessId]
        if (-not $up -or $ids -contains [int]$up.ProcessId) { break }
        if ($up.CreationDate -and $at.CreationDate -and $up.CreationDate -gt $at.CreationDate) { break }
        if ($script:OnlyStarters -contains ([string]$up.Name -replace '\.exe$', '')) { break }
        $ids += [int]$up.ProcessId
        $at = $up
    }
    return , $ids
}

# Ends programs by force, and again when they come back, for up to 12 seconds. $Find
# returns them. The oldest one goes first: in a browser that one starts all the others.
# Returns '' when all are closed, or why not: denied, again (they start themselves) or open.
function Stop-AppProcs([scriptblock]$Find) {
    $first = $null; $no = @{}; $calm = 0
    $end = (Get-Date).AddSeconds(12)
    while ((Get-Date) -lt $end) {
        $now = @(& $Find)
        # Closed means: nothing of it came back for a moment
        if ($now.Count -eq 0) { $calm++; if ($calm -ge 3) { return '' }; Start-Sleep -Milliseconds 300; continue }
        $calm = 0
        if ($null -eq $first) { $first = @($now | ForEach-Object { $_.Id }) }
        foreach ($p in @($now | Sort-Object { try { $_.StartTime } catch { [datetime]::MaxValue } })) {
            try { Stop-Process -Id $p.Id -Force -ErrorAction Stop } catch { $no[$p.Id] = 1 + [int]$no[$p.Id] }
        }
        Start-Sleep -Milliseconds 400
    }
    $now = @(& $Find)
    if ($now.Count -eq 0) { return '' }
    if (@($now | Where-Object { [int]$no[$_.Id] -ge 3 }).Count -gt 0) { return 'denied' }
    if (@($now | Where-Object { $first -contains $_.Id }).Count -eq 0) { return 'again' }
    return 'open'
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
            foreach ($t in $left) { [void](Stop-AppProcs { @(Get-AppProcs $t | Where-Object { $protect -notcontains $_.Id }) }) }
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
            # A cleanup folder that is a link to another place is left alone (only your own Temp
            # folder may be moved with one), and so is a wrong setting that makes it a whole drive
            if (($it.Attributes -band [IO.FileAttributes]::ReparsePoint) -and ($script:U.Other -or $pattern -ne $script:U.Temp)) { continue }
            if ($it -is [IO.DirectoryInfo]) {
                if ($null -eq $it.Parent) { continue }
                $kids = @()
                try { $kids = $it.GetFileSystemInfos($filter) } catch {}
                foreach ($c in $kids) {
                    if ($Target.Exclude -contains $c.Name) { continue }
                    # Set aside by a repair: only after 10 days, whatever was scanned before
                    if ($Target.Special -eq 'aside' -and -not ($c.Name -match '\.rigcare-(\d{8})-\d{6}$' -and $Matches[1] -le (Get-Date).AddDays(-10).ToString('yyyyMMdd'))) { continue }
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
        foreach ($c in $kids) { if ($c.Name -ne 'desktop.ini' -and $c.Name -notlike '$I*') { [void](Invoke-Tree $c $true) } }
        # The small $I file holds the old name and place. It goes last, and stays when its
        # file is in use: then that file can still be seen and put back
        foreach ($c in $kids) {
            if ($c.Name -notlike '$I*') { continue }
            $r = Join-Path $dir.FullName ('$R' + $c.Name.Substring(2))
            if (-not [IO.File]::Exists($r) -and -not [IO.Directory]::Exists($r)) { [void](Invoke-Tree $c $true) }
        }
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
        @('Windows Update leftovers', 'Update files Windows downloaded more than 10 days ago, and its copies',
          'for sharing updates with other PCs. Downside: an old update that is',
          'not installed yet downloads again.'),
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
