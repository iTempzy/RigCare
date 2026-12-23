# --------------------------------------------------------- startup and bloatware --

# Turns one startup app on or off, the way Task Manager does. Returns if it worked.
function Set-StartupApp($App, [bool]$On) {
    try {
        if (-not (Test-Path -LiteralPath $App.Approved)) { [void](New-Item -Path $App.Approved -Force -ErrorAction Stop) }
        # Same format Task Manager uses: 02 = on, 03 = off + when it was turned off
        $bytes = New-Object byte[] 12
        if ($On) { $bytes[0] = 2 }
        else { $bytes[0] = 3; [Array]::Copy([BitConverter]::GetBytes((Get-Date).ToFileTime()), 0, $bytes, 4, 8) }
        [void](New-ItemProperty -LiteralPath $App.Approved -Name $App.Name -Value $bytes -PropertyType Binary -Force -ErrorAction Stop)
        $App.On = $On; $App.New = $On
        return $true
    } catch { return $false }
}

function Get-StartupList { return @(Get-StartupApps | Sort-Object @{ Expression = { $_.Note -like 'keep*' } }, Display) }

function Get-BloatState {
    $installed = @(Get-UserApps)
    $names = @($installed | ForEach-Object { $_.Name })
    $after = @()
    try {
        # Only shown shorter here. The list itself is cleaned by the next removal: an app that is
        # being removed right now is on the list and still installed.
        $after = @(Read-Removed | Where-Object { $names -notcontains $_.Pkg })
    } catch { Write-JobLog $_.Exception.Message }
    return [pscustomobject]@{ Apps = @(Get-BloatApps $installed); Removed = $after }
}

# ------------------------------------------------------------------ games, DNS --

# Status of the Microsoft files games need, as rows: kind (ok / warn / info), name, text
function Get-GameFileRows {
    $dirs = Get-SysDirs
    $rows = @()
    $kinds = @()
    if ($dirs.X64) { $kinds += , @('64-bit', $dirs.X64, @('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')) }
    $kinds += , @('32-bit', $dirs.X86, @('msvcp140.dll', 'vcruntime140.dll'))
    foreach ($k in $kinds) {
        $s = Get-VcState $k[1] $k[2]
        $n = 'Visual C++ 2015-2026, ' + $k[0]
        if (-not $s.Ok) { $rows += New-FileRow 'warn' $n ('Missing: ' + ($s.Missing -join ', ')) 'Most games and apps need this one.' }
        elseif ($s.Version -and [version]$s.Version -lt [version]'14.40') { $rows += New-FileRow 'warn' $n ('Version {0} is old' -f $s.Version) 'Newer games can need the latest.' }
        else { $rows += New-FileRow 'ok' $n ('Installed' + $(if ($s.Version) { ', version ' + $s.Version } else { '' })) '' }
    }
    foreach ($v in @(@($script:OldVc) + , @('2008') + , @('2005'))) {
        $miss = Get-OldVcMissing $dirs $v[0] @($v | Select-Object -Skip 1)
        if ($miss.Count -eq 0) { $rows += New-FileRow 'ok' ('Visual C++ ' + $v[0]) 'Installed' '' }
        else { $rows += New-FileRow 'info' ('Visual C++ ' + $v[0]) ('Missing: ' + ($miss -join ' and ')) 'Only some older games need it.' }
    }
    $miss = @(Get-DxMissing $dirs)
    $dxMissing = $miss.Count; $dxAll = $script:DxFiles.Count * @($dirs.X64, $dirs.X86 | Where-Object { $_ }).Count
    if ($dxMissing -eq 0) { $rows += New-FileRow 'ok' 'DirectX files for older games' ('Installed, all {0} files' -f $dxAll) '' }
    else {
        $txt = if ($dxMissing -eq $dxAll) { 'Not installed' } else { '{0} of {1} files missing: {2}' -f $dxMissing, $dxAll, ((@($miss | Select-Object -Unique -First 4) -join ', ') + $(if (@($miss | Select-Object -Unique).Count -gt 4) { ' and more' })) }
        $rows += New-FileRow 'info' 'DirectX files for older games' $txt 'Only some older games need them. DirectX 12 is not changed.'
    }
    return [pscustomobject]@{ Rows = $rows; Fix = @(Get-GameFix $dirs) }
}

