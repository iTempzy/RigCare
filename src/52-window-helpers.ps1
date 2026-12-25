# -------------------------------------------------------------- small helpers --

# One line of a list: a table of values that tells the window when one of them
# changes, so the line on the screen changes too
$script:RowClass = @'
class RigRow : System.Collections.Hashtable, System.ComponentModel.INotifyPropertyChanged {
    hidden [System.ComponentModel.PropertyChangedEventHandler] $Seen
    RigRow([System.Collections.IDictionary]$All) : base($All, [System.Collections.IEqualityComparer][StringComparer]::OrdinalIgnoreCase) { }
    [void] add_PropertyChanged([System.ComponentModel.PropertyChangedEventHandler]$h) { $this.Seen = [Delegate]::Combine($this.Seen, $h) }
    [void] remove_PropertyChanged([System.ComponentModel.PropertyChangedEventHandler]$h) { $this.Seen = [Delegate]::Remove($this.Seen, $h) }
    [void] set_Item([object]$k, [object]$v) {
        ([System.Collections.Hashtable]$this).set_Item($k, $v)
        if ($this.Seen) { $this.Seen.Invoke($this, [System.ComponentModel.PropertyChangedEventArgs]::new('Item[]')) }
    }
    # Several values in one go: the screen is told only once
    [void] Put([System.Collections.IDictionary]$All) {
        foreach ($k in $All.Keys) { ([System.Collections.Hashtable]$this).set_Item($k, $All[$k]) }
        if ($this.Seen) { $this.Seen.Invoke($this, [System.ComponentModel.PropertyChangedEventArgs]::new('Item[]')) }
    }
}
[RigRow]
'@
$script:RowType = $null

# What every line has. Its picture is a logo (Icon), or an icon (Glyph), or a letter.
$script:RowStart = @{ Name = ''; Text = ''; Badge = ''; BadgeKind = ''; Cmd = ''; CmdText = ''; Cmd2 = ''; Cmd2Text = ''; Kind = ''; Size = ''
                      Can = $true; Last = $false; On = $false; Sel = $false; Glyph = ''; Letter = ''; Icon = $null; LetterVis = 'Visible' }

function New-UiRow([hashtable]$Values) {
    if (-not $script:RowType) { $script:RowType = & ([ScriptBlock]::Create($script:RowClass)) }
    # Everything goes into a plain table first: that is many times faster than one value after the other
    $r = $script:RowStart.Clone()
    foreach ($k in $Values.Keys) { $r[$k] = $Values[$k] }
    $r['PicVis'] = if ($r['Glyph'] -or $r['Letter'] -or $r['Icon']) { 'Visible' } else { 'Collapsed' }
    foreach ($k in 'Cmd', 'Cmd2') { $r[$k + 'Vis'] = if ($r[$k + 'Text']) { 'Visible' } else { 'Collapsed' } }
    $r['TextVis'] = if ($r['Text']) { 'Visible' } else { 'Collapsed' }
    return $script:RowType::new($r)
}

# The list a window control shows: the plain rows, and the last one knows it is the last
function Get-RowArray($Rows) {
    $list = New-Object System.Collections.Generic.List[object]
    foreach ($r in @($Rows)) { if ($null -ne $r) { $list.Add($r.PSObject.BaseObject) } }
    for ($i = 0; $i -lt $list.Count; $i++) { if ($list[$i] -is $script:RowType) { $z = ($i -eq $list.Count - 1); if ($list[$i]['Last'] -ne $z) { $list[$i]['Last'] = $z } } }
    return , $list.ToArray()
}

# Search: every word that was typed is in one of the texts
function Test-Match([string[]]$Texts, [string]$Words) {
    foreach ($word in $Words.Split([char[]]' ', [StringSplitOptions]::RemoveEmptyEntries)) {
        $hit = $false
        foreach ($t in $Texts) { if ($t -and $t.IndexOf($word, [StringComparison]::OrdinalIgnoreCase) -ge 0) { $hit = $true; break } }
        if (-not $hit) { return $false }
    }
    return $true
}

function Get-Vis($Show) { if ($Show) { return 'Visible' } else { return 'Collapsed' } }

