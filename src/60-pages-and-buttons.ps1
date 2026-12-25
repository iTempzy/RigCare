# --------------------------------------------------------- pages and commands --

$script:Pages = @('home', 'apps', 'tweaks', 'clean', 'scan', 'startup', 'bloat', 'games', 'net', 'repair', 'windows', 'about')
$script:Seen = @{}

$script:AllDrawn = $false    # the long lists are drawn completely, not only what is on the screen

# Only the lines on the screen are drawn, and a screen reader does not find the others. Many programs
# listen to a window, so it has to be one of these: for everybody else the lists stay fast.
function Test-Reader {
    return [Windows.Automation.Peers.AutomationPeer]::ListenerExists('AutomationFocusChanged') -and
           [bool](Get-Process -Name 'Narrator', 'nvda', 'jfw' -ErrorAction SilentlyContinue)
}

function Show-Page([string]$Name) {
    if (-not $script:AllDrawn -and (Test-Reader)) {
        $script:AllDrawn = $true
        foreach ($n in 'AppGroups', 'TweakGroups', 'CleanGroups', 'StartGroups') { [Windows.Controls.VirtualizingPanel]::SetIsVirtualizing($UI[$n], $false) }
    }
    foreach ($p in $script:Pages) { $UI["P_$p"].Visibility = if ($p -eq $Name) { 'Visible' } else { 'Collapsed' } }
    if ($script:PageNow -and $script:PageNow -ne $Name) { Start-Move $UI["P_$Name"] 180 -Y 10 -Fade 0 }
    $script:PageNow = $Name
    Set-FrameColor
    foreach ($n in $script:NavButtons) { if ($n.Tag -eq "go:$Name" -and -not $n.IsChecked) { $n.IsChecked = $true } }
    $first = -not $script:Seen[$Name]
    $script:Seen[$Name] = $true
    switch ($Name) {
        'home' { Update-Home }
        'apps' { Open-AppsPage; Start-LogoLoad }
        # Settings can have been changed somewhere else since
        'tweaks' { if ($script:Shared.U -and -not (Test-Working 'look') -and (-not $script:TweakRows -or (-not $first -and -not (Test-Working)))) { Start-TweakLoad } }
        'clean' { if ($first) { Start-CleanScan; Start-LogoLoad } }
        'scan' { Open-ScanPage }
        'startup' { Start-StartupLoad; Start-LogoLoad }
        'bloat' { if ($first) { Start-BloatLoad } }
        'games' { if ($first) { Start-FilesLoad; if (-not $script:GuideTier) { Show-Guide 'rtx4050' } } }
        'net' { if ($first) { Start-DnsLoad } }
        'repair' { Open-RepairPage }
        'windows' { if ($first) { Start-WindowsLoad } }
        'about' { if ($script:Shared.U) { Update-About } }
    }
}

# While nothing else happens, the biggest pages are made ready, so the first click opens them at once
$script:Early = @('apps', 'tweaks', 'repair')

function Step-Early {
    if ($script:Early.Count -eq 0 -or -not $script:TweakRows -or -not $script:AppState -or $script:AskNow -or $script:Waiting.Count -gt 0) { return }
    foreach ($l in $script:Lanes.Values) { if ($l -and $l.Work) { return } }
    if ([Windows.Input.Mouse]::LeftButton -eq 'Pressed') { return }
    $p = $script:Early[0]; $script:Early = @($script:Early | Where-Object { $_ -ne $p })
    if ($script:PageNow -eq $p -or $script:Seen[$p]) { return }
    if ($p -eq 'apps') { Open-AppsPage } elseif ($p -eq 'repair') { Open-RepairPage }
    # Hidden: it gets its place and its lines, but nothing of it is on the screen
    $UI["P_$p"].Visibility = 'Hidden'
    try { $UI["P_$p"].UpdateLayout() } finally { $UI["P_$p"].Visibility = 'Collapsed' }
}

