# ---------------------------------------------------------- [3] speed tweaks --

$script:GuidRx = '[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}'
$script:HighPerf = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$script:Balanced = '381b4222-f694-41f0-9685-ff5bb260df2e'
$script:OwnPlan = '52696743-6172-4502-8e54-656d70000001'    # only on a PC without High performance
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
        $c += New-Check 'warn' ('{0} is almost full ({1} free).' -f $env:SystemDrive, (Format-Size ([double]$sys.FreeSpace))) 'Clean up this PC, and keep big games on another drive.'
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
    if ($g -in @($script:HighPerf, $script:OwnPlan, 'e9a42b02-d5df-448d-aa00-03f14749eb61')) { return $true }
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
    $def = Get-TweakDef $Id
    if ($def) { return (Test-TweakData $def) }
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
                   'You notice: a few more FPS on weaker PCs, if it was recording before.',
                   'Downside: Game Bar cannot record clips, and its screenshots may stop',
                   'too, until you undo it. NVIDIA, AMD and Medal clips still work.')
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
                   'Downside: Xbox achievements in PC games may stop unlocking. Feedback',
                   'Hub and Windows Insider builds may not work until you undo it.')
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
    $dgpu = @($Pc.Gpus | Where-Object { $_.Name -match 'GeForce|Quadro|RTX|Radeon RX|Radeon Pro|Arc(?:\(TM\))?\s+[AB]\d' })
    $weak = ($Pc.RamGB -gt 0 -and $Pc.RamGB -le 8) -or $dgpu.Count -eq 0
    $t = @()
    if (-not $Pc.Laptop -and -not ($Pc.Cpu -match 'X3D' -and $Pc.Cores -gt 8)) {
        # Not ticked by default: on most modern desktops Balanced games just as well
        $t += New-Tweak 'power' 'High performance power plan' 'steadier clocks, more heat and power at idle' 'already on' $false $false
    }
    $t += New-Tweak 'gamemode' 'Game Mode on' 'Windows gives the game priority' 'already on' $true $false
    $t += New-Tweak 'recording' 'Xbox background recording off' 'helps if Game Bar was recording in the background' 'already off' $true $false
    $t += New-Tweak 'mouse' 'Mouse acceleration off' 'same hand move = same aim, every time' 'already off' $true $false
    $t += New-Tweak 'sticky' 'Sticky Keys popup off' 'no popup when you spam Shift in a game' 'already off' $true $true
    if (Get-Service -Name DiagTrack -ErrorAction SilentlyContinue) {
        $t += New-Tweak 'telemetry' 'Windows telemetry service off' 'less background activity, not more FPS' 'already off' $false $false
    }
    if (@($Pc.Gpus | Where-Object { $_.Name -match 'RTX|GTX 1[06]\d\d|Radeon RX [5-9]\d{3}|Arc(?:\(TM\))?\s+[AB]\d' }).Count -gt 0) {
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
    $script:BackupDamaged = $false
    $f = Get-BackupFile
    if (-not (Test-SmallFile $f)) { return }
    # Not readable right now is not the same as empty: then nothing may be changed
    try { $text = Read-SmallFile $f } catch { throw 'the saved old settings could not be read, so nothing was changed. Try again in a moment' }
    $ok = $false
    try {
        if ($text.Trim([char[]]" `t`r`n`0")) {
            $parsed = $text | ConvertFrom-Json -ErrorAction Stop
            foreach ($e in $parsed) {
                if (-not $e.Key) { continue }
                if ([string]$e.Kind -eq 'reg') {
                    # Always the registry part of the person who is signed in now, whatever the
                    # file says, and the key is made from the path that will really be written
                    $e.Path = [string]$e.Path -replace '^(HKCU:|Registry::HKEY_USERS\\S-1-[\d-]+)(?=\\)', $script:U.Reg
                    $e.Key = 'reg|' + $e.Path + '|' + $e.Name
                    # The only such key RigCare makes is empty. One that names a program is never put back.
                    if ($e.Existed -and $e.Path -like '*\InprocServer32' -and [string]$e.Value) { continue }
                    # An update server goes back only as an empty one, whatever the file says. That holds updates
                    # back just like before, but no file can point Windows to a server (also not one on this PC)
                    if ($e.Existed -and [string]$e.Name -in 'WUServer', 'WUStatusServer') {
                        $e | Add-Member -NotePropertyName Type -NotePropertyValue 'String' -Force
                        $e | Add-Member -NotePropertyName Value -NotePropertyValue ' ' -Force
                    }
                }
                if (-not $script:Backup.ContainsKey([string]$e.Key)) { $script:Backup[[string]$e.Key] = $e }
            }
            $ok = $true
        }
    } catch {}
    if (-not $ok) {
        # Damaged (a power cut can do that). It is put aside, never deleted: some values can still be read from it
        $script:Backup = @{}
        try { [IO.File]::Move($f, ('{0}.damaged-{1:yyyy-MM-dd-HHmmss}' -f $f, (Get-Date))) }
        catch { throw 'the file with the saved old settings is damaged and could not be put aside, so nothing was changed' }
        $script:BackupDamaged = $true
    }
}

