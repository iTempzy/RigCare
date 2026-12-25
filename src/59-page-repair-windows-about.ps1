# ------------------------------------------------- repair, Windows, about pages --

function Start-Health {
    if (-not (Test-CanChange)) { return }
    Show-Ask -Title 'Start the health scan?' -Text 'It takes 5 to 15 minutes. Only when Windows files are damaged it takes longer: then DISM gets good copies from Windows Update. Your own files are not touched, and stopping it is safe.' -Yes 'Start the scan' -No 'Cancel' -Option 'Full scan (5 to 15 minutes more, for updates that keep failing)' -OptionOn $false -OnYes {
        param($none, $full)
        [void](Start-Work 'Windows health scan' 'param($full) Invoke-HealthWork $full' ([bool]$full) {
            param($r)
            if ($r.Pending) { Show-Ask -Title 'Restart first' -Text 'Windows is waiting for a restart to finish an update or a repair. The scan cannot work until then.' -Yes 'Restart now' -No 'Later' -Safe -OnYes { Start-RestartSoon }; return }
            if ($r.Stopped) { Show-Toast 'The scan was stopped. Nothing is broken by that.'; return }
            $names = @{ ok = 'The repair store is fine'; skip = 'No damage noted in the repair store'; source = 'Windows could not get repair files'; admin = 'Needs admin rights'; fail = 'DISM did not finish'
                        clean = 'No damaged files found'; repaired = 'Damaged files were found and repaired'; notfixed = 'Some files could not be repaired'; pending = 'Waiting for a restart'; unknown = 'Finished' }
            $good = @('ok', 'skip', 'clean', 'repaired')
            $rows = @(, @($(if ($good -contains $r.Dism) { 'ok' } else { 'warn' }), $names[[string]$r.Dism], 'DISM')) + @(, @($(if ($good -contains $r.Sfc) { 'ok' } else { 'warn' }), $names[[string]$r.Sfc], $(if ($r.Sfc -eq 'unknown') { $r.Words } else { 'sfc /scannow' })))
            $title = $r.Summary.Big.Substring(0, 1) + $r.Summary.Big.Substring(1).ToLower() + ': ' + $r.Summary.Small
            Show-Ask -Title $title -Text (@($r.Summary.Tips) -join ' ') -Rows $rows -Yes $(if ($r.Need) { 'Restart now' } else { 'Close' }) -No $(if ($r.Need) { 'Later' } else { '' }) -Safe -OnYes $(if ($r.Need) { { Start-RestartSoon } } else { $null })
            Update-HealthLast; Update-Home
        })
    }
}

function Update-HealthLast {
    $d = Get-DaysSince (Get-State).LastHealth
    $UI.HealthLast.Text = if ($null -eq $d) { 'You have not run it yet.' } else { 'Last scan: ' + (Get-AgoText $d) }
}

# Restarts in 30 seconds. The same window can stop it.
function Start-RestartSoon([bool]$Anyway = $false) {
    if (-not $Anyway -and (Test-Working)) {
        Show-Ask -Title 'RigCare is still busy' -Text ('"{0}" is not finished. A restart now can leave it half done.' -f (Get-WorkName)) -Yes 'Wait' -Alt 'Restart anyway' -OnAlt { Start-RestartSoon $true }
        return
    }
    if (-not $Anyway -and (Test-Working 'scan')) {
        Show-Ask -Title 'The virus scan is still running' -Text 'A restart stops it, and what it found until now is not saved.' -Yes 'Wait' -Alt 'Restart anyway' -OnAlt { Start-RestartSoon $true }
        return
    }
    if ((Invoke-Shutdown @('/r', '/t', '30', '/c', 'RigCare: restarting. Save your work.')) -ne 0) { Show-Toast 'Windows did not start the restart. Use Start > Power > Restart.' 10; return }
    Show-Countdown 'Save your work now.' ''
}

