# ------------------------------------------------------- startup and bloatware --

function Start-StartupLoad {
    [void](Start-Work 'Reading startup apps' 'Get-StartupList' $null {
        param($r)
        $rows = @(foreach ($a in @($r | Where-Object { $_ })) {
            $note = [string]$a.Note
            $x = New-UiRow @{ Name = $a.Display; Text = $(if ($a.Desc -and $a.Desc -ne $a.Display) { $a.Desc } else { '' }); On = [bool]$a.On; Cmd = 'start:flip'; App = $a; MoreBtn = 'Collapsed'; MoreVis = 'Collapsed'; MoreText = ''; Letter = $(if ([string]$a.Display -match '[A-Za-z0-9]') { $Matches[0].ToUpper() } else { '?' }) }
            Add-Logo2 $x ([string]$a.Display)
            if ($note -like 'keep*') { $x.Badge = 'Keep this on: ' + ($note -replace '^keep on: ', ''); $x.BadgeKind = 'warn' } elseif ($note) { $x.Badge = $note }
            $x
        })
        # The same apps as on the page now: their lines stay and get the new values. One that is changing right now is left alone.
        $old = @($script:StartRows); $same = ($rows.Count -gt 0 -and $old.Count -eq $rows.Count)
        for ($i = 0; $same -and $i -lt $rows.Count; $i++) { if ($old[$i].Name -cne $rows[$i].Name -or $old[$i].Badge -cne $rows[$i].Badge) { $same = $false } }
        if ($same) {
            for ($i = 0; $i -lt $rows.Count; $i++) { if ($old[$i].Can) { $old[$i].Put(@{ On = $rows[$i].On; Text = $rows[$i].Text; TextVis = $rows[$i].TextVis; App = $rows[$i].App }) } }
            $rows = $old
        }
        $free = @($rows | Where-Object { $_.Badge -notlike 'Keep*' }); $keep = @($rows | Where-Object { $_.Badge -like 'Keep*' })
        $g = @(); if ($free.Count) { $g += New-UiGroup 'Your choice' $free }; if ($keep.Count) { $g += New-UiGroup 'Better left on' $keep }
        if (-not $same) { Set-Rows $UI.StartGroups $g }
        $on = @($rows | Where-Object { $_.On }).Count
        $UI.StartNote.Text = if ($rows.Count -eq 0) { 'No apps start with Windows on this PC.' } else { '{0} of {1} apps start with Windows.' -f $on, $rows.Count }
        $script:StartRows = $rows
    } 'look')
}

function Start-StartupFlip($Row) {
    $want = [bool]$Row.On
    if (-not $script:IsAdmin) { $Row.On = -not $want; [void](Test-CanChange); return }
    $Row.Can = $false
    [void](Start-Work ('Changing ' + $Row.Name) 'param($d) Set-StartupApp $d.App $d.On' ([pscustomobject]@{ App = $Row.App; On = $want }) {
        param($ok, $row)
        $row.Can = $true
        if (-not $ok) { $row.On = -not $row.On; Show-Toast ('Windows did not let RigCare change "{0}".' -f $row.Name); return }
        $UI.StartNote.Text = '{0} of {1} apps start with Windows. This counts from the next start of the PC.' -f @($script:StartRows | Where-Object { $_.On }).Count, $script:StartRows.Count
    } 'main' { param($e, $row) $row.Can = $true; $row.On = -not $row.On; Show-Toast $e } $Row)
}