# Every button has a command in its Tag. $Row is the line the button is on.
function Invoke-Command2([string]$Cmd, $Row) {
    $p = $Cmd.Split([char[]]':', 2)
    $arg = if ($p.Count -gt 1) { $p[1] } else { '' }
    switch ($p[0]) {
        'go' { Show-Page $arg; return }
        'open' { Open-Page $arg; return }
        'panel' { $x = @($script:PanelList | Where-Object { $_[0] -eq $arg })[0]; if ($x) { Open-Panel $x[1] }; return }
        'guide' { if ($arg -eq 'open') { if ($script:GuideApp) { Open-ForUser $script:GuideApp.Path } } else { Show-Guide $arg }; return }
    }
    if ($Cmd -like 'scan:kind:*') { $script:ScanKind = $Cmd.Substring(10); Show-ScanKind; return }
    if ($Cmd -like 'apps:cat:*') { $script:AppCat = $Cmd.Substring(9); $UI.AppSearch.Text = ''; Show-AppList -Top; Start-Move $UI.AppGroups 140 -Y 6 -Fade 0; return }
    if ($Cmd -like 'tweak:cat:*') { $script:TweakCat = $Cmd.Substring(10); $UI.TweakSearch.Text = ''; Show-TweakPage -Top; Start-Move $UI.TweakGroups 140 -Y 6 -Fade 0; return }
    if ($Cmd -like 'apps:set:*') {
        $s = @($script:AppSets | Where-Object { $_.Name -eq $Cmd.Substring(9) })[0]
        $n = @(foreach ($id in $s.Ids) { $r = $script:AppRowById[$id]; if ($r -and -not $r.Have -and -not $r.Busy) { $r.Sel = $true; $r.Name } })
        Update-AppBar
        Show-Toast $(if ($n.Count -eq 1) { 'Ticked ' + $n[0] + '. You have the rest.' } elseif ($n.Count) { 'Ticked {0} apps: {1}.' -f $n.Count, ($n -join ', ') } else { 'You already have all of them.' })
        return
    }
    switch ($Cmd) {
        'win:min' { $script:Win.WindowState = 'Minimized' }
        'win:max' { $script:Win.WindowState = if ($script:Win.WindowState -eq 'Maximized') { 'Normal' } else { 'Maximized' } }
        'win:close' { $script:Win.Close() }
        'ask:yes' { Close-Ask 'yes' }
        'ask:no' { Close-Ask 'no' }
        'ask:alt' { Close-Ask 'alt' }
        'job:more' { $v = $UI.JobLog.Visibility -eq 'Visible'; $UI.JobLog.Visibility = Get-Vis (-not $v); $UI.JobMore.Content = if ($v) { 'Show details' } else { 'Hide details' }; $script:BarLen = -1 }
        'job:list' { if ($script:CleanList) { Open-ForUser $script:CleanList } }
        'job:stop' {
            $w = if ($script:Lanes.main) { $script:Lanes.main.Work } else { $null }
            if (-not $w) { $UI.JobLog.Visibility = 'Collapsed'; $UI.JobList.Visibility = 'Collapsed'; $UI.JobLog.Height = 150; $UI.JobMore.Content = 'Show details'; $UI.JobBar.Visibility = 'Collapsed' }
            else { $w.Job.Stop = [int]$w.Job.Stop + 1; if ($w.Job.Stop -ge 2) { $UI.JobStop.IsEnabled = $false } else { $UI.JobStop.Content = 'Stop now' } }
        }
        'app:elevate' { Restart-AsAdmin }
        'home:report' {
            if (-not $script:PcNow) { Show-Toast 'Still checking the PC. Try again in a moment.' }
            else { [void](Start-Work 'Saving the report' 'param($d) Read-Backup; Save-Report $d.Pc $d.Checks' $script:PcNow { param($p) if ($p) { Show-Toast ('Saved on your desktop: ' + (Split-Path -Leaf $p)); Open-ForUser $p } else { Show-Toast 'The report could not be saved.' } } 'look') }
        }
        'home:updates' { $script:AppCat = 'Updates'; Show-Page 'apps'; foreach ($c in $UI.AppCats.Children) { if ($c.Tag -eq 'apps:cat:Updates') { $c.IsChecked = $true } }; $UI.AppSearch.Text = ''; Show-AppList -Top }
        'apps:reload' { $script:AppState = $null; Update-Home; Start-AppLoad }
        'home:restart' { Show-RestartAsk }
        'quick:plan' { Start-QuickPlan }
        'app:pick' { Update-AppBar }
        'app:web' { if ($Row.Url -like 'https://*') { Open-Page $Row.Url } }
        'app:one' { Start-AppInstall @($Row) }
        'app:remove' { Start-AppRemove $Row }
        'apps:all' { Set-AllPicks $script:AppShown; Update-AppBar }
        'pick:all' { Set-AllPicks $Row['All']; switch ($script:PageNow) { 'apps' { Update-AppBar } 'clean' { Update-CleanBar } 'bloat' { Update-BloatBar } } }
        'apps:none' { foreach ($r in @(Get-PickedApps)) { $r.Sel = $false }; Update-AppBar }
        'apps:install' { Start-AppInstall @(Get-PickedApps) }
        'apps:save' { Save-AppList }
        'apps:load' { Open-AppList }
        'row:more' { $v = $Row.MoreVis -eq 'Visible'; $Row.MoreVis = Get-Vis (-not $v); $Row.MoreText = if ($v) { 'Details' } else { 'Hide' } }
        'tweak:flip' { Start-TweakFlip $Row }
        'tweak:rec' { Start-TweakRecommended }
        'tweak:undoall' { Start-TweakUndoAll }
        'clean:scan' { Start-CleanScan }
        'clean:pick' { Update-CleanBar }
        'clean:go' { Start-Clean }
        'clean:last' { if ($script:CleanLog) { Show-CleanList } elseif (Test-Path -LiteralPath (Get-LastCleanFile)) { Open-ForUser (Get-LastCleanFile) } }
        'files:scan' { $UI.FilesNote.Text = 'Checking Visual C++ and DirectX'; Start-FilesLoad }
        'clean:close' { Start-CloseApp $Row.App @($Row.Target.Procs) { Start-CleanScan } $true }
        'scan:pick' { Update-ScanGo }
        'scan:folderadd' { Add-ScanFolder }
        'scan:fileadd' { Add-ScanFile }
        'scan:unadd' { $script:ScanOwn = @($script:ScanOwn | Where-Object { $_.Path -ne $Row.Path }); Show-ScanKind }
        'scan:go' { Start-VirusScan }
        'scan:stop' { Stop-VirusScan }
        'scan:keep' { Start-ScanKeep $Row }
        'scan:remove' { Show-ScanRemove @($Row) }
        'scan:all' { Show-ScanRemove @($script:ScanRows | Where-Object { $_.Kind -eq 'bad' -and $_.CmdText -and $_.Can }) }
        'scan:folder' { Open-ScanFolder $Row }
        'scan:about' { Open-ScanAbout $Row }
        'scan:unkeep' { Start-ScanUnkeep $Row }
        'scan:back' { Show-ScanBack $Row }
        'scan:forget' { Show-ScanForget $Row }
        'scan:offline' { Show-OfflineScan }
        'start:flip' { Start-StartupFlip $Row }
        'bloat:pick' { Update-BloatBar }
        'bloat:remove' { Start-BloatRemove }
        'bloat:back' { Start-BloatBack $Row }
        'slow:scan' { Start-SlowScan }
        'slow:close' { Start-CloseApp $Row.Name @($Row.Proc) { Start-SlowScan } }
        'files:fix' { Start-FilesFix }
        'net:test' { Start-NetTest }
        'dns:set' { Start-DnsSet $Row }
        'dns:speed' { Start-DnsLoad $true }
        'dns:flush' { [void](Start-Work 'Flushing the DNS' 'Clear-DnsCache' $null { param($n) Show-Toast ('DNS flushed: {0} remembered addresses are gone.' -f [int]$n) }) }
        'health:ask' { Start-Health }
        'repair:ask' { Start-Repair $Row }
        'upd:set' { Start-UpdateSet $Row }
        'feat:flip' { Start-FeatureFlip $Row }
        'about:keep' { Start-Keep }
        'about:unkeep' { Start-Unkeep }
        'about:theme' { Set-ThemeChoice $Row.Id }
        'about:motion' { Set-MotionChoice $Row.Id }
        'theme:light' { if ($script:ThemePicked -ne 'light') { Set-ThemeChoice 'light' } }
        'theme:dark' { if ($script:ThemePicked -ne 'dark') { Set-ThemeChoice 'dark' } }
        'about:data' { Open-ForUser (Split-Path -Parent $script:StateFile) }
        'about:read' { Open-OwnText }
        'about:check' { Start-UpdateLook }
        'about:update' { Start-OwnUpdate }
    }
}

