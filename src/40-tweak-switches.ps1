# =============================================================================
#  The parts below are used by the RigCare window (the text version above uses
#  the same cleanup, tweak and check code).
# =============================================================================

# A line for the job log. In the window it goes to "Details", in text mode it is printed.
function Write-JobLog([string]$Text) { Say ('   ' + $Text) DarkGray }

# True when Stop was pressed. The current step is always finished first.
function Test-JobStop { return $false }

# ------------------------------------------------------- one switch per tweak --

# Tweaks made only of registry values, one per @{}. Each value in Reg is:
#   hive, key, name, type, value when ON, Windows' own value ($null = not there)
# Need: only on a PC that has it. Pol: a policy that wins over this setting.
# Keep: already on without RigCare, so it is not switched off here. Page: where
# to change it by hand if Windows does not let another program do it.
# Level: 'safe' = switch it freely, 'care' = it asks first and says the downside.
# Apply: now, explorer (Explorer restarts), signout, restart.
# Min / Max: Windows build range (22000 = Windows 11), 0 = no limit.

# -All: also the values that only another Windows version gets (to find what was saved there)
function Get-TweakReg($Def, [switch]$All) {
    foreach ($r in @($Def.Reg)) {
        # A 7th part means: only on Windows 10, or only where Windows has this class (the second right-click menu)
        if ($All) { }
        elseif (@($r).Count -gt 6 -and $r[6] -eq 'win10') { if ([Environment]::OSVersion.Version.Build -ge 22000) { continue } }
        elseif (@($r).Count -gt 6 -and -not (Test-Path -LiteralPath ('HKLM:\' + ($r[1] -replace '\\InprocServer32$', '')))) { continue }
        # HKUD = the sign-in screen, before anyone is signed in
        $root = switch ($r[0]) { 'HKCU' { $script:U.Reg } 'HKUD' { 'Registry::HKEY_USERS\.DEFAULT' } default { 'HKLM:' } }
        $x = [pscustomobject]@{ Path = ($root + '\' + $r[1]); Name = $r[2]; Type = $r[3]; On = $r[4]; Off = $r[5] }
        if ($x.Type -eq 'Bit2') {
            # One bit of a number that is saved as text: the other bits stay as they are
            $n = [int64]0
            if (-not [int64]::TryParse([string](Get-RegValue $x.Path $x.Name), [ref]$n)) { $n = [int64]$r[5] }
            $x.Type = 'String'; $x.On = [string]($n -bor 2); $x.Off = [string]($n -band (-bnot [int64]2))
        }
        if ($x.Type -eq 'Upto') {
            # This number or a lower one is fine: a lower one is left as it is
            $x.Type = 'DWord'
            $n = Get-RegValue $x.Path $x.Name
            if ($null -ne $n -and [int64]$n -ge 0 -and [int64]$n -lt [int64]$x.On) { $x.On = [int]$n }
        }
        $x
    }
}

function Get-TweakDef([string]$Id) {
    foreach ($d in $script:TweakData) { if ($d.Id -eq $Id) { return $d } }
    return $null
}

function Test-TweakFits($Def) {
    $build = [Environment]::OSVersion.Version.Build
    if ([int]$Def.Min -gt 0 -and $build -lt [int]$Def.Min -and -not ($Def.Win10 -and $build -lt 22000)) { return $false }
    if ([int]$Def.Max -gt 0 -and $build -gt [int]$Def.Max) { return $false }
    # Came with a monthly update: Ubr is the number after the dot in 26200.9278
    if ([int]$Def.Ubr -gt 0 -and $build -le 26299 -and [int](Get-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'UBR') -lt [int]$Def.Ubr) { return $false }
    # An older way to do the same as another switch: only when that one is not there
    if ($Def.Unless -and (Test-TweakFits (Get-TweakDef $Def.Unless))) { return $false }
    if ($Def.Need -eq 'desktop' -and $script:IsLaptop) { return $false }
    if ($Def.Need -eq 'hiber' -and -not (Test-Hibernation)) { return $false }
    if ($Def.Need -eq 'pro' -and (Test-HomeEdition)) { return $false }
    if ($Def.Need -eq 'domode' -and -not (Get-Command Set-DODownloadMode -ErrorAction SilentlyContinue)) { return $false }
    return $true
}

# Same value? Numbers are compared as numbers, text as text.
function Test-SameValue($Now, $Want) {
    if ($null -eq $Want) { return ($null -eq $Now) }
    if ($null -eq $Now) { return $false }
    if ($Want -is [int]) { try { return ([int64]$Now -eq [int64]$Want) } catch { return $false } }
    return ([string]$Now -eq [string]$Want)
}

# Is a tweak of the list on right now? Every one of its values has to be right.
function Test-TweakData($Def) {
    if ($Def.Id -eq 'hibernation') { return (-not (Test-Hibernation)) }
    if ($Def.Id -eq 'sharing') { return ([string](Get-DODownloadMode -ErrorAction SilentlyContinue) -eq 'CdnOnly') }
    foreach ($r in @(Get-TweakReg $Def)) {
        $now = Get-RegValue $r.Path $r.Name
        # A value that is not there counts as Windows' default
        if ($null -eq $now -and $null -ne $r.Off) { $now = $r.Off }
        if (-not (Test-SameValue $now $r.On)) { return $false }
    }
    return $true
}

function Test-Hibernation {
    return ((Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled') -eq 1)
}

# Hibernation on again, with the same file size as before
function Restore-Hibernation($e) {
    if (-not $e.On) { & powercfg.exe /hibernate off 2>$null | Out-Null; return (-not (Test-Hibernation)) }
    & powercfg.exe /hibernate on 2>$null | Out-Null
    if ([string]$e.Type -eq '1') { & powercfg.exe /hibernate /size 0 2>$null | Out-Null; & powercfg.exe /hibernate /type reduced 2>$null | Out-Null }
    elseif ([string]$e.Size -match '^\d{2,3}$' -and [int]$e.Size -ge 40 -and [int]$e.Size -le 100) { & powercfg.exe /hibernate /size ([int]$e.Size) 2>$null | Out-Null }
    return (Test-Hibernation)
}

# The classic right-click menu is an empty key that hides the new menu. Undo
# removes that key again, and only if it is exactly one of these. Newer Windows
# 11 builds look for the second one.
$script:ClassicKeys = @('\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}', '\Software\Classes\CLSID\{51668040-5e31-4023-bbe3-149163bd80f1}')

function Set-TweakData($Def) {
    if ($Def.Id -eq 'hibernation') {
        Save-Special 'hiber'
        & powercfg.exe /hibernate off 2>$null | Out-Null
        return
    }
    if ($Def.Id -eq 'sharing') {
        Save-Special 'domode'
        Set-DODownloadMode -DownloadMode CdnOnly -ErrorAction Stop
        return
    }
    foreach ($r in @(Get-TweakReg $Def)) {
        if ($null -eq $r.On) {
            # ON means "this value is not there": save it, then take it away
            if ($null -ne (Get-RegValue $r.Path $r.Name)) { Save-RegValue $r.Path $r.Name; Remove-Reg $r.Path $r.Name }
        } else { Set-Reg $r.Path $r.Name $r.On $r.Type }
    }
}

# Which saved values belong to one tweak (also those saved by older versions)
function Get-TweakKeys([string]$Id) {
    $HK = $script:U.Reg
    $def = Get-TweakDef $Id
    if ($def) {
        if ($Id -eq 'hibernation') { return @('hiber') }
        if ($Id -eq 'sharing') { return @('domode') }
        return @(Get-TweakReg $def -All | ForEach-Object { "reg|$($_.Path)|$($_.Name)" })
    }
    switch ($Id) {
        'updates' { return @(@($script:UpdRules) + @($script:UpdOld) + @($script:UpdServer) | ForEach-Object { "reg|$($script:UpdKey + $_[0])|$($_[1])" }) }
        'power' { return @('power') }
        'pagefile' { return @('pagefile') }
        'telemetry' { return @('svc|DiagTrack') }
        'gamemode' { return @("reg|$HK\Software\Microsoft\GameBar|AutoGameModeEnabled", "reg|$HK\Software\Microsoft\GameBar|AllowAutoGameMode") }
        'recording' { return @("reg|$HK\System\GameConfigStore|GameDVR_Enabled", "reg|$HK\Software\Microsoft\Windows\CurrentVersion\GameDVR|AppCaptureEnabled",
                               "reg|$HK\Software\Microsoft\Windows\CurrentVersion\GameDVR|HistoricalCaptureEnabled") }
        'mouse' { return @(@('MouseSpeed', 'MouseThreshold1', 'MouseThreshold2') | ForEach-Object { "reg|$HK\Control Panel\Mouse|$_" }) }
        'sticky' { return @($script:AccessKeys | ForEach-Object { "reg|$HK\Control Panel\Accessibility\$($_[0])|Flags" }) }
        'hags' { return @('reg|HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers|HwSchMode') }
        'windowed' { return @("reg|$HK\Software\Microsoft\DirectX\UserGpuPreferences|DirectXUserGlobalSettings") }
        'animations' { return @("reg|$HK\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize|EnableTransparency",
                                "reg|$HK\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced|TaskbarAnimations",
                                "reg|$HK\Control Panel\Desktop\WindowMetrics|MinAnimate") }
    }
    return @()
}

# Everything RigCare's tweaks can ever write. Only these are put back from the
# saved file, so an edited file can never make RigCare (which runs as admin)
# write anything else.
function Test-KnownEntry($e) {
    if ($e.Kind -eq 'svc') { return ([string]$e.Name -eq 'DiagTrack' -and @('Automatic', 'Manual', 'Disabled', 'AutomaticDelayedStart') -contains [string]$e.StartType) }
    if ($e.Kind -eq 'power') { return ([string]$e.Guid -match ('^' + $script:GuidRx + '$')) }
    if ($e.Kind -eq 'domode') { return (@('CdnOnly', 'Lan', 'Internet') -contains [string]$e.Mode) }
    if ($e.Kind -ne 'reg') { return ($e.Kind -in 'pagefile', 'hiber') }
    if ($null -eq $script:KnownKeys) {
        $script:KnownKeys = @{}
        $ids = @('gamemode', 'recording', 'mouse', 'sticky', 'hags', 'windowed', 'animations', 'updates') + @($script:TweakData | ForEach-Object { $_.Id })
        foreach ($id in $ids) { foreach ($k in @(Get-TweakKeys $id)) { $script:KnownKeys[(Get-PlainKey $k)] = $true } }
    }
    return $script:KnownKeys.ContainsKey((Get-PlainKey ('reg|' + [string]$e.Path + '|' + [string]$e.Name)))
}

# HKCU:\X, Registry::HKEY_USERS\S-1-5-21...\X: the same setting, so the same plain key
function Get-PlainKey([string]$Key) {
    return ($Key -replace '^reg\|(HKCU:|Registry::HKEY_USERS\\S-1-[\d-]+)\\', 'user|').ToLowerInvariant()
}

# Puts one tweak back: your own old values when RigCare saved them, otherwise
# the values Windows has by default.
function Undo-Tweak([string]$Id) {
    Read-Backup
    foreach ($k in @(Get-TweakKeys $Id)) {
        if (-not $script:Backup.ContainsKey($k)) { continue }
        if (Restore-Entry $script:Backup[$k]) { $script:Backup.Remove($k) }
    }
    $script:Backup.Remove("tweak|$Id")
    [void](Write-Backup)
    if ($Id -eq 'mouse') { Update-MouseNow }
    # It was already on before RigCare: switching it off means Windows' default
    if (Test-Tweak $Id) { Set-TweakDefault $Id }
    return (-not (Test-Tweak $Id))
}

# Windows' own default of a tweak. The value it replaces is saved too, so
# "Put everything back" still knows how this PC was.
function Set-TweakDefault([string]$Id) {
    $HK = $script:U.Reg
    $def = Get-TweakDef $Id
    if ($def) {
        if ($Id -eq 'hibernation') { Save-Special 'hiber'; & powercfg.exe /hibernate on 2>$null | Out-Null; return }
        if ($Id -eq 'sharing') { Save-Special 'domode'; Set-DODownloadMode -DownloadMode Lan -ErrorAction Stop; return }
        foreach ($r in @(Get-TweakReg $def)) {
            if ($null -ne $r.Off) { Set-Reg $r.Path $r.Name $r.Off $r.Type }
            elseif ($null -ne (Get-RegValue $r.Path $r.Name)) { Save-RegValue $r.Path $r.Name; Remove-Reg $r.Path $r.Name }
        }
        return
    }
    switch ($Id) {
        'power' { Save-Special 'power'; [void](Restore-Plan $script:Balanced) }
        'gamemode' { Set-Reg "$HK\Software\Microsoft\GameBar" 'AutoGameModeEnabled' 0 'DWord' }
        'recording' {
            Set-Reg "$HK\System\GameConfigStore" 'GameDVR_Enabled' 1 'DWord'
            Set-Reg "$HK\Software\Microsoft\Windows\CurrentVersion\GameDVR" 'AppCaptureEnabled' 1 'DWord'
        }
        'mouse' {
            foreach ($p in @(@('MouseSpeed', '1'), @('MouseThreshold1', '6'), @('MouseThreshold2', '10'))) { Set-Reg "$HK\Control Panel\Mouse" $p[0] $p[1] 'String' }
            Update-MouseNow
        }
        'sticky' {
            # Only the shortcut comes back. The feature itself stays as you have it.
            foreach ($k in $script:AccessKeys) {
                $p = "$HK\Control Panel\Accessibility\$($k[0])"
                $f = 0
                if (-not [int]::TryParse([string](Get-RegValue $p 'Flags'), [ref]$f)) { $f = [int]$k[1] }
                Set-Reg $p 'Flags' ([string]($f -bor 4)) 'String'
            }
        }
        'telemetry' { Save-Special 'svc|DiagTrack'; Set-Service -Name DiagTrack -StartupType Automatic -ErrorAction Stop; Start-Service -Name DiagTrack -ErrorAction SilentlyContinue }
        'hags' { Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 1 'DWord' }
        'windowed' { Set-DxSetting 'SwapEffectUpgradeEnable' '0' }
        'animations' {
            Set-Reg "$HK\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" 'EnableTransparency' 1 'DWord'
            Set-Reg "$HK\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" 'TaskbarAnimations' 1 'DWord'
            Set-Reg "$HK\Control Panel\Desktop\WindowMetrics" 'MinAnimate' '1' 'String'
        }
    }
}

# What a tweak of the list changes, in plain registry words (for "Exactly what it changes")
function Get-TweakWhere([string]$Id) {
    $def = Get-TweakDef $Id
    if (-not $def) { return (Get-TweakChange $Id) }
    if ($Id -eq 'hibernation') { return 'powercfg /hibernate off' }
    if ($Id -eq 'sharing') { return 'Set-DODownloadMode CdnOnly  (Windows default: Lan)' }
    $l = foreach ($r in @(Get-TweakReg $def)) {
        $p = ($r.Path -replace '^Registry::HKEY_USERS\\S-1-[\d-]+', 'HKCU' -replace '^(HKCU|HKLM):', '$1')
        $off = if ($null -eq $r.Off) { 'not set' } else { $r.Off }
        $on = if ($null -eq $r.On) { 'not set' } elseif ([string]$r.On -eq '') { '(empty)' } else { $r.On }
        '{0}\{1} = {2}  (Windows default: {3})' -f $p, $r.Name, $on, $off
    }
    return (@($l) -join "`n")
}

# All tweaks for this PC, as rows for the window
function Get-TweakRows {
    # Home asked this a moment ago: that answer is used. Later it is asked again, because Windows
    # can have installed the driver of the graphics card since. (Not Get-Date: the clock can be repaired.)
    $pc = if ($script:PcSeen -and $script:PcSeenAge.Elapsed.TotalSeconds -lt 60) { $script:PcSeen } else { Get-PcInfo }
    $script:IsLaptop = $pc.Laptop
    $script:PagefileOff = Test-PagefileOff
    Read-Backup
    $rows = @()
    $gameGroup = 'Games and speed'
    foreach ($t in @(Get-Tweaks $pc)) {
        $h = @($script:TweakHelp[$t.Id]) -join ' '
        $m = [regex]::Match($h, '^Does:\s*(.*?)\s*You notice:\s*(.*?)\s*Downside:\s*(.*)$')
        $group = switch ($t.Id) { 'telemetry' { 'Privacy' } 'animations' { 'Look and feel' } default { $gameGroup } }
        $rows += [pscustomobject]@{ Id = $t.Id; Name = $t.Name; Why = $t.Why; Group = $group; Level = $(if ($t.Id -in 'telemetry', 'power') { 'care' } else { 'safe' })
            Rec = ($t.Selected -and $t.Id -ne 'telemetry'); On = [bool]$t.Done; Mine = (Test-TweakMine $t.Id); Saved = (Test-TweakSaved $t.Id); Apply = $(if ($t.Restart) { 'restart' } else { 'now' })
            Does = $m.Groups[1].Value; Notice = $m.Groups[2].Value; Down = $m.Groups[3].Value; Where = (Get-TweakChange $t.Id); OneWay = ($t.Id -eq 'pagefile') }
    }
    $isHome = Test-HomeEdition
    foreach ($d in $script:TweakData) {
        # One that RigCare switched on stays on the page, also when this Windows has a newer way since
        if (-not (Test-TweakFits $d) -and -not (Test-TweakMine $d.Id)) { continue }
        $down = $d.Down
        if ($isHome -and $d.Id -in 'recall', 'paintai', 'notepadai') {
            $down += ' Microsoft lists this for Windows Pro and higher, so Windows Home may ignore it.'
            if ($d.Id -eq 'recall') { $down += ' Check Settings > Privacy & security > Recall & snapshots.' }
        }
        $rows += [pscustomobject]@{ Id = $d.Id; Name = $d.Name; Why = $d.Why; Group = $d.Group; Level = $d.Level; Rec = [bool]$d.Rec
            On = (Test-TweakData $d); Mine = (Test-TweakMine $d.Id); Saved = (Test-TweakSaved $d.Id); Apply = $d.Apply; Does = $d.Does; Notice = $d.Notice; Down = $down; Where = (Get-TweakWhere $d.Id); OneWay = $false
            Lock = $(if ($d.Pol -and $null -ne (Get-RegValue ('HKLM:\' + $d.Pol[0]) $d.Pol[1])) { 'Set by a policy on this PC' } else { '' }); Keep = [bool]$d.Keep; Page = $d.Page }
    }
    return $rows
}

# Changes that are saved but have no switch on the page (how updates arrive, or
# a switch this Windows does not show any more). "Put everything back" lists them too.
function Get-OtherSaved($Rows) {
    $ids = @($Rows | ForEach-Object { 'tweak|' + $_.Id })
    return @($script:Backup.Values | Where-Object { $_.Kind -eq 'tweak' -and $ids -notcontains $_.Key } | ForEach-Object { [string]$_.Name })
}

# Did RigCare change this one? (then its old values are saved and can go back)
function Test-TweakMine([string]$Id) {
    if ($script:Backup.ContainsKey("tweak|$Id")) { return $true }
    return $false
}

# Is there an old value of this one that can go back? (also when you switched off
# something that was on before RigCare)
function Test-TweakSaved([string]$Id) {
    foreach ($k in @(Get-TweakKeys $Id)) { if ($script:Backup.ContainsKey($k)) { return $true } }
    return $false
}

# Switches one tweak and reads it back. Returns what really happened.
function Set-TweakState([string]$Id, [string]$Name, [bool]$On) {
    $r = [pscustomobject]@{ Id = $Id; Name = $Name; Ok = $false; On = (-not $On); Mine = $false; Saved = $false; Error = ''; Blocked = $false }
    try {
        if ($On) {
            Read-Backup
            Invoke-Tweak ([pscustomobject]@{ Id = $Id; Name = $Name })
            if (Test-Tweak $Id) {
                $s = Get-State; $s.LastTweaks = (Get-Date).ToString('s'); Save-State $s
            } else {
                # It did not take: nothing half-done is left behind
                [void](Undo-Tweak $Id)
                $r.Error = 'Windows did not accept this change, so it was put back.'
            }
        } else {
            if (-not (Undo-Tweak $Id)) { $r.Error = 'Windows did not let RigCare put this back.' }
        }
    } catch {
        $r.Error = $_.Exception.Message
        # Windows guards a few of its settings, so that only its own Settings app can change them
        if ($_.Exception -is [UnauthorizedAccessException] -or $_.Exception -is [Security.SecurityException]) { $r.Blocked = $true; $r.Error = 'Windows blocks this change on this PC. Use the Settings app for it.' }
        if ($On) { try { [void](Undo-Tweak $Id) } catch {} }
    }
    $r.On = [bool](Test-Tweak $Id)
    $r.Ok = ($r.On -eq $On)
    if ($r.Ok) { $r.Error = '' }
    try { Read-Backup } catch {}
    $r.Mine = Test-TweakMine $Id
    $r.Saved = Test-TweakSaved $Id
    return $r
}

# Several tweaks in one go, with a restore point first if asked
function Invoke-TweakSet($Items, [bool]$RestorePoint) {
    $res = [pscustomobject]@{ Done = @(); Failed = @(); Point = ''; Stopped = $false }
    if ($RestorePoint) {
        Show-Progress 0 1 'Making a System Restore point (up to a minute)'
        $res.Point = New-RestorePoint
    }
    $i = 0
    foreach ($t in @($Items)) {
        if (Test-JobStop) { $res.Stopped = $true; break }
        $i++
        Show-Progress $i @($Items).Count ('Switching on: ' + $t.Name)
        $r = Set-TweakState $t.Id $t.Name $true
        if ($r.Ok) { $res.Done += $r; Write-JobLog ('OK      ' + $t.Name) } else { $res.Failed += $r; Write-JobLog ('failed  ' + $t.Name + ': ' + $r.Error) }
    }
    return $res
}
