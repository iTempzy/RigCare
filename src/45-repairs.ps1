# ------------------------------------------------------------------- repairs --

# Each repair returns: Ok, Text, Rows (Kind, Name, Text), Restart (a restart
# finishes it), Count ('restart' or 'bios': Windows restarts in 30 seconds) and
# Open (a Settings page that helps).
function New-RepairResult { return [pscustomobject]@{ Ok = $false; Text = ''; Rows = @(); Restart = $false; Count = ''; Open = '' } }
function New-RepairRow([string]$Kind, [string]$Name, [string]$Text = '') { return [pscustomobject]@{ Kind = $Kind; Name = $Name; Text = $Text } }

function Invoke-Repair([string]$Id, [bool]$Full = $false) {
    switch ($Id) {
        'explorer' { return (Repair-Explorer) }
        'icons' { return (Repair-Icons) }
        'start' { return (Repair-StartMenu) }
        'clock' { return (Repair-Clock) }
        'printer' { return (Repair-Printer) }
        'store' { return (Repair-Store) }
        'winget' { return (Repair-Winget) }
        'update' { return (Repair-WindowsUpdate) }
        'network' { return (Repair-Network) }
        'disk' { return (Repair-Disk $Full) }
        'memory' { return (Repair-Memory) }
        'recovery' { return (Repair-Recovery) }
        'bios' { return (Repair-Bios) }
    }
    throw 'unknown repair'
}

# Windows waits for a restart before it can change its own files again
function Test-RestartNeeded {
    return ((Test-RepairPending) -or (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'))
}

# Stops services with a time limit, and says which other ones went down with
# them, so all of them can be started again. Nothing is ever killed for this.
function Stop-ServiceSet([string[]]$Names) {
    $r = [pscustomobject]@{ Ok = $true; Start = @(); Failed = '' }
    foreach ($n in $Names) {
        $s = Get-Service -Name $n -ErrorAction SilentlyContinue
        if (-not $s) { continue }
        foreach ($d in @($s.DependentServices)) { if ([string]$d.Status -eq 'Running') { $r.Start += $d.Name } }
        if ([string]$s.Status -eq 'Stopped') { continue }
        Write-JobLog ('Stopping ' + $n)
        try { $s.Stop() } catch {}
        try { $s.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(30)) } catch {}
        $s.Refresh()
        if ([string]$s.Status -ne 'Stopped') { $r.Ok = $false; $r.Failed = $n; break }
    }
    return $r
}

function Start-ServiceSet([string[]]$Names) {
    foreach ($n in $Names) {
        # Still busy stopping: it cannot start again before that is done
        $s = Get-Service -Name $n -ErrorAction SilentlyContinue
        if ($s -and [string]$s.Status -eq 'StopPending') { try { $s.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(60)) } catch {} }
        try { Start-Service -Name $n -ErrorAction Stop } catch { Write-JobLog ($n + ' starts when Windows needs it') }
    }
}

# ---- Explorer. It only closes in this desktop, and it is never left closed.
function Restart-Explorer([scriptblock]$Between = $null) {
    if ($script:U.Other) { throw 'RigCare runs with another account here. Sign out and in again instead.' }
    $find = { @(Get-Process -Name explorer -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $script:U.Session }) }
    $old = @(& $find | ForEach-Object { $_.Id })
    try {
        foreach ($p in @(& $find)) { try { Stop-Process -Id $p.Id -Force -ErrorAction Stop } catch {} }
        Start-Sleep -Milliseconds 300
        if ($Between) { & $Between }
    } finally {
        # Windows usually brings it back by itself. If not, it is started here
        # (Explorer gives up admin rights by itself when it starts as the desktop).
        $until = (Get-Date).AddSeconds(4)
        while ((Get-Date) -lt $until -and @(& $find | Where-Object { $old -notcontains $_.Id }).Count -eq 0) { Start-Sleep -Milliseconds 250 }
        if (@(& $find | Where-Object { $old -notcontains $_.Id }).Count -eq 0) { Start-Process -FilePath (Join-Path $env:SystemRoot 'explorer.exe') }
    }
    $until = (Get-Date).AddSeconds(10)
    while ((Get-Date) -lt $until) { if (@(& $find | Where-Object { $old -notcontains $_.Id }).Count -gt 0) { return $true }; Start-Sleep -Milliseconds 300 }
    return $false
}

function Repair-Explorer {
    $r = New-RepairResult
    $r.Ok = Restart-Explorer
    $r.Text = if ($r.Ok) { 'The desktop and the taskbar started again.' } else { 'The taskbar did not come back yet. Press Ctrl+Shift+Esc, click "Run new task", type explorer and press Enter.' }
    return $r
}