# Windows is counting down now. Esc and the button both cancel it.
function Show-Countdown([string]$Text, [string]$Kind) {
    $script:RestartSoon = $true
    Show-Ask -Now -Esc 'yes' -Title 'Restarting in 30 seconds' -Text ($Text + ' Closing the RigCare window does not stop the restart.') -Yes 'Cancel the restart' -Data $Kind -OnYes { param($kind) Stop-RestartSoon $kind }
}

function Stop-RestartSoon([string]$Kind) {
    # A restart into the BIOS has its own way to cancel
    $codes = @(if ($Kind -eq 'bios') { Invoke-Shutdown @('/a', '/fw') }) + @(Invoke-Shutdown @('/a'))
    if ($codes -contains 0) { $script:RestartSoon = $false; Show-Toast 'The restart is canceled.' }
    elseif ($codes -contains 1116) { $script:RestartSoon = $false; Show-Toast 'No restart is waiting any more.' }
    else { Show-Toast 'Windows did not cancel the restart. Save your work now.' 25 }
}

function Show-RestartAsk {
    Show-Ask -Title 'Restart this PC?' -Text 'Save your work first. You get 30 seconds, and you can cancel in that time.' -Yes 'Restart' -No 'Cancel' -Safe -OnYes { Start-RestartSoon }
}

function Open-RepairPage {
    Update-HealthLast
    if ($UI.RepairGroups.ItemsSource) { return }
    $g = @(foreach ($n in $script:RepairGroups) {
        $rows = @(foreach ($r in @($script:RepairData | Where-Object { $_.Group -eq $n })) { New-UiRow @{ Id = $r.Id; Name = $r.Name; Text = $r.Why; Cmd = 'repair:ask'; CmdText = 'Fix'; Def = $r; Glyph = (Get-Glyph 'id' $r.Id) } })
        if ($rows.Count) { New-UiGroup $n $rows }
    })
    Set-Rows $UI.RepairGroups $g
}

function Start-Repair($Row) {
    if (-not (Test-CanChange)) { return }
    $d = $Row.Def
    $rows = @(@($d.Steps) | ForEach-Object { , @('info', $_, '') })
    if ($d.Side) { $rows += , @('warn', $d.Side, '') }
    Show-Ask -Title ($d.Name + '?') -Text ('Use it when: ' + $d.When) -Rows $rows -Yes 'Start' -No 'Cancel' -Option ([string]$d.Option) -OptionOn $false -Data $Row -OnYes {
        param($row, $full)
        [void](Start-Work $row.Name 'param($d) Invoke-Repair $d.Id $d.Full' ([pscustomobject]@{ Id = $row.Id; Full = [bool]$full }) {
            param($r, $row)
            if ($row.Id -eq 'winget') { Start-AppLoad }
            if ($row.Id -eq 'update') { Update-UpdateInfo }
            $rows = @(foreach ($x in @($r.Rows)) { if ($x) { , @($x.Kind, $x.Name, $x.Text) } })
            if ($r.Count) {
                Show-Countdown ('Save your work now. ' + $r.Text) $r.Count
            } elseif ($r.Restart) { Show-Ask -Title $(if ($r.Ok) { 'Restart to finish' } else { 'Restart first' }) -Text $r.Text -Rows $rows -Yes 'Restart now' -No 'Later' -Safe -OnYes { Start-RestartSoon } }
            else {
                $t = if ($r.Ok) { 'Done' } elseif ($row.Id -eq 'disk') { 'A drive needs your attention' } else { 'That did not fully work' }
                if ($r.Open) { Show-Ask -Title $t -Text $r.Text -Rows $rows -Yes $(if ($r.Open -like 'ms-windows-store*') { 'Open the Store' } else { 'Open Settings' }) -No 'Close' -Data $r.Open -OnYes { param($u) Open-ForUser $u } }
                else { Show-Ask -Title $t -Text $r.Text -Rows $rows }
            }
        } 'main' $null $row)
    }
}

