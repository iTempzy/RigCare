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

# The name Windows gives the network this adapter is in (for Wi-Fi: its name)
function Get-NetworkName([int]$IfIndex) {
    try { return [string]@(Get-NetConnectionProfile -InterfaceIndex $IfIndex -ErrorAction Stop)[0].Name } catch { return '' }
}

# Is this PC now in the network the saved DNS belongs to?
function Test-OldNetwork($St) {
    $old = $St.Old; $now = $St.Info
    # Saved by RigCare 2.2 or older, without a name: then it is this one when Windows still has that DNS here
    if (-not $old.PSObject.Properties['Net']) { return (@($now.Net4).Count -gt 0 -and (@($now.Net4) -join ',') -eq (@($old.V4) -join ',')) }
    $was = [string]$old.Net; $is = Get-NetworkName $now.IfIndex
    # (no name could be read when it was saved: names are tested after the switch anyway)
    if (-not $was -or $was -eq $is) { return $true }
    # Windows can give a network a new number ("Home 2"): with the same router it is the same one
    if (-not $old.Gw -or [string]$old.Gw -ne [string]$St.Link.Gateway) { return $false }
    return (-not $is -or ($was -replace ' \d+$', '') -eq ($is -replace ' \d+$', ''))
}

# Keeps a DNS you set yourself (not one of the list), so it can go back: the one of the adapter, and
# the one of this network. What another program sets is not yours, and that program puts it back by
# itself. Returns $false when it could not be saved.
function Save-OwnDns($St) {
    $now = $St.Info
    $list = @($script:DnsList | ForEach-Object { @($_.V4) + @($_.V6) })
    $net = @(@($now.Net4) + @($now.Net6) | Where-Object { $_ -and $list -notcontains $_ }).Count -gt 0
    # (your router, typed in for a Wi-Fi with a fixed IP address, counts as Automatic but does not come back by itself)
    $own = -not $now.Other -and -not $now.OneNet -and ($now.Id -eq 'hand' -or ($now.Fixed -and $St.Link.Kind -eq 'wifi' -and $now.Id -eq 'auto' -and @($now.Own4).Count -gt 0))
    if (-not $own -and -not $net) { return $true }
    $b = [ordered]@{ Alias = $now.Alias; V4 = @(); V6 = @(); OneNet = $false; Net = ''; Gw = [string]$St.Link.Gateway; N4 = @(); N6 = @() }
    if ($own) { $b.V4 = @($now.Own4); $b.V6 = @($now.Own6) }
    elseif ($St.Old -and -not $St.Old.OneNet) { $b.V4 = @($St.Old.V4 | Where-Object { $_ }); $b.V6 = @($St.Old.V6 | Where-Object { $_ }) }
    else { $b.V4 = @($now.Net4); $b.V6 = @($now.Net6); $b.OneNet = $true }
    if ($net) { $b.Net = Get-NetworkName $now.IfIndex; if (-not $b.OneNet) { $b.N4 = @($now.Net4); $b.N6 = @($now.Net6) } }
    $s = Get-State
    $s.DnsBackup = ConvertTo-Json -Compress -InputObject ([pscustomobject]$b)
    $mine = [string]$s.DnsBackup
    Save-State $s
    return ([string](Get-State).DnsBackup -ceq $mine)
}

# Switches the DNS ('auto', 'cloudflare', 'google', 'quad9' or 'old'). Get-DnsAnswer says what the answers mean.
function Set-DnsChoice([string]$Id) {
    $st = Get-DnsState $false
    if (-not $st.CanSet) { return 'error: this connection cannot be changed here' }
    $now = $st.Info; $forNet = $false; $router = $false; $wifi = $st.Link.Kind -eq 'wifi'; $n4 = @(); $n6 = @()
    if ($Id -eq 'old') {
        if (-not $st.Old) { return 'error: no old DNS is saved' }
        $v4 = @($st.Old.V4 | Where-Object { $_ }); $v6 = @($st.Old.V6 | Where-Object { $_ })
        $n4 = @($st.Old.N4 | Where-Object { $_ }); $n6 = @($st.Old.N6 | Where-Object { $_ })
        foreach ($a in $v4 + $v6 + $n4 + $n6) { $ip = $null; if (-not [Net.IPAddress]::TryParse([string]$a, [ref]$ip)) { return 'error: the saved DNS is damaged' } }
        # It was set for one network only, so it goes back to that one and to no other
        $here = Test-OldNetwork $st
        if ($st.Old.OneNet) { $forNet = $true; if (-not $here) { return 'away' } }
        if (-not $here) { $n4 = @(); $n6 = @() }
    } else {
        $p = @($script:DnsList | Where-Object { $_.Id -eq $Id })[0]
        if (-not $p) { return 'error: unknown DNS' }
        $v4 = @($p.V4); $v6 = @($p.V6)
        # With a fixed IP address nothing comes from the router by itself: then the router is the DNS.
        # Not on Wi-Fi: there the fixed address is for one network, and the DNS of the adapter for all.
        if ($Id -eq 'auto' -and $now.Fixed) {
            if ($wifi) { return 'fixed' }
            if ($st.Link.Gateway) { $v4 = @($st.Link.Gateway); $router = $true }
        }
        if (-not (Save-OwnDns $st)) { return 'error: your old DNS could not be saved, so nothing was changed' }
    }
    $r = Switch-Dns $now $v4 $v6 ([bool]$st.Link.V6) $forNet ($Id -eq 'auto')
    if ($r -ne 'ok') { return $r }
    if ($Id -eq 'old') {
        if ($n4.Count + $n6.Count -gt 0) { try { Set-NetworkDns $now.Guid $n4 $n6 } catch {} }
        $s = Get-State; $s.DnsBackup = ''; Save-State $s; return 'ok'
    }
    if ($Id -ne 'auto') { return 'ok' }
    if ($router) { return 'router' }
    # Is it really Automatic now? Windows can still tell the old one for a moment.
    for ($i = 0; $i -lt 6; $i++) {
        $is = Get-DnsInfo $st.Link
        if ($is.Id -eq 'auto') { return $(if ($wifi -and (@($now.Net4).Count + @($now.Net6).Count) -gt 0) { 'wifi' } else { 'ok' }) }
        Start-Sleep -Milliseconds 500
    }
    if ($is.Other) { return 'app' }
    return 'stays'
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
