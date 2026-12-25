# ----------------------------------------------------------------- games page --

function Start-SlowScan {
    $UI.SlowBtn.IsEnabled = $false; $UI.SlowNote.Text = 'Measuring for two seconds'
    [void](Start-Work 'Measuring' @'
$r = Get-SlowApps
[pscustomobject]@{ Cpu = $r.Cpu; RamUsed = $r.RamUsed; RamTotal = $r.RamTotal; Gpu = $r.Gpu
    Top = @($r.Top | ForEach-Object { [pscustomobject]@{ Name = $_.Name; Display = $_.Display; Cpu = $_.Cpu; Ram = $_.Ram; Gpu = $_.Gpu; Closable = $_.Closable } }) }
'@ $null {
        param($r)
        $UI.SlowBtn.IsEnabled = $true; $UI.SlowBtn.Content = 'Measure again'
        $ram = [double]$r.RamUsed / [math]::Max(1.0, [double]$r.RamTotal) * 100
        $say = if ($r.Cpu -ge 85) { 'The processor is the limit right now.' } elseif ($ram -ge 88) { 'RAM is almost full: close what you do not need.' } elseif ($null -ne $r.Gpu -and $r.Gpu -ge 90) { 'The graphics card is fully used. In a game that is normal.' } else { 'Nothing is at its limit right now.' }
        $UI.SlowNote.Text = ('{0} Processor {1:N0}%, RAM {2} of {3}{4}.' -f $say, $r.Cpu, (Format-Size $r.RamUsed), (Format-Size $r.RamTotal), $(if ($null -ne $r.Gpu) { ', graphics card {0:N0}%' -f $r.Gpu } else { '' }))
        Set-Rows $UI.SlowRows @(foreach ($a in @($r.Top)) { New-UiRow @{ Name = $(switch ($a.Name) { 'MsMpEng' { 'Microsoft Defender (antivirus)' } 'powershell' { 'Windows PowerShell (RigCare runs in it)' } default { $a.Display } }); Proc = $a.Name; Cpu = ('{0:N0}%' -f $a.Cpu); Ram = (Format-Size $a.Ram); Gpu = $(if ($null -ne $r.Gpu) { '{0:N0}%' -f $a.Gpu } else { '-' }); CmdText = $(if ($a.Closable) { 'Close' } else { '' }) } })
        $UI.SlowPanel.Visibility = 'Visible'
    } 'look' { param($e) $UI.SlowBtn.IsEnabled = $true; $UI.SlowNote.Text = 'Windows did not give the numbers. Try again in a moment.' })
}

function Start-FilesLoad { [void](Start-Work 'Checking game files' 'Get-GameFileRows' $null { param($r) Show-GameFileRows $r } 'look') }

function Show-GameFileRows($R) {
    $script:FilesNow = $R
    Set-Rows $UI.FilesRows @(foreach ($x in @($R.Rows)) {
        $u = if ($x.Kind -eq 'ok') { '' } elseif ($x.Name -like 'DirectX*') { 'open:' + $script:DxUrl } else { '' }
        New-UiRow @{ Kind = $x.Kind; Name = $x.Name; Text = ($x.Text + $(if ($x.Hint) { '. ' + $x.Hint } else { '' })); Cmd = $u; CmdText = $(if ($u) { 'Get it from Microsoft' } else { '' }); Letter = $(if ($x.Name -like 'DirectX*') { 'DX' } else { 'C++' }) }
    })
    $n = @($R.Fix).Count
    $UI.FilesFix.Visibility = Get-Vis ($n -gt 0)
    $need = @($R.Rows | Where-Object { $_.Kind -eq 'warn' }).Count
    $UI.FilesNote.Text = if ($need -gt 0) { 'Something most games need is missing or old.' } elseif ($n -gt 0) { 'New games have what they need. Some older games may ask for the rest.' } else { 'Everything is there.' }
}

