# ----------------------------------------------------------------- clean page --

function Start-CleanScan {
    $UI.CleanNote.Text = 'Measuring. Nothing is deleted yet.'; $UI.CleanNote.Visibility = 'Visible'
    $UI.CleanGo.IsEnabled = $false
    [void](Start-Work 'Measuring what can go' 'Get-CleanScan' $null { param($r) Show-CleanScan $r } 'look')
}

function Show-CleanScan($Scan) {
    $script:CleanNow = $Scan
    $groups = @()
    $new = {
        param([string]$Id, [string]$Name, [double]$Bytes, [bool]$Sel, [string]$Text, $Target, [string]$Open)
        $r = New-UiRow @{ Id = $Id; Name = $Name; Bytes = $Bytes; Size = $(if ($Bytes -gt 0) { Format-Size $Bytes } else { '' }); Sel = $Sel; Text = $Text; Cmd = 'clean:pick'; Target = $Target; Glyph = (Get-Glyph 'clean' $Name) }
        if ($Id -eq 'target') { Add-Logo2 $r $Name }
        if ($Open) { $r.Can = $false; $r.Sel = $false; $r.Badge = 'Open right now, so it is skipped'; $r.BadgeKind = 'warn'; $r.Cmd2 = 'clean:close'; $r.Cmd2Text = 'Close ' + $Open; $r.Cmd2Vis = 'Visible'; $r.App = $Open }
        return $r
    }
    $all = @()
    $apps = @('Browser caches', 'Discord cache', 'Game and launcher caches', 'App caches')
    foreach ($g in @(@('Windows', @($script:GroupOrder | Where-Object { $apps -notcontains $_ })), @('Browsers, launchers and apps', $apps))) {
        $rows = @(foreach ($k in $g[1]) { foreach ($t in @($Scan.Targets | Where-Object { $_.Group -eq $k -and -not $_.Optional -and ($_.Bytes -gt 0 -or $_.Open) })) { & $new 'target' $t.Name $t.Bytes $true '' $t ([string]$t.Open) } })
        if ($rows.Count) { $groups += New-UiGroup $g[0] $rows; $all += $rows }
    }
    $more = @()
    if ($Scan.Shaders -and $Scan.Shaders.OldBytes -gt 0) { $more += & $new 'shaders' 'Old shader files' $Scan.Shaders.OldBytes ($Scan.Shaders.OldBytes -gt 0) ('Shader files no game used in the last {0} days. A game you have not played for a while can stutter a little at first.' -f $Scan.Shaders.Days) $null '' }
    if ($Scan.Recycle -gt 0) { $more += & $new 'recycle' 'Recycle Bin' $Scan.Recycle $false 'Everything in it is gone for good.' $null '' }
    foreach ($t in @($Scan.Targets | Where-Object { $_.Optional -and ($_.Bytes -gt 0 -or $_.Open) })) { $more += & $new 'target' $t.Name $t.Bytes $false 'Matches Fortnite saved by itself. Replays you named are kept.' $t ([string]$t.Open) }
    $dt = 'Removes replaced Windows Update files with Windows'' own tool. Takes 5 to 20 minutes. '
    $dt += if ($null -eq $Scan.DeepDays) { 'Not done yet. After it, updates already installed can no longer be uninstalled.' } else { 'Last done ' + (Get-AgoText $Scan.DeepDays) + '.' }
    $more += & $new 'deep' 'Deep Windows Update cleanup' 0 $false $dt $null ''
    $groups += New-UiGroup 'Your choice' $more
    $all += $more
    # The same lines as on the page now: they stay and get the new values, so the list does not move
    $old = @($script:CleanRows); $same = ($old.Count -eq $all.Count)
    for ($i = 0; $same -and $i -lt $all.Count; $i++) { if ($old[$i].Name -cne $all[$i].Name) { $same = $false } }
    if ($same) { for ($i = 0; $i -lt $all.Count; $i++) { $old[$i].Put($all[$i]) } }
    else { $script:CleanRows = $all; $script:CleanHeads = $groups; Set-Rows $UI.CleanGroups $groups }
    $UI.CleanNote.Text = if ($Scan.WindowsOld) { 'A copy of your previous Windows (Windows.old) is on this drive. Remove it in Settings > System > Storage > Temporary files if you do not want to go back.' } else { '' }
    $UI.CleanNote.Visibility = Get-Vis $UI.CleanNote.Text
    Update-CleanBar
}

