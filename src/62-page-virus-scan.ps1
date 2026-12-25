# ------------------------------------------------------------- virus scan page --

$script:ScanKind = 'quick'
$script:ScanOwn = @()       # folders and files somebody added for a custom scan
$script:ScanRows = @()      # what was found and is not decided yet
$script:ScanWork = $null
$script:ScanInfo = $null    # how the PC is protected, the drives, what is kept and removed
$script:ScanTicks = @{}     # what was ticked or not, for the next look at the list

function Open-ScanPage {
    if ($UI.ScanTabs.Children.Count -eq 0) {
        foreach ($k in @('quick', 'Quick scan'), @('full', 'Full scan'), @('custom', 'Custom scan')) { [void]$UI.ScanTabs.Children.Add((New-Chip $k[1] ('scan:kind:' + $k[0]) 'scankind' ($k[0] -eq $script:ScanKind))) }
    }
    Show-ScanKind
    Start-ScanLists
}

function Start-ScanLists {
    [void](Start-Work 'Looking at the protection' 'Get-ScanLists' $null { param($r) $script:ScanInfo = $r; Show-ScanShield; Show-ScanKind; Show-ScanLists } 'look')
}

function Show-ScanShield {
    $i = $script:ScanInfo; if (-not $i) { return }
    $s = $i.Shield; $rows = @()
    $day = if ($s.Updated) { Get-DateText $s.Updated } else { '' }
    if ($s.Engine -and $s.Live) { $rows += New-UiRow @{ Kind = 'ok'; Name = 'Microsoft Defender protects this PC'; Text = $(if ($day) { 'Its virus list is from ' + $day + '.' } else { '' }) } }
    elseif ($s.Other) { $rows += New-UiRow @{ Kind = 'ok'; Name = $s.Other + ' protects this PC'; Text = $(if ($s.Engine) { "Microsoft's engine can still scan when you ask it to." } else { 'While it is on, Windows keeps its own virus engine off. So RigCare looks at the hiding places, and the files are for the scan of ' + $s.Other + '.' }) } }
    elseif ($s.Engine -and $s.Known) { $rows += New-UiRow @{ Kind = 'bad'; Name = 'Real-time protection is off'; Text = 'Nothing stops a virus in the moment it starts. Switch it on in Windows Security. Scanning works.'; Cmd = 'open:windowsdefender://threatsettings'; CmdText = 'Open' } }
    elseif ($s.Engine) { $rows += New-UiRow @{ Kind = 'info'; Name = 'Windows did not say how this PC is protected'; Text = 'Scanning works.' } }
    else { $rows += New-UiRow @{ Kind = 'bad'; Name = 'Microsoft Defender is off, and there is no other antivirus'; Text = 'Files cannot be scanned until it is on again. RigCare can still look at the hiding places, which often shows why it is off.'; Cmd = 'open:windowsdefender://threat'; CmdText = 'Open' } }
    if ($s.Engine -and $s.Updated -and ((Get-Date) - $s.Updated).TotalDays -gt 7) { $rows += New-UiRow @{ Kind = 'warn'; Name = 'The virus list is old'; Text = 'The scan gets the newest one first. This needs the internet and admin rights.' } }
    Set-Rows $UI.ScanShield $rows
}