# The newest damaged file, once: the window says it one time
function Get-DamagedBackup {
    $f = Get-BackupFile
    $d = @(Get-ChildItem -LiteralPath (Split-Path -Parent $f) -Filter ((Split-Path -Leaf $f) + '.damaged-*') -File -ErrorAction SilentlyContinue | Sort-Object Name -Descending)[0]
    if (-not $d) { return '' }
    $s = Get-State
    if ([string]$s.DamagedTold -eq $d.Name) { return '' }
    $s.DamagedTold = $d.Name
    Save-State $s
    return $d.Name
}

# Says if it worked
function Write-Backup {
    try { Write-SmallFile (Get-BackupFile) (ConvertTo-Json -InputObject @($script:Backup.Values) -Depth 4); return $true }
    catch { return $false }
}

# Only the FIRST original is kept, so applying twice never loses the real old
# value. It is on disk before the change is made: if it cannot be saved, the
# change is not made.
function Save-Original([string]$Key, $Entry) {
    if ($script:Backup.ContainsKey($Key)) { return }
    $script:Backup[$Key] = $Entry
    if (-not (Write-Backup)) {
        $script:Backup.Remove($Key)
        throw 'the old setting could not be saved, so nothing was changed'
    }
}

# Saves something that is not a registry value as it is now
function Save-Special([string]$Key) {
    if ($script:Backup.ContainsKey($Key)) { return }
    $e = switch ($Key) {
        'power' { [pscustomobject]@{ Key = 'power'; Kind = 'power'; Guid = (Get-ActivePlan) } }
        'svc|DiagTrack' {
            $s = Get-Service -Name DiagTrack -ErrorAction Stop
            [pscustomobject]@{ Key = 'svc|DiagTrack'; Kind = 'svc'; Name = 'DiagTrack'; StartType = [string]$s.StartType; Running = ([string]$s.Status -eq 'Running') }
        }
        'hiber' {
            $k = 'HKLM:\SYSTEM\CurrentControlSet\Control\Power'
            [pscustomobject]@{ Key = 'hiber'; Kind = 'hiber'; On = (Test-Hibernation); Type = (Get-RegValue $k 'HiberFileType'); Size = (Get-RegValue $k 'HiberFileSizePercent') }
        }
        'domode' { [pscustomobject]@{ Key = 'domode'; Kind = 'domode'; Mode = [string](Get-DODownloadMode -ErrorAction Stop) } }
    }
    Save-Original $Key $e
}