function New-UiGroup([string]$Name, $Rows, [string]$Text = '') {
    $l = Get-RowArray $Rows
    return (New-UiRow @{ Name = $Name; Text = $Text; NameVis = (Get-Vis $Name); Rows = $l; All = $l; Glyph = (Get-Glyph 'group' $Name); AllText = ''; AllVis = 'Collapsed'; Edge = '0,1,0,0'; Gap = '0,0,0,30' })
}

# The icons of the lists: the first line that fits the name decides. All of them are in
# the icon font of Windows 11 and in the one of Windows 10.
$script:Glyphs = @{
    group = @(@('^Games and speed|^Game launchers', 0xE7FC), @('^Ads', 0xE789), @('^Privacy', 0xE72E), @('^Search', 0xE721), @('^AI( apps)?$', 0xE99A), @('^Taskbar', 0xE90E), @('^File Explorer', 0xEC50), @('^Look and feel|^Creative|^Colors', 0xE790), @('^Animations', 0xE714), @('^Windows and power', 0xE945),
              @('^Browsers$', 0xE774), @('^Browsers, ', 0xE71D), @('^Gaming tools', 0xEC4A), @('^Chat', 0xE8F2), @('^Music', 0xE8D6), @('^Office', 0xE8A5), @('^Utilities', 0xEC7A), @('^PC check', 0xE9D9), @('^Security|safe$|^Better left', 0xEA18), @('^Coding', 0xE943), @('^Files games', 0xE7B8),
              @('^Desktop and Windows|^Windows$', 0xE7F4), @('^Internet', 0xE774), @('^Check the hardware', 0xE950), @('^Windows updates', 0xE895), @('^Extra Windows', 0xEA86), @('^Your choice', 0xE9D5), @('^Most people', 0xE74D), @('^Removed', 0xE7A7), @('^This app', 0xE946), @('^Tips', 0xE82F))
    clean = @(@('^Temp files', 0xE8B7), @('^Installer temp|update files|installer files|^Roblox', 0xE896), @('^Windows Update|^Delivery|^Old update|^Deep', 0xE895), @('^Crash', 0xEBE8), @('shader', 0xF211), @('^Recycle', 0xE74D), @('replays', 0xE714), @('Discord', 0xE8F2), @('Steam|Epic|Minecraft|Medal|Overwolf', 0xE7FC), @('VS Code', 0xE943), @('cache', 0xE774), @('.', 0xE8B7))
    bloat = @(@('News', 0xE8A1), @('Weather', 0xE706), @('^Tips', 0xE82F), @('Solitaire|Candy|Bubble|March|Royal|Hidden|Farm|Slots', 0xE7FC), @('People|Family|Facebook|Instagram|Twitter|LinkedIn', 0xE716), @('Feedback', 0xED15), @('^Maps', 0xE707), @('Movies|Clipchamp|Netflix|Disney|Prime|Hulu|TikTok', 0xE8B2), @('Office', 0xE8A5), @('Automate', 0xE8EE), @('Cortana|Copilot', 0xE99A), @('Dev Home', 0xE943),
              @('Mail|Outlook', 0xE715), @('Skype', 0xE717), @('Teams|Messaging', 0xE8F2), @('Paint|Picsart', 0xE790), @('3D|Reality', 0xF158), @('Mobile|Phone', 0xE8EA), @('Bing', 0xE721), @('Help|Assist', 0xE9CE), @('To Do', 0xE9D5), @('Duolingo', 0xE7BE), @('Pay$', 0xE8EC))
    id    = @(@('^explorer$', 0xE90E), @('^icons$', 0xE8B9), @('^start$', 0xE721), @('^clock$', 0xE823), @('^printer$', 0xE749), @('^store$', 0xE719), @('^update$', 0xE895), @('^network$', 0xE839), @('^winget$', 0xE896), @('^disk$', 0xEDA2), @('^memory$', 0xE964), @('^recovery$', 0xE777), @('^bios$', 0xE950),
              @('^default$', 0xE895), @('^security$|^quad9$', 0xEA18), @('^pause7$', 0xE769), @('^pause35$', 0xE787), @('^sandbox$', 0xF158), @('^wsl$', 0xE756), @('^hyperv$', 0xE977), @('^vmp$', 0xE8EA), @('^net35$', 0xE943), @('^directplay$', 0xE7FC),
              @('^auto$', 0xE968), @('^cloudflare$', 0xE753), @('^google$', 0xE774), @('^old$', 0xE81C), @('^light$', 0xE706), @('^dark$', 0xE708), @('^windows$', 0xE770))
    panel = @(@('^Control Panel', 0xE9F5), @('^Programs', 0xE71D), @('^Network', 0xE839), @('^Power', 0xE945), @('^Sound', 0xE767), @('^Mouse', 0xE962), @('^Date', 0xE823), @('^Region', 0xE774), @('^Advanced', 0xE9E9), @('^System Restore', 0xE777), @('^Device', 0xF211), @('^Disk', 0xEDA2), @('^Services', 0xE835), @('^Task Sch', 0xE787), @('^Event', 0xE8A5), @('^Reliability', 0xE95E),
              @('^Resource', 0xE9D9), @('^System info', 0xE946), @('^DirectX', 0xE7FC), @('^Indexing', 0xE721), @('^Taskbar', 0xE90E), @('^Active', 0xE823), @('^Storage', 0xEDA2), @('^All', 0xE8FD))
}
function Get-Glyph([string]$Kind, [string]$Name) {
    if ($Name) { foreach ($x in $script:Glyphs[$Kind]) { if ($Name -match $x[0]) { return [string][char]$x[1] } } }
    return ''
}

