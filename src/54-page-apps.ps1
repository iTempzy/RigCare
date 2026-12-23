# ------------------------------------------------------------------ apps page --

$script:AppCat = 'Popular'
$script:AppRowById = @{}
$script:AppPage = $false
$script:AppAgain = $false
$script:OtherNote = 'RigCare runs with another account than the one that is signed in. Some apps install only for that other account.'

function Start-AppLoad {
    # It is reading already: read once more after that, because something changed since
    if (Test-Working 'apps') { $script:AppAgain = $true; return }
    $script:AppAgain = $false
    [void](Start-Work 'Asking winget' 'Get-AppState' $null { param($r) Complete-AppLoad $r } 'apps' {
        param($e)
        Complete-AppLoad ([pscustomobject]@{ Winget = $true; Ok = $false; Installed = @{}; Updates = @() })
    })
}

function Complete-AppLoad($State) {
    $script:AppState = $State
    foreach ($r in @($script:AppRowById.Values)) { Update-AppRow $r }
    if ($script:AppPage) { Show-AppList }
    Update-Home
    if ($script:AppAgain) { Start-AppLoad }
}

function New-AppRow($A) {
    $m = [regex]::Match([string]$A.Name, '[A-Za-z0-9]')
    $r = New-UiRow @{ Id = $A.Id; Name = $A.Name; Text = $A.Desc; Url = $A.Url; Cat = $A.Cat; Letter = $(if ($m.Success) { $m.Value.ToUpper() } else { '?' })
                      Top = [bool]$A.Top; NoAdmin = [bool]$A.NoAdmin; Paid = [string]$A.Paid; Cell = $(if ($null -ne $A.Cell) { [int]$A.Cell } else { -1 }); Busy = $false; Have = $false; New = ''; RemoveVis = 'Collapsed'; WebVis = (Get-Vis $A.Url) }
    # What the search looks in
    $r['Find'] = $A.Name, $A.Desc, $A.Id, $A.Cat -join "`n"
    return $r
}

# The update of an app, or nothing. The list is put in a table once, not searched for every app.
$script:UpdList = $null
$script:UpdById = @{}
function Get-AppUpdate([string]$Id) {
    if (-not [object]::ReferenceEquals($script:UpdList, $script:AppState.Updates)) {
        $script:UpdList = $script:AppState.Updates; $script:UpdById = @{}
        foreach ($u in $script:UpdList) { if ($u -and -not $script:UpdById.ContainsKey([string]$u.Id)) { $script:UpdById[[string]$u.Id] = $u } }
    }
    return $script:UpdById[$Id]
}

function Update-AppRow($R) {
    # An app that is waiting or being installed keeps saying so until it is finished
    if (-not $script:AppState -or $R['Busy']) { return }
    $id = [string]$R['Id']; $u = Get-AppUpdate $id
    $have = $script:AppState.Installed.ContainsKey($id)
    # Uninstall: not for the files other programs need, parts of Windows, and apps RigCare does not know
    $v = @{ Have = $have; New = ''; RemoveVis = (Get-Vis ($have -and $R['Cat'] -and $R['Cat'] -ne 'Files games need' -and $id -ne 'Microsoft.Edge')) }
    if ($u) { $v.New = $u.New; $v.Badge = 'Update: ' + $u.Now + ' to ' + $u.New; $v.BadgeKind = 'warn'; $v.Cmd = 'app:one'; $v.CmdText = 'Update'; $v.CmdVis = 'Visible' }
    elseif ($have) { $v.Badge = 'Installed'; $v.BadgeKind = 'good'; $v.CmdText = ''; $v.CmdVis = 'Collapsed'; $v.Sel = $false }
    else { $v.Badge = $R['Paid']; $v.BadgeKind = ''; $v.Cmd = 'app:one'; $v.CmdText = 'Install'; $v.CmdVis = 'Visible' }
    $R.Put($v)
}

