# ------------------------------------------------------- how updates arrive --

$script:UpdKey = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$script:UpdUx = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
# The rules RigCare can set, and old ones of other tweak tools that block updates
$script:UpdRules = @(@('', 'DeferFeatureUpdates', 1), @('', 'DeferFeatureUpdatesPeriodInDays', 120), @('', 'DeferQualityUpdates', 1), @('', 'DeferQualityUpdatesPeriodInDays', 5))
$script:UpdOld = @(@('\AU', 'NoAutoUpdate'), @('\AU', 'AUOptions'), @('\AU', 'NoAutoRebootWithLoggedOnUsers'), @('', 'DisableWindowsUpdateAccess'), @('', 'SetDisableUXWUAccess'),
                   @('', 'DoNotConnectToWindowsUpdateInternetLocations'), @('', 'TargetReleaseVersion'), @('', 'TargetReleaseVersionInfo'), @('', 'ProductVersion'))
# An update server of a company. Tools that block updates write one that does not exist.
$script:UpdServer = @(@('', 'WUServer'), @('', 'WUStatusServer'), @('\AU', 'UseWUServer'))
$script:UpdPause = @(@('PauseFeatureUpdatesStartTime', 's'), @('PauseQualityUpdatesStartTime', 's'), @('PauseUpdatesStartTime', 's'),
                     @('PauseFeatureUpdatesEndTime', 'e'), @('PauseQualityUpdatesEndTime', 'e'), @('PauseUpdatesExpiryTime', 'e'))

function Test-HomeEdition { return ([string](Get-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'EditionID') -like 'Core*') }

# '' = no update server, 'real' = one of a company, 'dummy' = an address that goes nowhere, or none at all
function Get-UpdateServer {
    $s = [string](Get-RegValue $script:UpdKey 'WUServer')
    if ((Get-RegValue ($script:UpdKey + '\AU') 'UseWUServer') -ne 1) { return '' }
    # Switched on without an address: updates fail then
    if (-not $s.Trim()) { return 'dummy' }
    if ($s.Trim() -match '^https?://\[?([^/\]]+?)\]?(:\d+)?(/|$)' -and $Matches[1] -notmatch '^(localhost\.?|0|127\.[\d.]+|0\.0\.0\.0|::1?|(.+\.)?(never|donot)updatewindows\d*\.com|.+\.(invalid|example|localhost))$') { return 'real' }
    return 'dummy'
}

# Rules found on this PC that hold updates back
function Get-UpdateBlocks {
    if ((Get-UpdateServer) -eq 'dummy') { [pscustomobject]@{ Name = 'WUServer'; Value = [string](Get-RegValue $script:UpdKey 'WUServer') } }
    foreach ($x in $script:UpdOld) { $v = Get-RegValue ($script:UpdKey + $x[0]) $x[1]; if ($null -ne $v -and [string]$v -ne '0' -and [string]$v -ne '') { [pscustomobject]@{ Name = $x[1]; Value = [string]$v } } }
}

# How updates arrive now: default, security, pause, managed or other
function Get-UpdateState {
    $r = [pscustomobject]@{ Id = 'default'; Until = $null; Far = $false; Home = (Test-HomeEdition); Found = @(); Pending = (Test-RestartNeeded) }
    $domain = $false
    try { $domain = [bool](Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).PartOfDomain } catch {}
    if ($domain -or (Get-UpdateServer) -eq 'real') { $r.Id = 'managed'; return $r }
    # Another tool switched the whole service off: no rule or pause matters then
    if ([string](Get-Service -Name wuauserv -ErrorAction SilentlyContinue).StartType -eq 'Disabled') { $r.Id = 'off'; return $r }
    $same = 0
    foreach ($x in $script:UpdRules) { $v = Get-RegValue ($script:UpdKey + $x[0]) $x[1]; if ($null -ne $v) { $r.Found += ($x[1] + ' = ' + $v); if ([string]$v -eq [string]$x[2]) { $same++ } } }
    if ($same -eq $script:UpdRules.Count) { $r.Id = 'security' } elseif ($r.Found.Count -gt 0) { $r.Id = 'other' }
    foreach ($b in @(Get-UpdateBlocks)) { $r.Found += ($b.Name + ' = ' + $b.Value); $r.Id = 'other' }
    $d = [datetime]::MinValue
    $e = [string](Get-RegValue $script:UpdUx 'PauseUpdatesExpiryTime')
    if ($e -and [datetime]::TryParse($e, [Globalization.CultureInfo]::InvariantCulture, ([Globalization.DateTimeStyles]::AssumeUniversal), [ref]$d) -and $d -gt (Get-Date)) {
        $r.Id = 'pause'; $r.Until = $d; $r.Far = ($d -gt (Get-Date).AddDays(36))
    }
    return $r
}

function Clear-UpdatePause {
    foreach ($x in $script:UpdPause) { if ($null -ne (Get-RegValue $script:UpdUx $x[0])) { Remove-ItemProperty -LiteralPath $script:UpdUx -Name $x[0] -ErrorAction Stop } }
}