function Start-WindowsLoad {
    [void](Start-Work 'Reading Windows settings' '$f = @(); try { $f = @(Get-FeatureRows) } catch {}; [pscustomobject]@{ Update = (Get-UpdateState); Features = $f }' $null {
        param($r)
        $u = $r.Update
        $rows = @(foreach ($c in $script:UpdateChoices) {
            if ($u.Home -and -not $c.Home) { continue }
            $on = ($u.Id -eq $c.Id)
            New-UiRow @{ Id = $c.Id; Name = $c.Name; Text = $c.Text; Cmd = 'upd:set'; CmdText = $(if ($on -or $u.Id -in 'managed', 'off') { '' } else { 'Use this' }); Badge = $(if ($on) { 'In use' } else { '' }); BadgeKind = 'good'; Glyph = (Get-Glyph 'id' $c.Id) }
        })
        if ($u.Id -eq 'pause') {
            $x = New-UiRow @{ Name = ('Updates are paused until {0}' -f (Get-DateText $u.Until)); Badge = 'Now'; BadgeKind = 'warn'; Glyph = (Get-Glyph 'id' 'pause7')
                              Text = $(if ($u.Far) { 'That is much longer than Windows itself allows. No security fixes arrive until then. Pick "Windows default" to end it.' } else { 'Pick "Windows default" to end the pause sooner.' }) }
            $rows = @($x) + $rows
        }
        if ($u.Id -eq 'off') {
            $rows = @(New-UiRow @{ Name = 'No updates arrive on this PC'; Badge = 'Now'; BadgeKind = 'warn'; Glyph = [string][char]0xE7BA; Text = 'Another tool switched the Windows Update service off. "Fix Windows Update" switches it on again.'; Cmd = 'go:repair'; CmdText = 'Open' }) + $rows
        }
        $txt = switch ($u.Id) {
            'managed' { 'The updates of this PC are managed by your work or school, so nothing can be changed here.' }
            'other' { 'This PC has its own update rules, set by you or another tool. Picking one here replaces them, and the old ones are saved.' }
            default { 'RigCare never turns updates off completely: that leaves the PC open to attacks.' }
        }
        Set-Rows $UI.UpdGroups @(New-UiGroup 'Windows updates' $rows $txt)
        $f = @(foreach ($x in @($r.Features)) { New-UiRow @{ Id = $x.Id; Name = $x.Name; Text = $x.Text; On = [bool]$x.On; Can = [bool]$x.Known; Cmd = 'feat:flip'; Badge = $(if (-not $x.Known) { $x.Why } else { '' }); MoreBtn = 'Collapsed'; MoreVis = 'Collapsed'; MoreText = ''; Glyph = (Get-Glyph 'id' $x.Id) } })
        Set-Rows $UI.FeatGroups @(if ($f.Count) { New-UiGroup 'Extra Windows features' $f 'Parts of Windows that are off until you need them. Most need a restart.' })
    } 'look')
    if ($UI.PanelBtns.Children.Count -eq 0) {
        foreach ($p in $script:PanelList) {
            if (-not (Get-PanelStart $p[1])) { continue }    # not part of this Windows
            $b = New-Object Windows.Controls.Button
            $b.Content = $p[0]; $b.Tag = 'panel:' + $p[0]; $b.Margin = '0,0,8,8'; $b.ToolTip = $p[2]
            [void]$UI.PanelBtns.Children.Add($b)
        }
    }
}

function Start-UpdateSet($Row) {
    if (-not (Test-CanChange)) { return }
    Show-Ask -Title ('Use "{0}"?' -f $Row.Name) -Text $Row.Text -Yes 'Use this' -No 'Cancel' -Data $Row.Id -OnYes {
        param($id)
        [void](Start-Work 'Changing how updates arrive' 'param($id) Set-UpdateChoice $id' $id { param($err) if ($err) { Show-Toast $err 10 } else { Show-Toast 'Done. Windows Update follows this from its next check.' }; Start-WindowsLoad; Start-TweakLoad; Start-PcLoad $true } 'main' { param($e) Show-Toast ('That did not work: ' + $e) 10; Start-WindowsLoad })
    }
}