function Repair-Icons {
    $r = New-RepairResult
    Show-Progress 1 3 'Refreshing the icons'
    try { & "$env:SystemRoot\System32\ie4uinit.exe" -show 2>$null | Out-Null } catch {}
    if ($script:U.Other) { $r.Ok = $true; $r.Text = 'The icons were refreshed. RigCare runs with another account here, so the saved pictures of icons were left alone. Sign in to that account to do the rest.'; return $r }
    Show-Progress 2 3 'Building them again'
    $dir = Join-Path $script:U.Local 'Microsoft\Windows\Explorer'
    $script:IconsLeft = 0
    $back = Restart-Explorer {
        # Only Windows' stored pictures of icons and thumbnails
        $files = @(Get-ChildItem -LiteralPath $dir -Filter 'iconcache_*.db' -Force -ErrorAction SilentlyContinue) +
                 @(Get-ChildItem -LiteralPath $dir -Filter 'thumbcache_*.db' -Force -ErrorAction SilentlyContinue) +
                 @(Get-Item -LiteralPath (Join-Path $script:U.Local 'IconCache.db') -Force -ErrorAction SilentlyContinue)
        foreach ($f in $files) { if ($f) { try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop } catch { $script:IconsLeft++ } } }
    }
    Show-Progress 3 3 'Done'
    $r.Ok = $back
    $r.Text = if (-not $back) { 'The taskbar did not come back yet. Press Ctrl+Shift+Esc, click "Run new task", type explorer and press Enter.' }
              elseif ($script:IconsLeft -gt 0) { 'Most icons are drawn again now. A few files were in use: sign out and in again if an icon is still wrong.' }
              else { 'Windows draws all icons and thumbnails again. Folders with many photos open slower the first time.' }
    return $r
}

# ---- Start menu and search: restarts them, and registers them again only when Windows says they are broken
function Repair-StartMenu {
    $r = New-RepairResult
    Show-Progress 1 3 'Restarting Start and search'
    foreach ($p in @(Get-Process -Name StartMenuExperienceHost, SearchHost, SearchApp -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $script:U.Session })) { try { Stop-Process -Id $p.Id -Force -ErrorAction Stop } catch {} }
    if ($script:U.Other) { $r.Ok = $true; $r.Text = 'Start and search were restarted. Try them now.'; return $r }
    Show-Progress 2 3 'Checking them'
    $fixed = 0; $bad = 0
    foreach ($p in @(@('Microsoft.Windows.StartMenuExperienceHost', 'Start menu'), @('MicrosoftWindows.Client.CBS', 'Search and taskbar parts'), @('MicrosoftWindows.Client.Core', 'Desktop parts'))) {
        $man = @(Get-ChildItem -Path "$env:SystemRoot\SystemApps\$($p[0])_*\AppxManifest.xml" -ErrorAction SilentlyContinue)[0]
        if (-not $man) { continue }
        $pk = @(Get-AppxPackage -Name $p[0] -ErrorAction SilentlyContinue)[0]
        if ($pk -and [string]$pk.Status -eq 'Ok') { $r.Rows += New-RepairRow 'ok' $p[1] 'Healthy'; continue }
        try { Add-AppxPackage -Register $man.FullName -DisableDevelopmentMode -ErrorAction Stop; $fixed++; $r.Rows += New-RepairRow 'ok' $p[1] 'Was broken, and is registered again' }
        catch { $bad++; $r.Rows += New-RepairRow 'bad' $p[1] 'Windows could not register it' }
    }
    $r.Ok = ($bad -eq 0)
    $r.Text = if ($bad) { 'Install all Windows updates, restart, and try once more.' } elseif ($fixed) { 'Sign out and in again to finish.' } else { 'They were restarted. If search still finds nothing, open "Indexing options" on the Windows page and choose Advanced > Rebuild.' }
    return $r
}

# ---- clock
function Get-ClockOffset {
    try {
        $t = (& "$env:SystemRoot\System32\w32tm.exe" /stripchart /computer:time.windows.com /samples:1 /dataonly 2>$null) -join "`n"
        $m = [regex]::Match($t, ',\s*([+-]?\d+[.,]\d+)s')
        if ($m.Success) { return [double]::Parse($m.Groups[1].Value.Replace(',', '.'), [Globalization.CultureInfo]::InvariantCulture) }
    } catch {}
    return $null
}