# What can be ticked for the full and the custom scan
function Get-ScanChoices {
    $tick = { param($id, $on) $id = $script:ScanKind + ' ' + $id; if ($script:ScanTicks.ContainsKey($id)) { [bool]$script:ScanTicks[$id] } else { $on } }
    $row = { param($id, $name, $text, $size, $glyph, $on = $true) New-UiRow @{ Id = $id; Path = ''; Name = $name; Text = $text; Size = $size; Glyph = [string][char]$glyph; Sel = (& $tick $id $on); Cmd = 'scan:pick' } }
    if ($script:ScanKind -eq 'full') {
        foreach ($d in @($script:ScanInfo.Drives)) {
            if (-not $d) { continue }
            $x = & $row ('drive ' + $d.Id) $(if ($d.Label) { '{0} ({1})' -f $d.Label, $d.Id } else { 'Drive ' + $d.Id }) $(if ($d.Usb) { 'USB drive' } else { '' }) ((Format-Size $d.Used) + ' used') $(if ($d.Usb) { 0xE88E } else { 0xEDA2 })
            $x.Path = $d.Id; $x
        }
        & $row 'games' 'Game folders' 'Steam, Epic, EA, Riot and others on these drives. Often the biggest part. Untick it to be done sooner.' '' 0xE7FC
        & $row 'windows' 'The Windows folder' 'All files of Windows itself.' '' 0xE770
    }
    if ($script:ScanKind -eq 'custom') {
        foreach ($o in $script:ScanOwn) { New-UiRow @{ Id = $o.Path; Path = $o.Path; Name = $o.Path; Text = ''; Glyph = [string][char]$(if ($o.File) { 0xE8A5 } else { 0xE8B7 }); Sel = (& $tick $o.Path $true); Cmd = 'scan:pick'; Cmd2 = 'scan:unadd'; Cmd2Text = 'Take off' } }
    }
    & $row 'hide' 'Hiding places' 'What starts by itself, tasks, services, browser settings, the hosts file, and whether the protection was switched off.' '' 0xE721 ($script:ScanKind -eq 'full')
    if ($script:IsAdmin) { & $row 'boot' 'The start of the drive' 'The small part that runs before Windows does (boot sector).' '' 0xE7E8 ($script:ScanKind -eq 'full') }
}

function Show-ScanKind {
    $k = $script:ScanKind
    $UI.ScanSay.Text = switch ($k) {
        'quick' { 'The programs that run now, downloads, the desktop, temp files and small app folders, and all hiding places. Viruses mostly sit there. Takes some minutes.' }
        'full' { 'Every file on every drive, also inside zip files and installers, and all hiding places. Takes from half an hour to some hours. You can use the PC meanwhile. Untick what you want to skip.' }
        'custom' { 'Only what you pick: a folder, one file, a USB drive.' }
    }
    if (-not $script:IsAdmin) { $UI.ScanSay.Text += ' RigCare has no admin rights now, so it can find things but not keep or remove them. Press "Restart as admin" above before you scan: a restart later empties the list.' }
    $show = ($k -ne 'quick')
    if ($show) { $script:ScanChoice = @(Get-ScanChoices); Set-Rows $UI.ScanParts $script:ScanChoice } else { $script:ScanChoice = @() }
    $UI.ScanPartsBox.Visibility = Get-Vis $show
    $UI.ScanAdd.Visibility = Get-Vis ($k -eq 'custom')
    Update-ScanGo
}

function Update-ScanGo {
    foreach ($r in $script:ScanChoice) { $script:ScanTicks[$script:ScanKind + ' ' + $r.Id] = [bool]$r.Sel }
    $UI.ScanGo.Content = 'Start the {0} scan' -f $script:ScanKind
    $on = @($script:ScanChoice | Where-Object { $_.Sel -and $_.Id -notin 'games', 'windows' })
    # Not before the drives are known: a full scan without them would look at nothing
    $UI.ScanGo.IsEnabled = [bool]($script:ScanKind -eq 'quick' -or ($script:ScanInfo -and $on.Count -gt 0))
}

function Add-ScanOwn([string]$Path, [bool]$File) {
    if (-not $Path) { return }
    if ($Path -match '^\\\\') { Show-Toast 'That is on another PC in the network. Pick a folder on this PC.'; return }
    if (@($script:ScanOwn | Where-Object { $_.Path -eq $Path }).Count -eq 0) { $script:ScanOwn = @($script:ScanOwn) + @([pscustomobject]@{ Path = $Path; File = $File }) }
    $script:ScanTicks['custom ' + $Path] = $true
    Show-ScanKind
}

function Add-ScanFile {
    $d = New-Object Microsoft.Win32.OpenFileDialog
    $d.Title = 'Pick a file to scan'; $d.Filter = 'All files (*.*)|*.*'; $d.DereferenceLinks = $false; $d.InitialDirectory = $script:Shared.U.Profile
    if ($d.ShowDialog($script:Win)) { Add-ScanOwn $d.FileName $true }
}