# The older DirectX files that are not there (a name twice: missing in both system folders)
function Get-DxMissing($Dirs) {
    foreach ($d in @($Dirs.X64, $Dirs.X86)) {
        if (-not $d) { continue }
        foreach ($f in $script:DxFiles) { if (-not (Test-Path -LiteralPath (Join-Path $d $f))) { $f } }
    }
}

# What the button on the Games page installs: the missing Visual C++ versions, and
# Microsoft's own DirectX package when one of its files is missing
function Get-GameFix($Dirs) {
    Get-VcFixList $Dirs
    if (@(Get-DxMissing $Dirs).Count -gt 0) { [pscustomobject]@{ Id = 'Microsoft.DirectX'; Name = 'DirectX files for older games' } }
}

function New-FileRow([string]$Kind, [string]$Name, [string]$Text, [string]$Hint) {
    [pscustomobject]@{ Kind = $Kind; Name = $Name; Text = $Text; Hint = $Hint }
}

# Installs the missing packages from Microsoft, then looks at the files again
function Invoke-VcFix($List) {
    $res = @(Invoke-AppJob 'install' @($List | ForEach-Object { [pscustomobject]@{ Id = $_.Id; Name = $_.Name; NoAdmin = $false } }))
    $left = @(Get-GameFix (Get-SysDirs))
    foreach ($r in $res) {
        $r.Ok = (@($left | Where-Object { $_.Id -eq $r.Id }).Count -eq 0)
        if (-not $r.Ok -and $r.Code -eq -1978335189) { $r.Text = 'Windows says it is installed, but files of it are gone. Open Settings > Apps, find it in the list, choose Modify, then Repair.' }
    }
    return [pscustomobject]@{ Results = $res; State = (Get-GameFileRows) }
}

# The GPU guide as rows for the window: kind (line, set, note), name, text.
# The guide's own text is used: these small functions catch what it would print.
function Get-GpuGuideRows([string]$Tier, [bool]$Mine) {
    $rows = New-Object System.Collections.Generic.List[object]
    function Say([string]$Text = '', [string]$Color = 'Gray') { if ($Text.Trim()) { $rows.Add([pscustomobject]@{ Kind = 'line'; Name = ''; Text = $Text.Trim() }) } }
    function Say-Parts { }
    function Say-Note([string]$Text) { $rows.Add([pscustomobject]@{ Kind = 'note'; Name = ''; Text = $Text.Trim() }) }
    function Show-Set([string]$Name, [string]$Value) { $rows.Add([pscustomobject]@{ Kind = 'set'; Name = $Name; Text = $Value }) }
    Write-GpuTier $Tier $Mine
    # Lines that were cut to fit the text window are one sentence again
    $out = New-Object System.Collections.Generic.List[object]
    foreach ($r in $rows) {
        $last = if ($out.Count -gt 0) { $out[$out.Count - 1] } else { $null }
        if ($last -and $r.Kind -eq $last.Kind -and $r.Kind -ne 'set' -and ($r.Kind -eq 'note' -or $last.Text -notmatch '[.:]$')) { $last.Text += ' ' + $r.Text } else { $out.Add($r) }
    }
    return $out.ToArray()
}

function Invoke-NetTest {
    $link = Get-NetLink
    $rx0 = $null
    try { $rx0 = [double](Get-NetAdapterStatistics -Name $link.Adapter -ErrorAction Stop).ReceivedBytes } catch {}
    $t0 = Get-Date
    $gw = $null
    if ($link.Gateway) { $gw = Get-PingStats $link.Gateway 20 'Testing your router' }
    $hosts = if ($link.V6) { @('2606:4700:4700::1111', '2001:4860:4860::8888') } else { @('1.1.1.1', '8.8.8.8') }
    $net = Get-PingStats $hosts[0] 20 'Testing the internet'
    if (-not $net.Ok) { $net = Get-PingStats $hosts[1] 10 'Testing the internet' }
    $rate = 0.0
    try {
        $rx1 = [double](Get-NetAdapterStatistics -Name $link.Adapter -ErrorAction Stop).ReceivedBytes
        if ($null -ne $rx0) { $rate = [math]::Max(0.0, ($rx1 - $rx0) / [math]::Max(1.0, ((Get-Date) - $t0).TotalSeconds)) }
    } catch {}
    return [pscustomobject]@{ Link = $link; Gw = $gw; Net = $net; Verdicts = (Get-NetVerdicts $link $gw $net $rate) }
}

