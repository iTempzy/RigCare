# ---------------------------------------------------------------- tweaks page --

$script:TweakCat = 'All'

# Counts every change of a switch. A reading that was already on its way when one changed is too old.
$script:TweakSeq = 0

# The page can have been read again since: the row that is on it now
function Get-TweakRowNow($Row) {
    $x = @($script:TweakRows | Where-Object { $_.Id -eq $Row.Id })[0]
    if ($x) { return $x }
    return $Row
}

function Start-TweakLoad {
    [void](Start-Work 'Reading the settings' '$x = @(Get-TweakRows); [pscustomobject]@{ Rows = $x; Also = @(Get-OtherSaved $x); Damaged = (Get-DamagedBackup) }' $null {
        param($r, $seq)
        if ($r.Damaged) {
            Show-Ask -Title 'The saved old settings were damaged' -Text ('The file with the old values of your settings could not be read. A power cut can do that. Your settings stay as they are now. Most switches can still go to the Windows default. The privacy ones marked "Already set in Windows" are changed in Windows itself: Settings > Privacy & security. The damaged file is kept as "{0}".' -f $r.Damaged) -Alt 'Open the folder' -OnAlt { Open-ForUser (Split-Path -Parent $script:StateFile) }
        }
        # A switch changed while this was being read: read it once more
        if ($script:TweakRows -and $seq -ne $script:TweakSeq) { Start-TweakLoad; return }
        $script:TweakAlso = @($r.Also | Where-Object { $_ })
        $script:TweakRows = @(foreach ($t in @($r.Rows)) {
            $o = @($script:TweakRows | Where-Object { $_.Id -eq $t.Id })[0]
            # A switch that waits for its turn or is changing right now keeps its row
            if ($o -and $o.Busy) { $o; continue }
            $v = @{ Id = $t.Id; Name = $t.Name; Text = (Get-Sentence $t.Why); Group = $t.Group; Level = $t.Level; Rec = [bool]$t.Rec; On = [bool]$t.On; Mine = [bool]$t.Mine; Saved = [bool]$t.Saved; Apply = $t.Apply
                Does = (Get-Sentence $t.Does); Notice = (Get-Sentence $t.Notice); Down = (Get-Sentence $t.Down); Where = $t.Where; Lock = [string]$t.Lock; Keep = [bool]$t.Keep; Page = [string]$t.Page; Cmd = 'tweak:flip'; MoreText = 'Details'; MoreVis = 'Collapsed'; MoreBtn = 'Visible'; OneWay = [bool]$t.OneWay }
            # A line that is there already only gets the new values: open details stay open, and the list stays where it is
            if ($o) { foreach ($k in 'MoreVis', 'MoreText') { $v[$k] = $o[$k] }; $o.Put($v); $x = $o } else { $x = New-UiRow $v }
            Update-TweakRow $x
            $x
        })
        if ($UI.TweakCats.Children.Count -eq 0) { foreach ($c in 'All', 'Recommended', 'Changed by RigCare') { [void]$UI.TweakCats.Children.Add((New-Chip $c ('tweak:cat:' + $c) 'tweakcat' ($c -eq $script:TweakCat))) } }
        Show-TweakPage
        Update-Home
    } 'look' $null $script:TweakSeq)
}

function Update-TweakRow($R) {
    $can = -not (($R.OneWay -and $R.On) -or ($R.Lock -and -not ($R.Mine -and $R.On)) -or ($R.Keep -and $R.On -and -not $R.Mine))
    $b = if ($R.Lock) { $R.Lock, '' }
         elseif ($R.Keep -and $R.On -and -not $R.Mine) { 'Already set in Windows', '' }
         elseif ($R.Mine -and $R.On) { 'Set by RigCare', 'good' }
         elseif ($R.Rec -and -not $R.On) { 'Recommended', '' }
         elseif ($R.Level -eq 'care' -and -not $R.On) { 'Read the downside first', 'warn' }
         else { '', '' }
    $R.Put(@{ Busy = $false; Can = $can; Badge = $b[0]; BadgeKind = $b[1] })
}

function Show-TweakPage([switch]$Top) {
    if (-not $script:TweakRows) { return }
    $q = $UI.TweakSearch.Text.Trim()
    $l = @($script:TweakRows)
    if ($q) { $l = @($l | Where-Object { Test-Match @($_.Name, $_.Text, $_.Does, $_.Group) $q }) }
    elseif ($script:TweakCat -eq 'Recommended') { $l = @($l | Where-Object { $_.Rec }) }
    elseif ($script:TweakCat -eq 'Changed by RigCare') { $l = @($l | Where-Object { $_.Mine -or $_.Saved }) }
    $groups = @(foreach ($g in $script:TweakGroups) { $x = @($l | Where-Object { $_.Group -eq $g }); if ($x.Count) { New-UiGroup $g $x } })
    $l = @(foreach ($g in $groups) { $g['All'] })
    if (-not (Test-SameRows $script:TweakShown $l)) { $script:TweakShown = $l; Set-Rows $UI.TweakGroups $groups -Top:$Top } elseif ($Top) { $UI.TweakScroll.ScrollToTop() }
    $note = ''
    if ($groups.Count -eq 0) { $note = if ($q) { 'No tweak matches "' + $q + '".' } elseif ($script:TweakCat -eq 'Changed by RigCare') { 'RigCare has not changed any setting on this PC.' } else { 'Nothing here.' } }
    $UI.TweakNote.Text = $note; $UI.TweakNote.Visibility = Get-Vis $note
    Update-TweakBar
}

