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
            Say-Note 'DLSS Frame Generation needs it (the HAGS tweak).'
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
            Say '   Laptops with two GPUs: in the Windows graphics settings you can set a'
            Say '   game to "High performance", so it runs on the stronger GPU.'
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