function Add-ScanFolder {
    Add-Type -AssemblyName System.Windows.Forms
    $d = New-Object Windows.Forms.FolderBrowserDialog
    $d.Description = 'Pick a folder or a drive to scan'; $d.ShowNewFolderButton = $false
    # So it opens in front of this window
    $n = New-Object Windows.Forms.NativeWindow
    $n.AssignHandle((New-Object Windows.Interop.WindowInteropHelper $script:Win).Handle)
    try { if ($d.ShowDialog($n) -eq 'OK') { Add-ScanOwn $d.SelectedPath $false } } finally { $n.ReleaseHandle(); $d.Dispose() }
}

# ------------------------------------------------------------- a scan runs --

function Start-VirusScan {
    if (Test-Working 'scan') { return }
    if (-not $script:Shared.U) { Show-Toast 'Still checking the PC. Try again in a moment.'; return }
    $k = $script:ScanKind
    $on = @{}; foreach ($r in $script:ScanChoice) { $on[[string]$r.Id] = [bool]$r.Sel }
    $skip = @(if ($k -eq 'full') { if (-not $on['games']) { $script:GameDirs }; if (-not $on['windows']) { '^[A-Z]:\\Windows$' } }) -join '|'
    $plan = [pscustomobject]@{ Kind = $k; Paths = @($script:ScanChoice | Where-Object { $_.Sel -and $_.Path } | ForEach-Object { [string]$_.Path }); Skip = $skip
                               Hide = ($k -eq 'quick' -or [bool]$on['hide']); Boot = [bool]$on['boot']; Easy = [bool]$UI.ScanEasy.IsChecked }
    if (-not $plan.Hide -and $script:ScanInfo -and -not $script:ScanInfo.Shield.Engine) { Show-Toast 'The virus engine of Windows is off, so files cannot be scanned here. Tick "Hiding places", or scan the files with your antivirus.' 12; return }
    $script:ScanCounts = ($k -eq 'quick' -or ($k -eq 'full' -and $plan.Paths.Count -gt 0))    # counts as done on Home
    $script:ScanRows = @(); $script:ScanLine = 0; $script:ScanFrom = $null; Show-ScanFinds
    $UI.ScanPick.Visibility = 'Collapsed'; $UI.ScanEnd.Visibility = 'Collapsed'; $UI.ScanRun.Visibility = 'Visible'
    $UI.ScanHead.Text = @{ quick = 'Quick scan'; full = 'Full scan'; custom = 'Custom scan' }[$k]
    $UI.ScanStop.IsEnabled = $true; $UI.ScanStop.Content = 'Stop'; $UI.ScanPct.Text = ''; $UI.ScanNow.Text = 'Getting ready'; $UI.ScanTime.Text = ''; $UI.ScanBar.Value = 0
    $UI.ScanScroll.ScrollToTop()
    $script:ScanWork = Start-Work 'Virus scan' 'param($p) Invoke-VirusScan $p' $plan { param($r) Complete-Scan $r } 'scan' {
        param($e)
        Read-ScanLines; $script:ScanWork = $null; Show-ScanFinds
        $UI.ScanRun.Visibility = 'Collapsed'; $UI.ScanPick.Visibility = 'Visible'
        Show-Ask -Title 'The virus scan did not finish' -Text (Get-Sentence $e)
    }
}

function Stop-VirusScan {
    if (-not $script:ScanWork) { return }
    $script:ScanWork.Job.Stop = 2
    $UI.ScanStop.IsEnabled = $false; $UI.ScanStop.Content = 'Stopping'
}

function Get-TimeText([double]$Seconds) {
    if ($Seconds -lt 60) { return 'less than a minute' }
    $m = [int][math]::Round($Seconds / 60)
    if ($m -eq 1) { return '1 minute' }
    if ($m -lt 60) { return "$m minutes" }
    $h = [math]::Floor($m / 60); $m = $m % 60
    return ($(if ($h -eq 1) { '1 hour' } else { "$h hours" }) + $(if ($m -gt 0) { " and $m min" } else { '' }))
}