# The DNS page: what is used now, how fast each one answers, and your old one if saved
function Get-DnsState([bool]$Measure) {
    $link = Get-NetLink
    $info = Get-DnsInfo $link
    $old = $null
    try { $b = (Get-State).DnsBackup; if ($b) { $old = [string]$b | ConvertFrom-Json } } catch {}
    if ($old -and ([string]$old.Alias -ne $info.Alias -or $info.Id -eq 'hand')) { $old = $null }
    $speed = @{}
    if ($Measure -and $info.IfIndex) {
        $i = 0
        foreach ($p in $script:DnsList) {
            $i++
            Show-Progress $i $script:DnsList.Count ('Testing ' + $p.Name)
            $srv = if ($p.Id -eq 'auto') { if ($link.V6) { $null } elseif (@($info.Dhcp4).Count) { @($info.Dhcp4)[0] } elseif ($info.Id -eq 'auto') { @($info.V4)[0] } else { $null } }
                   elseif ($link.V6) { $p.V6[0] } else { $p.V4[0] }
            $speed[$p.Id] = if ($srv) { Measure-DnsServer $srv } else { $null }
        }
    }
    return [pscustomobject]@{ Link = $link; Info = $info; Old = $old; Speed = $speed; CanSet = [bool]($script:IsAdmin -and $info.IfIndex -and $link.Kind -ne 'other') }
}

# Switches the DNS ('auto', 'cloudflare', 'google', 'quad9' or 'old'). Returns ok, reverted or an error.
function Set-DnsChoice([string]$Id) {
    $st = Get-DnsState $false
    if (-not $st.CanSet) { return 'error: this connection cannot be changed here' }
    if ($Id -eq 'old') {
        if (-not $st.Old) { return 'error: no old DNS is saved' }
        $v4 = @(if (-not $st.Old.OneNet) { $st.Old.V4 }); $v6 = @($st.Old.V6)
        foreach ($a in @($v4) + @($v6)) { $ip = $null; if (-not [Net.IPAddress]::TryParse([string]$a, [ref]$ip)) { return 'error: the saved DNS is damaged' } }
    } else {
        $p = @($script:DnsList | Where-Object { $_.Id -eq $Id })[0]
        if (-not $p) { return 'error: unknown DNS' }
        $v4 = @($p.V4); $v6 = @($p.V6)
    }
    # A DNS you set by hand yourself (not one of the list) is kept, so it can go back
    # (Automatic leaves the DNS of one Wi-Fi network as it is: nothing to save then)
    if ($st.Info.Id -eq 'hand' -and $Id -ne 'old' -and -not ($Id -eq 'auto' -and $st.Info.OneNet -and @($st.Info.Hand6).Count -eq 0)) {
        $s = Get-State
        $s.DnsBackup = ConvertTo-Json -Compress -InputObject ([pscustomobject]@{ Alias = $st.Info.Alias; V4 = @($st.Info.Hand4); V6 = @($st.Info.Hand6); OneNet = [bool]$st.Info.OneNet })
        $mine = [string]$s.DnsBackup
        Save-State $s
        if ([string](Get-State).DnsBackup -cne $mine) { return 'error: your old DNS could not be saved, so nothing was changed' }
    }
    $r = Switch-Dns $st.Info $v4 $v6 ([bool]$st.Link.V6)
    # An adapter without a DNS is also how it was before, for a DNS of one Wi-Fi network: nothing is left to put back
    if ($r -eq 'ok' -and $Id -eq 'auto' -and $st.Old -and $st.Old.OneNet -and @($st.Old.V6).Count -eq 0) { $s = Get-State; $s.DnsBackup = ''; Save-State $s }
    # Automatic, but this Wi-Fi network has a DNS of its own in Windows Settings. The second look
    # is there in case Windows still reports the old one for a moment.
    if ($r -eq 'ok' -and $Id -eq 'auto' -and (Get-DnsInfo $st.Link).OneNet) {
        Start-Sleep -Milliseconds 800
        if ((Get-DnsInfo $st.Link).OneNet) { return 'own' }
    }
    if ($r -eq 'ok' -and $Id -eq 'old') {
        $s = Get-State; $s.DnsBackup = ''; Save-State $s
        # It was set for one Wi-Fi network, and the one in use now does not have it
        if ($st.Old.OneNet) { Start-Sleep -Milliseconds 800; if (-not (Get-DnsInfo $st.Link).OneNet) { return 'away' } }
    }
    return $r
}

# --------------------------------------------------------------- Windows health --