function Start-BloatLoad {
    [void](Start-Work 'Looking for bloatware' 'Get-BloatState' $null {
        param($r)
        $junk = @(); $own = @()
        foreach ($a in @($r.Apps)) {
            $x = New-UiRow @{ Name = $a.Name; Text = ''; Sel = [bool]$a.Junk; Cmd = 'bloat:pick'; App = $a; Glyph = (Get-Glyph 'bloat' $a.Name) }
            if (-not $x.Glyph) { $x.Letter = ([string]$a.Name).Substring(0, 1).ToUpper(); $x.PicVis = 'Visible' }
            if ($a.Junk) { $junk += $x } else { $own += $x }
        }
        $g = @()
        if ($junk.Count) { $g += New-UiGroup 'Most people never use these' $junk }
        if ($own.Count) { $g += New-UiGroup 'Your choice' $own 'Some people use these, so none are ticked.' }
        Set-Rows $UI.BloatGroups $g
        $script:BloatRows = @($junk) + @($own); $script:BloatHeads = $g
        $UI.BloatNote.Text = if ($script:BloatRows.Count -eq 0) { 'No preinstalled extras found. This PC is clean.' } else { '' }
        $UI.BloatNote.Visibility = Get-Vis $UI.BloatNote.Text
        $back = @(foreach ($p in @($r.Removed)) { New-UiRow @{ Name = $p.Name; Text = ''; Cmd = 'bloat:back'; CmdText = 'Put back'; App = $p; Glyph = (Get-Glyph 'bloat' $p.Name) } })
        Set-Rows $UI.BloatBack @(if ($back.Count) { New-UiGroup 'Removed by RigCare' $back })
        Update-BloatBar
    } 'look')
}

function Update-BloatBar {
    $n = @($script:BloatRows | Where-Object { $_.Sel }).Count
    $UI.BloatGo.Content = if ($n -eq 0) { 'Remove' } elseif ($n -eq 1) { 'Remove 1 app' } else { "Remove $n apps" }
    $UI.BloatGo.IsEnabled = ($n -gt 0)
    Update-AllText $script:BloatHeads
}

function Start-BloatRemove {
    if (-not (Test-CanChange)) { return }
    $sel = @($script:BloatRows | Where-Object { $_.Sel })
    if ($sel.Count -eq 0) { return }
    Show-Ask -Title $(if ($sel.Count -eq 1) { 'Remove 1 app?' } else { "Remove these $($sel.Count) apps?" }) -Text 'They are uninstalled for your account, with the settings and files each app keeps inside itself. You can put them back from this page while Windows still has a copy. Microsoft no longer offers a few old ones in its Store: Paint 3D, 3D Viewer, 3D Builder and Maps.' -Rows @(foreach ($s in $sel) { , @('info', $s.Name, '') }) -Yes 'Remove' -No 'Cancel' -Safe -Data @($sel | ForEach-Object { $_.App }) -OnYes {
        param($apps)
        [void](Start-Work 'Removing apps' 'param($a) $a = @($a); $n = Invoke-BloatRemove $a; [pscustomobject]@{ Done = $n; Apps = @($a | ForEach-Object { [pscustomobject]@{ Name = $_.Name; Ok = [bool]$_.Ok; Tried = ($null -ne $_.Ok) } }) }' $apps {
            param($r)
            $bad = @($r.Apps | Where-Object { -not $_.Ok })
            if ($bad.Count -gt 0) { Show-Ask -Title ('{0} removed, {1} not' -f $r.Done, $bad.Count) -Rows @(foreach ($b in $bad) { , @($(if ($b.Tried) { 'bad' } else { 'info' }), $b.Name, $(if ($b.Tried) { 'Windows would not remove it' } else { 'Not started, because you stopped it.' })) }) }
            else { Show-Toast $(if ($r.Done -eq 1) { '1 app removed.' } else { '{0} apps removed.' -f $r.Done }) }
            Start-BloatLoad
        })
    }
}

function Start-BloatBack($Row) {
    if (-not (Test-CanChange)) { return }
    [void](Start-Work ('Putting back ' + $Row.Name) @'
param($p)
$all = @(Read-Removed)
$mine = @($all | Where-Object { $_.Name -eq $p.Name }); $rest = @($all | Where-Object { $_.Name -ne $p.Name })
$left = @(Invoke-BloatRestore $mine $rest)
($left.Count -eq 0)
'@ $Row.App {
        param($ok, $row)
        if ($ok) { Show-Toast ('{0} is back in the Start menu.' -f $row.Name) }
        else { Show-Ask -Title ('Get {0} from the Microsoft Store' -f $row.Name) -Text 'Windows no longer has a copy of it on this PC. Look for it in the Store and click Get. If it is not there, Microsoft does not offer it any more.' -Yes 'Open the Store' -No 'Close' -Data $row.Name -OnYes { param($n) Open-ForUser ('ms-windows-store://search/?query=' + [uri]::EscapeDataString($n)) } }
        Start-BloatLoad
    } 'main' $null $Row)
}