# Each find is on the page at once, not only at the end
function Read-ScanLines {
    $w = $script:ScanWork; if (-not $w) { return }
    $new = $false
    while ($script:ScanLine -lt $w.Lines.Count) {
        $l = [string]$w.Lines[$script:ScanLine]; $script:ScanLine++
        if (-not $l.StartsWith('FOUND ')) { continue }
        try { $script:ScanRows = @($script:ScanRows) + @(New-FindRow ($l.Substring(6) | ConvertFrom-Json)); $new = $true } catch {}
    }
    if ($new) { $script:ScanDirty = $true }
    # Drawing a long list again takes time, and it takes the keyboard out of the list
    if ($script:ScanDirty -and -not $UI.ScanFinds.IsKeyboardFocusWithin -and (-not $script:ScanDrawn -or ((Get-Date) - $script:ScanDrawn).TotalMilliseconds -gt 300 + 20 * $script:ScanRows.Count)) { $script:ScanDirty = $false; Show-ScanFinds; $script:ScanDrawn = Get-Date }
}

# Called 10 times a second
function Step-Scan {
    $w = $script:ScanWork; if (-not $w) { return }
    Read-ScanLines
    if ($script:PageNow -ne 'scan') { return }
    $p = [int]$w.Job.Pct
    $label = [string]$w.Job.Label
    if ($UI.ScanNow.Text -ne $label) { $UI.ScanNow.Text = $label }
    if ($p -gt 0) { if (-not $script:ScanFrom) { $script:ScanFrom = Get-Date }; $UI.ScanPct.Text = "$p%"; if ($UI.ScanBar.Value -ne $p) { $UI.ScanBar.Value = $p } }
    $t = ''
    if ($script:ScanFrom) {
        $s = ((Get-Date) - $script:ScanFrom).TotalSeconds
        if ($s -gt 20 -and $p -ge 3) { $t = Get-TimeText ($s / $p * (100 - $p)); $t = $(if ($t -like 'less*') { 'Less than a minute left.' } else { "About $t left." }) }
    }
    $n = $script:ScanRows.Count
    if ($n -gt 0) { $t = ($t + ' ' + $(if ($n -eq 1) { '1 thing found so far.' } else { "$n things found so far." })).Trim() }
    if ($UI.ScanTime.Text -ne $t) { $UI.ScanTime.Text = $t }
}

function Complete-Scan($R) {
    Read-ScanLines; $script:ScanWork = $null
    $UI.ScanRun.Visibility = 'Collapsed'; $UI.ScanPick.Visibility = 'Visible'; $UI.ScanEnd.Visibility = 'Visible'
    $n = [int]$R.Found
    $UI.ScanTitle.Text = if ($R.Stopped) { 'You stopped the scan' } elseif ($n -eq 0) { if ($R.Engine -and $R.Files -eq 0 -and @($R.Failed).Count) { 'The files were not scanned' } else { 'Nothing found' } } elseif (-not $script:ScanRows.Count) { 'Everything is decided' } elseif ($n -eq 1) { '1 thing found' } else { "$n things found" }
    $t = @()
    if ($R.Engine -and $R.Files -gt 0) { $t += '{0} in {1}{2}.' -f $(if ($R.Files -eq 1) { '1 file' } else { ([double]$R.Files).ToString('N0', [Globalization.CultureInfo]::InvariantCulture) + ' files' }), (Get-TimeText $R.Secs), $(if ($R.Updated) { ", with Microsoft's virus list of " + (Get-DateText $R.Updated) } else { '' }) }
    elseif (-not $R.Engine) { $t += 'Only the hiding places were looked at, because the virus engine of Windows is off.' }
    if ($R.Stopped) { $t += 'What was not looked at yet can still hide something.' }
    if ($R.Kept -gt 0) { $t += $(if ($R.Kept -eq 1) { '1 thing you keep is not shown.' } else { '{0} things you keep are not shown.' -f $R.Kept }) }
    $bad = @($R.Failed)
    if ($bad.Count) { $t += 'Not looked at, because it is not there any more or Windows did not allow it: {0} ({1}{2}).' -f $(if ($bad.Count -eq 1) { '1 place' } else { "$($bad.Count) places" }), (@($bad | Select-Object -First 3) -join ', '), $(if ($bad.Count -gt 3) { ' and others' } else { '' }) }
    $UI.ScanSum.Text = $t -join ' '
    Show-ScanFinds
    if (-not $R.Stopped -and $script:ScanCounts -and ($R.Other -or ($R.Engine -and $R.Files -gt 0))) { $s = Get-State; $s.LastScan = (Get-Date).ToString('yyyy-MM-dd'); Save-State $s; Update-Home }
    if ($script:PageNow -ne 'scan') { Show-Toast ('Virus scan: ' + $UI.ScanTitle.Text.ToLower() + '.') 12 }
    Start-ScanLists
}

