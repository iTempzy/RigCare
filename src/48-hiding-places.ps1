# ------------------------------------------------------------- hiding places --

# Where malware hides and how it switches the protection off. These are RigCare's own rules:
# the engine of Defender looks at files, this looks at the places that start them. Few false
# alarms matter more than many rules, so a program with a valid signature is left alone nearly
# everywhere. bad = almost surely harmful, maybe = some normal programs do it too, info = good to know.

# Only the functions of this first part read or change Windows, so a test can swap them.

# Not with Get-Item: for a key with thousands of others beside it, that takes half a second each time
function Open-HideKey([string]$Path) {
    $m = [regex]::Match($Path, '^(HKLM:|HKCU:|Registry::HKEY_USERS)\\(.+)$', 'IgnoreCase')
    if (-not $m.Success) { return $null }
    $root = switch ($m.Groups[1].Value) { 'HKLM:' { [Microsoft.Win32.Registry]::LocalMachine } 'HKCU:' { [Microsoft.Win32.Registry]::CurrentUser } default { [Microsoft.Win32.Registry]::Users } }
    try { return $root.OpenSubKey($m.Groups[2].Value) } catch { return $null }
}

function Read-HideKey([string]$Path) {
    $k = Open-HideKey $Path
    if (-not $k) { return }
    try {
        foreach ($n in $k.GetValueNames()) {
            [pscustomobject]@{ Name = $(if ($n) { $n } else { '(default)' }); Value = $k.GetValue($n, $null, 'DoNotExpandEnvironmentNames'); Type = [string]$k.GetValueKind($n) }
        }
    } finally { $k.Close() }
}

function Read-HideSubs([string]$Path) {
    $k = Open-HideKey $Path
    if ($k) { try { $k.GetSubKeyNames() } finally { $k.Close() } }
}

function Write-HideValue([string]$Path, [string]$Name, $Value, [string]$Type) {
    if ($Type -eq 'Binary') { $Value = [byte[]]@($Value) } elseif ($Type -eq 'MultiString') { $Value = [string[]]@($Value) }
    if ($Name -ne '(default)') { Write-Reg $Path $Name $Value $Type; return }
    if (-not (Test-Path -LiteralPath $Path)) { [void](New-Item -Path $Path -Force -ErrorAction Stop) }
    $k = (Get-Item -LiteralPath $Path -ErrorAction Stop).OpenSubKey('', $true)
    try { $k.SetValue('', $Value, $Type) } finally { $k.Close() }
}

function Remove-HideValue([string]$Path, [string]$Name) { Remove-Reg $Path $Name }

# Is there such a file on a drive of this PC? A folder in the network can take very long to
# answer, so it is not asked.
function Test-HideFile([string]$Path) {
    if ($Path -notmatch '^[A-Za-z]:\\') { return $false }
    $d = $Path.Substring(0, 2)
    if (-not $script:HideDrives.ContainsKey($d)) { $script:HideDrives[$d] = ((New-Object IO.DriveInfo $d).DriveType -notin 'Network', 'NoRootDirectory') }
    return ($script:HideDrives[$d] -and [IO.File]::Exists($Path))
}

function Test-HideSigned([string]$Path) {
    try {
        # A file that is only in the cloud would be downloaded for this
        if ([int][IO.File]::GetAttributes($Path) -band 0x401000) { return $false }
        return ((Get-AuthenticodeSignature -LiteralPath $Path -ErrorAction Stop).Status -eq 'Valid')
    } catch { return $false }
}

