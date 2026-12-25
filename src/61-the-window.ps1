# ---------------------------------------------------------------- the window --

function New-RigWindow {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
    $r = New-Object Xml.XmlNodeReader ([xml]$script:Xaml)
    $script:Win = [Windows.Markup.XamlReader]::Load($r)
    # Small screen, or a big one with 150% scaling: never larger than what is free on it
    $wa = [Windows.SystemParameters]::WorkArea
    $script:Win.MinWidth = [math]::Min(940, $wa.Width); $script:Win.MinHeight = [math]::Min(600, $wa.Height)
    $script:Win.Width = [math]::Min(1180, $wa.Width); $script:Win.Height = [math]::Min(780, $wa.Height)
    $global:UI = @{}
    foreach ($m in [regex]::Matches($script:Xaml, 'x:Name="(\w+)"')) { $n = $m.Groups[1].Value; $c = $script:Win.FindName($n); if ($c) { $UI[$n] = $c } }
    # The part of a long list that scrolls
    foreach ($n in 'App', 'Tweak') { $l = $UI[$n + 'Groups']; [void]$l.ApplyTemplate(); $UI[$n + 'Scroll'] = $l.Template.FindName('Scroll', $l) }
    $script:Ease = New-Object Windows.Media.Animation.CubicEase; $script:Ease.EasingMode = 'EaseOut'; $script:Ease.Freeze()
    $script:Motion = [string](Get-State).Motion
    $script:NavButtons = @(Get-NavButtons $UI.Root)
    Set-Theme ([string](Get-State).Theme)
    Add-Logo
    [void](Set-Font)
    $UI.LookBar.Visibility = Get-Vis (-not $script:IsAdmin)

    # One handler for every button, tick box and switch
    $script:Win.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent, [Windows.RoutedEventHandler]{
        param($s, $e)
        try {
            $b = $e.OriginalSource
            if ($b.Tag -isnot [string] -or -not $b.Tag) { return }
            $on = $b.IsChecked
            Invoke-Command2 $b.Tag $b.DataContext
            # Only when it is still where the click put it
            if ($b -is [Windows.Controls.CheckBox] -and $b.IsChecked -eq $on) { Show-Tick $b }
            elseif ($b.Tag -eq 'row:more' -and $b.DataContext.MoreVis -eq 'Visible') { Start-Move (Get-RowPart $b 'more') 160 -Y -6 -Fade 0 }
        } catch { Show-Toast ('Something went wrong: ' + $_.Exception.Message) }
    })
    # A card or a line with a tick box: a click anywhere on it, pressed and let go on the same one
    $UI.Pages.Add_MouseLeftButtonDown({ param($s, $e) try { $script:CardDown = Get-Card $e.OriginalSource; $script:CardRow = if ($script:CardDown) { $script:CardDown.DataContext } } catch { $script:CardDown = $null } })
    $UI.Pages.Add_MouseLeftButtonUp({
        param($s, $e)
        $c = $script:CardDown; $script:CardDown = $null
        if (-not $c) { return }
        try { if ([object]::ReferenceEquals((Get-Card $e.OriginalSource), $c) -and [object]::ReferenceEquals($c.DataContext, $script:CardRow)) { Invoke-Card $c } }
        catch { Show-Toast ('Something went wrong: ' + $_.Exception.Message) }
    })
    # The mouse wheel goes as far as in other programs: one row of cards. By itself a window
    # like this goes less than half of that, but just as far for every tiny step of a touchpad.
    $UI.Root.Add_PreviewMouseWheel({
        param($s, $e)
        try {
            $v = Get-Scroller $e.OriginalSource
            if (-not $v) { return }
            $lines = [Windows.SystemParameters]::WheelScrollLines
            $v.ScrollToVerticalOffset($v.VerticalOffset - $e.Delta / 120 * $(if ($lines -lt 0) { $v.ViewportHeight } else { $lines * 40 }))
            $e.Handled = $true
        } catch {}
    })
    # A screen reader can pick a side of the switch without a click
    $UI.ThemeLight.Add_Checked({ try { if ($script:ThemeNow -ne 'light') { Set-ThemeChoice 'light' } } catch {} })
    $UI.ThemeDark.Add_Checked({ try { if ($script:ThemeNow -ne 'dark') { Set-ThemeChoice 'dark' } } catch {} })
    $UI.AppSearch.Add_TextChanged({ try { Show-AppList -Top } catch {} })
    $UI.Pages.Add_SizeChanged({ param($s, $e) try { Update-Columns $e.NewSize.Width } catch {} })
    $UI.JobLog.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'C' -and ([Windows.Input.Keyboard]::Modifiers -band [Windows.Input.ModifierKeys]::Control)) { Copy-JobLog; $e.Handled = $true } })
    $UI.Toast.Add_MouseLeftButtonUp({ $script:ToastUntil = $null; $UI.Toast.Visibility = 'Collapsed' })
    # Back from the Settings app, where Windows made you change something by hand
    $script:Win.Add_Activated({ try { if ($script:ReadAgain) { $script:ReadAgain = $false; Start-TweakLoad } } catch {} })
    $UI.TweakSearch.Add_TextChanged({ try { Show-TweakPage -Top } catch {} })
    $script:Win.Add_PreviewKeyDown({
        param($s, $e)
        try {
            if ($e.Key -eq 'Escape' -and $script:AskNow) { Close-Ask $script:AskNow.Esc; $e.Handled = $true }
            elseif ($e.Key -eq 'F' -and [Windows.Input.Keyboard]::Modifiers -eq 'Control' -and -not $script:AskNow) {
                if ($script:PageNow -eq 'tweaks') { [void]$UI.TweakSearch.Focus() } else { Show-Page 'apps'; [void]$UI.AppSearch.Focus() }
                $e.Handled = $true
            }
        } catch {}
    })
    # A maximized window sticks out of the screen by the size of its border
    $script:Win.Add_StateChanged({ $m = $script:Win.WindowState -eq 'Maximized'; $UI.Root.Margin = if ($m) { '7' } else { '0' }; $UI.MaxBtn.Content = [string][char]$(if ($m) { 0xE923 } else { 0xE922 }) })
    $script:Win.Add_Closing({
        param($s, $e)
        if ((Test-Working) -and -not $script:CloseAnyway) {
            $e.Cancel = $true
            Show-Ask -Now -Title 'Something is still running' -Text ('"{0}" is not finished. Press Stop and wait for it, or close anyway.' -f (Get-WorkName)) -Yes 'Keep it open' -Alt 'Close anyway' -OnAlt { $script:CloseAnyway = $true; $script:Win.Close() }
        }
        elseif ((Test-Working 'scan') -and -not $script:CloseAnyway) {
            $e.Cancel = $true
            Show-Ask -Now -Title 'The virus scan is still running' -Text 'It stops when you close RigCare, and what it found until now is not saved.' -Yes 'Keep it open' -Alt 'Close anyway' -OnAlt { $script:CloseAnyway = $true; $script:Win.Close() }
        }
    })
    $script:Clock = New-Object Windows.Threading.DispatcherTimer
    $script:Clock.Interval = [TimeSpan]::FromMilliseconds(100)
    $script:Clock.Add_Tick({
        try {
            Step-Work
            Step-Scan
            Step-Early
            if ($script:ToastUntil -and (Get-Date) -gt $script:ToastUntil) { $UI.Toast.Visibility = 'Collapsed'; $script:ToastUntil = $null }
            if ($script:UpdJob) { Receive-UpdateCheck; if (-not $script:UpdJob) { Update-NewBox; if ($script:PageNow -eq 'about') { Update-About } } }
        } catch {}
    })
}