function Start-FilesFix {
    if (-not (Test-CanChange)) { return }
    $fix = @($script:FilesNow.Fix)
    if ($fix.Count -eq 0) { return }
    Show-Ask -Title 'Install these from Microsoft?' -Text 'winget gets them from Microsoft and checks each file. Close your games first. Going on accepts Microsoft''s license terms for them.' -Rows @(foreach ($f in $fix) { , @('info', $f.Name, '') }) -Yes 'Install' -No 'Cancel' -Data $fix -OnYes {
        param($fix)
        [void](Start-Work 'Installing game files' 'param($l) Invoke-VcFix @($l)' $fix {
            param($r, $fix)
            Show-GameFileRows $r.State
            $res = @($r.Results | Where-Object { $_ }); $did = @($res | ForEach-Object { $_.Id })
            $rest = @($fix | Where-Object { $did -notcontains $_.Id })
            $bad = @($res | Where-Object { -not $_.Ok }).Count
            $rows = @(foreach ($x in $res) { , @($(if ($x.Ok) { 'ok' } else { 'bad' }), $x.Name, $(if ($x.Ok) { '' } else { $x.Text })) }) + @(foreach ($x in $rest) { , @('info', $x.Name, 'Not started.') })
            Show-Ask -Title $(if ($bad + $rest.Count -eq 0) { 'Game files are installed' } else { 'Some are still missing' }) -Text $(if (@($res | Where-Object { -not $_.Ok -and $_.Code -eq -1978335189 }).Count) { 'The list says what to do. Then press "Check again".' } elseif ($bad) { 'Restart the PC and check again.' } elseif ($rest.Count) { 'Press "Install what is missing" again for the rest.' } else { 'A game that said a file like MSVCP140.dll was missing should start now.' }) -Rows $rows
        } 'main' $null $fix)
    }
}

function Show-Guide([string]$Tier) {
    if ($UI.GuideTabs.Children.Count -eq 0) { foreach ($t in 'gtx', 'rtx2030', 'rtx4050', 'amd', 'intel') { [void]$UI.GuideTabs.Children.Add((New-Chip $script:TierNames[$t] ('guide:' + $t) 'guide' ($t -eq $Tier))) } }
    foreach ($c in $UI.GuideTabs.Children) { if ($c.Tag -eq ('guide:' + $Tier) -and -not $c.IsChecked) { $c.IsChecked = $true } }
    $script:GuideTier = $Tier
    $mine = ($script:PcNow -and $script:PcNow.Tier -eq $Tier)
    Set-Rows $UI.GuideRows @(Get-GpuGuideRows $Tier $mine | ForEach-Object { New-UiRow @{ Kind = $_.Kind; Name = $_.Name; Text = $_.Text } })
    $app = $null
    if ($script:Shared.U) { $script:U = $script:Shared.U; $app = Get-VendorApp $Tier }
    $script:GuideApp = $app
    $UI.GuideOpen.Visibility = Get-Vis ([bool]$app)
    if ($app) { $UI.GuideOpen.Content = 'Open ' + $app.Name }
}

# -------------------------------------------------------------- internet page --

function Start-NetTest {
    $UI.NetBtn.IsEnabled = $false; $UI.NetNote.Text = 'Testing. This takes about 7 seconds.'
    [void](Start-Work 'Testing the connection' 'Invoke-NetTest' $null {
        param($r)
        $UI.NetBtn.IsEnabled = $true; $UI.NetBtn.Content = 'Test again'
        $how = switch ($r.Link.Kind) { 'wifi' { 'Wi-Fi' + $(if ($r.Link.Band) { ' ' + $r.Link.Band + ' GHz' } else { '' }) + $(if ($null -ne $r.Link.Signal) { ', signal ' + $r.Link.Signal + '%' } else { '' }) } 'cable' { 'Cable' } 'other' { 'VPN or virtual adapter' } default { 'Not connected' } }
        $UI.NetNote.Text = $how + $(if ($r.Link.Mbps -gt 0) { ', link speed {0:N0} Mbps' -f $r.Link.Mbps } else { '' })
        # One table: your router, then the cities, the closest first. The verdict is about the marked one.
        $far = [math]::Max(80.0, [double](@($r.Places | ForEach-Object { $_.Avg }) | Measure-Object -Maximum).Maximum)
        $line = { param($What, $S, $Main) New-UiRow @{ Name = $What; Size = $(if ($S.Avg -lt 1) { 'under 1 ms' } else { '{0:N0} ms' -f $S.Avg }); Pct = [math]::Max(1.0, $S.Avg / $far * 100); Main = $Main } }
        Set-Rows $UI.NetPlaces @(if ($r.Gw -and $r.Gw.Ok) { & $line 'Your router' $r.Gw $false }; foreach ($p in $r.Places) { & $line $p.City $p ($p.City -eq $r.Net.City) })
        $UI.NetFacts.Text = if ($r.Net.Ok) { 'On the way to {0}, ping jumps by {1:N1} ms and {2:N0}% of the packets get lost.' -f $r.Net.City, $r.Net.Jitter, $r.Net.Loss } else { 'No answer from Europe.' }
        $rows = @(); $last = $null
        foreach ($v in @($r.Verdicts)) {
            if ($v[0] -eq 'hint' -and $last) { $last.Text = ($last.Text + ' ' + $v[1]).Trim(); $last.TextVis = 'Visible' }
            else { $last = New-UiRow @{ Kind = $v[0]; Name = $v[1] }; $rows += $last }
        }
        Set-Rows $UI.NetRows $rows
        $UI.NetPanel.Visibility = 'Visible'
    } 'look' { param($e) $UI.NetBtn.IsEnabled = $true; $UI.NetNote.Text = 'The test did not finish: ' + $e })
}