function Set-Rows($Control, $Rows, [switch]$Top) {
    $l = Get-RowArray $Rows
    if ($Control.Tag -eq 'long') { $l = Get-Pieces $l }
    if ($Top) { Reset-Long $Control }
    # Not from an "if" in one go: a list with one line would come out as that line
    $Control.ItemsSource = $l
}

# To the top first and only then other lines: a long list that gets them while it stands
# further down can stay somewhere in the middle
function Reset-Long($Control) {
    [void]$Control.ApplyTemplate()
    $s = $Control.Template.FindName('Scroll', $Control)
    if ($s -and $s.VerticalOffset -ne 0) { $s.ScrollToTop(); $Control.UpdateLayout() }
}

# The same lines in the same order as on the screen?
function Test-SameRows($A, $B) {
    if ($null -eq $A -or $null -eq $B -or $A.Count -ne $B.Count) { return $false }
    for ($i = 0; $i -lt $A.Count; $i++) { if (-not [object]::ReferenceEquals($A[$i], $B[$i])) { return $false } }
    return $true
}

# A long list is drawn piece by piece, only what is on the screen. So its groups are cut into
# pieces of four lines, which together look like one list.
function Get-Pieces($Groups) {
    $out = New-Object System.Collections.Generic.List[object]
    foreach ($g in $Groups) {
        $all = $g['All']; $n = $all.Count
        for ($i = 0; $i -lt $n; $i += 4) {
            $end = [math]::Min($i + 4, $n); $first = ($i -eq 0); $last = ($end -eq $n)
            $x = if ($first) { $g } else { @{ NameVis = 'Collapsed' } }
            $x['Rows'] = [object[]]$all[$i..($end - 1)]
            $x['Edge'] = '0,{0},0,0' -f [int]$first
            $x['Gap'] = '0,0,12,{0}' -f $(if ($last) { 30 } else { 0 })
            $out.Add($x.PSObject.BaseObject)
        }
    }
    return , $out.ToArray()
}

# ------------------------------------------------------------- select all --

# The lines that can be ticked right now: not an app that is open, being installed, or up to date
function Get-CanPick($Rows) {
    foreach ($r in $Rows) { if ($r['Can'] -and -not $r['Busy'] -and (-not $r['Have'] -or $r['New'])) { $r } }
}

# What the button says: tick them all, or untick them all when they all are
function Get-AllText($Rows) {
    $can = @(Get-CanPick $Rows)
    if ($can.Count -lt 2) { return '' }
    foreach ($r in $can) { if (-not $r['Sel']) { return 'Select all' } }
    return 'Unselect all'
}

function Set-AllPicks($Rows) {
    $can = @(Get-CanPick $Rows); $on = $false
    foreach ($r in $can) { if (-not $r['Sel']) { $on = $true; break } }
    foreach ($r in $can) { if ([bool]$r['Sel'] -ne $on) { $r['Sel'] = $on } }
}