function Repair-Clock {
    $r = New-RepairResult
    $type = [string](Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Services\W32Time\Parameters' 'Type')
    if ($type -eq 'NoSync') { $r.Text = 'Setting the time by itself is switched off on this PC. Switch on "Set time automatically" in Settings.'; $r.Open = 'ms-settings:dateandtime'; return $r }
    $svc = Get-Service -Name W32Time -ErrorAction SilentlyContinue
    if (-not $svc -or [string]$svc.StartType -eq 'Disabled') { $r.Text = 'The Windows Time service is switched off on this PC, so Windows cannot set the clock.'; $r.Open = 'ms-settings:dateandtime'; return $r }
    Show-Progress 1 3 'Measuring the clock'
    $before = Get-ClockOffset
    if ([string]$svc.Status -ne 'Running') { try { Start-Service -Name W32Time -ErrorAction Stop } catch {} }
    Show-Progress 2 3 'Setting the clock'
    # Right after its service starts, the first try can come too early
    $code = 0; $after = $null
    foreach ($try in 1..3) {
        & "$env:SystemRoot\System32\w32tm.exe" /resync /rediscover 2>$null | Out-Null
        $code = $LASTEXITCODE
        Start-Sleep -Seconds 3
        $after = Get-ClockOffset
        if (($null -ne $after -and [math]::Abs($after) -lt 2) -or (Test-JobStop)) { break }
        if ($try -lt 3) { Start-Sleep -Seconds 4 }
    }
    Show-Progress 3 3 'Done'
    if ($null -ne $before) { $r.Rows += New-RepairRow 'info' 'Before' ('{0:N2} seconds off' -f [math]::Abs($before)) }
    if ($null -ne $after) { $r.Rows += New-RepairRow $(if ([math]::Abs($after) -lt 2) { 'ok' } else { 'warn' }) 'Now' ('{0:N2} seconds off' -f [math]::Abs($after)) }
    $r.Ok = ($null -ne $after -and [math]::Abs($after) -lt 2)
    if (-not $r.Ok -and (Test-JobStop)) { $r.Text = 'It was stopped. Run it again to finish.'; return $r }
    if ($r.Ok) {
        [TimeZoneInfo]::ClearCachedData()
        $r.Text = 'The clock is right for the time zone "{0}". If the hour is still wrong, change the time zone in Settings.' -f [TimeZoneInfo]::Local.DisplayName
        $r.Open = 'ms-settings:dateandtime'
    }
    elseif ($null -eq $after) { $r.Text = 'The time server did not answer. Check the internet and try again.' }
    else { $r.Text = 'The clock is still off. Set the date and the time zone by hand first. If it is wrong after every shut down, the small battery on the motherboard may be empty.' + $(if ($code -ne 0) { ' (w32tm code ' + $code + ')' } else { '' }); $r.Open = 'ms-settings:dateandtime' }
    return $r
}

# ---- printer queue
function Repair-Printer {
    $r = New-RepairResult
    $svc = Get-Service -Name Spooler -ErrorAction SilentlyContinue
    if (-not $svc -or [string]$svc.StartType -eq 'Disabled') { $r.Text = 'Printing is switched off on this PC (the Print Spooler service is disabled), so there is no queue to clear.'; return $r }
    $dir = $null
    foreach ($k in 'HKLM:\SYSTEM\CurrentControlSet\Control\Print\Printers', 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Print\Printers') { if (-not $dir) { $dir = [string](Get-RegValue $k 'DefaultSpoolDirectory') } }
    if (-not $dir -or -not (Test-Path -LiteralPath $dir)) { $dir = "$env:SystemRoot\System32\spool\PRINTERS" }
    $n = 0; $left = 0
    $stop = Stop-ServiceSet @('Spooler')
    try {
        if (-not $stop.Ok) { $r.Text = 'The print service is still stopping, so the queue was not touched. Restart the PC, then try again. Printing can be off until then.'; $r.Restart = $true; return $r }
        # Only waiting print jobs, nothing else in that folder
        foreach ($f in @(Get-ChildItem -LiteralPath $dir -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.spl', '.shd' })) {
            try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; if ($f.Extension -eq '.spl') { $n++ } } catch { $left++ }
        }
    } finally { Start-ServiceSet (@('Spooler') + @($stop.Start)) }
    $r.Ok = ($left -eq 0 -and [string](Get-Service -Name Spooler).Status -eq 'Running')
    $r.Text = if ($n -eq 0) { 'No print jobs were stuck. The print service was restarted.' } else { '{0} waiting print job(s) removed. Print them again.' -f $n }
    if (-not $r.Ok) { $r.Text = 'The queue is not fully empty. Restart the PC and the printer, then try again.' }
    return $r
}

# ---- Microsoft Store
function Repair-Store {
    $r = New-RepairResult
    if ($script:U.Other) { $r.Text = 'RigCare runs with another account here, so it would reset the wrong Store. Sign in to that account and run it there.'; return $r }
    if (@(Get-AppxPackage -Name Microsoft.WindowsStore -ErrorAction SilentlyContinue).Count -eq 0) { $r.Text = 'The Microsoft Store is not on this PC.'; return $r }
    Show-Progress 1 2 'Resetting the Store (an empty window opens for a moment)'
    $p = Start-Process -FilePath "$env:SystemRoot\System32\wsreset.exe" -PassThru
    $until = (Get-Date).AddMinutes(2)
    while ((Get-Date) -lt $until -and -not $p.HasExited) { Start-Sleep -Milliseconds 400; if (Test-JobStop) { break } }
    $r.Ok = $true
    $r.Text = if ($p.HasExited) { 'The Store cache is empty. Your installed apps are still there.' } else { 'Windows is still working on it. The Store opens by itself when it is done.' }
    return $r
}

# ---- winget
function Test-WingetRuns {
    $x = Invoke-Winget @('--version') $true
    return ($x.Code -is [int] -and $x.Code -eq 0 -and (@($x.Lines) -join '') -match 'v?\d+\.\d+')
}

function Repair-Winget {
    $r = New-RepairResult
    Show-Progress 1 3 'Checking winget'
    if (-not (Test-WingetRuns)) {
        Show-Progress 2 3 'Switching winget on'
        try { Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe -ErrorAction Stop } catch { Write-JobLog $_.Exception.Message }
        $env:Path = $env:Path + ';' + (Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps')
        Start-Sleep -Seconds 2
        if (-not (Test-WingetRuns)) {
            $r.Text = 'winget is not on this PC, or it is too old. Get "App Installer" from the Microsoft Store (it is free and made by Microsoft), then open RigCare again.'
            $r.Open = 'ms-windows-store://pdp/?ProductId=9NBLGGH4NNS1'
            return $r
        }
        $r.Rows += New-RepairRow 'ok' 'winget' 'Switched on for your account'
    } else { $r.Rows += New-RepairRow 'ok' 'winget' 'Works' }
    Show-Progress 3 3 'Updating its app list'
    $update = @('source', 'update', '--name', 'winget', '--disable-interactivity')
    # winget says "done" for the update even without internet, so one app is looked up as the real test
    $ask = @('show', '--id', '7zip.7zip', '--exact', '--source', 'winget', '--accept-source-agreements', '--disable-interactivity')
    $s = Invoke-Winget $update
    if ($s.Code -ne 'stopped') { $s = Invoke-Winget $ask $true }
    $own = @()
    if ($s.Code -is [int] -and $s.Code -ne 0) {
        # A reset also removes sources you added yourself, so with those it stays your choice.
        # (Never "reset --name": in many winget versions that removes the source for good.)
        $x = Invoke-Winget @('source', 'export', '--disable-interactivity') $true
        $own = @($x.Lines | ForEach-Object { try { [string]($_ | ConvertFrom-Json).Name } catch {} } | Where-Object { $_ -and $_ -notin 'winget', 'msstore', 'winget-font' })
        if ($own.Count -eq 0 -and -not (Test-JobStop)) {
            $s = Invoke-Winget @('source', 'reset', '--force', '--disable-interactivity')
            if ($s.Code -ne 'stopped') { $s = Invoke-Winget $update }
            if ($s.Code -ne 'stopped') { $s = Invoke-Winget $ask $true }
        }
    }
    if ($s.Code -eq 'stopped' -or (Test-JobStop)) { $r.Text = 'It was stopped. Run it again to finish.'; return $r }
    $r.Ok = ($s.Code -eq 0)
    $r.Rows += New-RepairRow $(if ($r.Ok) { 'ok' } else { 'bad' }) 'App list' $(if ($r.Ok) { 'Up to date' } else { Get-WingetText $s.Code })
    $r.Text = if ($r.Ok) { 'You can install apps now.' }
              elseif ($own.Count -gt 0) { 'winget runs, but its app list did not load. Check the internet and try again. You have your own winget sources ({0}), so RigCare did not reset the list. To do that yourself, right-click Start, choose Terminal (Admin) or PowerShell (Admin), and type: winget source reset --force' -f ($own -join ', ') }
              else { 'winget runs, but its app list did not load. Check the internet and try again.' }
    return $r
}

# ---- Windows Update: its two cache folders are set aside, not deleted
function Repair-WindowsUpdate {
    $r = New-RepairResult
    if (-not [Environment]::Is64BitProcess -and [Environment]::Is64BitOperatingSystem) { throw 'this needs the 64-bit PowerShell' }
    # On a damaged PC the "restart needed" mark can stay for good: right after a restart it no longer counts
    $fresh = $false
    try { $fresh = ((Get-Date) - (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).LastBootUpTime).TotalMinutes -lt 30 } catch {}
    if ((Test-RestartNeeded) -and -not $fresh) { $r.Text = 'Windows still has an update to finish. Restart the PC first. If updates are still stuck then, run this again within 30 minutes.'; $r.Restart = $true; return $r }
    if (@(Get-Process -Name TiWorker -ErrorAction SilentlyContinue).Count -gt 0) { $r.Text = 'Windows is installing something right now. Wait a few minutes and try again. Nothing was changed.'; return $r }
    # A service another tool switched off would keep updates broken
    foreach ($s in @(@('wuauserv', 'Manual'), @('bits', 'Manual'), @('UsoSvc', 'Automatic'), @('cryptsvc', 'Automatic'))) {
        $x = Get-Service -Name $s[0] -ErrorAction SilentlyContinue
        if ($x -and [string]$x.StartType -eq 'Disabled') {
            try { Set-Service -Name $s[0] -StartupType $s[1] -ErrorAction Stop; $r.Rows += New-RepairRow 'ok' ('The service ' + $s[0] + ' was switched off') 'It is on again' }
            catch { $r.Rows += New-RepairRow 'bad' ('The service ' + $s[0] + ' is switched off') 'Windows did not let RigCare switch it on' }
        }
    }
    $stamp = (Get-Date).ToString('yyyyMMdd-HHmmss')
    $moved = @(); $err = ''
    Show-Progress 1 3 'Stopping Windows Update'
    $stop = Stop-ServiceSet @('UsoSvc', 'bits', 'wuauserv', 'cryptsvc')
    try {
        if (-not $stop.Ok) { $err = 'The service ' + $stop.Failed + ' did not stop, so nothing was changed. Restart the PC and run this first.'; $r.Restart = $true }
        else {
            Show-Progress 2 3 'Setting the old update files aside'
            foreach ($d in "$env:SystemRoot\SoftwareDistribution", "$env:SystemRoot\System32\catroot2") {
                if (-not (Test-Path -LiteralPath $d)) { continue }
                $ok = $false
                foreach ($try in 1..3) {
                    try { [IO.Directory]::Move($d, $d + '.rigcare-' + $stamp); $ok = $true; break }
                    catch { Start-Sleep -Seconds 2; [void](Stop-ServiceSet @('wuauserv', 'cryptsvc')) }
                }
                if ($ok) { $moved += $d; Write-JobLog ('Set aside: ' + $d) } else { $err = 'A file in ' + (Split-Path -Leaf $d) + ' is in use. Restart the PC and run this first.'; $r.Restart = $true; break }
            }
        }
    } finally { Start-ServiceSet (@('cryptsvc', 'bits', 'wuauserv', 'UsoSvc') + @($stop.Start)) }
    Show-Progress 3 3 'Done'
    foreach ($m in $moved) { $r.Rows += New-RepairRow 'ok' ((Split-Path -Leaf $m) + ' starts fresh') 'The old one is kept next to it. The Clean page can remove it after 10 days.' }
    foreach ($b in @(Get-UpdateBlocks)) { $r.Rows += New-RepairRow 'warn' ('A rule on this PC limits updates: ' + $b.Name) 'The Windows page can remove it: choose "Windows default".' }
    # Another tool can lock a service, or switch it off again right away
    $still = @('wuauserv', 'bits', 'UsoSvc', 'cryptsvc' | Where-Object { [string](Get-Service -Name $_ -ErrorAction SilentlyContinue).StartType -eq 'Disabled' })
    foreach ($n in $still) { foreach ($x in @($r.Rows | Where-Object { $_.Kind -eq 'ok' -and $_.Name -eq "The service $n was switched off" })) { $x.Kind = 'bad'; $x.Text = 'RigCare switched it on, but something switched it off again' } }
    if (-not $err -and $still.Count -gt 0) { $err = 'Still switched off: {0}, so updates can not work yet. Another tool keeps it off: switch updates on again in that tool, then run this once more.' -f ($still -join ', ') }
    $r.Ok = (-not $err)
    $r.Text = if ($err) { $err } else { 'Now open Windows Update and click "Check for updates". The update history starts empty; your installed updates stay.' }
    if ($r.Ok) { $r.Open = 'ms-settings:windowsupdate' }
    return $r
}

# ---- network
# What was set by hand on the connections: the reset clears it, so it is noted down first
function Get-HandNetwork {
    $out = @()
    foreach ($a in @(Get-NetAdapter -ErrorAction SilentlyContinue)) {
        $k = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\' + $a.InterfaceGuid
        if ((Get-RegValue $k 'EnableDHCP') -eq 0) {
            $ip = @(Get-RegValue $k 'IPAddress' | Where-Object { $_ -and $_ -ne '0.0.0.0' }) -join ', '
            if ($ip) { $out += [pscustomobject]@{ Name = $a.Name; What = 'address'; Value = ('{0}, mask {1}, gateway {2}' -f $ip, (@(Get-RegValue $k 'SubnetMask') -join ', '), (@(Get-RegValue $k 'DefaultGateway') -join ', ')) } }
        }
        foreach ($f in 'Tcpip', 'Tcpip6') {
            $dns = [string](Get-RegValue ("HKLM:\SYSTEM\CurrentControlSet\Services\$f\Parameters\Interfaces\" + $a.InterfaceGuid) 'NameServer')
            if ($dns) { $out += [pscustomobject]@{ Name = $a.Name; What = 'DNS'; Value = $dns } }
            elseif ($f -eq 'Tcpip') {
                # Set for one Wi-Fi network only: in use, but not what the router gave
                $use = @(try { (Get-DnsClientServerAddress -InterfaceIndex $a.ifIndex -AddressFamily IPv4 -ErrorAction Stop).ServerAddresses } catch {})
                $got = Split-Servers ([string](Get-RegValue $k 'DhcpNameServer'))
                if ($use.Count -gt 0 -and $got.Count -gt 0 -and (@($use | Sort-Object) -join ',') -ne (@($got | Sort-Object) -join ',')) { $out += [pscustomobject]@{ Name = $a.Name; What = 'DNS'; Value = ($use -join ', ') } }
            }
        }
    }
    return $out
}

function Repair-Network {
    $r = New-RepairResult
    $hand = @(Get-HandNetwork)
    $sys = "$env:SystemRoot\System32"
    # The full settings as text, for someone who has to set them again
    $file = Join-Path (Split-Path -Parent $script:StateFile) ('network-before-{0}.txt' -f (Get-Date).ToString('yyyyMMdd-HHmmss'))
    try {
        $t = @('Network settings before the RigCare network reset, ' + (Get-Date).ToString('g'), '')
        foreach ($h in $hand) { $t += '{0}: {1} set by hand = {2}' -f $h.Name, $h.What, $h.Value }
        $t += ''; $t += @(& "$sys\ipconfig.exe" /all 2>$null)
        [void][IO.Directory]::CreateDirectory((Split-Path -Parent $file))
        [IO.File]::WriteAllLines($file, [string[]]$t)
    } catch { $r.Text = 'The old settings could not be saved, so nothing was changed.'; return $r }
    Show-Progress 1 3 'Resetting the network parts of Windows'
    & "$sys\netsh.exe" winsock reset 2>$null | Out-Null; $c1 = $LASTEXITCODE
    Show-Progress 2 3 'Resetting the IP settings'
    & "$sys\netsh.exe" int ip reset 2>$null | Out-Null; $c2 = $LASTEXITCODE
    & "$sys\ipconfig.exe" /flushdns 2>$null | Out-Null
    Show-Progress 3 3 'Done'
    $r.Rows += New-RepairRow $(if ($c1 -eq 0) { 'ok' } else { 'bad' }) 'Winsock' $(if ($c1 -eq 0) { 'Reset' } else { 'Windows did not accept it' })
    $r.Rows += New-RepairRow $(if ($c2 -eq 0) { 'ok' } else { 'info' }) 'IP settings' $(if ($c2 -eq 0) { 'Reset' } else { 'Reset, and Windows skipped one protected item. That is common and fine.' })
    foreach ($h in $hand) { $r.Rows += New-RepairRow 'warn' ('{0} had its {1} set by hand' -f $h.Name, $h.What) ($h.Value + '. Set it again after the restart if you still need it.') }
    $r.Ok = ($c1 -eq 0); $r.Restart = $true
    $r.Text = 'Restart the PC to finish. Your old settings are written in ' + $file
    return $r
}

# ---- drives

# What Windows itself has noted about a drive. It watches every drive while it is used and
# writes down when a scan or a repair is needed.
function Get-VolumeState($Volume) {
    $n = @(); try { $n = @($Volume.CimInstanceProperties['OperationalStatus'].Value) } catch {}
    if ($n -contains 53263 -or $n -contains 53262) { return 'repair' }
    if ($n -contains 53261) { return 'scan' }
    return ''
}

# All the notes that can be read in seconds: damage found in the last 30 days, drives Windows
# wants to repair at the next start, and the health each drive reports about itself
function Get-DriveNotes {
    $r = [pscustomobject]@{ Scan = @(); Dirty = @(); Rows = @(); Bad = $false }
    $from = (Get-Date).AddDays(-30)
    foreach ($p in 'Ntfs', 'Microsoft-Windows-Ntfs') {
        try {
            foreach ($e in @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = $p; Id = 55; StartTime = $from } -MaxEvents 50 -ErrorAction Stop)) {
                foreach ($x in @($e.Properties)) { if ([string]$x.Value -match '^([A-Za-z]):') { $r.Scan += $Matches[1].ToUpper(); break } }
            }
        } catch {}
    }
    try { foreach ($v in @(Get-CimInstance Win32_Volume -Filter 'DriveType=3' -ErrorAction Stop)) { if ($v.DirtyBitSet -and $v.DriveLetter) { $r.Dirty += ([string]$v.DriveLetter).Substring(0, 1) } } } catch {}
    foreach ($d in @(Get-PhysicalDisk -ErrorAction SilentlyContinue | Sort-Object { [string]$_.DeviceId })) {
        $h = [string]$d.HealthStatus; $c = $null
        try { $c = $d | Get-StorageReliabilityCounter -ErrorAction Stop } catch {}
        # Only NVMe drives have one rule for this number, older ones count it in their own ways
        $wear = if ($c -and $null -ne $c.Wear -and [string]$d.BusType -eq 'NVMe') { [int]$c.Wear } else { 0 }
        $t = @(); if ($wear -gt 0) { $t += "$wear% of its life used" }; if ($c -and [int]$c.Temperature -gt 0) { $t += "$([int]$c.Temperature) C" }
        $t = if ($t.Count) { ' (' + ($t -join ', ') + ')' } else { '' }
        $n = ([string]$d.FriendlyName).Trim()
        if ($h -eq 'Healthy' -and $wear -ge 80) { $r.Rows += New-RepairRow 'warn' $n ('Works, but it is near the end of its life' + $t + '. Back up your files and plan a new one.') }
        elseif ($h -eq 'Healthy') { $r.Rows += New-RepairRow 'ok' $n ('Healthy' + $t) }
        elseif ($h -in 'Warning', 'Unhealthy') { $r.Bad = $true; $r.Rows += New-RepairRow 'bad' $n 'It reports a problem. Back up your files from it now.' }
        else { $r.Rows += New-RepairRow 'info' $n 'It does not report its health' }
    }
    # 7: a place that cannot be read. 52: the drive says it will fail
    try {
        $e = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'disk'; Id = 7, 52; StartTime = $from } -MaxEvents 200 -ErrorAction Stop)
        if ($e.Count) {
            $r.Bad = $true; $m = [regex]::Match([string]@($e[0].Properties)[0].Value, 'Harddisk(\d+)')
            $r.Rows += New-RepairRow 'bad' 'Bad places on a drive' ('Windows noted them {0} times in the last 30 days, the last time on {1}{2}. Back up your files from it now.' -f $e.Count, (Get-DateText $e[0].TimeCreated), $(if ($m.Success) { ' (Disk ' + $m.Groups[1].Value + ' in Disk Management)' } else { '' }))
        }
    } catch {}
    return $r
}

# Reads the whole file system of a drive while Windows keeps running. /perf makes chkdsk
# use what the PC has, which is a lot faster. What it found is read from the drive's own
# state after it, because its text is in the language of Windows.
function Invoke-DriveScan([string]$Letter, [string]$Label) {
    $run = Invoke-ToolRun "$env:SystemRoot\System32\chkdsk.exe" ('{0}: /scan /perf' -f $Letter) $Label
    if (Test-JobStop) { return [pscustomobject]@{ State = 'stopped'; Text = '' } }
    $s = ''; try { $s = Get-VolumeState @(Get-Volume -DriveLetter $Letter -ErrorAction Stop)[0] } catch {}
    $words = @(Get-ToolLastWords ([string]$run.Text)) -join ' '
    $state = if ($s -eq 'repair') { 'repair' } elseif ($null -eq $run.Code) { 'odd' } elseif ([int]$run.Code -eq 0) { 'ok' } elseif ([int]$run.Code -in 1, 2 -and -not $s) { 'fixed' } else { 'odd' }
    return [pscustomobject]@{ State = $state; Text = $(if ($words) { 'Windows says: ' + $words } else { 'Windows could not check it now (answer {0})' -f $run.Code }) }
}

# Without $Full only what Windows noted is read, and only a drive with a note is scanned
function Repair-Disk([bool]$Full = $false) {
    $r = New-RepairResult
    $vols = @(Get-Volume -ErrorAction Stop | Where-Object { $_.DriveLetter -and [string]$_.DriveType -eq 'Fixed' -and [string]$_.FileSystem -eq 'NTFS' } | Sort-Object DriveLetter)
    if ($vols.Count -eq 0) { $r.Text = 'No drive on this PC can be checked this way.'; return $r }
    Show-Progress 0 1 'Asking Windows what it noted about your drives'
    $note = Get-DriveNotes
    $scan = @($vols | Where-Object { $Full -or $note.Scan -contains [string]$_.DriveLetter -or (Get-VolumeState $_) -eq 'scan' } | ForEach-Object { [string]$_.DriveLetter })
    $i = 0; $need = @(); $odd = 0
    foreach ($v in $vols) {
        if (Test-JobStop) { $r.Text = 'Stopped. '; break }
        $l = [string]$v.DriveLetter; $n = 'Drive {0}:' -f $l
        if ($note.Dirty -contains $l -or (-not $Full -and (Get-VolumeState $v) -eq 'repair')) { $need += $l; $r.Rows += New-RepairRow 'warn' $n 'It has errors Windows can repair'; continue }
        if ($scan -notcontains $l) { $r.Rows += New-RepairRow 'ok' $n 'Windows noted no errors'; continue }
        $i++
        $x = Invoke-DriveScan $l $(if ($scan.Count -gt 1) { 'Scanning drive {0}: ({1} of {2})' -f $l, $i, $scan.Count } else { 'Scanning drive {0}:' -f $l })
        switch ($x.State) {
            'ok' { $r.Rows += New-RepairRow 'ok' $n 'Scanned, no errors' }
            'fixed' { $r.Rows += New-RepairRow 'ok' $n 'Scanned, small errors were found and fixed' }
            'repair' { $need += $l; $r.Rows += New-RepairRow 'warn' $n 'It has errors Windows can repair' }
            'stopped' { $r.Rows += New-RepairRow 'info' $n 'Not scanned to the end' }
            default { $odd++; $r.Rows += New-RepairRow 'warn' $n $x.Text }
        }
    }
    foreach ($v in @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and [string]$_.DriveType -in 'Fixed', 'Removable' -and ([string]$_.FileSystem -ne 'NTFS' -or [string]$_.DriveType -eq 'Removable') -and ($_.Size -gt 0 -or [string]$_.DriveType -eq 'Fixed') } | Sort-Object DriveLetter)) {
        $r.Rows += New-RepairRow 'info' ('Drive {0}:' -f $v.DriveLetter) ('Not checked ({0})' -f $(if ([string]$v.FileSystem -eq 'NTFS') { 'USB stick or memory card' } elseif ([string]$v.FileSystem) { [string]$v.FileSystem } else { 'locked or not known' }))
    }
    $r.Rows += $note.Rows
    Show-Progress 1 1 'Done'
    $r.Ok = ($need.Count -eq 0 -and -not $note.Bad)
    if ($need.Count -gt 0) { $r.Text += 'Back up your important files first. Then open This PC, right-click the drive, choose Properties > Tools > Check, and let Windows repair it.' }
    elseif ($note.Bad) { $r.Text += 'A drive reports a problem of its own. That cannot be repaired: copy your files to another drive and replace it.' }
    elseif ($odd -gt 0) { $r.Text += 'Try again after a restart for the drives that could not be checked.' }
    elseif (-not $r.Text) { $r.Text = $(if ($Full) { 'The file system of the scanned drives is fine.' } else { 'Windows watches your drives all the time and has nothing to report. Files still damaged? Run it again with "Full scan".' }) }
    return $r
}