function Start-DnsLoad([bool]$Measure = $false) {
    if ($Measure) { $UI.DnsNote.Text = 'Asking each one a few questions' }
    [void](Start-Work 'Reading the DNS' 'param($m) Get-DnsState $m' $Measure { param($r) Show-DnsState $r } 'look')
}

function Show-DnsState($R) {
    $script:DnsNow = $R
    $UI.DnsNote.Text = if ($R.Info.IfIndex) { 'Now: ' + $R.Info.Label + $(if ($script:IsAdmin -and $R.Link.Kind -eq 'other') { '. This is a VPN or a mobile connection: change the DNS in its own app.' } else { '' }) } else { 'No internet connection found.' }
    $best = $null
    foreach ($k in $R.Speed.Keys) { if ($null -ne $R.Speed[$k] -and ($null -eq $best -or $R.Speed[$k] -lt $R.Speed[$best])) { $best = $k } }
    $rows = @(foreach ($p in $script:DnsList) {
        $on = ($R.Info.Id -eq $p.Id)
        $sp = if ($R.Speed.ContainsKey($p.Id)) { if ($null -ne $R.Speed[$p.Id]) { '{0:N0} ms' -f $R.Speed[$p.Id] } else { 'no answer' } } else { '' }
        if ($sp -and $p.Id -eq $best) { $sp += ', the fastest here' }
        $x = New-UiRow @{ Id = $p.Id; Name = $p.Name; Text = ($p.Note.Substring(0, 1).ToUpper() + $p.Note.Substring(1) + $(if ($sp) { '. Answered in ' + $sp } else { '' })).Replace('Answered in no answer', 'It did not answer'); Cmd = 'dns:set'; CmdText = $(if ($on) { '' } else { 'Use this' }); Can = [bool]($R.CanSet -or -not $script:IsAdmin); Glyph = (Get-Glyph 'id' $p.Id) }
        if ($on) { $x.Badge = 'In use'; $x.BadgeKind = 'good' }
        $x
    })
    if ($R.Old) { $rows += New-UiRow @{ Id = 'old'; Name = 'Your own DNS from before'; Text = ((@($R.Old.V4) + @($R.Old.V6) | Where-Object { $_ }) -join ', '); Cmd = 'dns:set'; CmdText = 'Put back'; Can = [bool]$R.CanSet; Glyph = (Get-Glyph 'id' 'old') } }
    Set-Rows $UI.DnsRows $rows
}

function Start-DnsSet($Row) {
    if (-not (Test-CanChange)) { return }
    $ask = if ($Row.Id -eq 'quad9') { 'Quad9 also refuses addresses of known malware and scam sites.' } else { '' }
    $net = $Row.Id -eq 'auto' -and (@($script:DnsNow.Info.Net4).Count + @($script:DnsNow.Info.Net6).Count) -gt 0
    $d = [pscustomobject]@{ Id = $Row.Id; Name = $(if ($Row.Id -eq 'old') { 'your own DNS' } else { $Row.Name }); Net = $(if ($script:DnsNow.Old) { [string]$script:DnsNow.Old.Net } else { '' }); Page = $(if ($script:DnsNow.Link.Kind -eq 'wifi') { 'ms-settings:network-wifi' } else { 'ms-settings:network-ethernet' }) }
    Show-Ask -Title ('Switch the DNS to {0}?' -f $d.Name) -Text (('It changes the DNS of "{0}"{1}, and checks that names still work. If they do not, your old DNS goes back by itself. {2}' -f $script:DnsNow.Info.Alias, $(if ($net) { ', also the one Windows Settings keeps for this network' } else { '' }), $ask).Trim() + ' On a work or school PC, leave it on Automatic.') -Yes 'Switch' -No 'Cancel' -Data $d -OnYes {
        param($d)
        [void](Start-Work 'Switching the DNS' 'param($id) Set-DnsChoice $id' $d.Id {
            param($r, $d)
            $a = Get-DnsAnswer ([string]$r) $d.Name $d.Net
            if ($a.Good -and $r -eq 'ok') { Show-Toast ($a.Title + '. ' + $a.Text) }
            elseif ($a.Settings) { Show-Ask -Title $a.Title -Text $a.Text -Yes 'Open Windows Settings' -No 'Close' -Data $d.Page -OnYes { param($page) Invoke-Command2 ('open:' + $page) } }
            else { Show-Ask -Title $a.Title -Text $a.Text }
            Start-DnsLoad
        } 'main' $null $d)
    }
}