# The buttons in the headings of the groups
function Update-AllText($Heads) {
    foreach ($h in $Heads) {
        $t = Get-AllText $h['All']
        if ($h['AllText'] -ne $t) { $h.Put(@{ AllText = $t; AllVis = (Get-Vis $t) }) }
    }
}

# ------------------------------------------------------- a click on a card --

# The card or line something is on, but not when it is a button of its own
function Get-Card($Source) {
    for ($e = $Source; $e -and $e -ne $UI.Pages; ) {
        if ($e -is [Windows.Controls.Primitives.ButtonBase]) { return $null }
        if ($e -is [Windows.Controls.Border] -and $e.Tag -eq 'card') { return $e }
        $e = if ($e -is [Windows.Media.Visual]) { [Windows.Media.VisualTreeHelper]::GetParent($e) } else { [Windows.LogicalTreeHelper]::GetParent($e) }
    }
    return $null
}

# The page or long list that something is on, when it is longer than what fits on the screen
function Get-Scroller($Source) {
    for ($e = $Source; $e; ) {
        if ($e -is [Windows.Controls.ScrollViewer]) { if ($e.PanningMode -eq 'VerticalOnly' -and $e.ScrollableHeight -gt 0) { return $e }; return $null }
        $e = if ($e -is [Windows.Media.Visual]) { [Windows.Media.VisualTreeHelper]::GetParent($e) } else { [Windows.LogicalTreeHelper]::GetParent($e) }
    }
    return $null
}

# A named part of the card or line that something is on
function Get-RowPart($On, [string]$Name) {
    $p = $On.TemplatedParent
    if ($p -is [Windows.Controls.ContentPresenter] -and $p.ContentTemplate) { return $p.ContentTemplate.FindName($Name, $p) }
    return $null
}

# The same as a click on its tick box
function Invoke-Card($Card) {
    $row = $Card.DataContext; $box = Get-RowPart $Card 'box'
    if (-not $row -or -not $box -or -not $box.IsEnabled -or $row['Busy']) { return }
    $row['Sel'] = -not $row['Sel']
    Invoke-Command2 ([string]$box.Tag) $row
    Show-Tick $box
}

# --------------------------------------------------------- small movements --

# They only show what changed: a page that opens, a box that was ticked. 2: all of them.
# 1: only soft fades, because Windows has its animations off. 0: none.
$script:Motion = ''
$script:Ease = $null

function Get-Motion {
    # Without the help of a graphics card (a virtual machine, a remote desktop) they would only be slow
    if ($script:Motion -eq 'off' -or ([Windows.Media.RenderCapability]::Tier -shr 16) -lt 1) { return 0 }
    if ($script:Motion -eq 'on' -or [Windows.SystemParameters]::ClientAreaAnimation) { return 2 }
    return 1
}

# Something comes from a little further away (X, Y, Size) or out of nothing (Fade) to where it is already
function Start-Move($On, [int]$Ms, [double]$X = 0, [double]$Y = 0, [double]$Size = 1, [double]$Fade = 1) {
    try {
        $m = Get-Motion
        if (-not $On -or $m -eq 0) { return }
        $go = {
            param($What, $Prop, [double]$From, [double]$To)
            $a = New-Object Windows.Media.Animation.DoubleAnimation $From, $To, ([Windows.Duration][TimeSpan]::FromMilliseconds($Ms))
            # Nothing of it stays when it is over
            $a.FillBehavior = 'Stop'; $a.EasingFunction = $script:Ease
            $What.BeginAnimation($Prop, $a)
        }
        if ($Fade -ne 1) { & $go $On ([Windows.UIElement]::OpacityProperty) $Fade 1 }
        if ($m -lt 2) { return }
        if ($X -or $Y) {
            $t = New-Object Windows.Media.TranslateTransform; $On.RenderTransform = $t
            if ($X) { & $go $t ([Windows.Media.TranslateTransform]::XProperty) $X 0 }
            if ($Y) { & $go $t ([Windows.Media.TranslateTransform]::YProperty) $Y 0 }
        } elseif ($Size -ne 1) {
            $t = New-Object Windows.Media.ScaleTransform; $On.RenderTransform = $t
            & $go $t ([Windows.Media.ScaleTransform]::ScaleXProperty) $Size 1
            & $go $t ([Windows.Media.ScaleTransform]::ScaleYProperty) $Size 1
        }
    } catch {}
}