function Update-TweakBar {
    $n = @($script:TweakRows | Where-Object { $_.Rec -and -not $_.On -and -not $_.Lock }).Count
    $UI.TweakRec.Content = if ($n -eq 0) { 'All recommended ones are on' } elseif ($n -eq 1) { 'Switch on the 1 recommended' } else { "Switch on the $n recommended" }
    $UI.TweakRec.IsEnabled = ($n -gt 0)
    $UI.TweakUndo.IsEnabled = (@($script:TweakRows | Where-Object { $_.Mine -or $_.Saved }).Count + @($script:TweakAlso).Count -gt 0)
}

function Start-TweakFlip($Row) {
    $want = [bool]$Row.On    # the switch already moved with the click
    if (-not $script:IsAdmin) { $Row.On = -not $want; [void](Test-CanChange); return }
    if ($want -and $Row.Level -eq 'care') {
        $Row.On = $false
        Show-Ask -Title ('Switch on "{0}"?' -f $Row.Name) -Rows @(@('info', 'What it does', $Row.Does), @('warn', 'Downside', $Row.Down)) -Yes 'Switch it on' -No 'Leave it off' -Data $Row -OnYes { param($row) $row.On = $true; Start-TweakSet $row $true }
        return
    }
    Start-TweakSet $Row $want
}

function Start-TweakSet($Row, [bool]$On) {
    $Row = Get-TweakRowNow $Row; $Row.On = $On; $script:TweakSeq++
    $Row.Busy = $true; $Row.Can = $false; $Row.Badge = $(if ($On) { 'Switching on' } else { 'Putting it back' }); $Row.BadgeKind = ''
    [void](Start-Work ($(if ($On) { 'Switching on: ' } else { 'Switching off: ' }) + $Row.Name) 'param($d) Set-TweakState $d.Id $d.Name $d.On' ([pscustomobject]@{ Id = $Row.Id; Name = $Row.Name; On = $On }) {
        param($r, $row)
        $script:TweakSeq++; $row = Get-TweakRowNow $row
        Complete-Tweak $row $r
        if (-not $r.Ok -and $r.Blocked -and $row.Page) { Show-Ask -Title 'Windows blocks this change' -Text ('On this PC only the Settings app may change "{0}". Open it and switch it there.' -f $row.Name) -Yes 'Open Settings' -No 'Close' -Data $row.Page -OnYes { param($u) $script:ReadAgain = $true; Open-ForUser $u } }
        elseif (-not $r.Ok) { Show-Toast ('"{0}" was not changed. {1}' -f $row.Name, $r.Error) 10 } else { Show-ApplyHint @($row) }
        Update-TweakBar
        if (-not (Test-Working)) { Update-Home }
    } 'main' {
        param($e, $row)
        # A row that was read again since is right already
        $script:TweakSeq++
        if ((Get-TweakRowNow $row) -eq $row) { $row.On = -not $row.On; Update-TweakRow $row }
        Show-Toast $e
    } $Row)
}

function Complete-Tweak($Row, $R) {
    $Row.On = [bool]$R.On; $Row.Mine = [bool]$R.Mine; $Row.Saved = [bool]$R.Saved
    Update-TweakRow $Row
}

# What is still needed before a change shows: said once, for the most that is needed
function Show-ApplyHint($Rows) {
    $a = @($Rows | ForEach-Object { $_.Apply })
    if ($a -contains 'restart') { Show-Toast 'Done. Restart the PC to finish this change.' }
    elseif ($a -contains 'signout') { Show-Toast 'Done. Sign out and in again (or restart) to see this change.' }
    elseif ($a -contains 'explorer') {
        if ($script:Shared.U.Other) { Show-Toast 'Done. Sign out and in again to see this change.' }
        else { Show-ExplorerOffer }
    }
}

function Show-ExplorerOffer {
    # Said yes already, and the restart waits for the changes before it: it covers this one too
    if (@($script:Waiting | Where-Object { $_.Job.Code -eq 'Restart-Explorer' }).Count -gt 0) { return }
    Show-Ask -Title 'Restart Explorer to see the change?' -Text 'The taskbar closes and comes back in a second or two. Open folder windows close, and a file copy that is running stops. Apps and games stay open.' -Yes 'Restart Explorer' -No 'Later' -OnYes {
        [void](Start-Work 'Restarting Explorer' 'Restart-Explorer' $null { Show-Toast 'Done.' })
    }
}