function Start-FeatureFlip($Row) {
    $want = [bool]$Row.On
    $Row.On = -not $want
    if (-not (Test-CanChange)) { return }
    Show-Ask -Title ('Switch {0} {1}?' -f $(if ($want) { 'on' } else { 'off' }), $Row.Name) -Text $(if ($want) { 'Windows adds it with its own tool. This takes a few minutes, and can download files from Windows Update.' } else { 'Windows removes it with its own tool. This takes a few minutes. Anything that needs it stops working.' }) -Yes $(if ($want) { 'Switch on' } else { 'Switch off' }) -No 'Cancel' -Data ([pscustomobject]@{ Row = $Row; On = $want }) -OnYes {
        param($d)
        $d.Row.Can = $false; $d.Row.Badge = 'Working on it'
        [void](Start-Work ($d.Row.Name) 'param($d) Set-Feature $d.Id $d.On' ([pscustomobject]@{ Id = $d.Row.Id; On = $d.On }) {
            param($r)
            if ($r.Ok -and $r.Restart) { Show-Ask -Title 'Restart to finish' -Text 'Windows adds or removes this during the next restart.' -Yes 'Restart now' -No 'Later' -Safe -OnYes { Start-RestartSoon } }
            elseif ($r.Ok) { Show-Toast 'Done.' } else { Show-Toast ('That did not work: ' + $r.Text) 10 }
            Start-WindowsLoad
        } 'main' { param($e) Show-Toast $e; Start-WindowsLoad })
    }
}

