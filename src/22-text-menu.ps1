# ------------------------------------------------------------- update check --

$script:RepoApi = 'https://api.github.com/repos/iTempzy/RigCare/releases/latest'
$script:RepoPage = 'https://github.com/iTempzy/RigCare/releases/latest'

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
            $sr = $null
            try {
                $sr = New-Object IO.StreamReader($resp.GetResponseStream())
                $text = $sr.ReadToEnd()
            } finally { if ($sr) { $sr.Dispose() }; $resp.Close() }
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
    # Only a real answer counts as checked: offline or timed out, the next start tries again
    if ($v -match '^\d+(\.\d+){1,3}$') {
        $s = Get-State
        $s.LastUpdateCheck = (Get-Date).ToString('s')
        $s.LatestVersion = $v
        Save-State $s
    }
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
    Show-Row 'Flush DNS' "when a site or game server won't load (Game Check > 4)" White Gray 18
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
    $code = 0
    try { & $wg.Source upgrade --source winget --disable-interactivity; $code = $LASTEXITCODE } catch { $code = -1 }
    if (@(0, -1978335212, -1978335189) -notcontains $code) {
        Say ''
        Say ('   winget could not check for updates (code 0x{0:X8}). Try again later.' -f $code) Yellow
    }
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
    if ($Days -ge $Every) {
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
    try {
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
    } finally { try { [Console]::CursorVisible = $true } catch {} }
}