function Update-CleanBar {
    $UI.CleanLast.Visibility = Get-Vis ([bool]$script:CleanLog -or [IO.File]::Exists((Get-LastCleanFile)))
    $sel = @($script:CleanRows | Where-Object { $_.Sel })
    $b = 0.0; foreach ($r in $sel) { $b += [double]$r.Bytes }
    $UI.CleanGo.Content = if ($b -gt 0) { 'Clean ' + (Format-Size $b) } else { 'Clean' }
    $UI.CleanGo.IsEnabled = ($sel.Count -gt 0 -and ($b -gt 0 -or @($sel | Where-Object { $_.Id -eq 'deep' }).Count -gt 0))
    $open = @($script:CleanRows | Where-Object { $_.Cmd2Text } | ForEach-Object { $_.App } | Select-Object -Unique)
    $UI.CleanSum.Text = if ($open.Count -gt 0) { 'Open and skipped: ' + ($open -join ', ') + '. Close them to clean their cache too.' } else { 'Untick anything you want to keep.' }
    Update-AllText $script:CleanHeads
}

function Start-Clean {
    if (-not (Test-CanChange)) { return }
    $sel = @($script:CleanRows | Where-Object { $_.Sel })
    if ($sel.Count -eq 0) { return }
    $data = [pscustomobject]@{ Targets = @($sel | Where-Object { $_.Id -eq 'target' } | ForEach-Object { $_.Target }); Shaders = $null
                               Recycle = (@($sel | Where-Object { $_.Id -eq 'recycle' }).Count -gt 0); Deep = (@($sel | Where-Object { $_.Id -eq 'deep' }).Count -gt 0) }
    if (@($sel | Where-Object { $_.Id -eq 'shaders' }).Count -gt 0) { $data.Shaders = $script:CleanNow.Shaders }
    $go = {
        param($data)
        $UI.CleanGo.IsEnabled = $false
        [void](Start-Work 'Cleaning' 'param($d) Invoke-CleanRun $d.Targets $d.Shaders $d.Recycle $d.Deep' $data { param($r) Set-CleanLog $r; Show-CleanResult $r; Start-CleanScan; Update-Home; Start-DriveLoad } 'main' {
            param($e, $since)
            Show-Ask -Title 'The cleanup did not finish' -Text (Get-Sentence $e) -Alt $(if (Set-CleanLogAfterError $since) { 'Show every deleted file' } else { '' }) -OnAlt { Show-CleanList }
            Start-CleanScan
        } (Get-Date))
    }
    # The files on the list are listed on the page already. Only what cannot come back is asked again.
    if ($data.Recycle -or $data.Deep) {
        $rows = @()
        if ($data.Recycle) { $rows += , @('warn', 'Recycle Bin', 'Everything in it is deleted for good.') }
        if ($data.Deep) { $rows += , @('warn', 'Deep Windows Update cleanup', 'Updates already installed can no longer be uninstalled.') }
        Show-Ask -Title 'Clean these too?' -Text 'This cannot be undone.' -Rows $rows -Safe -Yes 'Clean' -No 'Cancel' -Data $data -OnYes $go
    } else { & $go $data }
}

function Get-LastCleanFile { return (Join-Path (Split-Path -Parent $script:StateFile) 'last-clean.txt') }

# Keeps the list of a cleanup that just ended
function Set-CleanLog($R) {
    if (-not $R.List -and [double]$R.Freed -le 0) { return }    # nothing was deleted: the list before it stays
    $script:CleanLog = $script:LastLog; $script:CleanList = [string]$R.List
    if ($UI.JobLog.Visibility -eq 'Visible') { $UI.JobList.Visibility = Get-Vis $script:CleanList }
}

# After an error in the middle: what was deleted until then was saved. Is there such a list?
function Set-CleanLogAfterError($Since) {
    $f = Get-LastCleanFile
    try { $ok = [IO.File]::Exists($f) -and [IO.File]::GetLastWriteTime($f) -gt $Since } catch { $ok = $false }
    if ($ok) { Set-CleanLog ([pscustomobject]@{ List = $f; Freed = 0.0 }) }
    return [bool]$ok
}