# A switch slides, a tick pops in
function Show-Tick($Box) {
    $k = $Box.Template.FindName('k', $Box)
    if ($k -is [Windows.Shapes.Ellipse]) { Start-Move $k 170 -X $(if ($Box.IsChecked) { -19 } else { 19 }) }
    elseif ($k -and $Box.IsChecked) { Start-Move $k 170 -Size 0.4 -Fade 0.2 }
}

# The bar moves to its new place instead of jumping there. Backwards (a new job) it jumps.
function Set-Bar($Bar, [double]$To) {
    $from = [double]$Bar.Value
    if ($script:BarTo -eq $To) { return }
    $script:BarTo = $To
    $Bar.BeginAnimation([Windows.Controls.Primitives.RangeBase]::ValueProperty, $null)
    $Bar.Value = $To
    if ($To -le $from -or (Get-Motion) -lt 2) { return }
    $a = New-Object Windows.Media.Animation.DoubleAnimation $from, $To, ([Windows.Duration][TimeSpan]::FromMilliseconds(250))
    $a.FillBehavior = 'Stop'; $a.EasingFunction = $script:Ease
    $Bar.BeginAnimation([Windows.Controls.Primitives.RangeBase]::ValueProperty, $a)
}

# The choice on the page "About and settings"
function Set-MotionChoice([string]$Name) {
    $script:Motion = $Name
    if (-not $script:Shared.U) { return }
    $s = Get-State; $s.Motion = $Name; Save-State $s
    if ([string](Get-State).Motion -ne $Name) { Show-Toast 'Windows did not let RigCare save that. It counts until you close the window.' }
    if ($script:PageNow -eq 'about') { Update-About }
}

function Show-Toast([string]$Text, [int]$Seconds = 6) {
    $UI.ToastText.Text = $Text
    if ($UI.Toast.Visibility -ne 'Visible') { Start-Move $UI.Toast 180 -Y 14 -Fade 0 }
    $UI.Toast.Visibility = 'Visible'
    $script:ToastUntil = (Get-Date).AddSeconds($Seconds)
    # A screen reader says it too. Only here, because an old .NET does not know it.
    try {
        [Windows.Automation.AutomationProperties]::SetLiveSetting($UI.ToastText, 'Polite')
        [Windows.Automation.Peers.UIElementAutomationPeer]::CreatePeerForElement($UI.ToastText).RaiseAutomationEvent('LiveRegionChanged')
    } catch {}
}

# A question or a result, shown over the page. $Rows is a list of (kind, name, text).
# Only one is on the screen: a new one waits until the open one is answered. -Now is
# for what cannot wait (a restart is counting down): it covers the open one, which
# comes back after. -Safe puts the keyboard on the "No" button, for what cannot be
# undone. -Esc says what the Esc key answers.
$script:AskQueue = New-Object System.Collections.Generic.List[object]

function Show-Ask {
    param([string]$Title, [string]$Text = '', $Rows = @(), [string]$Yes = 'Close', [string]$No = '', [string]$Alt = '', [string]$Option = '', [bool]$OptionOn = $true,
          [scriptblock]$OnYes = $null, [scriptblock]$OnAlt = $null, $Data = $null, [switch]$Now, [switch]$Safe, [string]$Esc = 'no')
    $list = @(foreach ($r in @($Rows)) { New-UiRow @{ Kind = $r[0]; Name = $r[1]; Text = [string]$r[2] } })
    $a = [pscustomobject]@{ Title = $Title; Text = $Text; Rows = $list; Yes = $Yes; No = $No; Alt = $Alt; Option = $Option; OptionOn = $OptionOn
                            OnYes = $OnYes; OnAlt = $OnAlt; Data = $Data; Safe = [bool]$Safe; Esc = $Esc; Back = $null }
    if ($script:AskNow) {
        if (-not $Now) {
            # The same question is open or waits already: once is enough
            if ($list.Count -eq 0 -and @(@($script:AskNow) + $script:AskQueue.ToArray() | Where-Object { $_.Title -eq $Title -and $_.Text -eq $Text }).Count -gt 0) { return }
            $script:AskQueue.Add($a); return
        }
        if ($script:AskNow.Title -eq $Title) { return }    # the same one is open already
        if ($script:AskNow.Option) { $script:AskNow.OptionOn = [bool]$UI.AskOpt.IsChecked }
        $a.Back = $script:AskNow.Back
        $script:AskQueue.Insert(0, $script:AskNow)
    }
    Open-Ask $a
}