function Update-About {
    $UI.AboutVer.Text = 'RigCare v' + $script:Version + ', made by Temp.'
    $kept = Test-Kept
    $g = @(New-UiGroup 'Version and updates' @((Get-UpdateRow), (New-UiRow @{ Name = 'What is new'; Text = 'What changed in the newest version, on the GitHub page.'; Cmd = 'open:' + $script:RepoPage; CmdText = 'Open'; Glyph = [string][char]0xE8A1 })))
    $rows = @()
    if ($kept) {
        $rows += New-UiRow @{ Name = 'RigCare is kept on this PC'; Text = 'It is in the Start menu. Right-click it there to pin it to the taskbar.'; Cmd = 'about:unkeep'; CmdText = 'Remove it'; Badge = 'Kept'; BadgeKind = 'good'; Glyph = [string][char]0xE718 }
    } else { $rows += New-UiRow @{ Name = 'Keep RigCare on this PC'; Text = 'Puts it in Program Files with a Start menu shortcut, so you do not need the download or the command again. Nothing runs in the background.'; Cmd = 'about:keep'; CmdText = 'Keep it'; Glyph = [string][char]0xE718 } }
    $g += New-UiGroup 'This app' $rows
    $th = if ($script:ThemePicked) { $script:ThemePicked } else { [string](Get-State).Theme }
    if (-not $th) { $th = 'light' }
    $look = @(foreach ($t in @(@('light', 'Light'), @('dark', 'Dark'), @('windows', 'Same as Windows'))) {
        $x = New-UiRow @{ Id = $t[0]; Name = $t[1]; Cmd = 'about:theme'; CmdText = $(if ($th -eq $t[0]) { '' } else { 'Use this' }); Glyph = (Get-Glyph 'id' $t[0]) }
        if ($th -eq $t[0]) { $x.Badge = 'In use'; $x.BadgeKind = 'good' }
        $x
    })
    $g += New-UiGroup 'Colors' $look
    $mo = if ($script:Motion) { $script:Motion } else { 'windows' }
    $g += New-UiGroup 'Animations' @(foreach ($t in @(
            @('on', 'On', 'Pages and switches move a little when you use them.', 0xE768),
            @('windows', 'Same as Windows', $(if ([Windows.SystemParameters]::ClientAreaAnimation) { 'Windows has its animations on, so RigCare does too.' } else { 'Windows has its animations off, so RigCare only fades softly.' }), 0xE770),
            @('off', 'Off', 'Nothing moves or fades.', 0xE769))) {
        $x = New-UiRow @{ Id = $t[0]; Name = $t[1]; Text = $t[2]; Cmd = 'about:motion'; CmdText = $(if ($mo -eq $t[0]) { '' } else { 'Use this' }); Glyph = [string][char]$t[3] }
        if ($mo -eq $t[0]) { $x.Badge = 'In use'; $x.BadgeKind = 'good' }
        $x
    })
    $g += New-UiGroup 'How it keeps your PC safe' @(
        (New-UiRow @{ Glyph = [string][char]0xE8B7; Name = 'Your files are never touched'; Text = 'Desktop, Documents, Downloads, Pictures, Videos, game saves, passwords, logins, history and bookmarks are not on any list in RigCare. The virus scan only looks: a file goes when you click Remove on it.' }),
        (New-UiRow @{ Glyph = [string][char]0xE7A7; Name = 'Every setting can go back'; Text = 'The old value of a setting is saved before it is changed. Tweaks > Put everything back uses that. Deleted files cannot come back, so the Clean up page shows them first.'; Cmd = 'about:data'; CmdText = 'Open the saved data' }),
        (New-UiRow @{ Glyph = [string][char]0xE72E; Name = 'Nothing about you is sent'; Text = 'RigCare asks GitHub for its newest version number when it opens, for the new version when you click Update, and once for its font and the picture with the app logos. It asks winget for apps, Windows Update for repairs and features, Microsoft for the newest virus list, and the servers it tests on the Internet page.' }),
        (New-UiRow @{ Glyph = [string][char]0xE8A5; Name = 'You can read all of it'; Text = 'RigCare is one text file. Open it in Notepad to see exactly what it does.'; Cmd = 'about:read'; CmdText = 'Open in Notepad' }))
    $g += New-UiGroup 'Tips' @(
        (New-UiRow @{ Glyph = [string][char]0xEA99; Name = 'Clean once a month, not every day'; Text = 'Caches help apps open faster. Emptying them daily makes the PC slower.' }),
        (New-UiRow @{ Glyph = [string][char]0xE777; Name = 'Restart once a week'; Text = 'Use Restart. With Fast Startup on, Shut down does not fully reset Windows.' }),
        (New-UiRow @{ Glyph = [string][char]0xE711; Name = 'Skip "RAM cleaners" and "registry cleaners"'; Text = 'They make PCs slower or less stable. So do most "FPS boost" registry files from videos.' }))
    Set-Rows $UI.AboutGroups $g
}

# Which version this is, and what is known about a newer one
function Get-UpdateRow {
    $x = @{ Name = 'RigCare v' + $script:Version; Glyph = [string][char]0xE895; Cmd = 'about:check'; CmdText = 'Check for updates' }
    $new = Get-NewerVersion
    if ($script:NewReady) {
        $x.Name = 'RigCare v{0} is ready' -f $script:NewReady.Version; $x.Text = 'This window is still v{0}. The new one opens the next time you start RigCare, or now.' -f $script:Version
        $x.Badge = 'Ready'; $x.BadgeKind = 'good'; $x.Cmd = 'about:update'; $x.CmdText = 'Open it now'
    } elseif ($script:Updating) { $x.Text = 'Getting the new version.'; $x.CmdText = '' }
    elseif (-not (Test-CanUpdate)) { $x.Text = 'You started it with the command, which gets the newest version every time. There is nothing to update.'; $x.CmdText = '' }
    elseif ($script:UpdJob) { $x.Text = 'Asking GitHub for the newest version.'; $x.CmdText = '' }
    elseif ($new) {
        $x.Name = "RigCare v$new is out"; $x.Badge = 'New'; $x.BadgeKind = 'warn'; $x.Glyph = [string][char]0xE896; $x.Cmd = 'about:update'; $x.CmdText = 'Update'
        $x.Text = $(if ((Get-StartKind $script:FromPath) -eq 'temp' -and -not (Test-Kept)) { 'You have v{0}. Click Update to see how to get the new one.' } else { 'You have v{0}. RigCare downloads the new one, checks it and puts it in place of the old one. Your settings stay.' }) -f $script:Version
    } elseif ($script:UpdFailed) { $x.Text = 'GitHub did not answer, so it is not known if there is a newer version. Check your internet.'; $x.CmdText = 'Try again' }
    else {
        $at = (Get-State).LastUpdateCheck; $day = Get-DaysSince $at
        $x.Text = 'It looks for an update each time it opens.'
        if ($null -ne $day) {
            $x.Badge = 'Newest version'; $x.BadgeKind = 'good'
            $x.Text += ' Last answer from GitHub: ' + $(if ($day -le 0) { 'today at ' + ([datetime]$at).ToString('HH:mm') } else { Get-DateText ([datetime]$at) }) + '.'
        }
    }
    return (New-UiRow $x)
}