# The logos are all in one picture. The Apps page cuts them out of it, and so does every
# other list that names a known app: Chrome cache, Discord in the startup list.
$script:LogoSheet = $null
$script:ThemePicked = ''
$script:LogoAsked = $false
$script:LogoRows = New-Object System.Collections.Generic.List[object]
$script:LogoNames = @(@('^Chrome\b', 'Google.Chrome'), @('^Edge\b', 'Microsoft.Edge'), @('^Opera GX\b', 'Opera.OperaGX'), @('^Steam\b', 'Valve.Steam'), @('^Epic Games\b|^EpicGames', 'EpicGames.EpicGamesLauncher'), @('^Minecraft\b', 'Mojang.MinecraftLauncher'), @('\bVS Code\b', 'Microsoft.VisualStudioCode'), @('^Discord\b', 'Discord.Discord'))

function Get-Catalog {
    if (-not $script:Catalog) { $script:Catalog = @(Get-AppCatalog) }
    return $script:Catalog
}

# Where the logo of a named app is in the picture, or -1
function Get-LogoCell([string]$Name) {
    $id = ''
    foreach ($x in $script:LogoNames) { if ($Name -match $x[0]) { $id = $x[1]; break } }
    $best = $null
    foreach ($a in Get-Catalog) {
        if ($id) { if ($a.Id -eq $id) { return [int]$a.Cell }; continue }
        $n = [string]$a.Name
        if ($n.Length -lt 4 -or $a.Cat -eq 'Files games need' -or ($best -and $n.Length -le $best.Name.Length) -or $Name.IndexOf($n, [StringComparison]::Ordinal) -lt 0) { continue }
        if ($Name -cmatch ('(?<![A-Za-z0-9])' + [regex]::Escape($n) + '(?![A-Za-z0-9])')) { $best = $a }
    }
    if ($best) { return [int]$best.Cell }
    return -1
}

# Gives a line the logo of its app, now or when the picture is there
function Add-Logo2($Row, [string]$Name) {
    $c = Get-LogoCell $Name
    if ($c -lt 0) { return }
    $Row.Cell = $c
    if ($script:LogoSheet) { Set-RowLogo $Row } else { $script:LogoRows.Add($Row) }
}

function Set-RowLogo($Row) {
    $i = $script:LogoSheet
    if (-not $i -or $null -eq $Row.Cell -or $Row.Cell -lt 0) { return }
    $x = ($Row.Cell % 14) * 64; $y = [math]::Floor($Row.Cell / 14) * 64
    if ($x + 64 -gt $i.PixelWidth -or $y + 64 -gt $i.PixelHeight) { return }
    $c = [Windows.Media.Imaging.CroppedBitmap]::new($i, [Windows.Int32Rect]::new($x, $y, 64, 64))
    $c.Freeze(); $Row.Put(@{ Icon = $c; LetterVis = 'Collapsed'; PicVis = 'Visible' })
}

function Show-AppIcons($Bytes) {
    if (-not $Bytes) { return }
    try {
        $m = New-Object IO.MemoryStream (, [byte[]]$Bytes)
        $i = New-Object Windows.Media.Imaging.BitmapImage
        $i.BeginInit(); $i.CacheOption = 'OnLoad'; $i.StreamSource = $m; $i.EndInit(); $i.Freeze()
        $script:LogoSheet = $i
        foreach ($r in $script:AppRows) { Set-RowLogo $r }
        foreach ($r in $script:LogoRows) { Set-RowLogo $r }
        $script:LogoRows.Clear()
    } catch {}
}

function Start-LogoLoad {
    if ($script:LogoAsked) { return }
    $script:LogoAsked = $true
    [void](Start-Work 'Getting the app logos' 'param($d) , (Get-AppIcons $d $false)' $script:SelfPath {
        param($b)
        if ($b) { Show-AppIcons $b; return }
        # Not on this PC yet: the download has a lane of its own, so nothing waits for a slow connection.
        # No internet right now: the next page with logos tries again.
        [void](Start-Work 'Getting the app logos' 'param($d) , (Get-AppIcons $d)' $script:SelfPath { param($b) if ($b) { Show-AppIcons $b } else { $script:LogoAsked = $false } } 'icons' { $script:LogoAsked = $false })
    } 'look' { $script:LogoAsked = $false })
}