function Open-Ask($A) {
    # Where the keyboard was, so it can go back there
    $was = [Windows.Input.Keyboard]::FocusedElement
    if (-not $A.Back -and $was -is [Windows.FrameworkElement] -and -not $UI.Ask.IsAncestorOf($was)) { $A.Back = $was }
    $script:AskNow = $A
    $UI.AskTitle.Text = $A.Title
    $UI.AskText.Text = $A.Text; $UI.AskText.Visibility = Get-Vis $A.Text
    Set-Rows $UI.AskRows $A.Rows
    $UI.AskPanel.Visibility = Get-Vis (@($A.Rows).Count -gt 0)
    $UI.AskYes.Content = $A.Yes
    $UI.AskNo.Content = $A.No; $UI.AskNo.Visibility = Get-Vis $A.No
    $UI.AskAlt.Content = $A.Alt; $UI.AskAlt.Visibility = Get-Vis $A.Alt
    $UI.AskOpt.Content = $A.Option; $UI.AskOpt.IsChecked = $A.OptionOn; $UI.AskOpt.Visibility = Get-Vis $A.Option
    $UI.AskScroll.ScrollToTop()
    if ($UI.Ask.Visibility -ne 'Visible') { Start-Move $UI.Ask 140 -Fade 0; Start-Move $UI.AskBox 180 -Y 14 }
    $UI.Ask.Visibility = 'Visible'
    # Someone who is typing does not press a button by accident: then no button is chosen yet
    if ($UI.AppSearch.IsKeyboardFocused -or $UI.TweakSearch.IsKeyboardFocused) { [void]$UI.AskBox.Focus() }
    elseif ($A.Safe -and $A.No) { [void]$UI.AskNo.Focus() }
    else { [void]$UI.AskYes.Focus() }
}

function Close-Ask([string]$Answer) {
    $a = $script:AskNow
    if (-not $a) { return }
    $opt = [bool]($a.Option -and $UI.AskOpt.IsChecked)
    $UI.Ask.Visibility = 'Collapsed'
    $script:AskNow = $null
    try {
        if ($a.Back) { try { [void]$a.Back.Focus() } catch {} }
        if ($Answer -eq 'yes' -and $a.OnYes) { & $a.OnYes $a.Data $opt }
        elseif ($Answer -eq 'alt' -and $a.OnAlt) { & $a.OnAlt $a.Data $opt }
    } finally {
        # The next one that waits, unless the answer opened one itself
        if (-not $script:AskNow -and $script:AskQueue.Count -gt 0) {
            $next = $script:AskQueue[0]; $script:AskQueue.RemoveAt(0)
            Open-Ask $next
        }
    }
}

# Says why nothing can be changed, and offers the fix
function Test-CanChange {
    if ($script:IsAdmin) { return $true }
    Show-Ask -Title 'RigCare needs admin rights for this' -Text 'It is open in look-only mode. Restart it as admin and click Yes on the Windows prompt, then try again.' -Yes 'Restart as admin' -No 'Not now' -OnYes { Restart-AsAdmin }
    return $false
}

# The same start as in the first lines of this file, with exactly the text that runs now, or with
# the text of a new version that was just checked. It never reads it from the drive again.
function Restart-AsAdmin([string]$Text = $script:OwnText) {
    if (Test-Working) { Show-Toast 'Wait until RigCare is finished with what it is doing now.'; return }
    if (Test-Working 'scan') { Show-Toast 'The virus scan is still running. Wait until it is done, or press Stop first.'; return }
    # After an update the new version opens, whichever button it was
    if ($script:NewReady) { $Text = $script:NewReady.Text }
    $code = [regex]::Match($Text, '(?m)^"%PS%" -NoProfile -ExecutionPolicy Bypass -Command "(if \(.+)"\r?$').Groups[1].Value
    $b = [Text.Encoding]::ASCII.GetBytes($Text.Replace("`r`n", "`n").Replace("`n", "`r`n"))
    $only = $true; $w = [string]$script:FromPath
    Exit-Single
    try { & ([ScriptBlock]::Create($code)) }
    catch {
        [void](Enter-Single)
        # 1223: "No" on the Windows prompt. Start-Process passes on only its text.
        $e = $_.Exception.GetBaseException()
        $no = (New-Object ComponentModel.Win32Exception 1223).Message
        Show-Toast $(if ($e.Message.Contains($no)) { 'Admin rights were not given, so nothing changed.' } else { 'RigCare could not restart: ' + $e.Message }) 10
        return
    }
    $script:Win.Close()
}