function Get-NavButtons($Node) {
    foreach ($c in [Windows.LogicalTreeHelper]::GetChildren($Node)) {
        if ($c -is [Windows.Controls.RadioButton] -and $c.GroupName -eq 'nav') { $c }
        elseif ($c -is [Windows.DependencyObject]) { Get-NavButtons $c }
    }
}

# The box above the Light and Dark switch: there is a new version, or it is ready
function Update-NewBox {
    $v = Get-NewerVersion
    $UI.UpdateBox.Visibility = Get-Vis ($script:NewReady -or ($v -and (Test-CanUpdate)))
    $UI.UpdateText.Text = if ($script:NewReady) { 'v{0} is ready' -f $script:NewReady.Version } else { "v$v is out" }
    $UI.UpdateBtn.Content = if ($script:NewReady) { 'Open' } else { 'Update' }
    $UI.UpdateBtn.IsEnabled = -not $script:Updating
}

# First: whose PC is this? Everything else waits for that answer.
function Start-First {
    [void](Start-Work 'Starting' '$u = Get-TargetUser; [pscustomobject]@{ U = $u; StateFile = (Join-Path (Get-DataFolder $u.Local) "state.json") }' $null {
        param($r)
        $script:Shared.StateFile = $r.StateFile
        $script:Shared.U = $r.U
        $script:U = $r.U; $script:StateFile = $r.StateFile
        if ($script:ThemePicked) { Set-ThemeChoice $script:ThemePicked } else { Set-Theme ([string](Get-State).Theme) }
        $script:Motion = [string](Get-State).Motion
        Update-Home
        if ($script:PageNow -eq 'about') { Update-About }
        Start-FontLoad
        Start-HomeLoad
        if (Test-CanUpdate) { try { Start-UpdateCheck } catch {} }
        Update-NewBox
    } 'first' {
        param($e)
        # Without this answer nothing else can start
        Show-Ask -Title 'RigCare could not start its work' -Text ('Windows did not say whose PC this is. ' + (Get-Sentence $e)) -Yes 'Try again' -Alt 'Open the text version' -Esc 'yes' -OnYes { Start-First } -OnAlt { if (Open-TextVersion) { $script:Win.Close() } else { Show-Toast 'The text version could not be started.' } }
    })
}