# With the one-line command there is no file to update, unless RigCare is kept on this PC too
function Test-CanUpdate { return ((Get-StartKind $script:FromPath) -ne 'command' -or (Test-Kept)) }

# "Check for updates". The clock of the window takes the answer.
function Start-UpdateLook {
    Start-UpdateCheck
    Update-About
}

function Start-OwnUpdate {
    if ($script:NewReady) { Restart-AsAdmin $script:NewReady.Text; return }
    if ($script:Updating) { return }
    $new = Get-NewerVersion
    if (-not $new) { Start-UpdateLook; return }
    $kind = Get-StartKind $script:FromPath
    if ($kind -ne 'file' -and -not (Test-Kept)) {
        Show-Ask -Title "Get RigCare v$new" -Text $(if ($kind -eq 'temp') { 'You opened RigCare from inside the zip or from a temp folder, so there is no file to update. Get the new zip, right-click it, pick "Extract All", and open RigCare.bat from there. The next update is then one click.' } elseif ($kind -eq 'kept') { 'You removed RigCare from this PC, so there is no file to update. Get the new zip, right-click it, pick "Extract All", and open RigCare.bat from there.' } else { 'Close RigCare and run the command again. It gets the new version by itself.' }) `
            -Yes $(if ($kind -ne 'command') { 'Open the download page' } else { 'OK' }) -No $(if ($kind -ne 'command') { 'Close' } else { '' }) -Data $kind -OnYes { param($kind) if ($kind -ne 'command') { Open-ForUser $script:RepoPage } }
        return
    }
    # Only an admin can change the copy in Program Files
    if ($kind -ne 'file' -and -not (Test-CanChange)) { return }
    $script:Updating = $true
    [void](Start-Work 'Updating RigCare' 'param($d) Update-RigCare $d' ([pscustomobject]@{ Version = $new; From = $script:FromPath }) {
        param($r)
        $script:Updating = $false
        if ($r.Files.Count) {
            $script:NewReady = $r; $rows = @()
            if ($r.Why) { $rows += , @('warn', 'One copy is still the old version', $r.Why) }
            Show-Ask -Title ('RigCare v{0} is ready' -f $r.Version) -Text ('The new version is in place of the old one: {0}. Open it now, or just start RigCare again later.' -f ($r.Files -join ' and ')) -Rows $rows -Yes 'Open it now' -No 'Later' -OnYes { Restart-AsAdmin $script:NewReady.Text }
        } else { Show-UpdateFail $r.Why }
        Update-NewBox; if ($script:PageNow -eq 'about') { Update-About }
    } 'main' { param($e) $script:Updating = $false; Show-UpdateFail (Get-Sentence $e); Update-NewBox; if ($script:PageNow -eq 'about') { Update-About } })
    Update-NewBox; if ($script:PageNow -eq 'about') { Update-About }
}

function Show-UpdateFail([string]$Why) {
    Show-Ask -Title 'RigCare was not updated' -Text ($Why + ' The version you have still works. You can also get the new one by hand.') -Yes 'Open the download page' -No 'Close' -Safe -OnYes { Open-ForUser $script:RepoPage }
}

function Start-Keep {
    if (-not (Test-CanChange)) { return }
    Show-Ask -Title 'Keep RigCare on this PC?' -Text ('It is saved in {0} with a shortcut in the Start menu. Only an admin can change a file there, so nothing can swap it for something else.' -f (Get-KeepPaths).Dir) -Yes 'Keep it' -No 'Cancel' -Option 'Put a shortcut on the desktop too' -OnYes {
        param($d, $desk)
        [void](Start-Work 'Saving RigCare on this PC' 'param($d) Invoke-Keep $d.Text $d.Icon $d.Desk' ([pscustomobject]@{ Text = $(if ($script:NewReady) { $script:NewReady.Text } else { $script:OwnText }); Icon = (Get-IconBytes); Desk = $desk }) { Show-Toast 'RigCare is in your Start menu now.'; Update-About })
    }
}

function Start-Unkeep {
    if (-not (Test-CanChange)) { return }
    Show-Ask -Title 'Remove RigCare from this PC?' -Text 'The app and its shortcuts go. Tweaks you switched on stay on, and the saved old settings are kept, so a later RigCare can still put them back.' -Yes 'Remove it' -No 'Cancel' -OnYes {
        [void](Start-Work 'Removing RigCare' 'Remove-Kept' $null { Show-Toast 'RigCare is removed from this PC. This window stays open until you close it.'; Update-About })
    }
}

# The icon for the shortcut: a magenta R and a cyan C on dark, drawn here
function Get-IconBytes {
    try {
        $frames = @(foreach ($size in 16, 32, 48, 256) { , (Get-IconPng $size) })
        $sizes = 16, 32, 48, 0
        $ms = New-Object IO.MemoryStream
        $w = New-Object IO.BinaryWriter $ms
        $w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]$frames.Count)
        $at = 6 + 16 * $frames.Count
        for ($i = 0; $i -lt $frames.Count; $i++) {
            $w.Write([byte]$sizes[$i]); $w.Write([byte]$sizes[$i]); $w.Write([byte]0); $w.Write([byte]0); $w.Write([uint16]1); $w.Write([uint16]32)
            $w.Write([uint32]$frames[$i].Length); $w.Write([uint32]$at); $at += $frames[$i].Length
        }
        foreach ($f in $frames) { $w.Write([byte[]]$f) }
        $w.Flush()
        return , $ms.ToArray()
    } catch { return $null }
}

function Get-IconPng([int]$Size) {
    $v = New-Object Windows.Media.DrawingVisual
    $c = $v.RenderOpen()
    $brush = { param($x) New-Object Windows.Media.SolidColorBrush ([Windows.Media.ColorConverter]::ConvertFromString($x)) }
    $c.DrawRoundedRectangle((& $brush '#1D2127'), $null, (New-Object Windows.Rect 0, 0, $Size, $Size), ($Size * 0.16), ($Size * 0.16))
    # 13 cells wide: R, a gap, C, with a margin of 1
    $cell = $Size / 13.0
    $x0 = 1
    foreach ($p in @(@('R', '#E85AAD'), @('C', '#3CC8E0'))) {
        for ($r = 0; $r -lt 5; $r++) { for ($k = 0; $k -lt 5; $k++) { if ($script:Font[$p[0]][$r][$k] -eq '#') {
            $c.DrawRectangle((& $brush $p[1]), $null, (New-Object Windows.Rect (($x0 + $k) * $cell), ((4 + $r) * $cell), ($cell * 1.02), ($cell * 1.02)))
        } } }
        $x0 += 6
    }
    $c.Close()
    $b = New-Object Windows.Media.Imaging.RenderTargetBitmap $Size, $Size, 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
    $b.Render($v)
    $e = New-Object Windows.Media.Imaging.PngBitmapEncoder
    $e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($b))
    $ms = New-Object IO.MemoryStream
    $e.Save($ms)
    return , $ms.ToArray()
}