function Open-AppsPage {
    if ($script:AppPage) { return }
    $script:AppPage = $true
    $script:AppRows = @(foreach ($a in Get-Catalog) { New-AppRow $a })
    $script:AppByName = @($script:AppRows | Sort-Object { $_.Name })
    if ($script:LogoSheet) { foreach ($r in $script:AppRows) { Set-RowLogo $r } }
    foreach ($r in $script:AppRows) { $script:AppRowById[$r.Id] = $r; Update-AppRow $r }
    foreach ($c in @('Popular') + @($script:AppCats) + @('On this PC', 'Updates')) { [void]$UI.AppCats.Children.Add((New-Chip $c ('apps:cat:' + $c) 'appcat' ($c -eq $script:AppCat))) }
    foreach ($s in $script:AppSets) {
        $b = New-Object Windows.Controls.Button
        $b.Style = $script:Win.FindResource('Quiet'); $b.Content = $s.Name; $b.Tag = 'apps:set:' + $s.Name; $b.ToolTip = $s.Text
        [void]$UI.AppSets.Children.Add($b)
    }
    foreach ($s in @(@('Save my list', 'apps:save', 'Saves the ticked apps in a small file, to load on another PC.'), @('Load a list', 'apps:load', 'Ticks the apps from a saved file.'))) {
        $b = New-Object Windows.Controls.Button
        $b.Style = $script:Win.FindResource('Quiet'); $b.Content = $s[0]; $b.Tag = $s[1]; $b.ToolTip = $s[2]
        [void]$UI.AppLists.Children.Add($b)
    }
    Show-AppList
}

$script:AppShown = @()    # every app on the page now, a heading's name in front of its apps
$script:AppHeads = @()    # the headings on the page now
$script:AppPer = 0        # so many cards in a line

# Puts groups of apps (name, apps) on the page, line by line: only the lines on the screen are drawn
function Show-AppGroups($Groups, [bool]$Top) {
    $n = [int]$script:Win.Resources['nApps']; $want = New-Object System.Collections.Generic.List[object]
    foreach ($g in $Groups) { if ($g[0]) { $want.Add([string]::Intern($g[0])) }; foreach ($r in $g[1]) { $want.Add($r.PSObject.BaseObject) } }
    # The same as before: the lines and the place in the list stay as they are
    if ($script:AppPer -eq $n -and (Test-SameRows $script:AppShown $want)) { if ($Top) { $UI.AppScroll.ScrollToTop() }; return }
    $script:AppPer = $n; $script:AppShown = $want.ToArray()
    $lines = New-Object System.Collections.Generic.List[object]
    $script:AppHeads = @(foreach ($g in $Groups) {
        $all = [object[]]@(foreach ($r in $g[1]) { $r.PSObject.BaseObject }); $head = $null
        if ($g[0]) { $head = New-UiRow @{ Name = $g[0]; NameVis = 'Visible'; Glyph = (Get-Glyph 'group' $g[0]); All = $all; AllText = ''; AllVis = 'Collapsed' }; $head }
        for ($i = 0; $i -lt $all.Count; $i += $n) {
            $end = [math]::Min($i + $n, $all.Count)
            $x = if ($i -eq 0 -and $head) { $head } else { @{ NameVis = 'Collapsed' } }
            $x['Rows'] = [object[]]$all[$i..($end - 1)]
            $x['Gap'] = if ($end -eq $all.Count) { '0,0,0,14' } else { '0' }
            $lines.Add($x.PSObject.BaseObject)
        }
    })
    if ($Top) { Reset-Long $UI.AppGroups }
    $UI.AppGroups.ItemsSource = $lines.ToArray()
}