function Start-Window {
    $script:SelfPath = [string]$env:RIGCARE_SELF    # the copy in the temp folder that runs
    $script:FromPath = [string]$env:RIGCARE_FROM    # the file that was double-clicked
    # Not left behind for apps that are started or installed from here
    Remove-Item Env:RIGCARE_SELF, Env:RIGCARE_FROM -ErrorAction SilentlyContinue
    $script:OwnText = $ownAst.Extent.Text
    $script:StateFile = Join-Path $env:LOCALAPPDATA 'RigCare by Temp\state.json'
    New-RigWindow
    Update-Home
    $script:Win.Add_ContentRendered({ $script:Clock.Start(); Start-First })
    try { [void]$script:Win.ShowDialog() }
    finally {
        $script:Clock.Stop()
        if ($script:FontFile) { $script:FontFile.Dispose() }
        foreach ($l in $script:Lanes.Values) { if ($l) { try { if ($l.Work) { $l.Work.Job.Stop = 2 } } catch {} } }
        # Closed in the middle of a cleanup: it stops at the next file and saves the list of what it deleted
        $x = if ($script:Lanes.main) { $script:Lanes.main.Work } else { $null }
        if ($x -and $x.Handle -and $x.Job.Name -in 'Cleaning', 'Quick Boost') { try { [void]$x.Handle.AsyncWaitHandle.WaitOne(8000) } catch {} }
        # The engine is told to stop too
        $x = if ($script:Lanes.scan) { $script:Lanes.scan.Work } else { $null }
        if ($x -and $x.Handle) { try { [void]$x.Handle.AsyncWaitHandle.WaitOne(3000) } catch {} }
    }
}
