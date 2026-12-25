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
            [void](Stop-AppProcs $get)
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
        $route = @(Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | Where-Object { $up.ContainsKey([int]$_.ifIndex) } |
                   Sort-Object { [int]$_.RouteMetric + [int]$_.InterfaceMetric })[0]
        if (-not $route) {
            # No IPv4 internet route: some networks use only IPv6
            $route = @(Get-NetRoute -DestinationPrefix '::/0' -ErrorAction SilentlyContinue | Where-Object { $up.ContainsKey([int]$_.ifIndex) } |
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

# Test servers that stand in these cities and nowhere else. 1.1.1.1 and 8.8.8.8 are no good for
# this: they answer from the city closest to you, so the ping looks great even when the servers
# of your games are far away. The first city that answers is the one the verdict is about.
$script:NetPlaces = @(
    [pscustomobject]@{ City = 'Frankfurt'; Server = 'fra-de-ping.vultr.com'; Spare = $false }
    [pscustomobject]@{ City = 'Amsterdam'; Server = 'ams-nl-ping.vultr.com'; Spare = $false }
    [pscustomobject]@{ City = 'Paris'; Server = 'par-fr-ping.vultr.com'; Spare = $false }
    [pscustomobject]@{ City = 'London'; Server = 'lon-gb-ping.vultr.com'; Spare = $false }
    [pscustomobject]@{ City = 'Madrid'; Server = 'mad-es-ping.vultr.com'; Spare = $false }
    # Other companies, for when none of the ones above answers
    [pscustomobject]@{ City = 'Nuremberg'; Server = 'nbg1-speed.hetzner.com'; Spare = $true }
    [pscustomobject]@{ City = 'northern France'; Server = 'proof.ovh.net'; Spare = $true }
)

# The addresses of these servers, all asked at the same time: a table from name to address
function Get-Addresses([string[]]$Names, [bool]$V6 = $false) {
    $want = if ($V6) { [Net.Sockets.AddressFamily]::InterNetworkV6 } else { [Net.Sockets.AddressFamily]::InterNetwork }
    $ask = @{}; $out = @{}
    foreach ($n in $Names) { try { $ask[$n] = [Net.Dns]::GetHostAddressesAsync($n) } catch {} }
    try { [void][Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($ask.Values), 5000) } catch {}
    foreach ($n in $ask.Keys) {
        if ($ask[$n].Status -ne 'RanToCompletion') { continue }
        $ip = @($ask[$n].Result | Where-Object { $_.AddressFamily -eq $want })[0]
        if ($ip) { $out[$n] = [string]$ip }
    }
    return $out
}

# Only the ones that can really be these servers. The sign-in page of a hotel answers every name with
# its own address, and some VPN apps with a made-up one: a ping to that says nothing about Europe.
function Select-RealAddresses($Table) {
    $out = @{}
    foreach ($n in $Table.Keys) {
        $a = [string]$Table[$n]
        if ($a -match '^(0|10|127)\.|^169\.254\.|^192\.168\.|^172\.(1[6-9]|2\d|3[01])\.|^100\.(6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.|^198\.1[89]\.|^::1$|^f[cd]|^fe[89ab]') { continue }
        if (@($Table.Values | Where-Object { $_ -eq $a }).Count -gt 1) { continue }
        $out[$n] = $a
    }
    return $out
}

# $Count pings to every address, all addresses at the same time: a table from address to its numbers
function Get-PingRounds([string[]]$Addresses, [int]$Count, [string]$Label) {
    $all = @(foreach ($a in @($Addresses | Where-Object { $_ } | Select-Object -Unique)) { [pscustomobject]@{ To = $a; Ping = (New-Object Net.NetworkInformation.Ping); Task = $null; Lost = 0; Times = (New-Object System.Collections.Generic.List[double]) } })
    $out = @{}
    if ($all.Count -eq 0) { return $out }
    for ($i = 1; $i -le $Count; $i++) {
        Show-Progress $i $Count $Label
        # No answer at all to 4 tries: do not ask that one again, the rest counts as lost
        $ask = @($all | Where-Object { $i -le 4 -or $_.Times.Count -gt 0 })
        if ($ask.Count -eq 0) { break }
        foreach ($p in $ask) { try { $p.Task = $p.Ping.SendPingAsync($p.To, 1000) } catch { $p.Task = $null } }
        try { [void][Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($ask | ForEach-Object { $_.Task } | Where-Object { $_ }), 2500) } catch {}
        foreach ($p in $ask) {
            $r = if ($p.Task -and $p.Task.Status -eq 'RanToCompletion') { $p.Task.Result } else { $null }
            if ($r -and $r.Status -eq [Net.NetworkInformation.IPStatus]::Success) { $p.Times.Add([double]$r.RoundtripTime) }
            elseif ($p.Task -and -not $p.Task.IsCompleted) { $p.Ping = New-Object Net.NetworkInformation.Ping }
        }
        Start-Sleep -Milliseconds 150
    }
    foreach ($p in $all) { $out[$p.To] = Measure-Ping $p.Times.ToArray() ($Count - $p.Times.Count) $Count $p.To; try { $p.Ping.Dispose() } catch {} }
    return $out
}

# The whole test: the router, five cities in Europe, and what the numbers mean
function Invoke-NetTest {
    $link = Get-NetLink
    $rx0 = $null
    try { $rx0 = [double](Get-NetAdapterStatistics -Name $link.Adapter -ErrorAction Stop).ReceivedBytes } catch {}
    $t0 = Get-Date
    Show-Progress 0 20 'Finding the servers'
    $all = Get-Addresses @($script:NetPlaces | ForEach-Object { $_.Server }) $link.V6
    $ip = Select-RealAddresses $all
    $main = @($script:NetPlaces | Where-Object { -not $_.Spare }); $spare = @($script:NetPlaces | Where-Object { $_.Spare })
    $got = Get-PingRounds (@($link.Gateway) + @($main | ForEach-Object { $ip[$_.Server] })) 20 'Testing your router and Europe'
    $gw = if ($link.Gateway) { $got[$link.Gateway] } else { $null }
    $look = { param($List) foreach ($p in $List) { $s = if ($ip[$p.Server]) { $got[$ip[$p.Server]] } else { $null }; if ($s -and $s.Ok) { $s.City = $p.City; $s } } }
    $places = @(& $look $main)
    if ($places.Count -eq 0 -and $ip.Count -gt 0) {
        $got = Get-PingRounds @($spare | ForEach-Object { $ip[$_.Server] }) 15 'Testing other servers in Europe'
        $places = @(& $look $spare)
    }
    $net = if ($places.Count) { $places[0] } else { Measure-Ping @() 20 20 '' }
    # Nothing in Europe answered: does the internet work at all?
    $near = $null
    if (-not $net.Ok) {
        $hosts = if ($link.V6) { @('2606:4700:4700::1111', '2001:4860:4860::8888') } else { @('1.1.1.1', '8.8.8.8') }
        $near = @((Get-PingRounds $hosts 6 'Testing the internet').Values | Where-Object { $_.Ok } | Sort-Object Avg)[0]
    }
    $rate = 0.0
    try {
        $rx1 = [double](Get-NetAdapterStatistics -Name $link.Adapter -ErrorAction Stop).ReceivedBytes
        if ($null -ne $rx0) { $rate = [math]::Max(0.0, ($rx1 - $rx0) / [math]::Max(1.0, ((Get-Date) - $t0).TotalSeconds)) }
    } catch {}
    return [pscustomobject]@{ Link = $link; Gw = $gw; Net = $net; Places = @($places | Sort-Object Avg); Near = $near; Verdicts = (Get-NetVerdicts $link $gw $net $rate $near ($all.Count -gt 0) ($all.Count -gt 0 -and $ip.Count -eq 0)) }
}

function Measure-Ping([double[]]$Times, [int]$Lost, [int]$Count, [string]$Target) {
    $r = [pscustomobject]@{ Target = $Target; City = ''; Ok = $false; Avg = 0.0; Min = 0.0; Max = 0.0; Jitter = 0.0; Loss = 100.0 }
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
function Get-NetVerdicts($Link, $Gw, $Net, [double]$Rate, $Near = $null, [bool]$Names = $true, [bool]$Faked = $false) {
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
        if ($Net.Avg -le 50) { $v += , @('ok', 'Ping to Europe is good for online games.') }
        elseif ($Net.Avg -le 100) { $v += , @('info', 'Ping to Europe is OK. Fast shooters can feel a little delayed.') }
        else {
            $v += , @('warn', 'Ping to Europe is high: games on servers there will feel delayed.')
            $v += , @('hint', 'If you live far from Europe this is normal. Pick a server near you in the game.')
        }
        if ($Net.Jitter -gt 15) { $v += , @('warn', 'Ping jumps around a lot (jitter): this causes lag spikes and rubber-banding.') }
        if ($Net.Loss -gt 2) { $v += , @('warn', 'Packets are lost: this causes teleporting players and missed shots.') }
        elseif ($Net.Loss -gt 0) { $v += , @('info', 'A few packets were lost. Run the check again to see if it repeats.') }
        $netBad = $Net.Jitter -gt 15 -or $Net.Loss -gt 2
        if ($netBad -and $Gw -and $Gw.Ok -and -not $gwBad) {
            $v += , @('hint', 'The problem is after your router: your internet line or provider. Restart the')
            $v += , @('hint', 'router, and check if someone else is downloading or streaming.')
        }
    } elseif ($Faked) {
        $v += , @('warn', 'This network leads the test servers to another place: a sign-in page or a VPN app.')
        $v += , @('hint', 'Sign in to the network, or switch the VPN off, then test again.')
    } elseif ($Near -and -not $Names) {
        $v += , @('warn', 'The internet works, but names do not. That is a DNS problem.')
        $v += , @('hint', 'Flush the DNS, or pick another one.')
    } elseif ($Near) {
        $v += , @('info', ('The test servers in Europe did not answer. The internet works: the closest server answered in {0:N0} ms.' -f $Near.Avg))
        $v += , @('hint', 'Try again in a few minutes.')
    } else {
        $v += , @('warn', 'No test server answered. The internet may be down, or your network blocks ping.')
        $v += , @('hint', 'If games and sites work, it is only the ping that is blocked.')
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
        Say '   Sends small test messages (ping) to your router and to servers in five'
        Say '   European cities. Takes about 7 seconds. Nothing about you is sent.'
        Say ''
        $r = Invoke-NetTest
        $link = $r.Link; $gw = $r.Gw; $net = $r.Net
        $kind = switch ($link.Kind) { 'wifi' { 'Wi-Fi' } 'cable' { 'Cable (Ethernet)' } 'other' { 'Other (VPN or mobile)' } default { 'Not connected' } }
        Clear-ProgressLine

        Show-Screen 'INTERNET CHECK' $true
        $extra = ''
        if ($link.Kind -eq 'wifi' -and $null -ne $link.Signal) { $extra = '   signal {0} %' -f $link.Signal }
        if ($link.Kind -eq 'wifi' -and $link.Band) { $extra += ('   {0} GHz' -f $link.Band) }
        Show-Set 'Connection' ($kind + $extra)
        if ($link.Name) { Show-Set 'Adapter' $link.Name }
        if ($link.Mbps -gt 0) { Show-Set 'Link speed' ('{0} Mbps' -f [math]::Round($link.Mbps)) }
        Say ''
        foreach ($p in @(@($gw, 'To your router'), @($net, ('To ' + $net.City)))) {
            $s = $p[0]
            if (-not $s) { continue }
            if ($s.Ok) { Show-Set $p[1] ('{0} ms   jitter {1} ms   lost {2} %' -f [math]::Round($s.Avg), [math]::Round($s.Jitter), $s.Loss) }
            else { Show-Row $(if ($p[1] -eq 'To ') { 'To Europe' } else { $p[1] }) 'no answer' 'Yellow' 'Gray' 32 }
        }
        foreach ($s in @($r.Places | Where-Object { $_.City -ne $net.City })) { Show-Set ('To ' + $s.City) ('{0} ms' -f [math]::Round($s.Avg)) }
        Say ''
        foreach ($l in $r.Verdicts) {
            switch ($l[0]) {
                'ok' { Say-Parts '   OK  ' Green $l[1] Gray }
                'warn' { Say-Parts '   !   ' Yellow $l[1] White }
                'info' { Say-Parts '   i   ' Cyan $l[1] Gray }
                default { Say ('       ' + $l[1]) DarkGray }
            }
        }
        Say ''
        Say '   Everyone is tested against the same cities, so you can compare. In a game,' DarkGray
        Say '   your ping depends on the city its server is in.' DarkGray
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

# Visual C++ 2005 and 2008 live in WinSxS, not in System32. Windows 11 brings a part of them
# itself (msvcr80.dll, msvcr90.dll), so that part proves nothing: look for the package in the
# list of installed programs, then for a file only the package brings
function Test-VcSxs([string]$Year, [string]$Arch) {
    $keys = @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*')
    if (@(Get-ItemProperty -Path $keys -ErrorAction SilentlyContinue | Where-Object { $d = [string]$_.DisplayName
           # The 32-bit one of 2005 has no "x86" in its name
           $d -match ('Visual C\+\+ ' + $Year + ' ') -and $d -notmatch 'Express|Edition|Studio' -and $(if ($Arch -eq 'x64') { $d -match 'x64' } else { $d -notmatch 'x64|ia64' }) }).Count -gt 0) { return $true }
    $n = if ($Year -eq '2005') { '80' } else { '90' }
    $pre = if ($Arch -eq 'x64') { 'amd64_' } else { 'x86_' }
    foreach ($top in "$env:SystemRoot\WinSxS", "$env:SystemRoot\WinSxS\Fusion") {
        foreach ($d in @(Get-ChildItem -LiteralPath $top -Directory -Filter ($pre + ('microsoft.vc{0}.mfc_*' -f $n)) -ErrorAction SilentlyContinue)) {
            if (@(Get-ChildItem -LiteralPath $d.FullName -Recurse -File -Filter ('mfc{0}.dll' -f $n) -ErrorAction SilentlyContinue).Count -gt 0) { return $true }
        }
    }
    return $false
}

# One older Visual C++ version: which kinds (64-bit, 32-bit) are missing
function Get-OldVcMissing($Dirs, [string]$Year, [string[]]$Files) {
    $miss = @()
    foreach ($k in @(@('64-bit', $Dirs.X64, 'x64'), @('32-bit', $Dirs.X86, 'x86'))) {
        if (-not $k[1]) { continue }
        $ok = $true
        if ($Year -in '2008', '2005') { $ok = Test-VcSxs $Year $k[2] }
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
    foreach ($v in @(@($script:OldVc) + , @('2008') + , @('2005'))) {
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
        foreach ($v in @(@($script:OldVc) + , @('2008') + , @('2005'))) {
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