# Did Windows note damage in the copy it repairs itself from? This takes seconds
function Test-StoreDamage {
    try { return ([string](Repair-WindowsImage -Online -CheckHealth -ErrorAction Stop).ImageHealthState -ne 'Healthy') } catch { return $false }
}

function Get-CbsLog { return "$env:SystemRoot\Logs\CBS\CBS.log" }

# SFC prints its result in the language of Windows, but writes it into its log in English.
# $From: how long the log was before SFC started.
function Get-SfcLogVerdict([long]$From) {
    try {
        $f = New-Object IO.FileStream (Get-CbsLog), 'Open', 'Read', 'ReadWrite,Delete'
        try {
            # Shorter than before: Windows began a new log in the middle, so a part is missing
            $whole = ($f.Length -ge $From); $end = $false; $fixed = $false
            if ($whole) { [void]$f.Seek($From, 'Begin') }
            $s = New-Object IO.StreamReader $f
            while ($null -ne ($l = $s.ReadLine())) {
                $i = $l.IndexOf('[SR]'); if ($i -lt 0) { continue }
                $w = $l.Substring($i + 4).Trim()
                if ($w -like 'Cannot repair*') { return 'notfixed' }
                if ($w -match '^Repair' -and $w -notmatch '^Repairing 0 ') { $fixed = $true }
                if ($w -like 'Verify complete*') { $end = $true }
            }
        } finally { $f.Dispose() }
        if ($fixed) { return 'repaired' }
        if ($end -and $whole) { return 'clean' }
    } catch {}
    return 'unknown'
}

function Invoke-SfcRun([string]$Label) {
    $from = 0; try { $from = (New-Object IO.FileInfo (Get-CbsLog)).Length } catch {}
    $run = Invoke-ToolRun "$env:SystemRoot\System32\sfc.exe" '/scannow' $Label
    $v = Get-SfcVerdict $run
    if ($v -eq 'unknown' -and -not (Test-JobStop)) { $v = Get-SfcLogVerdict $from }
    return [pscustomobject]@{ Run = $run; Verdict = $v }
}

# SFC checks every Windows file. The long DISM step repairs the copy SFC takes good files
# from: it runs first when Windows noted damage there (or for a full scan), and after SFC
# when SFC could not repair something. Then SFC gets a second try.
function Invoke-HealthWork([bool]$Full = $false) {
    if (Test-RepairPending) { return [pscustomobject]@{ Pending = $true } }
    $off = [pscustomobject]@{ Pending = $false; Stopped = $true }
    $fix = { param($label) Invoke-ToolRun "$env:SystemRoot\System32\dism.exe" '/Online /Cleanup-Image /RestoreHealth' $label }
    $dism = $null; $dv = 'skip'
    Show-Progress 0 1 'Asking Windows if it noted any damage'
    if ($Full -or (Test-StoreDamage)) {
        $dism = & $fix 'Step 1 of 2: DISM'
        if (Test-JobStop) { return $off }
        $dv = Get-DismVerdict $dism
    }
    $sfc = Invoke-SfcRun $(if ($dism) { 'Step 2 of 2: SFC' } else { 'Checking every Windows file' })
    if (Test-JobStop) { return $off }
    if (-not $dism -and $sfc.Verdict -in 'notfixed', 'fail') {
        Write-JobLog 'Some files could not be repaired. DISM gets good copies from Windows Update, then SFC tries again.'
        $dism = & $fix 'Damaged files found, getting good copies: DISM'
        if (Test-JobStop) { return $off }
        $dv = Get-DismVerdict $dism
        $sfc = Invoke-SfcRun 'Repairing the damaged files: SFC'
        if (Test-JobStop) { return $off }
    }
    $sv = $sfc.Verdict
    $s = Get-State; $s.LastHealth = (Get-Date).ToString('s'); Save-State $s
    $sum = Get-HealthSummary $(if ($dv -eq 'skip') { 'ok' } else { $dv }) $sv $dism
    if ($dv -eq 'skip' -and $sv -eq 'clean') { $sum.Tips = @($sum.Tips) + 'If only Windows updates keep failing, run it again with "Full scan".' }
    return [pscustomobject]@{ Pending = $false; Stopped = $false; Dism = $dv; Sfc = $sv; Summary = $sum; Words = (@(Get-ToolLastWords $sfc.Run.Text) -join ' ')
                              Need = ($sv -in 'repaired', 'pending', 'notfixed' -or (Test-RepairPending)) }
}