function Show-AppList([switch]$Top) {
    # Cut at every kind of space: text from a document can have one that only looks like a normal one
    $words = $UI.AppSearch.Text.Split([char[]]$null, [StringSplitOptions]::RemoveEmptyEntries)
    $note = ''; $groups = New-Object System.Collections.Generic.List[object]
    $add = { param([string]$Name, $Rows) if (@($Rows).Count) { $groups.Add(@($Name, @($Rows))) } }
    if ($words.Count) {
        # Every word is somewhere in the app's texts. The ones with all words in the name come first.
        $first = New-Object System.Collections.Generic.List[object]; $rest = New-Object System.Collections.Generic.List[object]
        foreach ($r in $script:AppRows) {
            $find = [string]$r['Find']; $name = [string]$r['Name']; $hit = $true; $inName = $true
            foreach ($w in $words) {
                if ($find.IndexOf($w, [StringComparison]::OrdinalIgnoreCase) -lt 0) { $hit = $false; break }
                if ($name.IndexOf($w, [StringComparison]::OrdinalIgnoreCase) -lt 0) { $inName = $false }
            }
            if ($hit) { if ($inName) { $first.Add($r) } else { $rest.Add($r) } }
        }
        $first.AddRange($rest)
        if ($first.Count) { & $add '' $first.ToArray() } else { $note = 'No app on the list matches "' + $UI.AppSearch.Text.Trim() + '". Try a shorter word.' }
    } elseif ($script:AppCat -eq 'Popular') {
        foreach ($c in $script:AppCats) { & $add $c @(foreach ($r in $script:AppByName) { if ($r['Top'] -and $r['Cat'] -eq $c) { $r } }) }
    } elseif ($script:AppCat -eq 'Updates' -or $script:AppCat -eq 'On this PC') {
        if (-not $script:AppState) { $note = 'Asking winget what is on this PC. This takes about 10 seconds.' }
        elseif (-not $script:AppState.Winget) { $note = 'winget, the app installer built into Windows, is missing on this PC. Open Repair and choose "Fix winget".' }
        elseif (-not $script:AppState.Ok) { $note = 'winget did not answer, so it is not known what is on this PC. Check your internet and open RigCare again. If it stays like this, open Repair and choose "Fix winget".' }
        elseif ($script:AppCat -eq 'Updates') {
            $l = @(foreach ($u in $script:AppState.Updates) { Get-AnyAppRow $u.Id $u.Name })
            if ($l.Count) { & $add '' $l; $note = 'These apps have a newer version. Click the ones to update, or select them all. Close an app before you update it.' }
            else { $note = 'Every app winget knows about is up to date.' }
        } else {
            $l = @(foreach ($r in $script:AppByName) { if ($r['Have']) { $r } })
            if ($l.Count) { & $add '' $l } else { $note = 'None of the apps on this list are on this PC yet.' }
        }
    } else { & $add '' @(foreach ($r in $script:AppByName) { if ($r['Cat'] -eq $script:AppCat) { $r } }) }
    if ($script:AppState -and -not $script:AppState.Winget -and -not $note) { $note = 'winget, the app installer built into Windows, is missing on this PC. Open Repair and choose "Fix winget" before you install apps.' }
    if ($script:Shared.U.Other) { $note = ($note + ' ' + $script:OtherNote).Trim() }
    $UI.AppNote.Text = $note; $UI.AppNote.Visibility = Get-Vis $note
    Show-AppGroups $groups ([bool]$Top)
    foreach ($c in $UI.AppCats.Children) { if ($c.Tag -eq 'apps:cat:Updates') { $n = if ($script:AppState) { @($script:AppState.Updates).Count } else { 0 }; $c.Content = if ($n) { "Updates ($n)" } else { 'Updates' } } }
    Update-AppBar
}