function New-Brush([string]$Hex) {
    $b = New-Object Windows.Media.SolidColorBrush ([Windows.Media.ColorConverter]::ConvertFromString($Hex))
    $b.Freeze()
    return $b.PSObject.BaseObject
}

# '' and 'light' are the light colors, 'windows' follows the setting of Windows
function Set-Theme([string]$Name) {
    if ($Name -eq 'windows') {
        $light = 1
        try { $light = (Get-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -ErrorAction Stop).AppsUseLightTheme } catch {}
        $Name = if ($light -eq 0) { 'dark' } else { 'light' }
    }
    if (-not $script:Themes.ContainsKey($Name)) { $Name = 'light' }
    $script:ThemeNow = $Name
    $t = $script:Themes[$Name]
    $all = @{}
    foreach ($k in $t.Keys) { $all['c' + $k] = New-Brush $t[$k] }
    if ($Name -eq 'dark') { $UI.ThemeDark.IsChecked = $true } else { $UI.ThemeLight.IsChecked = $true }
    # Each page carries its own color, so what is on it only has to ask for "the" color
    foreach ($p in $script:PageColors.Keys) { $all['p' + $p.Substring(0, 1).ToUpper() + $p.Substring(1)] = New-Brush $script:PageColors[$p].Tile }
    Set-Colors $script:Win ($all + (Get-PageColors 'home'))
    foreach ($p in $script:PageColors.Keys) { Set-PageColor $UI["P_$p"] $p }
    Set-FrameColor
}

# The switch above "About and settings", or the same choice on that page. It stays until someone picks another one.
function Set-ThemeChoice([string]$Name) {
    $script:ThemePicked = $Name
    Set-Theme $Name
    # Before it is known whose PC this is there is no place to save it yet: Start-First saves it then
    if ($script:Shared.U) {
        $s = Get-State; $s.Theme = $Name; Save-State $s
        if ([string](Get-State).Theme -ne $Name) { Show-Toast 'The colors are switched, but Windows did not let RigCare save that. The next time it opens with the old ones.' }
    }
    if ($script:PageNow -eq 'about' -and $script:Shared.U) { Update-About }
}

function Get-PageColors([string]$Page) {
    $c = $script:PageColors[$Page]; $v = $c[$script:ThemeNow]
    return @{ cTile = (New-Brush $c.Tile); cCyan = (New-Brush $v[0]); cCyanHot = (New-Brush $v[1]); cTint = (New-Brush $v[2]) }
}

# All colors of one place in one go: each single one would make Windows go through everything on it again
function Set-Colors($On, [hashtable]$Colors) {
    $d = New-Object Windows.ResourceDictionary
    foreach ($k in $Colors.Keys) { $d.Add($k, $Colors[$k]) }
    $m = $On.Resources.MergedDictionaries
    if ($m.Count) { $m[0] = $d } else { $m.Add($d) }
}

function Set-PageColor($On, [string]$Page) { Set-Colors $On (Get-PageColors $Page) }

# What is around the pages (the logo, the job bar, the questions) follows the page that is open
function Set-FrameColor {
    $p = if ($script:PageNow) { $script:PageNow } else { 'home' }
    foreach ($e in $UI.Logo, $UI.JobBar, $UI.Ask) { Set-PageColor $e $p }
}