function Show-CleanResult($R) {
    $rows = @(@($R.Rows) | Where-Object { $_.Bytes -gt 0 } | Sort-Object Bytes -Descending | Select-Object -First 12 | ForEach-Object { , @('ok', $_.Name, (Format-Size $_.Bytes)) })
    foreach ($x in @($R.Rows | Where-Object { $_.Name -match 'did not finish' })) { $rows = @(, @('warn', $x.Name, 'Restart the PC and try it again.')) + $rows }
    $t = @(Get-CleanMeaning ([double]$R.Freed)) -join ' '
    if ([int]$R.Files -gt 0) { $t = $(if ([int]$R.Files -eq 1) { '1 file was deleted. ' } else { '{0:N0} files were deleted. ' -f [int]$R.Files }) + $t }
    if (@($R.Skipped).Count -gt 0) { $t += ' Skipped because they are open: ' + (@($R.Skipped) -join ', ') + '.' }
    if ($R.Stopped) { $t = 'Stopped before the end. ' + $t }
    Show-Ask -Title ((Format-Size ([double]$R.Freed)) + ' freed') -Text $t.Trim() -Rows $rows -Alt $(if ($R.List) { 'Show every deleted file' } else { '' }) -OnAlt { Show-CleanList }
}

function Start-DriveLoad {
    [void](Start-Work 'Reading the drives' '@(Get-Drives | ForEach-Object { [pscustomobject]@{ Id = $_.DeviceID; Label = [string]$_.VolumeName; Free = [double]$_.FreeSpace; Size = [double]$_.Size } })' $null { param($r) Update-Drives $r } 'look')
}

function Start-CloseApp([string]$Name, [string[]]$Procs, [scriptblock]$Then, [bool]$Cache = $false) {
    Show-Ask -Title ('Close {0}?' -f $Name) -Text 'Save your work first. Closing it can end calls, downloads and matches. It is asked to close normally, so it can still ask you to save.' -Yes ('Close ' + $Name) -No 'Cancel' -Option 'If it stays open, force it to close' -OptionOn $false -Data ([pscustomobject]@{ Name = $Name; Procs = $Procs; Then = $Then; Cache = $Cache }) -OnYes { param($d, $force) Start-CloseWork $d $force }
}

function Start-CloseWork($App, [bool]$Force) {
    [void](Start-Work ('Closing ' + $App.Name) 'param($d) @(Close-ByName $d.Procs $d.Force $d.Cache)' ([pscustomobject]@{ Procs = $App.Procs; Force = $Force; Cache = $App.Cache }) {
        param($left, $t)
        $d = $t.App; $why = @(@($left) | Where-Object { $_ } | ForEach-Object { [string]$_.Why })
        if ($why.Count -eq 0) { Show-Toast ('{0} is closed.' -f $d.Name) }
        elseif (-not $t.Force -and $why -contains 'open') {
            Show-Ask -Title ('{0} is still open' -f $d.Name) -Text 'It can be asking you something in its own window, or keep running next to the clock. You can force it to close: anything not saved in it is lost.' -Safe -Yes 'Force it to close' -No 'Leave it open' -Data $d -OnYes { param($d) Start-CloseWork $d $true }
        } else { Show-Ask -Title ('{0} is still open' -f $d.Name) -Text (Get-StillOpenText $why $d.Name) }
        if ($d.Then) { & $d.Then }
    } 'main' $null ([pscustomobject]@{ App = $App; Force = $Force }))
}

# Why an app is open even after RigCare closed it by force, and what helps
function Get-StillOpenText([string[]]$Why, [string]$Name) {
    if ($Why -contains 'denied') { return $(if ($script:IsAdmin) { 'Windows or your antivirus does not let RigCare close it. Close it yourself, or restart the PC and clean up before you open it.' } else { 'Windows did not allow it, because RigCare runs without admin rights. Start RigCare again and click "Yes" on the Windows prompt.' }) }
    if ($Why -contains 'again') { return ('It was closed, but it starts itself again right away. In a browser, open Settings > System and switch off "Continue running background apps" (in Edge also "Startup boost"). Then close {0} again.' -f $Name) }
    if ($Why -contains 'inside') { return 'RigCare runs inside it, so closing it would close RigCare too. Start RigCare from the desktop instead.' }
    if ($Why -contains 'never') { return 'It is a part of Windows or an anti-cheat, so RigCare never closes it.' }
    return 'Close it from the tray next to the clock, or restart the PC and clean up before you open it.'
}