# What a line of the panel list starts: file and arguments, or nothing when it is not on this Windows
function Get-PanelStart([string]$What) {
    $sys = Join-Path $env:SystemRoot 'System32'
    $k, $v = $What.Split([char[]]':', 2)
    switch ($k) {
        'control' { return @((Join-Path $sys 'control.exe'), [string]$v) }
        'cpl' { if (Test-Path -LiteralPath (Join-Path $sys $v)) { return @((Join-Path $sys 'control.exe'), $v) } }
        'msc' { if (Test-Path -LiteralPath (Join-Path $sys $v)) { return @((Join-Path $sys 'mmc.exe'), (Join-Path $sys $v)) } }
        'exe' { $p = $v.Split([char[]]' ', 2); $f = Join-Path $sys $p[0]; if (Test-Path -LiteralPath $f) { return @($f, $(if ($p.Count -gt 1) { $p[1] } else { '' })) } }
        'uri' { return @((Join-Path $env:SystemRoot 'explorer.exe'), $v) }
        'shell' { return @((Join-Path $env:SystemRoot 'explorer.exe'), ('shell:' + $v)) }
    }
    return $null
}

function Open-Panel([string]$What) {
    $s = @(Get-PanelStart $What)
    if ($s.Count -lt 2) { Show-Toast 'This Windows does not have it.'; return }
    try { if ($s[1]) { Start-Process -FilePath $s[0] -ArgumentList $s[1] -ErrorAction Stop } else { Start-Process -FilePath $s[0] -ErrorAction Stop } }
    catch { Show-Toast 'Windows did not open it.' }
}

# RigCare's own text in Notepad: a copy, so nothing in it can be changed by accident
function Open-OwnText {
    try {
        $f = Join-Path $script:Shared.U.Temp 'RigCare-code.txt'
        [IO.File]::WriteAllText($f, $script:OwnText.Replace("`r`n", "`n").Replace("`n", "`r`n"))
        Open-ForUser $f
    } catch { Show-Toast 'The file could not be opened.' }
}