# --------------------------------------------------------- what was found --

function New-FindRow($F) {
    $w = @(if ($F.Size -gt 0) { Format-Size ([double]$F.Size) }; if ($F.Date) { 'changed ' + $F.Date }) -join ', '
    $url = [string]$F.Url
    New-UiRow @{
        Key = [string]$F.Key; Find = $F; Name = [string]$F.Name; Text = [string]$F.What; Does = [string]$F.Does; Advice = [string]$F.Advice
        Kind = $(if ($F.Level -eq 'bad') { 'bad' } elseif ($F.Level -eq 'maybe') { 'warn' } else { 'info' }); Badge = [string]$F.Kind; BadgeKind = $(if ($F.Level -eq 'bad') { 'bad' } elseif ($F.Level -eq 'maybe') { 'warn' } else { '' })
        Where = ([string]$F.Where + $(if ($w) { "`n" + $w } else { '' })); SeenAs = $(if ($F.Threat) { 'Found as' } elseif ($F.FixSay) { 'The button' } else { '' }); SeenText = $(if ($F.Threat) { [string]$F.Threat } else { [string]$F.FixSay })
        Cmd = 'scan:remove'; CmdText = [string]$F.FixText; MoreText = 'Details'; MoreVis = 'Collapsed'
        FolderVis = (Get-Vis ([string]$F.File)); AboutVis = (Get-Vis ($url -or $F.Source -eq 'own')); AboutText = $(if ($url) { 'What Microsoft says about it' } else { 'Look it up on VirusTotal' }) }
}

function Show-ScanFinds {
    $g = @()
    $a = @($script:ScanRows | Where-Object { $_.Kind -eq 'bad' }); $b = @($script:ScanRows | Where-Object { $_.Kind -eq 'warn' }); $c = @($script:ScanRows | Where-Object { $_.Kind -eq 'info' })
    if ($a.Count) { $g += New-UiGroup 'Dangerous' $a 'Better removed. Keep one only if you are sure what it is.' }
    if ($b.Count) { $g += New-UiGroup 'For you to decide' $b 'Some people have these on purpose, for example tools and mods for games. Keep what you know.' }
    if ($c.Count) { $g += New-UiGroup 'Good to know' $c 'Mostly fine. Look if you did this yourself.' }
    Set-Rows $UI.ScanFinds $g
    $n = @($a | Where-Object { $_.CmdText -and $_.Can }).Count
    $UI.ScanAll.Visibility = Get-Vis ($n -gt 1)
}

function Show-ScanLists {
    $g = @()
    $kept = @(foreach ($k in @($script:ScanInfo.Kept)) { if ($k) { New-UiRow @{ Name = $k.Name; Badge = $k.Kind; Text = $k.Where; Entry = $k; Cmd = 'scan:unkeep'; CmdText = 'Ask again' } } })
    if ($kept.Count) { $g += New-UiGroup 'You keep these' $kept 'The scan does not show them, unless the file changes.' }
    $gone = @(foreach ($k in @($script:ScanInfo.Removed)) { if ($k) {
        New-UiRow @{ Name = $k.Name; Badge = $k.Kind; Text = $k.Where; Entry = $k; Cmd = 'scan:back'; CmdText = $(if ($k.How -ne 'place' -or $k.Undo) { 'Put back' } else { '' }); Cmd2 = 'scan:forget'; Cmd2Text = $(if ($k.How -eq 'vault' -or $k.Undo.Kind -eq 'file') { 'Delete for good' } else { 'Take off the list' }) } } })
    if ($gone.Count) { $g += New-UiGroup 'Removed' $gone 'Files are in quarantine, where nothing can start them. Settings were removed or switched off.' }
    Set-Rows $UI.ScanLists $g
}

function Remove-ScanRows([string[]]$Keys) {
    $script:ScanRows = @($script:ScanRows | Where-Object { $Keys -notcontains $_.Key })
    Show-ScanFinds
    if ($script:ScanRows.Count -eq 0 -and $UI.ScanEnd.IsVisible) { $UI.ScanTitle.Text = 'Everything is decided' }
}