# --------------------------------------------------------------- quick boost --

function Start-QuickPlan {
    if (-not (Test-CanChange)) { return }
    $UI.QuickBtn.IsEnabled = $false; $UI.QuickBtn.Content = 'Looking what to do'
    [void](Start-Work 'Looking what to do' 'Get-QuickPlan' $null {
        param($plan)
        $UI.QuickBtn.IsEnabled = $true; $UI.QuickBtn.Content = 'Quick Boost'
        $run = @($plan.Scan.Targets | Where-Object { -not $_.Optional -and $_.Bytes -gt 0 })
        $b = 0.0; foreach ($t in $run) { $b += $t.Bytes }
        $sb = if ($plan.Scan.Shaders) { [double]$plan.Scan.Shaders.OldBytes } else { 0.0 }
        $rows = @()
        if ($b -gt 0) { $rows += , @('info', ('Clean up ' + (Format-Size $b)), 'Temp files, caches and leftovers. Your files, passwords, logins and game saves stay.') }
        if ($sb -gt 0) { $rows += , @('info', ('Clear {0} of old shader files' -f (Format-Size $sb)), 'Only ones no game used lately.') }
        foreach ($t in @($plan.Tweaks)) { $rows += , @('info', ('Switch on: ' + $t.Name), (Get-Sentence $t.Why)) }
        $open = @($plan.Scan.Targets | Where-Object { $_.Open -and -not $_.Optional } | ForEach-Object { $_.App } | Select-Object -Unique)
        if ($open.Count -gt 0) { $rows += , @('warn', ('Skipped because they are open: ' + ($open -join ', ')), 'Close them first if you want their cache cleaned too.') }
        if ($b + $sb -le 0 -and @($plan.Tweaks).Count -eq 0) { Show-Ask -Title 'Nothing to do' -Text 'This PC is clean and the recommended tweaks are on.' -Rows $rows; return }
        $opt = if (@($plan.Tweaks).Count -gt 0) { 'Make a System Restore point first (up to a minute)' } else { '' }
        Show-Ask -Title 'Quick Boost will do this' -Rows $rows -Yes 'Start' -No 'Cancel' -Option $opt -Data $plan -OnYes {
            param($plan, $point)
            [void](Start-Work 'Quick Boost' 'param($d) Invoke-QuickRun $d.Plan $d.Point' ([pscustomobject]@{ Plan = $plan; Point = $point }) {
                param($r)
                Set-CleanLog $r.Clean
                $done = @($r.Tweaks.Done)
                $rows = @(, @('ok', ((Format-Size ([double]$r.Clean.Freed)) + ' freed'), ''))
                foreach ($x in $done) { $rows += , @('ok', ($x.Name), 'Switched on') }
                foreach ($x in @($r.Tweaks.Failed)) { $rows += , @('bad', $x.Name, $x.Error) }
                Show-Ask -Title $(if ($r.Clean.Stopped -or $r.Tweaks.Stopped) { 'Quick Boost was stopped' } else { 'Quick Boost is done' }) -Text ($(if ($r.Clean.Stopped -or $r.Tweaks.Stopped) { 'Not everything was cleaned or switched on. ' }) + (Get-PointText $r.Tweaks.Point) + $(if ($done.Count) { ' Restart the PC to finish the tweaks.' } else { '' })).Trim() -Rows $rows -Alt $(if ($r.Clean.List) { 'Show every deleted file' } else { '' }) -OnAlt { Show-CleanList }
                Start-TweakLoad; Start-DriveLoad; Update-Home
                if ($script:CleanRows) { Start-CleanScan }
            } 'main' {
                param($e, $since)
                Show-Ask -Title 'Quick Boost did not finish' -Text (Get-Sentence $e) -Alt $(if (Set-CleanLogAfterError $since) { 'Show every deleted file' } else { '' }) -OnAlt { Show-CleanList }
                Start-TweakLoad; Start-DriveLoad
            } (Get-Date))
        }
    } 'look' { param($e) $UI.QuickBtn.IsEnabled = $true; $UI.QuickBtn.Content = 'Quick Boost'; Show-Toast $e })
}