# The row of an app: from the list, or made for one that is only on this PC
function Get-AnyAppRow([string]$Id, [string]$Name) {
    if (-not $script:AppRowById.ContainsKey($Id)) {
        $r = New-AppRow ([pscustomobject]@{ Id = $Id; Name = $Name; Desc = $Id; Url = ''; Cat = ''; Top = $false; NoAdmin = $false; Paid = '' })
        $script:AppRowById[$Id] = $r
        Update-AppRow $r
    }
    return $script:AppRowById[$Id]
}

function Get-PickedApps { return @(@(foreach ($r in $script:AppRowById.Values) { if ($r['Sel'] -and -not $r['Busy']) { $r } }) | Sort-Object { $_.Name }) }

function Update-AppBar {
    $p = @(Get-PickedApps)
    $up = @($p | Where-Object { $_.New }).Count
    $word = if ($up -eq $p.Count -and $up -gt 0) { 'Update' } elseif ($up -gt 0) { 'Install and update' } else { 'Install' }
    $UI.AppsGo.Content = if ($p.Count -eq 0) { 'Install' } elseif ($p.Count -eq 1) { "$word 1 app" } else { "$word $($p.Count) apps" }
    $UI.AppsGo.IsEnabled = ($p.Count -gt 0)
    $UI.AppsClear.Visibility = Get-Vis ($p.Count -gt 0)
    # With headings, each one has its own button
    Update-AllText $script:AppHeads
    $t = if (@($script:AppHeads).Count) { '' } else { Get-AllText $script:AppShown }
    $UI.AppAll.Visibility = Get-Vis $t
    if ($t -eq 'Select all') { $t += ' ' + @(Get-CanPick $script:AppShown).Count }
    if ($UI.AppAll.Content -ne $t) { $UI.AppAll.Content = $t }
}