function Start-ScanKeep($Row) {
    if (-not (Test-CanChange)) { return }
    $Row.Can = $false
    [void](Start-Work ('Keeping ' + $Row.Name) 'param($f) Add-KeptFind $f' $Row.Find {
        param($r, $row)
        Remove-ScanRows @($row.Key)
        Show-Toast $(if ($row.Find.Source -eq 'file') { '{0} stays. If Windows itself blocks it later: Windows Security, Protection history, Allow.' -f $row.Name } else { 'It stays as it is: {0}' -f $row.Name }) 10
        Start-ScanLists
    } 'main' { param($e, $row) $row.Can = $true; Show-Toast ('That was not saved: ' + $e) } $Row)
}

function Start-ScanUnkeep($Row) {
    if (-not (Test-CanChange)) { return }
    [void](Start-Work 'Changing the list' 'param($k) Remove-KeptFind $k' ([string]$Row.Entry.Key) { Show-Toast 'The next scan shows it again.'; Start-ScanLists })
}

function Show-ScanRemove($Rows) {
    $rows = @($Rows | Where-Object { $_ -and $_.Can }); if ($rows.Count -eq 0) { return }
    if (-not (Test-CanChange)) { return }
    $one = $rows[0].Find; $files = @($rows | Where-Object { $_.Find.Source -ne 'place' })
    $go = if ($rows.Count -eq 1) { [string]$rows[0].CmdText } else { 'Remove' }
    $text = if ($rows.Count -eq 1 -and $one.Source -eq 'place') { [string]$one.FixSay }
            elseif ($rows.Count -gt 1) { $no = @($rows | Where-Object { $_.Find.Fix -and $_.Find.Fix.Kind -in 'event', 'exclusion' } | ForEach-Object { $_.Name }); 'Files go into quarantine, where nothing can start them, and programs that are running are closed first. Settings are removed or switched off. You can put it back from this page' + $(if ($no.Count) { ', but not this: ' + ($no -join ', ') + '.' } else { '.' }) }
            else { 'It goes into quarantine, where nothing can start it. A program that is running is closed first. You can put it back from this page.' + $(if (@($files | Where-Object { $_.Find.What -like '*inside this file*' }).Count) { ' The whole file goes, with everything that is in it.' } else { '' }) }
    Show-Ask -Title $(if ($rows.Count -eq 1) { if ($one.Source -eq 'place') { $go + ': ' + $one.Name } else { 'Remove ' + $one.Name + '?' } } else { "Remove these $($rows.Count)?" }) -Text $text -Rows @(if ($rows.Count -gt 1) { foreach ($r in $rows) { , @($r.Kind, $r.Name, [string]$r.Find.Where) } }) -Yes $go -No 'Cancel' -Data $rows -OnYes {
        param($rows)
        $rows = @($rows); foreach ($r in $rows) { $r.Can = $false }
        [void](Start-Work $(if ($rows.Count -eq 1) { 'Removing ' + $rows[0].Name } else { 'Removing what was found' }) 'param($f) @(Remove-Found $f)' @($rows | ForEach-Object { $_.Find }) {
            param($r, $rows)
            $ok = @($r | Where-Object { $_.Ok }); $bad = @($r | Where-Object { -not $_.Ok })
            foreach ($x in @($rows)) { $x.Can = $true }
            Remove-ScanRows @($ok | ForEach-Object { [string]$_.Key })
            $steal = @($rows | Where-Object { $_.Find.Advice -match 'change your passwords' -and $_.Kind -eq 'bad' -and @($ok | ForEach-Object { $_.Key }) -contains $_.Key })
            if ($bad.Count) { Show-Ask -Title $(if ($ok.Count) { '{0} removed, {1} not' -f $ok.Count, $bad.Count } else { 'It was not removed' }) -Rows @(foreach ($b in $bad) { , @('bad', $b.Name, $b.Why) }) }
            elseif (-not $steal.Count) { Show-Toast $(if ($ok.Count -eq 1) { 'Done: {0}' -f $ok[0].Name } else { '{0} are taken care of.' -f $ok.Count }) }
            if ($steal.Count) { Show-Ask -Title 'Removed. Now change your passwords' -Text 'This kind of virus can steal passwords and logins, and removing it does not bring them back. Change the ones for your mail, bank, Steam and Discord, best from your phone or another PC, and sign out all other devices there.' }
            Start-ScanLists
        } 'main' { param($e, $rows) foreach ($x in @($rows)) { $x.Can = $true }; Show-Ask -Title 'Removing did not finish' -Text (Get-Sentence $e); Start-ScanLists } $rows)
    }
}