# Saves one registry value as it is now (or that it was not there)
function Save-RegValue([string]$Path, [string]$Name) {
    $key = "reg|$Path|$Name"
    if ($script:Backup.ContainsKey($key)) { return }
    $existed = $false; $old = $null; $kind = $null
    $vn = if ($Name -eq '(default)') { '' } else { $Name }
    if (Test-Path -LiteralPath $Path) {
        # Not readable means not known: then it is not changed either
        $item = Get-Item -LiteralPath $Path -ErrorAction Stop
        if ($item.GetValueNames() -contains $vn) {
            $existed = $true
            $old = $item.GetValue($vn, $null, 'DoNotExpandEnvironmentNames')
            $kind = [string]$item.GetValueKind($vn)
            if ($old -is [byte[]]) { $old = [Convert]::ToBase64String($old) }
        }
    }
    if ($Path -like '*\InprocServer32' -and [string]$old) { throw 'another program has put its own file there, so RigCare leaves it alone' }
    Save-Original $key ([pscustomobject]@{ Key = $key; Kind = 'reg'; Path = $Path; Name = $Name; Existed = $existed; Type = $kind; Value = $old })
}

function Set-Reg([string]$Path, [string]$Name, $Value, [string]$Type) {
    Save-RegValue $Path $Name
    Write-Reg $Path $Name $Value $Type
}

# The key itself is never replaced ("New-Item -Force" on a key that is there would empty it).
# '(default)' is the key's own unnamed value.
function Write-Reg([string]$Path, [string]$Name, $Value, [string]$Type) {
    if (-not (Test-Path -LiteralPath $Path)) { [void](New-Item -Path $Path -Force -ErrorAction Stop) }
    if ($Name -eq '(default)') { Set-Item -LiteralPath $Path -Value ([string]$Value) -ErrorAction Stop; return }
    [void](New-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -PropertyType $Type -Force -ErrorAction Stop)
}

function Remove-Reg([string]$Path, [string]$Name) {
    if ($Name -eq '(default)') {
        # PowerShell cannot take away an empty unnamed value, .NET can
        if (Test-Path -LiteralPath $Path) {
            $k = (Get-Item -LiteralPath $Path -ErrorAction Stop).OpenSubKey('', $true)
            try { $k.DeleteValue('', $false) } finally { $k.Close() }
        }
    } elseif ($null -ne (Get-RegValue $Path $Name)) { Remove-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction Stop }
    # The classic right-click menu works by its keys being there at all, so those
    # (and only those) are removed too
    if ($Name -eq '(default)' -and $Path.EndsWith('\InprocServer32')) {
        $key = Split-Path -Parent $Path
        foreach ($k in $script:ClassicKeys) { if ($key.EndsWith($k) -and (Test-Path -LiteralPath $key)) { Remove-Item -LiteralPath $key -Recurse -Force -ErrorAction Stop } }
    }
}

# "Optimizations for windowed games" lives in one text value shared with other
# Windows graphics settings ("Key=Value;Key=Value;"). Read it as a list so a
# change keeps every other setting in it (Auto HDR, VRR...).
function ConvertTo-DxMap([string]$Text) {
    $map = [ordered]@{}
    foreach ($part in ($Text -split ';')) {
        $kv = $part.Split([char[]]@('='), 2)
        if ($kv.Count -eq 2 -and $kv[0].Trim()) { $map[$kv[0].Trim()] = $kv[1].Trim() }
    }
    return $map
}

function Join-DxMap($Map) {
    if ($Map.Count -eq 0) { return '' }
    return (@($Map.Keys | ForEach-Object { $_ + '=' + $Map[$_] }) -join ';') + ';'
}

function Get-DxSettings {
    return (ConvertTo-DxMap ([string](Get-RegValue "$($script:U.Reg)\Software\Microsoft\DirectX\UserGpuPreferences" 'DirectXUserGlobalSettings')))
}