function Start-AppInstall($Rows) {
    $rows = @($Rows)
    if ($rows.Count -eq 0) { return }
    if ($script:AppState -and -not $script:AppState.Winget) { Show-Toast 'winget is missing on this PC. Open Repair and choose "Fix winget" first.'; return }
    $list = @(foreach ($r in $rows) { , @('info', $r.Name, $(if ($r.New) { 'Update to ' + $r.New } elseif ($r.Paid) { $r.Paid } else { '' })) })
    if ($script:Shared.U.Other) { $list += , @('warn', $script:OtherNote, 'To install for the account that is signed in, use Settings > Apps or the app''s website.') }
    $t = if ($rows.Count -eq 1) { 'Install {0}?' -f $rows[0].Name } else { 'Install these {0} apps?' -f $rows.Count }
    if (@($rows | Where-Object { -not $_.New }).Count -eq 0) { $t = $t.Replace('Install', 'Update') }
    Show-Ask -Title $t -Text 'winget downloads each one from its maker or the maker''s download mirror, checks the file and installs it without extra windows. Going on accepts the license terms of these apps.' -Rows $list -Yes $t.Split(' ')[0] -No 'Cancel' -Data $rows -OnYes {
        param($rows)
        $data = @($rows | ForEach-Object { [pscustomobject]@{ Id = $_.Id; Name = $_.Name; NoAdmin = $_.NoAdmin; What = $(if ($_.New) { 'upgrade' } else { 'install' }) } })
        foreach ($r in @($rows)) { $r.Put(@{ Busy = $true; Badge = 'Waiting'; BadgeKind = ''; CmdVis = 'Collapsed'; RemoveVis = 'Collapsed'; Sel = $false }) }
        Update-AppBar
        [void](Start-Work 'Installing apps' @'
param($apps)
$out = @()
$out += Invoke-AppJob 'install' @($apps | Where-Object { $_.What -eq 'install' })
$out += Invoke-AppJob 'upgrade' @($apps | Where-Object { $_.What -eq 'upgrade' })
$out
'@ $data { param($r, $tag) Complete-AppJob $r $tag $(if (@($tag | Where-Object { -not $_.New }).Count -eq 0) { 'updated' } else { 'installed' }) } 'main' { param($e, $tag) Stop-AppJob $e $tag } $rows)
    }
}

function Start-AppRemove($Row) {
    if (-not (Test-CanChange)) { return }
    $more = @(switch ($Row.Id) {
        'Valve.Steam' { , @('warn', 'Every game installed in the Steam folder is deleted too', 'To keep them, move the folder "steamapps" out of the Steam folder first.') }
        'Docker.DockerDesktop' { , @('warn', 'All containers, images and volumes on this PC are deleted', '') }
    })
    Show-Ask -Safe -Title ('Uninstall {0}?' -f $Row.Name) -Text 'The app is removed with its own uninstaller. Some apps also delete their own data and settings.' -Rows $more -Yes 'Uninstall' -No 'Cancel' -Data $Row -OnYes {
        param($row)
        $row.Put(@{ Busy = $true; Badge = 'Waiting'; BadgeKind = ''; CmdVis = 'Collapsed'; RemoveVis = 'Collapsed'; Sel = $false }); Update-AppBar
        [void](Start-Work ('Removing ' + $row.Name) 'param($a) Invoke-AppJob "uninstall" @($a)' ([pscustomobject]@{ Id = $row.Id; Name = $row.Name; NoAdmin = $false }) { param($r, $tag) Complete-AppJob $r $tag 'removed' } 'main' { param($e, $tag) Stop-AppJob $e $tag } @($row))
    }
}

function Stop-AppJob([string]$Why, $Rows) {
    foreach ($r in @($Rows)) { $r.Busy = $false; Update-AppRow $r }
    Show-Ask -Title 'That did not finish' -Text (Get-Sentence $Why)
    Start-AppLoad
}

function Complete-AppJob($Results, $Rows, [string]$Word) {
    $res = @($Results | Where-Object { $_ })
    $rest = @()
    foreach ($r in @($Rows)) {
        $r.Busy = $false
        $x = @($res | Where-Object { $_.Id -eq $r.Id })[0]
        if ($x -and $x.Ok -and $script:AppState) {
            if ($Word -eq 'removed') { [void]$script:AppState.Installed.Remove($r.Id) } else { $script:AppState.Installed[$r.Id] = $true }
            $script:AppState.Updates = @($script:AppState.Updates | Where-Object { $_.Id -ne $r.Id })
        }
        Update-AppRow $r
        # Stop was pressed before its turn came: it is ticked again, for the next try
        if (-not $x) { $rest += $r; if ($Word -ne 'removed') { $r.Sel = $true } }
    }
    $bad = @($res | Where-Object { -not $_.Ok }); $good = @($res | Where-Object { $_.Ok }); $all = $res.Count + $rest.Count
    $restart = @($good | Where-Object { $_.Restart })
    if ($all -gt 1 -or $bad.Count -gt 0 -or $rest.Count -gt 0 -or $restart.Count -gt 0) {
        # Not named $rows: that is the parameter
        $lines = @(@($bad) + @($good) | ForEach-Object { , @($(if ($_.Ok) { 'ok' } else { 'bad' }), $_.Name, $(if ($_.Ok -and $_.Text -eq 'done') { '' } else { Get-Sentence $_.Text })) })
        foreach ($r in $rest) { $lines += , @('info', $r.Name, 'Not started.') }
        $t = if ($good.Count -eq 0) { 'Not {0}' -f $Word } elseif ($all -eq 1) { '{0} is {1}' -f $good[0].Name, $Word } elseif ($good.Count -eq $all) { 'All {0} {1}' -f $all, $Word } else { '{0} of {1} {2}' -f $good.Count, $all, $Word }
        if ($restart.Count -gt 0) { Show-Ask -Title $t -Text 'Restart the PC to finish.' -Rows $lines -Yes 'Restart now' -No 'Later' -Safe -OnYes { Start-RestartSoon } }
        else {
            # When winget cannot do it, the maker's own page can
            $page = $null
            if ($Word -ne 'removed') { foreach ($b in $bad) { $p = @($Rows | Where-Object { $_.Id -eq $b.Id -and $_.Url -like 'https://*' })[0]; if ($p) { $page = $p; break } } }
            Show-Ask -Title $t -Rows $lines -Alt $(if ($page) { 'Open the website of ' + $page.Name } else { '' }) -Data $page -OnAlt { param($p) Open-Page $p.Url }
        }
    } elseif ($good.Count -eq 1) { Show-Toast ('{0} is {1}.' -f $good[0].Name, $Word) }
    if ($script:AppPage) { Update-AppBar }
    Start-AppLoad
}

# Opens a page or a Settings page. When RigCare runs with another account, that
# account's browser can stay hidden: then the address is shown too.
function Open-Page([string]$Target) {
    Open-ForUser $Target
    if ($script:Shared.U.Other -and $Target -like 'http*') { Show-Toast ('If nothing opens, go to ' + $Target) 20 }
}

function Save-AppList {
    $ids = @(Get-PickedApps | ForEach-Object { $_.Id })
    if ($ids.Count -eq 0) { $ids = @($script:AppRows | Where-Object { $_.Have } | ForEach-Object { $_.Id }) }
    if ($ids.Count -eq 0) { Show-Toast 'Tick some apps first, then save the list.'; return }
    $d = New-Object Microsoft.Win32.SaveFileDialog
    $d.Filter = 'RigCare app list (*.json)|*.json'; $d.FileName = 'RigCare-apps.json'; $d.InitialDirectory = $script:Shared.U.Desktop
    if (-not $d.ShowDialog($script:Win)) { return }
    try { [IO.File]::WriteAllText($d.FileName, (ConvertTo-Json ([pscustomobject]@{ RigCareApps = $ids }))); Show-Toast ('Saved {0}. On another PC, choose "Load a list".' -f $(if ($ids.Count -eq 1) { '1 app' } else { "$($ids.Count) apps" })) }
    catch { Show-Toast ('The list was not saved: ' + $_.Exception.Message) }
}

function Open-AppList {
    $d = New-Object Microsoft.Win32.OpenFileDialog
    $d.Filter = 'RigCare app list (*.json)|*.json'; $d.InitialDirectory = $script:Shared.U.Desktop
    if (-not $d.ShowDialog($script:Win)) { return }
    $n = Select-AppList $d.FileName
    if (-not $n) { Show-Toast 'That file is not a RigCare app list.'; return }
    $t = if ($n.New -eq 1) { 'Ticked 1 app that is not on this PC yet.' } elseif ($n.New -gt 1) { 'Ticked {0} apps that are not on this PC yet.' -f $n.New } elseif ($n.Unknown -eq 0) { 'All apps on that list are already on this PC.' } else { '' }
    if ($n.Unknown -gt 0) { $t = ($t + ' ' + $(if ($n.Unknown -eq 1) { '1 app on that list is not known to this version of RigCare.' } else { '{0} apps on that list are not known to this version of RigCare.' -f $n.Unknown })).Trim() }
    Show-Toast $t 10
}

# Only ids that are on RigCare's own list are taken from a file
function Select-AppList([string]$Path) {
    try { $j = [IO.File]::ReadAllText($Path) | ConvertFrom-Json -ErrorAction Stop } catch { return $null }
    if ($null -eq $j.RigCareApps) { return $null }
    $n = [pscustomobject]@{ New = 0; Unknown = 0 }
    foreach ($id in @($j.RigCareApps)) {
        $r = @($script:AppRows | Where-Object { $_.Id -eq [string]$id })[0]
        if (-not $r) { $n.Unknown++ } elseif (-not $r.Have -and -not $r.Busy) { $r.Sel = $true; $n.New++ }
    }
    Update-AppBar
    return $n
}