function Start-TweakRecommended {
    if (-not (Test-CanChange)) { return }
    $todo = @($script:TweakRows | Where-Object { $_.Rec -and -not $_.On -and -not $_.Lock })
    if ($todo.Count -eq 0) { return }
    $rows = @(foreach ($t in $todo) { , @('info', $t.Name, $(if ($t.Down -match '^(none|nothing)\b') { $t.Text } else { 'Downside: ' + $t.Down })) })
    Show-Ask -Title $(if ($todo.Count -eq 1) { 'Switch on 1 tweak?' } else { "Switch on these $($todo.Count) tweaks?" }) -Text 'Your old settings are saved first. Every one of them can be switched off again on its own.' -Rows $rows -Yes 'Switch them on' -No 'Cancel' -Option 'Make a System Restore point first (up to a minute)' -Data $todo -OnYes {
        param($todo, $point)
        $script:TweakSeq++; $todo = @($todo | ForEach-Object { Get-TweakRowNow $_ })
        foreach ($t in $todo) { $t.Busy = $true; $t.Can = $false; $t.Badge = 'Waiting' }
        [void](Start-Work 'Switching on the tweaks' 'param($d) Invoke-TweakSet $d.Items $d.Point' ([pscustomobject]@{ Items = @($todo | ForEach-Object { [pscustomobject]@{ Id = $_.Id; Name = $_.Name } }); Point = $point }) {
            param($r, $todo)
            Complete-TweakSet $r $todo
            $rows = @(foreach ($x in @($r.Failed)) { , @('bad', $x.Name, $x.Error) }) + @(foreach ($x in @($r.Done)) { , @('ok', $x.Name, '') })
            $txt = Get-PointText $r.Point
            $n = @($r.Done | Where-Object { $_ }).Count; $ids = @($r.Done | ForEach-Object { $_.Id })
            if (@($todo | Where-Object { $ids -contains $_.Id -and $_.Apply -ne 'now' }).Count -gt 0) { $txt = ($txt + ' Restart the PC to finish.').Trim() }
            if ($r.Stopped) { $txt = ('Stopped before the end. ' + $txt).Trim() }
            Show-Ask -Title $(if ($n -eq 1) { '1 tweak is on' } else { "$n tweaks are on" }) -Text $txt -Rows $rows
        } 'main' { param($e, $todo) $script:TweakSeq++; foreach ($t in $todo) { Update-TweakRow (Get-TweakRowNow $t) }; Show-Toast $e; Start-TweakLoad } $todo)
    }
}

function Complete-TweakSet($R, $Todo) {
    $script:TweakSeq++
    foreach ($t in @($Todo | ForEach-Object { Get-TweakRowNow $_ })) {
        $x = @(@($R.Done) + @($R.Failed) | Where-Object { $_.Id -eq $t.Id })[0]
        if ($x) { Complete-Tweak $t $x } else { Update-TweakRow $t }
    }
    Update-TweakBar; Update-Home
}

function Get-PointText([string]$Point) {
    switch ($Point) {
        'ok' { return 'A System Restore point was made first.' }
        'recent' { return 'Windows made a restore point in the last 24 hours and allows one a day, so that one counts.' }
        'off' { return 'No restore point was made: System Restore is off on this PC. The old settings are still saved, so each switch can go back.' }
    }
    return ''
}

function Start-TweakUndoAll {
    if (-not (Test-CanChange)) { return }
    $mine = @($script:TweakRows | Where-Object { $_.Mine -or $_.Saved })
    Show-Ask -Title 'Put everything back?' -Text 'Every setting RigCare changed goes back to how it was before.' -Rows (@(foreach ($m in $mine) { , @('info', $m.Name, $(if ($m.Mine) { '' } else { 'You switched it off here. It goes back to how it was before.' })) }) + @(foreach ($n in @($script:TweakAlso)) { , @('info', $n, '') })) -Yes 'Put it all back' -No 'Cancel' -OnYes {
        [void](Start-Work 'Putting the old settings back' '$n = Invoke-Revert; $s = Get-State; if ($n -eq 0) { $s.LastTweaks = ""; Save-State $s }; $n' $null {
            param($left)
            $script:TweakSeq++
            Start-TweakLoad
            Update-UpdateInfo
            if ([int]$left -gt 0) { Show-Toast ('{0} setting(s) could not be put back. Restart the PC and try again.' -f $left) 10 }
            else { Show-Ask -Title 'Everything is back' -Text 'All settings RigCare changed are as they were. Restart the PC so every part of Windows notices.' }
        })
    }
}