function Open-ScanFolder($Row) {
    $d = Split-Path -Parent ([string]$Row.Find.File)
    if (Test-Path -LiteralPath $d) { Open-ForUser $d } else { Show-Toast 'That folder is not there any more.' }
}

# Only the checksum of the file goes to VirusTotal, as a part of the address. Files Defender named are
# not opened for this: its protection would take them away before anybody decided.
function Open-ScanAbout($Row) {
    if ($Row.Find.Url) { Open-Page ([string]$Row.Find.Url); return }
    [void](Start-Work 'Reading the file' 'param($f) $s = New-Object IO.FileStream $f, ([IO.FileMode]::Open), ([IO.FileAccess]::Read), ([IO.FileShare]::ReadWrite); try { Get-StreamHash $s } finally { $s.Dispose() }' ([string]$Row.Find.File) {
        param($h) if ($h -match '^[0-9a-f]{64}$') { Open-Page ('https://www.virustotal.com/gui/file/' + $h) } else { Show-Toast 'The file could not be read.' }
    } 'look' { param($e) Show-Toast ('The file could not be read: ' + $e) })
}

function Show-ScanBack($Row) {
    if (-not (Test-CanChange)) { return }
    $k = $Row.Entry
    Show-Ask -Title $(if ($k.How -eq 'place') { 'Put this back?' } else { 'Put {0} back?' -f $k.Name }) -Text $(if ($k.How -eq 'place') { $k.Name + '. It is set again the way it was: ' + $k.Where } else { 'Only do this when you know where it came from. It goes back to ' + $k.Where + '. Windows can block it again when it starts.' }) -Yes 'Put back' -No 'Cancel' -Safe -Data $k -OnYes {
        param($k)
        [void](Start-Work ('Putting back ' + $k.Name) 'param($id) Restore-Removed $id' ([string]$k.Id) {
            param($why, $name)
            if ($why) { Show-Ask -Title 'It was not put back' -Text ([string]$why) } else { Show-Toast ('Put back: {0}' -f $name) }
            Start-ScanLists
        } 'main' $null ([string]$k.Name))
    }
}

function Show-ScanForget($Row) {
    if (-not (Test-CanChange)) { return }
    $k = $Row.Entry; $go = { param($id) [void](Start-Work 'Changing the list' 'param($id) Clear-Removed $id' ([string]$id) { Start-ScanLists }) }
    if ($k.How -ne 'vault' -and $k.Undo.Kind -ne 'file') { & $go $k.Id; return }
    Show-Ask -Title ('Delete {0} for good?' -f $k.Name) -Text 'The copy in quarantine is deleted. It cannot be put back after that.' -Yes 'Delete for good' -No 'Cancel' -Safe -Data $k.Id -OnYes $go
}

function Show-OfflineScan {
    if (-not (Test-CanChange)) { return }
    if ($script:ScanInfo -and -not $script:ScanInfo.Shield.Engine) { Show-Toast 'This is a scan of Microsoft Defender, which is off on this PC.'; return }
    if ((Test-Working) -or (Test-Working 'scan')) { Show-Toast 'Wait until RigCare is finished with what it is doing now.'; return }
    Show-Ask -Title 'Restart and scan before Windows starts?' -Text 'Save your work first: the PC restarts within a minute. Microsoft Defender then scans for about 15 minutes, while no virus can run, and Windows starts again by itself. In this scan Defender decides by itself what it removes. You see it after in Windows Security, under Protection history.' -Yes 'Restart and scan' -No 'Not now' -Safe -OnYes {
        [void](Start-Work 'Starting the scan before Windows' 'Start-OfflineScan' $null { Show-Toast 'The PC restarts in a moment.' 60 })
    }
}