function Set-DxSetting([string]$Name, [string]$Value) {
    $map = Get-DxSettings
    $map[$Name] = $Value
    $text = Join-DxMap $map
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
            Save-Special 'power'
            & powercfg.exe /setactive $script:HighPerf 2>$null | Out-Null
            if ((Get-ActivePlan) -ne $script:HighPerf) {
                # High performance is not on this PC: a copy made from Windows' defaults, always
                # with the same id, so it can be removed again and there is never a second one
                & powercfg.exe /duplicatescheme $script:HighPerf $script:OwnPlan 2>$null | Out-Null
                & powercfg.exe /setactive $script:OwnPlan 2>$null | Out-Null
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
            Save-Special 'svc|DiagTrack'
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
        default { $def = Get-TweakDef $Tweak.Id; if ($def) { Set-TweakData $def } }
    }
}

# RigCare's own power plan goes again, once another one is in use
function Remove-OwnPlan {
    if ((Get-ActivePlan) -ne $script:OwnPlan) { & powercfg.exe /delete $script:OwnPlan 2>$null | Out-Null }
}

function Restore-Plan([string]$Guid) {
    $list = (& powercfg.exe /list 2>$null) -join ' '
    # Your old plan was removed since (its tool was uninstalled): Windows' own plan instead
    if ($list -match $script:GuidRx -and $list -notlike "*$Guid*") {
        if ($list -notlike "*$($script:Balanced)*") { return $true }
        $Guid = $script:Balanced
    }
    & powercfg.exe /setactive $Guid 2>$null | Out-Null
    if ((Get-ActivePlan) -ne $Guid) { return $false }
    Remove-OwnPlan
    return $true
}