# ---- memory test, recovery, BIOS
function Get-MemoryResult {
    try {
        $e = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-MemoryDiagnostics-Results'; Id = 1101, 1201, 1102, 1202, 1103, 1104 } -MaxEvents 1 -ErrorAction Stop)[0]
        $k = if ($e.Id -in 1101, 1201) { 'ok' } elseif ($e.Id -in 1102, 1202) { 'bad' } else { 'info' }
        $t = if ($k -eq 'ok') { 'No errors found' } elseif ($k -eq 'bad') { 'The RAM has errors. Turn off XMP / EXPO in the BIOS and test again. If it still fails, a RAM stick is bad.' } else { 'The test was not finished' }
        return (New-RepairRow $k ('Last test, ' + (Get-DateText $e.TimeCreated)) $t)
    } catch { return $null }
}

function Repair-Memory {
    $r = New-RepairResult
    $last = Get-MemoryResult
    if ($last) { $r.Rows += $last }
    try { Start-Process -FilePath "$env:SystemRoot\System32\mdsched.exe" -ErrorAction Stop; $r.Ok = $true } catch { $r.Text = 'Windows could not open the memory test.'; return $r }
    $r.Text = 'The Windows memory test is open. Save your work, then choose "Restart now". The test takes about 20 minutes. Open this again afterwards to see the result.'
    return $r
}

function Repair-Recovery {
    $r = New-RepairResult
    if ((Invoke-Shutdown @('/r', '/o', '/t', '30', '/c', 'RigCare: restarting into the recovery screen. Save your work.')) -eq 0) { $r.Ok = $true; $r.Count = 'restart'; $r.Text = 'The blue recovery screen opens after the restart. Choose Continue there to start Windows as usual.' }
    else { $r.Text = 'Windows did not start it. Open Settings > System > Recovery and choose "Restart now" next to Advanced startup.'; $r.Open = 'ms-settings:recovery' }
    return $r
}

function Repair-Bios {
    $r = New-RepairResult
    $a = @('/r', '/fw', '/t', '30', '/c', 'RigCare: restarting into the BIOS. Save your work.')
    $code = Invoke-Shutdown $a
    # On some PCs the first try only prepares it, and the second one works
    if ($code -ne 0) { $code = Invoke-Shutdown $a }
    if ($code -eq 0) { $r.Ok = $true; $r.Count = 'bios'; $r.Text = 'The BIOS opens after the restart. Leave it without saving to change nothing.' }
    else { $r.Text = 'This PC cannot open the BIOS from Windows. Restart and press Del or F2 again and again while it starts.' }
    return $r
}