# Sets how updates arrive: default, security, pause7 or pause35. Returns '' or what went wrong.
function Set-UpdateChoice([string]$Id) {
    $st = Get-UpdateState
    if ($st.Id -eq 'managed') { return 'The updates of this PC are managed by your work or school.' }
    if ($st.Id -eq 'off') { return 'The Windows Update service is switched off on this PC. Run Repair > Fix Windows Update first.' }
    if ($Id -like 'pause*') {
        if ($st.Pending) { return 'An update is waiting for a restart. Restart first, then pause.' }
        $days = if ($Id -eq 'pause35') { 35 } else { 7 }
        $ci = [Globalization.CultureInfo]::InvariantCulture; $f = "yyyy-MM-dd'T'HH:mm:ss'Z'"
        $now = (Get-Date).ToUniversalTime()
        $val = @{ s = $now.ToString($f, $ci); e = $now.AddDays($days).ToString($f, $ci) }
        foreach ($x in $script:UpdPause) { Write-Reg $script:UpdUx $x[0] $val[$x[1]] 'String' }
        if ((Get-UpdateState).Id -ne 'pause') { return 'Windows did not accept the pause. Use Settings > Windows Update instead.' }
        return ''
    }
    Read-Backup
    Save-Original 'tweak|updates' ([pscustomobject]@{ Key = 'tweak|updates'; Kind = 'tweak'; Name = 'How Windows updates arrive' })
    foreach ($x in @($script:UpdOld) + @(if ((Get-UpdateServer) -eq 'dummy') { $script:UpdServer })) { $k = $script:UpdKey + $x[0]; if ($null -ne (Get-RegValue $k $x[1])) { Save-RegValue $k $x[1]; Remove-Reg $k $x[1] } }
    if ($Id -eq 'security') {
        if ($st.Home) { return 'Windows Home does not have these rules.' }
        foreach ($x in $script:UpdRules) { Set-Reg ($script:UpdKey + $x[0]) $x[1] $x[2] 'DWord' }
    } else {
        foreach ($x in $script:UpdRules) { $k = $script:UpdKey + $x[0]; if ($null -ne (Get-RegValue $k $x[1])) { Save-RegValue $k $x[1]; Remove-Reg $k $x[1] } }
    }
    Clear-UpdatePause
    # Back to how it was before RigCare? Then nothing has to be put back later
    $saved = @(Get-TweakKeys 'updates' | Where-Object { $script:Backup.ContainsKey($_) })
    $same = @($saved | Where-Object { $b = $script:Backup[$_]; $v = Get-RegValue $b.Path $b.Name; if ($b.Existed) { [string]$v -eq [string]$b.Value } else { $null -eq $v } })
    if ($same.Count -eq $saved.Count) { foreach ($k in $saved + 'tweak|updates') { $script:Backup.Remove($k) }; [void](Write-Backup) }
    $now = (Get-UpdateState).Id
    if ($now -ne $Id) { return 'Windows did not accept this change.' }
    return ''
}

# ------------------------------------------------------- Windows features --

function Get-FeatureRows {
    $state = @{}
    foreach ($f in @(Get-CimInstance Win32_OptionalFeature -OperationTimeoutSec 90 -ErrorAction Stop)) { $state[[string]$f.Name] = [int]$f.InstallState }
    $virt = $true
    try { $virt = [bool]((Get-CimInstance Win32_ComputerSystem).HypervisorPresent -or @(Get-CimInstance Win32_Processor | Where-Object { $_.VirtualizationFirmwareEnabled }).Count -gt 0) } catch {}
    foreach ($d in $script:FeatureData) {
        if (-not $state.ContainsKey($d.Feature[0]) -or $state[$d.Feature[0]] -eq 3) { continue }    # not part of this Windows
        $on = ($state[$d.Feature[0]] -eq 1)
        $ok = ($on -or $virt -or -not $d.Virt)
        [pscustomobject]@{ Id = $d.Id; Name = $d.Name; Text = $d.Text; On = $on; Known = $ok; Why = $(if ($ok) { '' } else { 'Needs virtualization: switch it on in the BIOS (SVM or VT-x)' }) }
    }
}

function Set-Feature([string]$Id, [bool]$On) {
    $r = [pscustomobject]@{ Ok = $false; Restart = $false; Text = '' }
    $d = @($script:FeatureData | Where-Object { $_.Id -eq $Id })[0]
    if (-not $d) { throw 'unknown feature' }
    if (Test-RestartNeeded) { $r.Text = 'Windows is waiting for a restart. Restart first, then try again.'; return $r }
    $ProgressPreference = 'SilentlyContinue'
    try {
        foreach ($f in $(if ($On) { $d.Feature } else { @($d.Feature[0]) })) {
            $x = if ($On) { Enable-WindowsOptionalFeature -Online -FeatureName $f -All -NoRestart -ErrorAction Stop -WarningAction SilentlyContinue }
                 else { Disable-WindowsOptionalFeature -Online -FeatureName $f -NoRestart -ErrorAction Stop -WarningAction SilentlyContinue }
            if ($x.RestartNeeded) { $r.Restart = $true }
        }
        $r.Ok = $true
    } catch { $r.Text = $_.Exception.Message }
    return $r
}

# ---- a background worker of the window only needs the parts above
if ($global:RigCareJob) { return }