# The files of a folder. $Sub: also those one folder deeper.
function Read-HideFolder([string]$Dir, [string]$Filter = '*', [string]$Sub = '') {
    if ($Dir -notmatch '^[A-Za-z]:\\') { return }
    try { $d = New-Object IO.DirectoryInfo $Dir; if (-not $d.Exists) { return }; $d.GetFiles($Filter) | ForEach-Object { $_.FullName } } catch { return }
    if (-not $Sub) { return }
    try { $kids = $d.GetDirectories() } catch { return }
    foreach ($k in $kids) {
        if ($k.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
        if ($Sub -eq 'all') { Read-HideFolder $k.FullName $Filter 'all' } else { try { $k.GetFiles($Filter) | ForEach-Object { $_.FullName } } catch {} }
    }
}

# The usual way makes ? out of letters that are not in the letters of this Windows. This one does not.
function Get-HideShellLink([string]$Path) { $i = $Path.LastIndexOf('\'); return (New-Object -ComObject Shell.Application).NameSpace($Path.Substring(0, $i)).ParseName($Path.Substring($i + 1)).GetLink }

function Read-HideLink([string]$Path) {
    if (-not $script:HideShell) { $script:HideShell = New-Object -ComObject WScript.Shell }
    $l = $script:HideShell.CreateShortcut($Path)
    try {
        $r = [pscustomobject]@{ Target = [string]$l.TargetPath; Line = [string]$l.Arguments }
        if (-not $r.Target -or ($r.Target + $r.Line).Contains('?')) { try { $g = Get-HideShellLink $Path; if ($g -and $g.Path) { $r.Target = [string]$g.Path; $r.Line = [string]$g.Arguments } } catch {} }
        return $r
    } finally { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($l) }
}

function Write-HideLink([string]$Path, [string]$Line) {
    $all = $Path + (Read-HideLink $Path).Target + $Line; $own = [Text.Encoding]::Default
    if ($own.GetString($own.GetBytes($all)) -cne $all) {
        $g = Get-HideShellLink $Path; if (-not $g) { throw 'The shortcut cannot be read.' }
        $g.Arguments = $Line; $g.Save(); return
    }
    if (-not $script:HideShell) { $script:HideShell = New-Object -ComObject WScript.Shell }
    $l = $script:HideShell.CreateShortcut($Path)
    try { $l.Arguments = $Line; $l.Save() } finally { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($l) }
}

function Move-HideFile([string]$From, [string]$To) { [IO.File]::Move($From, $To) }

function Read-HideTasks {
    foreach ($t in @(Get-ScheduledTask -ErrorAction Stop)) {
        if ([string]$t.State -eq 'Disabled') { continue }
        foreach ($a in @($t.Actions)) { if ($a.Execute) { [pscustomobject]@{ Path = [string]$t.TaskPath; Name = [string]$t.TaskName; Run = [string]$a.Execute; Line = [string]$a.Arguments } } }
    }
}

function Test-HideTaskOn([string]$Path, [string]$Name) { return ([string](Get-ScheduledTask -TaskPath $Path -TaskName $Name -ErrorAction Stop).State -ne 'Disabled') }

function Set-HideTask([string]$Path, [string]$Name, [bool]$On) {
    if ($On) { [void](Enable-ScheduledTask -TaskPath $Path -TaskName $Name -ErrorAction Stop) } else { [void](Disable-ScheduledTask -TaskPath $Path -TaskName $Name -ErrorAction Stop) }
}

# Services and drivers that are not switched off, read from the registry: faster, and it also shows the drivers
function Read-HideServices {
    $root = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SYSTEM\CurrentControlSet\Services')
    try {
        foreach ($n in $root.GetSubKeyNames()) {
            $k = $null; $p = $null
            try {
                $k = $root.OpenSubKey($n)
                $run = [string]$k.GetValue('ImagePath')
                if (-not $run -or [int]$k.GetValue('Start', 4) -ge 4) { continue }
                $dll = ''
                if ($run -match 'svchost') { try { $p = $k.OpenSubKey('Parameters'); if ($p) { $dll = [string]$p.GetValue('ServiceDll') } } catch {} }
                [pscustomobject]@{ Name = $n; Title = [string]$k.GetValue('DisplayName'); Run = $run; Dll = $dll }
            } catch {} finally { if ($p) { $p.Close() }; if ($k) { $k.Close() } }
        }
    } finally { $root.Close() }
}

function Read-HideService([string]$Name) {
    $s = Get-CimInstance Win32_BaseService -Filter ("Name='{0}'" -f $Name.Replace('\', '\\').Replace("'", "\'")) -ErrorAction Stop
    if (-not $s) { return $null }
    return [pscustomobject]@{ Start = [string]$s.StartMode; On = ($s.State -eq 'Running'); Driver = ([string]$s.ServiceType -match 'Driver'); Cim = $s }
}

function Set-HideService([string]$Name, [string]$Start, [bool]$On) {
    $s = Read-HideService $Name
    if (-not $s) { throw 'The service is not there any more.' }
    $mode = switch ($Start) { 'Auto' { 'Automatic' } default { $Start } }
    $r = Invoke-CimMethod -InputObject $s.Cim -MethodName ChangeStartMode -Arguments @{ StartMode = $mode } -OperationTimeoutSec 20 -ErrorAction Stop
    if ([int]$r.ReturnValue -ne 0) { throw ('Windows did not change the service (code {0}).' -f $r.ReturnValue) }
    # A driver stays until the next restart: taking it away from a running Windows is not safe
    if ($s.Driver -or $On -eq $s.On) { return }
    try { [void](Invoke-CimMethod -InputObject $s.Cim -MethodName $(if ($On) { 'StartService' } else { 'StopService' }) -OperationTimeoutSec 20 -ErrorAction Stop) } catch {}
}

function Read-HideProcesses {
    Get-CimInstance Win32_Process -Property Name, ExecutablePath -ErrorAction Stop | ForEach-Object { [string]$_.ExecutablePath } | Where-Object { $_ } | Sort-Object -Unique
}

# Orders that Windows itself starts when something happens (WMI). Nearly no PC at home has one.
function Read-HideEvents {
    $a = @{ Namespace = 'root/subscription'; ErrorAction = 'Stop' }
    foreach ($x in @(Get-CimInstance @a -ClassName CommandLineEventConsumer)) { [pscustomobject]@{ Class = 'CommandLineEventConsumer'; Name = [string]$x.Name; Run = [string]$x.ExecutablePath; Text = [string]$x.CommandLineTemplate } }
    foreach ($x in @(Get-CimInstance @a -ClassName ActiveScriptEventConsumer)) { [pscustomobject]@{ Class = 'ActiveScriptEventConsumer'; Name = [string]$x.Name; Run = [string]$x.ScriptFileName; Text = [string]$x.ScriptText } }
}

function Remove-HideEvent([string]$Class, [string]$Name) {
    $a = @{ Namespace = 'root/subscription'; ErrorAction = 'Stop' }
    $all = @(Get-CimInstance @a -ClassName __FilterToConsumerBinding)
    $mine = @($all | Where-Object { $_.Consumer.Name -eq $Name -and $_.Consumer.CimSystemProperties.ClassName -eq $Class })
    # What it waits for goes too, but only when nothing else uses it
    $wait = @($mine | ForEach-Object { [string]$_.Filter.Name })
    $used = @($all | Where-Object { $mine -notcontains $_ } | ForEach-Object { [string]$_.Filter.Name })
    foreach ($b in $mine) { Remove-CimInstance -InputObject $b -ErrorAction Stop }
    foreach ($c in @(Get-CimInstance @a -ClassName $Class | Where-Object { $_.Name -eq $Name })) { Remove-CimInstance -InputObject $c -ErrorAction Stop }
    foreach ($f in @(Get-CimInstance @a -ClassName __EventFilter | Where-Object { $wait -contains $_.Name -and $used -notcontains $_.Name })) { Remove-CimInstance -InputObject $f -ErrorAction Stop }
}

# Who protects this PC. Other: another antivirus or firewall is active ($null: Windows does not tell).
function Read-HideShield {
    if ($script:HideShield) { return $script:HideShield }
    $r = [pscustomobject]@{ Other = $null; Wall = $false; Live = $null }
    $on = { param($c) @(Get-CimInstance -Namespace 'root/SecurityCenter2' -ClassName $c -ErrorAction Stop | Where-Object { $_.displayName -notmatch '^(Windows|Microsoft) Defender' -and (([int]$_.productState -shr 12) -band 0xF) -eq 1 }).Count -gt 0 }
    try { $r.Other = & $on 'AntiVirusProduct' } catch {}
    try { $r.Wall = & $on 'FirewallProduct' } catch {}
    try { $r.Live = [bool](Get-MpComputerStatus -ErrorAction Stop).RealTimeProtectionEnabled } catch { $r.Live = $false }
    $script:HideShield = $r
    return $r
}

# Without admin rights Windows gives a sentence here instead of the list
function Read-HideExclusions {
    $p = Get-MpPreference -ErrorAction Stop
    foreach ($k in 'Path', 'Extension', 'Process', 'IpAddress') {
        foreach ($v in @($p.('Exclusion' + $k))) { if ($v -and $v -notmatch '^N/A') { [pscustomobject]@{ Kind = $k; Value = [string]$v } } }
    }
}

function Remove-HideExclusion([string]$Kind, [string]$Value) {
    $a = @{ ErrorAction = 'Stop' }; $a['Exclusion' + $Kind] = $Value
    Remove-MpPreference @a
}

# The networks this PC is in now for which the firewall of Windows is off
function Read-HideWall {
    if ([string](Get-Service -Name MpsSvc -ErrorAction Stop).Status -ne 'Running') { return 'all networks' }
    $now = @(Get-NetConnectionProfile -ErrorAction Stop | ForEach-Object { if ([string]$_.NetworkCategory -like 'Domain*') { 'Domain' } else { [string]$_.NetworkCategory } } | Select-Object -Unique)
    if (-not $now.Count) { return }
    Get-NetFirewallProfile -PolicyStore ActiveStore -ErrorAction Stop | Where-Object { $now -contains $_.Name -and [string]$_.Enabled -eq 'False' } | ForEach-Object { [string]$_.Name }
}

function Get-HideHostsPath {
    $d = [string](Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' 'DataBasePath')
    if (-not $d) { $d = '%SystemRoot%\System32\drivers\etc' }
    return (Join-Path ([Environment]::ExpandEnvironmentVariables($d)) 'hosts')
}

# Letter for letter as the bytes are (28591), so every other line stays exactly as it was
function Read-HideHosts { return [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes((Get-HideHostsPath))) }

function Write-HideHosts([string]$Text) {
    $f = Get-HideHostsPath
    $was = [IO.File]::GetAttributes($f)
    if ($was -band [IO.FileAttributes]::ReadOnly) { [IO.File]::SetAttributes($f, [IO.FileAttributes]::Normal) }
    try { [IO.File]::WriteAllBytes($f, [Text.Encoding]::GetEncoding(28591).GetBytes($Text)) } finally { if ($was -band [IO.FileAttributes]::ReadOnly) { [IO.File]::SetAttributes($f, $was) } }
}

# Which of these accounts can be used and are admins
function Read-HideAdmins([string[]]$Names) {
    $admins = @()
    try { $admins = @(Get-LocalGroupMember -SID 'S-1-5-32-544' -ErrorAction Stop | ForEach-Object { [string]$_.SID }) }
    catch { $admins = @(([ADSI]('WinNT://./' + (New-Object Security.Principal.SecurityIdentifier 'S-1-5-32-544').Translate([Security.Principal.NTAccount]).Value.Split('\')[-1])).Invoke('Members') | ForEach-Object { (New-Object Security.Principal.SecurityIdentifier ([byte[]]([ADSI]$_).InvokeGet('objectSid')), 0).Value }) }
    foreach ($n in $Names) { $u = Get-LocalUser -Name $n -ErrorAction SilentlyContinue; if ($u -and $u.Enabled -and $admins -contains $u.SID.Value) { $n } }
}

# A PC of a company or school: there, rules made by its admins are normal
function Test-HideCompany {
    try { if ((Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).PartOfDomain) { return $true } } catch {}
    return (@(Read-HideSubs 'HKLM:\SYSTEM\CurrentControlSet\Control\CloudDomainJoin\JoinInfo').Count -gt 0)
}

# ------------------------------------------------------------ small helpers --

# Programs of Windows that run what other files or orders tell them
$script:HideTools = '^(powershell|powershell_ise|pwsh|mshta|wscript|cscript|rundll32|regsvr32|cmd|conhost|forfiles)$'
$script:HideScripts = 'ps1|psm1|vbs|vbe|js|jse|wsf|wsh|hta|bat|cmd|sct'
# Names of Windows files that only belong in the Windows folder
$script:HideNames = @('svchost', 'csrss', 'lsass', 'winlogon', 'services', 'explorer', 'dwm', 'conhost', 'dllhost', 'taskhostw', 'taskhost', 'runtimebroker', 'spoolsv', 'smss', 'wininit', 'sihost', 'fontdrvhost', 'ctfmon', 'userinit', 'logonui', 'rundll32', 'regsvr32')

function Start-Hide {
    $script:HideDrives = @{}; $script:HideShell = $null; $script:HideShield = $null
    $u = $script:U; $win = $env:SystemRoot.TrimEnd('\')
    $sf = $u.Reg + '\Software\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders'
    $load = [string](Read-HideValue $sf '{374DE290-123F-4565-9164-39C4925E467B}').Value; if (-not $load) { $load = Join-Path $u.Profile 'Downloads' }
    $docs = [string](Read-HideValue $sf 'Personal').Value; if (-not $docs) { $docs = Join-Path $u.Profile 'Documents' }
    $public = if ($env:PUBLIC) { $env:PUBLIC } else { Join-Path $env:SystemDrive 'Users\Public' }
    $script:HideAt = [pscustomobject]@{
        Win = $win; Downloads = $load; Documents = $docs; Public = $public
        Programs = @($env:ProgramFiles, ${env:ProgramFiles(x86)} | Where-Object { $_ })
        # A program that starts by itself from here is unusual
        Drop = @($u.Temp, (Join-Path $u.Local 'Temp'), $load, $public, "$win\Temp", "$env:SystemDrive\PerfLogs")
        # In these, only what lies there directly: programs make themselves a folder
        Root = @($u.Local, $u.Roaming, (Join-Path $u.Profile 'AppData\LocalLow'), $env:ProgramData)
        Startup = @("$($u.Roaming)\Microsoft\Windows\Start Menu\Programs\Startup", "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\StartUp")
    }
}

function Read-HideValue([string]$Path, [string]$Name) {
    foreach ($v in @(Read-HideKey $Path)) { if ($v.Name -eq $Name) { return $v } }
    return $null
}

# The same place in the same words, whoever looks: it is also part of the key
function Get-HidePlace([string]$Path) {
    if ($Path.StartsWith($script:U.Reg + '\', 'OrdinalIgnoreCase')) { return ('HKEY_CURRENT_USER' + $Path.Substring($script:U.Reg.Length)) }
    return ($Path -replace '^HKLM:', 'HKEY_LOCAL_MACHINE')
}

function Test-HideIn([string]$Path, $Dirs) {
    foreach ($d in $Dirs) { if ($d -and $Path.StartsWith($d.TrimEnd('\') + '\', 'OrdinalIgnoreCase')) { return $true } }
    return $false
}

# Places where any program can put a file and few programs live
function Test-HideDrop([string]$Path) {
    if ($Path -match '^[A-Za-z]:\\\$Recycle\.Bin\\' -or (Test-HideIn $Path $script:HideAt.Drop)) { return $true }
    $i = $Path.LastIndexOf('\')
    return ($i -gt 0 -and $script:HideAt.Root -contains $Path.Substring(0, $i))
}

function Test-HideLoose([string]$Path) { return ((Test-HideDrop $Path) -or (Test-HideIn $Path (@((Join-Path $script:U.Profile 'AppData')) + $script:HideAt.Root))) }

# The full path of a program, from all the ways Windows writes it
function Get-HideFull([string]$Path) {
    $p = $Path.Trim().Trim('"').Replace('/', '\') -replace '^\\\?\?\\|^\\\\\?\\', ''
    $p = $p -replace '^\\?SystemRoot\\', ($script:HideAt.Win + '\') -replace '^(system32|syswow64)\\', ($script:HideAt.Win + '\$1\')
    if ($p -and -not $p.Contains('\')) {
        foreach ($d in 'System32', '', 'System32\WindowsPowerShell\v1.0', 'SysWOW64') {
            foreach ($e in '', '.exe') { $f = (Join-Path $script:HideAt.Win $d).TrimEnd('\') + '\' + $p + $e; if (Test-HideFile $f) { return $f } }
        }
        return $p
    }
    if ($p -match '~|\\\.') { try { $p = [IO.Path]::GetFullPath($p) } catch {} }
    return $p
}

function Expand-HideText([string]$Text) {
    $u = $script:U
    foreach ($x in @(@('%LOCALAPPDATA%', $u.Local), @('%APPDATA%', $u.Roaming), @('%USERPROFILE%', $u.Profile), @('%TEMP%', $u.Temp), @('%TMP%', $u.Temp))) {
        if ($Text.IndexOf($x[0], [StringComparison]::OrdinalIgnoreCase) -ge 0) { $Text = [regex]::Replace($Text, [regex]::Escape($x[0]), ([string]$x[1]).Replace('$', '$$'), 'IgnoreCase') }
    }
    return [Environment]::ExpandEnvironmentVariables($Text)
}

# Takes a command apart: the program, its name without .exe, and what it is told to do
function Split-HideCommand([string]$Text) {
    $t = (Expand-HideText $Text).Trim(); $exe = $t; $line = ''
    $m = [regex]::Match($t, '^"([^"]+)"(.*)$', 'Singleline')
    if (-not $m.Success) { $m = [regex]::Match($t, '^([^\s\\/:"]+)(\s.*|)$', 'Singleline') }
    if (-not $m.Success) { $m = [regex]::Match($t, '^(\S+\\(?:powershell|pwsh|cmd|mshta|wscript|cscript|rundll32|regsvr32|conhost))(\s.*|)$', 'Singleline, IgnoreCase') }
    if (-not $m.Success) { $m = [regex]::Match($t, ('^(.+?\.(?:exe|com|scr|pif|sys|dll|{0}))(?=[\s,"]|$)(.*)$' -f $script:HideScripts), 'Singleline, IgnoreCase') }
    if ($m.Success) { $exe = $m.Groups[1].Value; $line = $m.Groups[2].Value.Trim() }
    $exe = Get-HideFull $exe
    return [pscustomobject]@{ Exe = $exe; Base = (($exe -replace '^.*\\', '') -replace '\.(exe|com)$', '').ToLowerInvariant(); Line = $line }
}

# What a tool of Windows is told to do: bad, maybe or nothing. The words are put together from
# pieces, so that this file does not look like the thing it looks for.
function Test-HideOrder([string]$Base, [string]$Line) {
    $t = $Line -replace '[\^`]', ''
    if ($Base -match '^(mshta|rundll32|regsvr32)$') {
        if ($t -match ('(?i)(java|vb)' + 'script:') -or ($Base -ne 'rundll32' -and $t -match '(?i)https?:/')) { return 'bad' }
        # With these three files it only opens a website
        return $(if ($t -match '(?i)https?:/' -and $t -notmatch '(?i)\b(url|ieframe|shell32)(\.dll)?["\s,]') { 'maybe' } else { '' })
    }
    $quiet = $t -match '(?i)([-/]w(i[a-z]*)?\s+["'']?(h(id[a-z]*)?|1)\b|--headless\b)'
    $coded = $t -match ('(?i)(\s|^)[-/]e(c|n[a-z]*)?\s+["'']?[a-z0-9+/=]{60,}|From' + 'Base64')
    $net = $t -match ('(?i)(\bDown' + 'load(String|File|Data)|\b(iwr|irm|curl|wget)\b|Invoke-(Web|Rest)|Bits' + 'Transfer|\bbits' + 'admin|\burl' + 'cache|Net\.WebClient|\bXML' + 'HTTP)')
    $kept = $t -match '(?i)(HK(CU|LM):|Registry::|\bgp\b|Get-ItemProperty|\breg(\.exe)?\s+query)'
    $go = $t -match ('(?i)(\bi' + 'ex\b|Invoke-Ex' + 'pression|Invoke-Item|(^|[\s;|&("''{])(saps|start|start-process)\s|script' + 'block|Assembly\]|(^|[\s;|({])&&?\s*["'']?[$%a-z(])')
    if ($coded) { return $(if ($quiet) { 'bad' } else { 'maybe' }) }
    # Only asking a website for something (a changing home address, the weather) is normal. Running what comes back is not.
    if ($net -and $go) { return $(if ($quiet) { 'bad' } else { 'maybe' }) }
    if ($kept -and $quiet -and $t -match ('(?i)(\bi' + 'ex\b|Invoke-Ex' + 'pression)')) { return 'bad' }
    return ''
}

# Files that a command line names, with one of these endings
function Get-HideNamed([string]$Line, [string]$Ends) {
    foreach ($m in [regex]::Matches($Line, ('"([A-Za-z]:\\[^"]+\.(?:{0}))"|([A-Za-z]:\\[^"|<>*?:]+?\.(?:{0}))(?=[\s,;''")]|$)' -f $Ends), 'IgnoreCase')) { Get-HideFull ($m.Groups[1].Value + $m.Groups[2].Value) }
}

# A program with the name of a Windows file in a folder where Windows does not have it
function Test-HideFake([string]$Path) {
    $i = $Path.LastIndexOf('\')
    if ($i -lt 3 -or $script:HideNames -notcontains ($Path.Substring($i + 1) -replace '\.exe$', '')) { return $false }
    if (-not (Test-HideIn $Path @($script:HideAt.Win))) { return ($Path -notmatch '^[A-Za-z]:\\(Windows\.old|\$WINDOWS)') }
    $in = $Path.Substring($script:HideAt.Win.Length + 1)
    if (-not $in.Contains('\')) { return ($in -ne 'explorer.exe') }
    return ($in -match '^(Temp|Fonts|Debug|Help|Media|Tasks|Tracing|Web|Cursors|Logs|Prefetch)\\')
}

# The same rules for everything that starts by itself. $null: nothing wrong with it.
function Get-HideVerdict([string]$Command) {
    $c = Split-HideCommand $Command
    $new = { param($l, $n, $d, $f) [pscustomobject]@{ Level = $l; Name = $n; Does = $d; File = $f } }
    if ((Test-HideFake $c.Exe) -and (Test-HideFile $c.Exe)) {
        $n = [IO.Path]::GetFileName($c.Exe)
        $d = 'Malware takes the name of a Windows file so that nobody wonders about it in Task Manager. The real one is only in the Windows folder.'
        if (Test-HideSigned $c.Exe) { return (& $new 'maybe' ('A copy of ' + $n + ' starts by itself') ($d + ' This copy has a valid signature, so it can also be part of a normal program.') $c.Exe) }
        return (& $new 'bad' ($n + ' is not the real one') $d $c.Exe)
    }
    $tool = $c.Base -match $script:HideTools
    $isScript = $c.Exe -match ('\.({0})$' -f $script:HideScripts)
    if ($tool -or $isScript) {
        $how = if ($tool) { Test-HideOrder $c.Base $c.Line } else { '' }
        $ends = $script:HideScripts + $(if ($c.Base -match '^(rundll32|regsvr32)$') { '|dll|ocx|cpl|dat|tmp' } else { '' })
        $file = ''
        # Tidying up after itself (del, rmdir) is not starting something
        if ($c.Line -notmatch '(?i)(^|[\s&"])(del|erase|rd|rmdir)\s') {
            foreach ($f in @($(if ($isScript) { $c.Exe }) + @(Get-HideNamed $c.Line $ends) | Where-Object { $_ })) { if ((Test-HideLoose $f) -and (Test-HideFile $f)) { $file = $f; break } }
            if (-not $file -and $tool) { foreach ($f in @(Get-HideNamed $c.Line 'exe|scr|com|pif')) { if ((Test-HideDrop $f) -and (Test-HideFile $f)) { $file = $f; break } } }
        }
        if ($how -eq 'bad') { return (& $new 'bad' 'A hidden command starts by itself' 'It gives a tool of Windows hidden or downloaded orders. Malware does this to come back after every start of the PC. Normal programs almost never do it.' $file) }
        if ($how) { return (& $new 'maybe' 'A command with hidden orders starts by itself' 'It gives a tool of Windows orders that are coded or come from the internet. Malware often does this. Some tools for companies and scripts made by hand do it too.' $file) }
        if ($file -and -not (Test-HideSigned $file)) { return (& $new 'maybe' ('The script ' + [IO.Path]::GetFileName($file) + ' starts by itself') 'A script can do everything on this PC that you can do, and malware often puts one in this folder. Some tools and scripts made by hand are there too.' $file) }
        return $null
    }
    if (((Test-HideDrop $c.Exe) -or ($c.Exe -match '\.(exe|com|scr|pif|jar)$' -and (Test-HideIn $c.Exe $script:HideAt.Startup))) -and (Test-HideFile $c.Exe) -and -not (Test-HideSigned $c.Exe)) {
        return (& $new 'maybe' ('The unknown program ' + [IO.Path]::GetFileName($c.Exe) + ' starts by itself') 'It has no valid signature that says who made it, and it is in a folder where malware often puts itself. Some small free tools do this too.' $c.Exe)
    }
    return $null
}

function Get-HideShort([string]$Text, [int]$Max = 160) { $t = ($Text -replace '\s+', ' ').Trim(); if ($t.Length -gt $Max) { return ($t.Substring(0, $Max) + '...') }; return $t }

function New-Hide([string]$Key, [string]$Level, [string]$Name, [string]$What, [string]$Does, [string]$Where, [string]$File = '', [string]$FixText = '', [string]$FixSay = '', $Fix = $null) {
    [pscustomobject]@{ Key = $Key; Level = $Level; Name = $Name; What = $What; Does = $Does; Where = $Where; File = $File; FixText = $FixText; FixSay = $FixSay; Fix = $Fix }
}

# One change of the registry. Old: what was found, so that a value that changed since is left alone.
function New-HideSet([string]$Path, [string]$Name, $Old, [bool]$Gone, $Value = '', [string]$Type = 'String') {
    [pscustomobject]@{ Path = $Path; Name = $Name; Old = [string]$Old; Gone = $Gone; Value = $Value; Type = $Type }
}

function New-HideReg($Sets) { [pscustomobject]@{ Kind = 'reg'; Sets = @($Sets) } }

# --------------------------------------------------------------- the checks --

function Find-HideDefender {
    $s = Read-HideShield
    $pol = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender'; $off = 'Dis' + 'able'
    if ($s.Other -eq $false) {
        $sets = @(foreach ($x in @(@($pol, 'AntiSpyware'), @($pol, 'AntiVirus'), @("$pol\Real-Time Protection", 'RealtimeMonitoring'), @("$pol\Real-Time Protection", 'BehaviorMonitoring'), @("$pol\Real-Time Protection", 'OnAccessProtection'), @("$pol\Real-Time Protection", 'IOAVProtection'))) {
            $v = Read-HideValue $x[0] ($off + $x[1])
            if ($v -and [string]$v.Value -eq '1') { New-HideSet $x[0] ($off + $x[1]) $v.Value $true }
        })
        if ($sets.Count) {
            $names = (@($sets | ForEach-Object { $_.Name }) -join ', ')
            New-Hide ('defender|policy|' + $names) $(if ($s.Live) { 'info' } else { 'maybe' }) 'A rule switches the virus protection off' `
                $(if ($s.Live) { 'There is a rule that switches parts of Microsoft Defender off. Its live protection still runs.' } else { 'Microsoft Defender does not protect this PC live, and a rule keeps it that way.' }) `
                'Malware does this so that nothing stops it. Some tweak tools do it too, on purpose.' ((Get-HidePlace $pol) + ': ' + $names) '' 'Remove' `
                'RigCare deletes this rule. The protection comes back by itself or after a restart. You can undo it.' (New-HideReg $sets)
        } elseif (-not $s.Live) {
            New-Hide 'defender|off' 'maybe' 'The live virus protection is off' 'Microsoft Defender does not check files while you use them, and no other antivirus is active.' `
                'Malware switches it off so that nothing stops it. If you did it yourself, switch it on again when you are done.' 'Windows Security > Virus & threat protection > Manage settings'
        }
    }
    $wide = @($env:SystemDrive, $script:HideAt.Win, "$($script:HideAt.Win)\System32", $script:HideAt.Public, (Split-Path -Parent $script:U.Profile), $script:U.Profile, (Join-Path $script:U.Profile 'AppData'), $script:U.Temp, "$($script:HideAt.Win)\Temp") + $script:HideAt.Root
    $list = @()
    # With another antivirus Defender does not run and has no answer
    try { $list = @(Read-HideExclusions) } catch { if ($s.Other -eq $false) { throw } }
    foreach ($e in $list) {
        $v = $e.Value; $level = 'info'
        $p = ((Expand-HideText $v) -replace '[\\*]+$', '') -replace '(?i)^([A-Z]:\\Users)\\\*(?=\\|$)', $script:U.Profile.Replace('$', '$$')
        if ($e.Kind -eq 'Path') {
            if ($wide -contains $p -or $p -eq '' -or $p -match '(?i)\\(powershell|pwsh|cmd|mshta|wscript|cscript|rundll32|regsvr32)\.exe$') { $level = 'bad' }
            elseif ($p -match '^[A-Za-z]:$' -or $script:HideAt.Programs -contains $p) { $level = 'maybe' }
        } elseif ($e.Kind -eq 'Extension') { if ($v.TrimStart('*', '.') -match '^(exe|dll|scr|com|sys|msi|ps1|bat|cmd|vbs|hta)?$') { $level = 'bad' } }
        elseif ($e.Kind -eq 'Process') { if (($p -replace '^.*\\', '') -match '^(powershell|pwsh|cmd|mshta|wscript|cscript|rundll32|regsvr32|explorer|svchost)(\.exe)?$|^(\.exe)?$') { $level = 'bad' } }
        $kind = switch ($e.Kind) { 'Path' { 'this place' } 'Extension' { 'all files with this ending' } 'Process' { 'everything this program opens' } default { 'this internet address' } }
        New-Hide ('exclusion|{0}|{1}' -f $e.Kind, $v) $level $(if ($level -eq 'info') { 'Defender leaves something out: ' + (Get-HideShort $v 60) } else { 'Defender does not look at ' + (Get-HideShort $v 60) }) `
            ('Microsoft Defender is told to leave out {0}: {1}' -f $kind, $v) `
            $(if ($level -eq 'info') { 'Some people set this up for games or work folders. Malware does it too, so that its files are not found.' } else { 'This is so wide that malware can work there without being seen. Malware sets this up right after it gets in.' }) `
            'Windows Security > Virus & threat protection > Exclusions' '' 'Remove' 'Defender looks there again. If you need it, you can add it again in Windows Security.' ([pscustomobject]@{ Kind = 'exclusion'; What = $e.Kind; Value = $v })
    }
}

function Find-HideWall {
    if ((Read-HideValue 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' 'EnableLUA').Value -eq 0) {
        New-Hide 'uac|off' 'maybe' 'Windows does not ask before admin changes' 'The question "Do you want to allow this app to make changes" is switched off completely.' `
            'Every program you start gets full power over this PC without asking. Malware switches it off, and some old guides tell people to do it.' 'Search in the Start menu for: Change User Account Control settings'
    }
    if ((Read-HideShield).Wall) { return }
    $off = @(Read-HideWall)
    if ($off.Count) {
        New-Hide ('firewall|' + ($off -join ',')) 'maybe' 'The firewall is off' ('The Windows firewall is off for the network this PC is in now ({0}), and no other firewall is active.' -f ($off -join ', ')) `
            'Other devices in the same network can reach this PC more easily. Malware switches it off, and some people do it when a game does not connect.' 'Windows Security > Firewall & network protection'
    }
}

function Test-HidePublicIp([string]$Text) {
    $ip = $null
    if (-not [Net.IPAddress]::TryParse($Text, [ref]$ip)) { return $false }
    if ($ip.IsIPv4MappedToIPv6) { $ip = $ip.MapToIPv4() }
    $b = $ip.GetAddressBytes()
    if ($b.Length -eq 16) { return (($b[0] -band 0xE0) -eq 0x20) }
    return -not ($b[0] -in 0, 10, 127 -or $b[0] -ge 224 -or ($b[0] -eq 169 -and $b[1] -eq 254) -or ($b[0] -eq 172 -and $b[1] -ge 16 -and $b[1] -le 31) -or ($b[0] -eq 192 -and $b[1] -eq 168) -or ($b[0] -eq 100 -and $b[1] -ge 64 -and $b[1] -le 127))
}

# Some editors put these three bytes at the start of a file. They are not part of the first line.
$script:HideBom = [string][char]0xEF + [char]0xBB + [char]0xBF

# Long lists that block ads and telemetry are normal: only these names are looked at
function Find-HideHosts {
    $text = Read-HideHosts
    if ($text.StartsWith($script:HideBom, 'Ordinal')) { $text = $text.Substring(3) }
    $big = 'google|gmail|youtube|facebook|instagram|paypal|amazon|ebay|netflix|microsoft|live|outlook|hotmail|office|apple|icloud|yahoo|steampowered|steamcommunity|discord|discordapp|epicgames|roblox|twitch|battle|riotgames|whatsapp|coinbase|binance|twitter'
    $guard = 'malwarebytes|kaspersky|avast|avg|avira|bitdefender|eset|mcafee|norton|symantec|sophos|virustotal|drweb|f-secure|trendmicro|emsisoft|hitmanpro'
    $isBig = '^((www|mail|accounts?|login|signin|store|m|checkout)\.)?({0})\.(com|net|tv|[a-z]{{2}}|com?\.[a-z]{{2}})$|^login\.microsoftonline\.com$' -f $big
    $isGuard = '^((www|updates?|downloads?|definitions?|liveupdate)\.)*({0})\.(com|net|org|[a-z]{{2}})$|(^|\.)windowsupdate\.(com|microsoft\.com)$|^([a-z0-9]+\.)*(update|delivery\.mp|definitionupdates)\.microsoft\.com$' -f $guard
    $sent = @(); $cut = @(); $names = @(); $shut = @(); $end = -1
    # Finds the names first and then the line around each: some of these files have 100000 lines
    foreach ($m in [regex]::Matches($text, ('\b(?:{0}|{1}|windowsupdate|microsoftonline)\.' -f $big, $guard), 'IgnoreCase, CultureInvariant')) {
        if ($m.Index -lt $end) { continue }
        $from = $text.LastIndexOfAny([char[]]"`r`n", $m.Index) + 1
        $end = $text.IndexOfAny([char[]]"`r`n", $m.Index); if ($end -lt 0) { $end = $text.Length }
        $line = $text.Substring($from, $end - $from)
        $w = @(($line -replace '#.*$', '').Trim() -split '\s+')
        if ($w.Count -lt 2) { continue }
        # Two addresses of Google itself: they switch the safe search on for children
        if ($w[0] -in '216.239.38.119', '216.239.38.120') { continue }
        $public = Test-HidePublicIp $w[0]
        $b = @($w[1..($w.Count - 1)] | Where-Object { $_ -match $isBig }); $g = @($w[1..($w.Count - 1)] | Where-Object { $_ -match $isGuard })
        if ($public -and $b.Count) { $sent += $line; $names += @($b | ForEach-Object { $_ + ' to ' + $w[0] }) }
        elseif ($g.Count) { $cut += $line; $shut += $g }
    }
    $list = { param($x) $x = @($x | Select-Object -Unique); (@($x | Select-Object -First 3) -join ', ') + $(if ($x.Count -gt 3) { ' and {0} more' -f ($x.Count - 3) } else { '' }) }
    $say = 'RigCare puts a # before {0} of the hosts file, so Windows does not read {1} any more. Every other line stays, and you can undo it.'
    $lines = { param($n) if ($n -eq 1) { $say -f 'this line', 'it' } else { $say -f ('these {0} lines' -f $n), 'them' } }
    if ($sent.Count) {
        New-Hide ('hosts|sent|' + ($sent -join ';')) 'bad' 'Well-known websites are sent to another address' ('A file of Windows (hosts) sends {0}.' -f (& $list $names)) `
            'You type the right address and land on another server, which can show a copy of the page and take your password. Malware does this. A few people do it by hand to reach a blocked website.' `
            (Get-HideHostsPath) '' 'Remove' (& $lines $sent.Count) ([pscustomobject]@{ Kind = 'hosts'; Lines = $sent })
    }
    if ($cut.Count) {
        New-Hide ('hosts|cut|' + ($cut -join ';')) 'maybe' 'Update or antivirus websites are blocked' ('A file of Windows (hosts) blocks {0}.' -f (& $list $shut)) `
            'Then Windows or your antivirus does not get its updates. Malware does this to stay unseen. Some tweak tools do it on purpose to stop Windows Update.' `
            (Get-HideHostsPath) '' 'Remove' (& $lines $cut.Count) ([pscustomobject]@{ Kind = 'hosts'; Lines = $cut })
    }
}

function Find-HideProxy {
    $k = $script:U.Reg + '\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
    $on = Read-HideValue $k 'ProxyEnable'; $to = Read-HideValue $k 'ProxyServer'; $auto = Read-HideValue $k 'AutoConfigURL'
    $level = if (Test-HideCompany) { 'info' } else { 'maybe' }
    $does = 'The one who runs it can see and change where you go. Malware uses this to show ads or read along. VPNs, ad blockers and companies use it too.'
    if ($on -and [string]$on.Value -eq '1' -and [string]$to.Value) {
        New-Hide ('proxy|' + $to.Value) $level 'Your internet goes through a proxy' ('Browsers and apps send everything through {0}.' -f (Get-HideShort $to.Value)) $does 'Settings > Network & internet > Proxy' '' 'Switch off' `
            'RigCare switches the proxy off. Its address stays saved, and you can undo it.' (New-HideReg (New-HideSet $k 'ProxyEnable' $on.Value $false 0 'DWord'))
    }
    if ($auto -and [string]$auto.Value) {
        New-Hide ('proxyscript|' + $auto.Value) $level 'A script decides how you go on the internet' ('Browsers and apps ask {0} which way to take.' -f (Get-HideShort $auto.Value)) $does 'Settings > Network & internet > Proxy' '' 'Switch off' `
            'RigCare takes the address of this script away. You can undo it.' (New-HideReg (New-HideSet $k 'AutoConfigURL' $auto.Value $true))
    }
}

function Find-HideStart {
    $cv = 'SOFTWARE\Microsoft\Windows\CurrentVersion'; $u = $script:U.Reg
    $keys = @("HKLM:\$cv\Run", "HKLM:\$cv\RunOnce", "HKLM:\$cv\Policies\Explorer\Run", "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run", "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\RunOnce",
              "$u\$cv\Run", "$u\$cv\RunOnce", "$u\$cv\Policies\Explorer\Run", "$u\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Windows")
    # Switched off in Task Manager or on the page Startup apps
    $off = { param($r, $sub, $n) $a = Read-HideValue "$r\$cv\Explorer\StartupApproved\$sub" $n; $a -and $a.Value -is [byte[]] -and $a.Value.Length -and ($a.Value[0] -band 1) }
    foreach ($k in $keys) {
        foreach ($v in @(Read-HideKey $k)) {
            if ($k -like '*NT\CurrentVersion\Windows' -and $v.Name -notin 'Load', 'Run') { continue }
            $run = [string]$v.Value
            if (-not $run) { continue }
            $h = Get-HideVerdict $run
            if (-not $h) { continue }
            if ($h.Level -ne 'bad' -and $k -like '*\CurrentVersion\Run' -and (& $off $(if ($k -like 'HKLM:*') { 'HKLM:' } else { $u }) $(if ($k -like '*\WOW6432Node\*') { 'Run32' } else { 'Run' }) $v.Name)) { continue }
            $at = Get-HidePlace $k
            New-Hide ('run|{0}|{1}|{2}' -f $at, $v.Name, $run) $h.Level $h.Name ('It starts with Windows under the name "{0}": {1}' -f $v.Name, (Get-HideShort $run)) $h.Does ($at + ', ' + $v.Name) $h.File 'Remove' `
                ('RigCare takes "{0}" off the list of programs that start with Windows. You can undo it.' -f $v.Name) (New-HideReg (New-HideSet $k $v.Name $v.Value $true))
        }
    }
    foreach ($d in $script:HideAt.Startup) {
        foreach ($f in @(Read-HideFolder $d)) {
            $n = [IO.Path]::GetFileName($f); $run = '"' + $f + '"'
            if ($n -eq 'desktop.ini') { continue }
            if ($n -like '*.lnk') { $l = Read-HideLink $f; if (-not $l.Target) { continue }; $run = ('"{0}" {1}' -f $l.Target, $l.Line).Trim() }
            $h = Get-HideVerdict $run
            if (-not $h) { continue }
            if ($h.Level -ne 'bad' -and (& $off $(if (Test-HideIn $f @($script:U.Roaming)) { $u } else { 'HKLM:' }) 'StartupFolder' $n)) { continue }
            # A small .bat made by hand in this folder is common
            if ($h.Level -eq 'maybe' -and $n -match '\.(bat|cmd|ps1)$') { $h.Level = 'info' }
            New-Hide ('startup|{0}|{1}' -f $f, $run) $h.Level $h.Name ('It is in the Startup folder as "{0}"{1}' -f $n, $(if ($n -like '*.lnk') { ' and starts: ' + (Get-HideShort $run) } else { ', so it starts with Windows.' })) $h.Does $f `
                $(if ($h.File -eq $f) { '' } else { $h.File }) 'Remove' ('RigCare moves "{0}" out of the Startup folder into its own safe folder. You can undo it.' -f $n) ([pscustomobject]@{ Kind = 'file'; From = $f })
        }
    }
}

function Find-HideTasks {
    foreach ($t in @(Read-HideTasks)) {
        $run = ('"{0}" {1}' -f $t.Run.Trim('"'), $t.Line).Trim()
        $h = Get-HideVerdict $run
        if (-not $h) { continue }
        New-Hide ('task|{0}{1}|{2}' -f $t.Path, $t.Name, $run) $h.Level $h.Name ('Windows starts it by itself through the scheduled task "{0}": {1}' -f $t.Name, (Get-HideShort $run)) $h.Does ('Task Scheduler, ' + $t.Path + $t.Name) $h.File 'Switch off' `
            ('RigCare switches the scheduled task "{0}" off. It is not deleted, and you can undo it.' -f $t.Name) ([pscustomobject]@{ Kind = 'task'; Path = $t.Path; Name = $t.Name })
    }
}

# Programs to control a PC from far away: service or file name, and what people call it
$script:HideRemote = [ordered]@{ 'anydesk' = 'AnyDesk'; 'teamviewer' = 'TeamViewer'; 'screenconnect|connectwisecontrol' = 'ScreenConnect'; 'rustdesk' = 'RustDesk'; '^atera' = 'Atera'; 'splashtop|^SRService' = 'Splashtop'
    'ultraviewer' = 'UltraViewer'; 'logmein(?!.*hamachi)' = 'LogMeIn'; 'gotoassist|gotoresolve' = 'GoTo Resolve'; 'supremo' = 'Supremo'; 'netsupport|^client32' = 'NetSupport'; '^dwag' = 'DWService'; 'mesh ?agent' = 'MeshCentral'
    '^action1' = 'Action1'; '^rutserv|rmanservice' = 'Remote Utilities'; 'remoting_host|chromoting' = 'Chrome Remote Desktop'; 'tvnserver|winvnc|uvnc|vncserver' = 'VNC'; 'aeroadmin' = 'AeroAdmin'; 'remotepc' = 'RemotePC'; 'ninjarmm' = 'NinjaOne'; 'syncro' = 'Syncro' }

function Find-HideServices {
    $seen = @{}
    # Most of them are plain Windows files: those are passed over quickly
    $plain = '(?i)^"?(\\SystemRoot|%SystemRoot%|system32|{0})\\?[^"]*?\.(sys|exe)("|\s|$)' -f [regex]::Escape($script:HideAt.Win)
    foreach ($s in @(Read-HideServices)) {
        $h = $null; $run = $s.Run
        if ($run -notmatch $plain -or $run -match '(?i)\\(Temp|Fonts|Debug|Tasks)\\|(powershell|pwsh|cmd|mshta|wscript|cscript|rundll32|regsvr32|conhost)(\.exe)?["\s]') { $h = Get-HideVerdict $run }
        if (-not $h -and $s.Dll -and -not (Test-HideIn (Expand-HideText $s.Dll) @($script:HideAt.Win))) { $h = Get-HideVerdict ('"' + $s.Dll + '"'); if ($h) { $run = $s.Dll } }
        $title = if ($s.Title -and -not $s.Title.StartsWith('@')) { $s.Title } else { $s.Name }
        if ($h) {
            New-Hide ('service|{0}|{1}' -f $s.Name, $run) $h.Level $h.Name ('It runs in the background as the service "{0}": {1}' -f $title, (Get-HideShort $run)) $h.Does ('Services, ' + $s.Name) $h.File 'Switch off' `
                ('RigCare switches "{0}" off, so it does not start any more. If it is a driver or cannot be stopped now, it runs until you restart the PC. It is not deleted, and you can undo it.' -f $title) ([pscustomobject]@{ Kind = 'service'; Name = $s.Name })
            continue
        }
        if ($run -match $plain) { continue }
        $exe = (Split-HideCommand $run).Exe; $leaf = $exe -replace '^.*\\', ''
        foreach ($p in $script:HideRemote.Keys) {
            if (($s.Name -notmatch $p -and $leaf -notmatch $p) -or $seen[$p]) { continue }
            $seen[$p] = 1; $n = $script:HideRemote[$p]
            New-Hide ('remote|{0}|{1}' -f $n, $exe) 'info' ($n + ' can control this PC from far away') ('{0} runs in the background all the time.' -f $n) `
                'This is fine when you or your company set it up. If somebody on the phone asked you to install it, uninstall it now: with it, that person can use your PC and see your bank pages.' $exe $exe
            break
        }
    }
}

function Find-HideProcesses {
    foreach ($p in @(Read-HideProcesses)) {
        $f = Get-HideFull $p
        if (-not (Test-HideFake $f) -or -not (Test-HideFile $f) -or (Test-HideSigned $f)) { continue }
        $n = [IO.Path]::GetFileName($f)
        New-Hide ('process|' + $f) 'bad' ($n + ' runs now and is not the real one') ('A program with the name of a Windows file runs from another folder: {0}' -f $f) `
            'Malware takes the name of a Windows file so that nobody wonders about it in Task Manager. The real one is only in the Windows folder.' $f $f
    }
}

function Find-HideEvents {
    foreach ($e in @(Read-HideEvents)) {
        # An example that old Windows versions brought along
        if ($e.Name -eq 'BVTConsumer' -and $e.Text -match 'KernCap\.vbs') { continue }
        $level = 'maybe'; $file = ''
        if ($e.Class -like 'Command*') {
            $run = if ($e.Text) { $e.Text } else { '"' + $e.Run + '"' }
            $c = Split-HideCommand $run; $h = Get-HideVerdict $run
            if ($h) { $file = $h.File; if ($h.Level -eq 'bad') { $level = 'bad' } }
            elseif ($c.Base -notmatch $script:HideTools -and (Test-HideIn $c.Exe (@($script:HideAt.Win) + $script:HideAt.Programs))) { continue }
        } else { $run = $e.Run + ' ' + $e.Text; if ((Test-HideOrder 'powershell' ('-w 1 ' + $e.Text)) -eq 'bad') { $level = 'bad' } }
        New-Hide ('event|{0}|{1}|{2}' -f $e.Class, $e.Name, $run) $level 'A hidden order waits inside Windows' ('Windows runs this by itself when something happens, under the name "{0}": {1}' -f $e.Name, (Get-HideShort $run)) `
            'This place is hard to find, so malware uses it to come back. A few tools of PC makers and companies use it too.' ('WMI, root\subscription, ' + $e.Class + ', ' + $e.Name) $file 'Remove' `
            'RigCare deletes this order and what it waits for. This cannot be undone.' ([pscustomobject]@{ Kind = 'event'; Class = $e.Class; Name = $e.Name; Run = $run })
    }
}

function Find-HideDebugger {
    $nt = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $door = 'sethc', 'utilman', 'osk', 'magnify', 'narrator', 'displayswitch', 'atbroker'
    $guard = 'MsMpEng|MpCmdRun|NisSrv|SecurityHealth\w*|smartscreen|mbam\w*|avast\w*|avg\w*|avp\w*|bdagent|vsserv|egui|ekrn|mcshield|norton\w*|ns|hitmanpro\w*|autoruns\w*|taskmgr'
    foreach ($s in @(Read-HideSubs "$nt\Image File Execution Options")) {
        $n = $s -replace '\.exe$', ''; $isDoor = $door -contains $n
        if (-not $isDoor -and $n -notmatch ('^({0})$' -f $guard)) { continue }
        $k = "$nt\Image File Execution Options\$s"; $v = Read-HideValue $k 'Debugger'
        if (-not $v -or -not [string]$v.Value) { continue }
        $c = Split-HideCommand ([string]$v.Value)
        # Process Explorer and programs like it put themselves in the place of Task Manager
        if ($n -eq 'taskmgr' -and ($c.Base -match '^(procexp|processhacker|systeminformer|taskexplorer)' -or ((Test-HideIn $c.Exe $script:HideAt.Programs) -and (Test-HideFile $c.Exe) -and (Test-HideSigned $c.Exe)))) { continue }
        $file = if ((Test-HideIn $c.Exe @($script:HideAt.Win)) -or -not (Test-HideFile $c.Exe)) { '' } else { $c.Exe }
        New-Hide ('debugger|{0}|{1}' -f $s, $v.Value) 'bad' $(if ($isDoor) { 'The sign-in screen has a back door' } else { $s + ' cannot start' }) ('When Windows wants to start {0}, this starts instead: {1}' -f $s, (Get-HideShort $v.Value)) `
            $(if ($isDoor) { 'This tool can be opened on the sign-in screen, so somebody at this PC or far away gets in without your password.' } else { 'Malware does this so that the program that could find it does not open. Some tools that remove Defender do it too.' }) `
            ((Get-HidePlace $k) + ', Debugger') $file 'Remove' ('RigCare deletes this setting, so {0} starts normally again. You can undo it.' -f $s) (New-HideReg (New-HideSet $k 'Debugger' $v.Value $true))
    }
    foreach ($s in @(Read-HideSubs "$nt\SilentProcessExit")) {
        $k = "$nt\SilentProcessExit\$s"; $v = Read-HideValue $k 'MonitorProcess'
        if (-not $v -or -not [string]$v.Value) { continue }
        $c = Split-HideCommand ([string]$v.Value)
        if (Test-HideIn $c.Exe (@($script:HideAt.Win) + $script:HideAt.Programs)) { continue }
        New-Hide ('exit|{0}|{1}' -f $s, $v.Value) 'maybe' ('A program starts each time {0} closes' -f $s) ('When {0} closes, Windows starts: {1}' -f $s, (Get-HideShort $v.Value)) 'Malware uses this rare setting to come back. Programmers use it to look for errors.' `
            ((Get-HidePlace $k) + ', MonitorProcess') $(if (Test-HideFile $c.Exe) { $c.Exe } else { '' }) 'Remove' 'RigCare deletes this setting. You can undo it.' (New-HideReg (New-HideSet $k 'MonitorProcess' $v.Value $true))
    }
}

function Find-HideSignIn {
    $nt = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion'; $sys = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'; $u = $script:U.Reg; $win = $script:HideAt.Win
    foreach ($x in @(@("HKLM:\$nt\Winlogon", 'Shell', 'explorer.exe'), @("HKLM:\$nt\Winlogon", 'Userinit', "$win\system32\userinit.exe,"), @("$u\$nt\Winlogon", 'Shell', ''), @("$u\$nt\Winlogon", 'Userinit', ''), @("HKLM:\$sys", 'Shell', ''), @("$u\$sys", 'Shell', ''))) {
        $v = Read-HideValue $x[0] $x[1]
        if (-not $v -or -not ([string]$v.Value).Trim(' ', ',')) { continue }
        $good = if ($x[1] -eq 'Shell') { @('explorer.exe', 'explorer', "$win\explorer.exe") } else { @('userinit.exe', 'userinit', "$win\system32\userinit.exe", "$win\system32\userinit") }
        $more = @((Expand-HideText ([string]$v.Value)) -split ',' | ForEach-Object { $_.Trim().Trim('"') } | Where-Object { $_ -and $good -notcontains $_ })
        if (-not $more.Count) { continue }
        # Some people start a game launcher or another desktop instead: those are in Program Files and signed
        $exe = @($more | ForEach-Object { (Split-HideCommand $_).Exe })
        $known = @($exe | Where-Object { -not ((Test-HideIn $_ $script:HideAt.Programs) -and (Test-HideFile $_) -and (Test-HideSigned $_)) }).Count -eq 0
        $file = @($exe | Where-Object { -not (Test-HideIn $_ @($win)) -and (Test-HideFile $_) })[0]
        $set = if ($x[2]) { New-HideSet $x[0] $x[1] $v.Value $false $x[2] $v.Type } else { New-HideSet $x[0] $x[1] $v.Value $true }
        New-Hide ('signin|{0}|{1}|{2}' -f (Get-HidePlace $x[0]), $x[1], $v.Value) $(if ($known) { 'maybe' } else { 'bad' }) 'Something else starts when you sign in' ('Windows should only open the desktop here, but it starts: {0}' -f (Get-HideShort $v.Value)) `
            'Malware adds itself here because it then starts before everything else, also in safe mode. Only a few people set up another program here on purpose.' ((Get-HidePlace $x[0]) + ', ' + $x[1]) ([string]$file) 'Remove' `
            'RigCare puts back what Windows normally has here. You can undo it.' (New-HideReg $set)
    }
    foreach ($k in "HKLM:\$nt\Windows", 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows NT\CurrentVersion\Windows') {
        $on = Read-HideValue $k 'LoadAppInit_DLLs'; $v = Read-HideValue $k 'AppInit_DLLs'
        if (-not $on -or [string]$on.Value -ne '1' -or -not ([string]$v.Value).Trim()) { continue }
        # Old graphics drivers do this with signed files
        $dll = @(([string]$v.Value).Trim() -split $(if ($v.Value -match '["~]|\\Program') { '[,;]' } else { '[\s,;]+' }) | ForEach-Object { Get-HideFull (Expand-HideText $_) } | Where-Object { (Test-HideFile $_) -and -not (Test-HideSigned $_) })
        if (-not $dll.Count) { continue }
        New-Hide ('appinit|{0}|{1}' -f (Get-HidePlace $k), $v.Value) 'maybe' 'A file is loaded into every program' ('Windows loads this into every program with a window: {0}' -f (Get-HideShort $v.Value)) 'Malware uses this old setting to read along everywhere. A few old drivers and tools use it too.' `
            ((Get-HidePlace $k) + ', AppInit_DLLs') $dll[0] 'Switch off' 'RigCare switches this old setting off. The list stays, and you can undo it.' (New-HideReg (New-HideSet $k 'LoadAppInit_DLLs' $on.Value $false 0 'DWord'))
    }
    $k = "HKLM:\$nt\Winlogon\SpecialAccounts\UserList"
    $names = @(Read-HideKey $k | Where-Object { [string]$_.Value -eq '0' } | ForEach-Object { $_.Name })
    if ($names.Count) {
        foreach ($n in @(Read-HideAdmins $names)) {
            New-Hide ('account|' + $n) 'maybe' ('A hidden admin account: ' + $n) ('The account "{0}" can change everything on this PC, but the sign-in screen does not show it.' -f $n) `
                'Malware and callers with bad plans make such an account to come back later. Some programs and companies make one too.' ((Get-HidePlace $k) + ', ' + $n)
        }
    }
}

# What Windows does when a program is opened
function Find-HideOpen {
    $u = $script:U.Reg + '\Software\Classes'; $good = '"%1" %*'
    $does = 'Then another program always runs first, whatever you open. Malware does this so that it cannot be avoided.'
    foreach ($c in 'exefile', 'comfile', 'batfile', 'cmdfile') {
        foreach ($r in 'HKLM:\SOFTWARE\Classes', $u) {
            $k = "$r\$c\shell\open\command"; $v = Read-HideValue $k '(default)'
            if (-not $v -or (([string]$v.Value).Trim() -replace '\s+', ' ') -in '', $good, '%1 %*') { continue }
            if ($c -in 'batfile', 'cmdfile') { $s = Split-HideCommand ([string]$v.Value); if ($s.Base -in 'cmd', 'wt' -and $s.Line -match '%1' -and -not (Test-HideOrder 'cmd' $s.Line)) { continue } }
            $f = (Split-HideCommand ([string]$v.Value)).Exe
            New-Hide ('open|{0}|{1}' -f (Get-HidePlace $k), $v.Value) 'bad' 'Another program runs first when you open something' ('Every time you open a .{0} file, Windows starts: {1}' -f $c.Substring(0, 3), (Get-HideShort $v.Value)) $does (Get-HidePlace $k) `
                $(if ((Test-HideFile $f) -and -not (Test-HideIn $f @($script:HideAt.Win))) { $f } else { '' }) 'Remove' 'RigCare puts back what Windows normally has here. You can undo it.' (New-HideReg (New-HideSet $k '(default)' $v.Value $false $good 'String'))
        }
    }
    foreach ($r in 'HKLM:\SOFTWARE\Classes', $u) {
        $v = Read-HideValue "$r\.exe" '(default)'
        if ($v -and [string]$v.Value -and $v.Value -ne 'exefile') {
            New-Hide ('open|{0}|{1}' -f (Get-HidePlace "$r\.exe"), $v.Value) 'bad' 'Windows opens programs in a wrong way' ('Files that end in .exe do not belong to Windows here, but to "{0}".' -f (Get-HideShort $v.Value)) $does (Get-HidePlace "$r\.exe") '' 'Remove' `
                'RigCare puts back what Windows normally has here. You can undo it.' (New-HideReg (New-HideSet "$r\.exe" '(default)' $v.Value $false 'exefile' 'String'))
        }
    }
    # Two parts of Windows that start with admin rights: normally the user has no settings of his own for them
    foreach ($c in 'ms-settings', 'mscfile') {
        $k = "$u\$c\shell\open\command"; $v = Read-HideValue $k '(default)'
        if (-not $v -or -not [string]$v.Value) { continue }
        $sets = @(New-HideSet $k '(default)' $v.Value $true); $e = Read-HideValue $k 'DelegateExecute'
        if ($e) { $sets += New-HideSet $k 'DelegateExecute' $e.Value $true }
        $f = (Split-HideCommand ([string]$v.Value)).Exe
        New-Hide ('open|{0}|{1}' -f (Get-HidePlace $k), $v.Value) 'bad' 'A trick to get admin rights without asking' ('A part of Windows that runs as admin starts this instead: {0}' -f (Get-HideShort $v.Value)) 'Malware does this to get full power over the PC without the question from Windows. Normal programs do not do it.' `
            (Get-HidePlace $k) $(if ((Test-HideFile $f) -and -not (Test-HideIn $f @($script:HideAt.Win))) { $f } else { '' }) 'Remove' 'RigCare deletes this setting, so Windows uses its own again. You can undo it.' (New-HideReg $sets)
    }
}

function Find-HidePolicies {
    $level = $null
    foreach ($b in @(@('Chrome', 'Google\Chrome'), @('Edge', 'Microsoft\Edge'), @('Brave', 'BraveSoftware\Brave'))) {
        foreach ($r in 'HKLM:\SOFTWARE\Policies', ($script:U.Reg + '\Software\Policies')) {
            $k = $r + '\' + $b[1]
            foreach ($v in @(Read-HideKey "$k\ExtensionInstallForcelist")) {
                if (-not [string]$v.Value) { continue }
                if (-not $level) { $level = if (Test-HideCompany) { 'info' } else { 'maybe' } }
                $id = ([string]$v.Value -split ';')[0]
                New-Hide ('extension|{0}|{1}' -f (Get-HidePlace $k), $v.Value) $level ('{0} is forced to use an extension' -f $b[0]) ('A rule installs the extension {0} in {1}, and you cannot remove it there.' -f $id, $b[0]) `
                    'Bad extensions do this to stay, and can read every page you open. Some antivirus programs, companies and schools do it too.' ((Get-HidePlace "$k\ExtensionInstallForcelist") + ', ' + $v.Name) '' 'Remove' `
                    ('RigCare deletes this rule. {0} takes the extension away after it is opened again. You can undo it.' -f $b[0]) (New-HideReg (New-HideSet "$k\ExtensionInstallForcelist" $v.Name $v.Value $true))
            }
            $page = @(foreach ($n in 'HomepageLocation', 'NewTabPageLocation', 'DefaultSearchProviderSearchURL') { $v = Read-HideValue $k $n; if ($v -and [string]$v.Value -match '^\s*(https?:|www\.)') { [pscustomobject]@{ Key = $k; Name = $n; Value = $v.Value } } }) +
                    @(Read-HideKey "$k\RestoreOnStartupURLs" | Where-Object { [string]$_.Value -match '^\s*(https?:|www\.)' } | ForEach-Object { [pscustomobject]@{ Key = "$k\RestoreOnStartupURLs"; Name = $_.Name; Value = $_.Value } })
            if (-not $page.Count) { continue }
            $urls = @($page | ForEach-Object { [string]$_.Value } | Select-Object -Unique) -join ', '
            New-Hide ('page|{0}|{1}' -f (Get-HidePlace $k), $urls) 'info' ('A rule sets the start page or search of {0}' -f $b[0]) ('{0} has to use {1}, and you cannot change it there.' -f $b[0], (Get-HideShort $urls)) `
                'Adware does this to earn money with your searches. Companies and schools do it too.' (Get-HidePlace $k) '' 'Remove' ('RigCare deletes this rule, so you can choose again in {0}. You can undo it.' -f $b[0]) `
                (New-HideReg @($page | ForEach-Object { New-HideSet $_.Key $_.Name $_.Value $true }))
        }
    }
}

# Only shortcuts with the name of the browser itself: one that is called like a website is meant to open it
function Find-HideShortcuts {
    $u = $script:U; $menu = 'Microsoft\Windows\Start Menu'; $quick = Join-Path $u.Roaming 'Microsoft\Internet Explorer\Quick Launch'
    $all = @(Read-HideFolder $u.Desktop '*.lnk') + @(Read-HideFolder (Join-Path $script:HideAt.Public 'Desktop') '*.lnk') + @(Read-HideFolder $quick '*.lnk') + @(Read-HideFolder "$quick\User Pinned\TaskBar" '*.lnk') +
           @(Read-HideFolder (Join-Path $u.Roaming $menu) '*.lnk' 'all') + @(Read-HideFolder (Join-Path $env:ProgramData $menu) '*.lnk' 'all')
    foreach ($f in $all) {
        if ([IO.Path]::GetFileNameWithoutExtension($f) -notmatch '^(.+ - )?(google chrome|chrome|chromium|microsoft edge|edge|brave|brave browser|mozilla firefox|firefox|opera|opera gx|opera browser|opera gx browser|vivaldi|internet explorer)( \(\d+\))?$') { continue }
        $l = Read-HideLink $f
        if ($l.Target -notmatch '\\(chrome|msedge|brave|firefox|opera|launcher|vivaldi|iexplore)\.exe$' -or $l.Line -match '(?i)--app(-id)?=') { continue }
        $parts = @([regex]::Matches($l.Line, '(?:[^\s"]|"[^"]*")+') | ForEach-Object { $_.Value })
        $site = @($parts | Where-Object { $_.Trim('"') -match '^(https?://|www\.)\S+$|^[a-z0-9][a-z0-9-]*(\.[a-z0-9-]+)*\.[a-z]{2,}(/\S*)?$' })
        if (-not $site.Count) { continue }
        $n = [IO.Path]::GetFileName($f); $line = @($parts | Where-Object { $site -notcontains $_ }) -join ' '
        New-Hide ('shortcut|{0}|{1}' -f $f, $l.Line) 'maybe' 'A browser shortcut opens a website by itself' ('The shortcut "{0}" always opens {1}.' -f ($n -replace '\.lnk$', ''), (Get-HideShort ($site -join ' '))) `
            'Adware adds its page to the shortcut, so it comes back however often you change your start page. Some people add a page there by hand.' $f '' 'Remove' 'RigCare takes only this website out of the shortcut. You can undo it.' `
            ([pscustomobject]@{ Kind = 'link'; Path = $f; Old = $l.Line; New = $line })
    }
}

# Names that make a program look like a picture, a document or a video
function Find-HideDoubles {
    $turn = [string][char]0x202E; $n = 0
    $a = '\.(pdf|docx?|xlsx?|pptx?|rtf|txt|jpe?g|png|gif|bmp|webp|mp4|mkv|avi|mov|wmv|mp3|wav)[\s_]*\.'
    foreach ($d in @($script:HideAt.Downloads, $script:U.Desktop, $script:HideAt.Documents | Select-Object -Unique)) {
        foreach ($f in @(Read-HideFolder $d '*' 'one')) {
            $name = $f.Substring($f.LastIndexOf('\') + 1); $flip = $name.Contains($turn)
            if (-not $flip -and $name -notmatch $a) { continue }
            if ($name -notmatch '\.(exe|scr|com|pif|bat|cmd|js|jse|vbs|vbe|wsf|hta|cpl|msi|lnk)$') { continue }
            if (-not $flip -and $name -notmatch ($a + '(exe|scr|com|pif|bat|cmd|js|jse|vbs|vbe|wsf|hta|cpl|msi|lnk)$')) { continue }
            # Code of websites has names like viewer.pdf.js, and Windows itself makes report.pdf.lnk
            if ($name -match '\.js$' -and -not $flip -and [IO.Path]::GetDirectoryName($f) -ne $d.TrimEnd('\')) { continue }
            if ($name -like '*.lnk') { $c = Split-HideCommand ('"' + (Read-HideLink $f).Target + '"'); if ($c.Base -notmatch $script:HideTools) { continue } }
            elseif (-not $flip -and (Test-HideSigned $f)) { continue }
            $show = $name.Replace($turn, ''); $end = $name.Substring($name.LastIndexOf('.'))
            # These small text files can also be somebody's own work
            $level = if (-not $flip -and $end -in '.bat', '.cmd', '.js') { 'maybe' } else { 'bad' }
            New-Hide ('name|' + $f) $level ('A program that looks like a normal file: ' + (Get-HideShort $show 60)) ('The name of this file makes it look like a picture, document or video, but it ends in {0}, so opening it runs a program.' -f $end) `
                'This is a trick to make people open malware. Do not open it.' $f $f
            if ((++$n) -ge 40) { return }
        }
    }
}

# Looks everywhere and gives back what it found. Changes nothing. A check that fails does not stop the others.
function Get-HidingPlaces([scriptblock]$Tell) {
    $checks = @(@('Looking at the virus protection', 'Find-HideDefender'), @('Looking at the firewall', 'Find-HideWall'), @('Looking for websites that are sent elsewhere', 'Find-HideHosts'), @('Looking at the way to the internet', 'Find-HideProxy'),
                @('Looking at what starts with Windows', 'Find-HideStart'), @('Looking at the scheduled tasks', 'Find-HideTasks'), @('Looking at services and drivers', 'Find-HideServices'), @('Looking at what runs now', 'Find-HideProcesses'),
                @('Looking for hidden orders', 'Find-HideEvents'), @('Looking for blocked programs', 'Find-HideDebugger'), @('Looking at the sign-in', 'Find-HideSignIn'), @('Looking at how programs are opened', 'Find-HideOpen'),
                @('Looking at the rules of your browsers', 'Find-HidePolicies'), @('Looking at the browser shortcuts', 'Find-HideShortcuts'), @('Looking for misleading file names', 'Find-HideDoubles'))
    $seen = New-Object System.Collections.Generic.HashSet[string]
    Start-Hide
    try {
        foreach ($c in $checks) {
            if (Test-JobStop) { break }
            if ($Tell) { try { $null = & $Tell $c[0] } catch {} }
            # One after the other, so what was found stays when the rest of a check fails
            try { & $c[1] | ForEach-Object { if ($_ -and $_.Key -and $seen.Add($_.Key)) { $_ } } }
            catch { if ($script:Sum) { $script:Sum.Failed += ($c[0] -replace '^Looking (at|for) ', '') } }
        }
    } finally { Stop-Hide }
}

function Stop-Hide { if ($script:HideShell) { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($script:HideShell); $script:HideShell = $null } }

# ------------------------------------------------------- one change and back --

# Only these places in the registry are changed or put back, whatever a saved list says
function Test-HideRegPlace([string]$Path) {
    $root = @('HKLM:', $script:U.Reg | Where-Object { $Path.StartsWith($_ + '\', 'OrdinalIgnoreCase') })[0]
    if (-not $root) { return $false }
    return ($Path.Substring($root.Length + 1) -match ('^SOFTWARE\\((WOW6432Node\\)?Microsoft\\(Windows\\CurrentVersion\\(Run|RunOnce|Internet Settings|Policies\\(System|Explorer\\Run))|Windows NT\\CurrentVersion\\(Windows|Winlogon|(Image File Execution Options|SilentProcessExit)\\[^\\]+))' +
        '|Policies\\(Microsoft\\Windows Defender(\\Real-Time Protection)?|(Google\\Chrome|Microsoft\\Edge|BraveSoftware\\Brave)(\\(ExtensionInstallForcelist|RestoreOnStartupURLs))?)|Classes\\(\.exe|(exefile|comfile|batfile|cmdfile|ms-settings|mscfile)\\shell\\open\\command))$'))
}

# Makes the changes one after the other and reads each one back. If one does not work, the ones
# before it are put back. Gives back what is needed to undo all of them.
function Set-HideReg($Sets) {
    $back = @()
    $one = {
        param($s)
        if ($s.Gone) { Remove-HideValue $s.Path $s.Name } else { Write-HideValue $s.Path $s.Name $s.Value $s.Type }
        $v = Read-HideValue $s.Path $s.Name
        if ($(if ($s.Gone) { $null -ne $v } else { -not $v -or [string]$v.Value -cne [string]$s.Value })) { throw 'Windows did not keep the change. Something on this PC may put it back.' }
    }
    try {
        foreach ($s in @($Sets)) {
            if (-not (Test-HideRegPlace $s.Path)) { throw 'This is not a place that RigCare changes.' }
            $v = Read-HideValue $s.Path $s.Name
            if (-not $v -and $s.Gone) { continue }
            if ([string]$v.Value -cne [string]$s.Old) { throw 'It changed since it was found. Scan again.' }
            $now = if ($s.Gone) { '' } else { [string]$s.Value }
            $back = @($(if ($v) { New-HideSet $s.Path $s.Name $now $false $v.Value $v.Type } else { New-HideSet $s.Path $s.Name $now $true })) + $back
            & $one $s
        }
    } catch { $e = $_; foreach ($b in $back) { try { & $one $b } catch {} }; throw $e }
    return $back
}

# Puts a # before these lines of the hosts file, or takes it away again
function Set-HideHosts([string[]]$Lines, [bool]$Mark) {
    $want = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($l in $Lines) { [void]$want.Add($(if ($Mark) { $l } else { '# ' + $l })) }
    $n = 0
    $text = Read-HideHosts; $first = ''
    if ($text.StartsWith($script:HideBom, 'Ordinal')) { $first = $script:HideBom; $text = $text.Substring(3) }
    $parts = [regex]::Split($text, '(\r\n|\n|\r)')
    for ($i = 0; $i -lt $parts.Length; $i += 2) { if ($want.Contains($parts[$i])) { $parts[$i] = if ($Mark) { '# ' + $parts[$i] } else { $parts[$i].Substring(2) }; $n++ } }
    if (-not $n) { throw 'The lines are not there any more. Scan again.' }
    $text = $first + [string]::Concat($parts)
    Write-HideHosts $text
    if ((Read-HideHosts) -cne $text) { throw 'Windows did not keep the change. Something on this PC may put it back.' }
}

function Get-HideWhy($Record) {
    $e = $Record.Exception
    while ($e.InnerException) { $e = $e.InnerException }
    if ($e -is [UnauthorizedAccessException] -or $e -is [Security.SecurityException] -or ([string]$e.HResult) -in '-2147024891', '-2147217405') { return 'Windows did not allow it.' }
    if ($Record.FullyQualifiedErrorId -eq $Record.Exception.Message) { return $Record.Exception.Message }    # one of the sentences from here
    return ('Windows could not do it: ' + ([string]$e.Message).Trim())
}

# Does exactly the one change of a finding, looks if it worked, and says how to put it back
function Repair-HidingPlace($Fix) {
    Start-Hide
    try {
        $undo = $null
        switch ([string]$Fix.Kind) {
            'reg' {
                $b = @(Set-HideReg $Fix.Sets)
                if ($b.Count) { $undo = New-HideReg $b; $undo | Add-Member NoteProperty Sid ([string]$script:U.Sid) }
            }
            'exclusion' {
                Remove-HideExclusion $Fix.What $Fix.Value
                if (@(Read-HideExclusions | Where-Object { $_.Kind -eq $Fix.What -and $_.Value -eq $Fix.Value }).Count) { throw 'A rule on this PC keeps it, so Windows did not take it away.' }
            }
            'hosts' { Set-HideHosts @($Fix.Lines) $true; $undo = [pscustomobject]@{ Kind = 'hosts'; Lines = @($Fix.Lines) } }
            'file' {
                $from = [string]$Fix.From
                if ($script:HideAt.Startup -notcontains [IO.Path]::GetDirectoryName($from)) { throw 'This is not a place that RigCare changes.' }
                if (-not (Test-HideFile $from)) { throw 'It is not there any more.' }
                if (-not (Test-PlainPath $from)) { throw 'The folder is a link to another place, so RigCare leaves it alone.' }
                $to = Join-Path (Get-SafeFolder 'startup') ([guid]::NewGuid().ToString('N').Substring(0, 8) + ' ' + [IO.Path]::GetFileName($from))
                Move-HideFile $from $to
                if ((Test-HideFile $from) -or -not (Test-HideFile $to)) { throw 'Windows did not move it.' }
                $undo = [pscustomobject]@{ Kind = 'file'; From = $to; To = $from }
            }
            'task' {
                if (Test-HideTaskOn $Fix.Path $Fix.Name) {
                    Set-HideTask $Fix.Path $Fix.Name $false
                    if (Test-HideTaskOn $Fix.Path $Fix.Name) { throw 'Windows did not switch the task off.' }
                    $undo = [pscustomobject]@{ Kind = 'task'; Path = [string]$Fix.Path; Name = [string]$Fix.Name }
                }
            }
            'service' {
                $s = Read-HideService $Fix.Name
                if (-not $s) { throw 'The service is not there any more.' }
                Set-HideService $Fix.Name 'Disabled' $false
                if ([string](Read-HideService $Fix.Name).Start -ne 'Disabled') { throw 'Windows did not switch the service off.' }
                $undo = [pscustomobject]@{ Kind = 'service'; Name = [string]$Fix.Name; Start = [string]$s.Start; On = [bool]$s.On }
            }
            'event' {
                Remove-HideEvent $Fix.Class $Fix.Name
                if (@(Read-HideEvents | Where-Object { $_.Class -eq $Fix.Class -and $_.Name -eq $Fix.Name }).Count) { throw 'Windows did not delete it.' }
            }
            'link' {
                if ((Read-HideLink $Fix.Path).Line -cne [string]$Fix.Old) { throw 'It changed since it was found. Scan again.' }
                Write-HideLink $Fix.Path $Fix.New
                if ((Read-HideLink $Fix.Path).Line -cne [string]$Fix.New) { throw 'Windows did not change the shortcut.' }
                $undo = [pscustomobject]@{ Kind = 'link'; Path = [string]$Fix.Path; Old = [string]$Fix.New; New = [string]$Fix.Old }
            }
            default { throw 'RigCare does not know this change.' }
        }
        return [pscustomobject]@{ Ok = $true; Why = ''; Undo = $undo }
    } catch { return [pscustomobject]@{ Ok = $false; Why = (Get-HideWhy $_); Undo = $null } }
    finally { Stop-Hide }
}

function Undo-HidingPlace($Undo) {
    Start-Hide
    try {
        switch ([string]$Undo.Kind) {
            'reg' {
                # A setting of a person goes back to the same person, not to whoever is here now
                foreach ($s in @($Undo.Sets)) {
                    $m = [regex]::Match([string]$s.Path, '^(HKCU:|Registry::HKEY_USERS\\S-1-[\d-]+)(?=\\)')
                    if (-not $m.Success) { continue }
                    if ([string]$Undo.Sid -ne [string]$script:U.Sid) { return $false }
                    $s.Path = $script:U.Reg + ([string]$s.Path).Substring($m.Length)
                }
                [void](Set-HideReg $Undo.Sets)
            }
            'hosts' { Set-HideHosts @($Undo.Lines) $false }
            'file' {
                # Only from the safe folder back into a Startup folder, and never over another file
                if (-not (Test-HideIn ([string]$Undo.From) @((Join-Path $script:SafeRoot 'startup'))) -or $script:HideAt.Startup -notcontains [IO.Path]::GetDirectoryName([string]$Undo.To) -or (Test-HideFile $Undo.To) -or -not (Test-PlainPath ([string]$Undo.To))) { return $false }
                Move-HideFile $Undo.From $Undo.To
                return [bool](Test-HideFile $Undo.To)
            }
            'task' { Set-HideTask $Undo.Path $Undo.Name $true; return [bool](Test-HideTaskOn $Undo.Path $Undo.Name) }
            'service' { Set-HideService $Undo.Name $Undo.Start ([bool]$Undo.On); return ([string](Read-HideService $Undo.Name).Start -eq [string]$Undo.Start) }
            'link' {
                if ((Read-HideLink $Undo.Path).Line -cne [string]$Undo.Old) { return $false }
                Write-HideLink $Undo.Path $Undo.New
                return ((Read-HideLink $Undo.Path).Line -ceq [string]$Undo.New)
            }
            default { return $false }
        }
        return $true
    } catch { return $false }
    finally { Stop-Hide }
}

# ---- a background worker of the window only needs the parts above
if ($global:RigCareJob) { return }