# These two values hold several settings at once. Only RigCare's own part goes
# back: what you changed in the others since then stays. Says if it did that.
function Restore-SharedValue($e) {
    $now = Get-RegValue $e.Path $e.Name
    if ($null -eq $now) { return $false }
    if ($e.Name -eq 'DirectXUserGlobalSettings') {
        $k = 'SwapEffectUpgradeEnable'
        $map = ConvertTo-DxMap ([string]$now)
        $old = ConvertTo-DxMap $(if ($e.Existed) { [string]$e.Value } else { '' })
        if ($old.Contains($k)) { $map[$k] = $old[$k] } elseif ($map.Contains($k)) { $map.Remove($k) }
        $text = Join-DxMap $map
        if ($map.Count -eq 0 -and -not $e.Existed) { Remove-Reg $e.Path $e.Name }
        elseif ($text -eq (Join-DxMap $old)) { Write-Reg $e.Path $e.Name ([string]$e.Value) 'String' }
        else { Write-Reg $e.Path $e.Name $text 'String' }
        return $true
    }
    if ($e.Name -eq 'Flags' -and $e.Path -like '*\Control Panel\Accessibility\*') {
        $n = 0; $o = 4
        if (-not [int]::TryParse([string]$now, [ref]$n)) { return $false }
        if ($e.Existed -and -not [int]::TryParse([string]$e.Value, [ref]$o)) { return $false }
        $new = [string](($n -band (-bnot 4)) -bor ($o -band 4))
        $std = @($script:AccessKeys | Where-Object { $e.Path.EndsWith('\' + $_[0]) } | ForEach-Object { $_[1] })[0]
        if (-not $e.Existed -and $new -eq $std) { Remove-Reg $e.Path $e.Name } else { Write-Reg $e.Path $e.Name $new 'String' }
        return $true
    }
    return $false
}

# Puts one saved value back. Says if it worked. Only values RigCare's own
# tweaks can write are accepted (Test-KnownEntry).
function Restore-Entry($e) {
    if (-not (Test-KnownEntry $e)) { return $false }
    try {
        switch ([string]$e.Kind) {
            'reg' {
                if (Restore-SharedValue $e) { return $true }
                if ($e.Existed) {
                    # Already right: Windows guards a few values, and then even writing the same one fails
                    $now = Get-RegValue $e.Path $e.Name
                    if ($null -ne $now -and [string]$e.Type -in 'String', 'DWord' -and [string]$now -ceq [string]$e.Value) { return $true }
                    $v = $e.Value
                    if ($e.Type -eq 'Binary') { $v = [Convert]::FromBase64String([string]$v) }
                    elseif ($e.Type -eq 'MultiString') { $v = [string[]]@($v) }
                    Write-Reg $e.Path $e.Name $v ([string]$e.Type)
                } else { Remove-Reg $e.Path $e.Name }
            }
            'power' { if ($e.Guid) { return (Restore-Plan ([string]$e.Guid)) } }
            'svc' {
                Set-Service -Name $e.Name -StartupType $e.StartType -ErrorAction Stop
                if ($e.Running) { Start-Service -Name $e.Name -ErrorAction SilentlyContinue }
            }
            'pagefile' {
                $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
                Set-CimInstance -InputObject $cs -Property @{ AutomaticManagedPagefile = [bool]$e.Auto } -ErrorAction Stop
            }
            'hiber' { return (Restore-Hibernation $e) }
            'domode' { Set-DODownloadMode -DownloadMode ([string]$e.Mode) -ErrorAction Stop; return ([string](Get-DODownloadMode) -eq [string]$e.Mode) }
        }
        return $true
    } catch { return $false }
}

# Puts every saved value back. A value that could not be put back stays in the
# backup, so it can be tried again later. Returns how many are left.
function Invoke-Revert {
    Read-Backup
    if ($script:BackupDamaged) { throw 'the file with the saved old settings is damaged, so nothing was put back. It is kept in the folder with RigCare''s saved data' }
    foreach ($e in @($script:Backup.Values)) {
        if ($e.Kind -eq 'tweak') { continue }
        if (Restore-Entry $e) { $script:Backup.Remove([string]$e.Key) }
    }
    # A tweak whose values are all back is not "changed by RigCare" any more, also when another one is left
    foreach ($e in @($script:Backup.Values | Where-Object { $_.Kind -eq 'tweak' })) {
        if (-not (Test-TweakSaved ([string]$e.Key).Substring(6))) { $script:Backup.Remove([string]$e.Key) }
    }
    Update-MouseNow
    $left = @($script:Backup.Values | Where-Object { $_.Kind -ne 'tweak' }).Count
    if ($left -eq 0) {
        $script:Backup = @{}
        # Empty first: if it cannot be deleted, it does not offer the old values a second time
        [void](Write-Backup)
        try { Remove-Item -LiteralPath (Get-BackupFile) -Force -ErrorAction Stop } catch {}
    } else { [void](Write-Backup) }
    return $left
}

function Get-AppliedNames {
    $names = @($script:Backup.Values | Where-Object { $_.Kind -eq 'tweak' } | ForEach-Object { $_.Name })
    # Values saved by a tweak that did not fully apply have no name: still say they are there
    if ($names.Count -eq 0 -and $script:Backup.Count -gt 0) {
        $names = @('{0} setting(s) that were changed back to the Windows default' -f $script:Backup.Count)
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
    $lost = Get-DamagedBackup
    if ($lost) { $msg = "The saved old settings were damaged (a power cut can do that).`n   Revert cannot put back what was changed before that. The file is kept as`n   " + $lost }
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
                $left = Invoke-Revert
                $s = Get-State; $s.LastTweaks = ''; Save-State $s
                if ($left -gt 0) { Show-Box 'ALMOST DONE' ('{0} setting(s) could not be put back: try again.' -f $left) Yellow }
                else { Show-Box 'REVERTED' 'Everything is back to how it was.' Cyan }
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
        Say '   Telemetry off means less background activity, not more FPS. Xbox' DarkGray
        Say '   achievements in PC games may stop unlocking, and Feedback Hub and Windows' DarkGray
        Say '   Insider builds may not work until you Revert it.' DarkGray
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
        [void](Write-Backup)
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