# How many cards fit next to each other
function Update-Columns([double]$Width) {
    $n = @{ nCols = $(if ($Width -ge 1500) { 4 } elseif ($Width -ge 1200) { 3 } elseif ($Width -ge 620) { 2 } else { 1 })
            nApps = [math]::Max(1, [math]::Min(8, [int][math]::Floor(($Width + 70) / 360))) }
    $was = $script:Win.Resources['nApps']
    foreach ($k in $n.Keys) { if ($script:Win.Resources[$k] -ne $n[$k]) { $script:Win.Resources[$k] = [int]$n[$k] } }
    # The apps are drawn line by line, so another number of cards makes other lines
    if ($script:AppPage -and $was -ne $n.nApps) {
        $keys = $UI.AppGroups.IsKeyboardFocusWithin -and [Windows.Input.InputManager]::Current.MostRecentInputDevice -is [Windows.Input.KeyboardDevice]
        Show-AppList
        # Somebody who is in the list with the keyboard goes on at the first card on the screen
        if ($keys) { [void]$script:Win.Dispatcher.BeginInvoke([Windows.Threading.DispatcherPriority]::Loaded, [action]{ [void]$UI.AppGroups.MoveFocus((New-Object Windows.Input.TraversalRequest ([Windows.Input.FocusNavigationDirection]::First))) }) }
    }
}

# The font of the window: Inter, from RigCare's data folder. The file stays open while the window
# is, so it cannot be changed after its checksum was looked at. A folder that only leads to
# another place is not used.
$script:FontFile = $null

function Set-Font {
    if ($script:FontFile) { return $true }
    $f = Join-Path (Split-Path -Parent $script:StateFile) 'font\inter.ttc'; $s = $null
    try {
        if (-not [IO.File]::Exists($f)) { return $false }
        $s = New-Object IO.FileStream $f, ([IO.FileMode]::Open), ([IO.FileAccess]::Read), ([IO.FileShare]::Read)
        foreach ($d in (Split-Path -Parent $f), (Split-Path -Parent $script:StateFile)) { if ([IO.File]::GetAttributes($d) -band [IO.FileAttributes]::ReparsePoint) { $s.Dispose(); return $false } }
        $h = [Security.Cryptography.SHA256]::Create()
        try { $is = -join ($h.ComputeHash($s) | ForEach-Object { $_.ToString('x2') }) } finally { $h.Dispose() }
        if ($is -ne $script:FontHash) { $s.Dispose(); return $false }
        $dir = New-Object Uri ((Split-Path -Parent $f) + '\')
        if ((New-Object Windows.Media.FontFamily $dir, './inter.ttc#Inter').FamilyNames.Count -eq 0) { $s.Dispose(); return $false }
        # A letter that is not in it (Arabic, Chinese) comes from the font of Windows
        $script:Win.FontFamily = New-Object Windows.Media.FontFamily $dir, './inter.ttc#Inter, Segoe UI Variable Text, Segoe UI'
        $script:FontFile = $s
        return $true
    } catch { if ($s) { $s.Dispose() }; return $false }
}

# The first time: from next to RigCare.bat, or from RigCare's own GitHub page
function Start-FontLoad {
    if (Set-Font) { return }
    [void](Start-Work 'Getting the font' 'param($self) $b = Get-OwnFont $self; [bool]($b -and $b.Length)' $script:SelfPath { param($ok) if ($ok) { [void](Set-Font) } } 'icons' { param($e) })
}

# The RIG CARE logo, from the same letters as in the text version. The second half has the color of the page.
function Add-Logo {
    $x = 0
    foreach ($part in @(@('RIG', 'Text'), @('CARE', 'Tile'))) {
        $geo = New-Object Windows.Media.GeometryGroup
        foreach ($ch in $part[0].ToCharArray()) {
            $rows = $script:Font[[string]$ch]
            for ($r = 0; $r -lt 5; $r++) { for ($c = 0; $c -lt 5; $c++) { if ($rows[$r][$c] -eq '#') {
                $geo.Children.Add((New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect ($x + $c * 4), ($r * 4), 4.05, 4.05)))
            } } }
            $x += 24
        }
        $geo.FillRule = 'Nonzero'
        $p = New-Object Windows.Shapes.Path
        $p.Data = $geo
        $p.SetResourceReference([Windows.Shapes.Shape]::FillProperty, 'c' + $part[1])
        [void]$UI.Logo.Children.Add($p)
    }
    [Windows.Automation.AutomationProperties]::SetName($UI.Logo, 'RigCare')
}

function New-Chip([string]$Text, [string]$Tag, [string]$Group, [bool]$On) {
    $c = New-Object Windows.Controls.RadioButton
    $c.Style = $script:Win.FindResource('Chip')
    $c.Content = $Text; $c.Tag = $Tag; $c.GroupName = $Group; $c.IsChecked = $On
    return $c
}
