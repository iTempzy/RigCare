# ------------------------------------------------------------ background work --

# The window never waits: every job runs in the background, in a "lane" that
# has its own copy of this file's functions. Jobs that change something share
# one lane (main), so two changes never run at the same time.
# What the functions print goes to the job bar and its details.
$script:WorkerCode = @'
function Show-Progress([int]$Done, [int]$Total, [string]$Label) {
    $global:RigCareJob.Pct = [math]::Min(100, [int](100 * $Done / [math]::Max(1, $Total)))
    if ($Label) { $global:RigCareJob.Label = $Label }
}
function Clear-ProgressLine { }
function Write-JobLog([string]$Text) { if ($Text) { $global:RigCareJob.Log.Enqueue($Text) } }
function Say([string]$Text = '', [string]$Color = 'Gray') { Write-JobLog $Text.Trim() }
function Say-Parts { $t = ''; for ($i = 0; $i -lt $args.Count; $i += 2) { $t += [string]$args[$i] }; Write-JobLog $t.Trim() }
function Write-Host { }
function Test-JobStop([string]$When) { return ($global:RigCareJob.Stop -ge $(if ($When -eq 'now') { 2 } else { 1 })) }
'@

$script:LaneCode = @'
param($Job, $Text, $Worker, $Shared)
$global:RigCareJob = $Job
try {
    if (-not $global:RigCareReady) {
        . ([ScriptBlock]::Create($Text))
        . ([ScriptBlock]::Create($Worker))
        $global:RigCareReady = $true
    }
    if ($Shared.U) { $script:U = $Shared.U; $script:StateFile = $Shared.StateFile }
    if ($Shared.Con) { $script:Con = $Shared.Con }
    $Job.Result = & ([ScriptBlock]::Create($Job.Code)) $Job.Data
} catch { $Job.Error = $_.Exception.Message }
'@

# Con: the hidden console this window runs in, winget shows its progress there
$script:Shared = [hashtable]::Synchronized(@{ U = $null; StateFile = ''; Con = $(if ($Host.Name -eq 'ConsoleHost') { $Host.UI.RawUI } else { $null }) })
$script:Lanes = [ordered]@{ first = $null; main = $null; look = $null; apps = $null; icons = $null; scan = $null }
$script:Waiting = New-Object System.Collections.Generic.List[object]

function New-LaneRunspace {
    $iss = [Management.Automation.Runspaces.InitialSessionState]::CreateDefault2()
    $iss.ExecutionPolicy = 'Bypass'
    $rs = [RunspaceFactory]::CreateRunspace($iss)
    $rs.ApartmentState = 'STA'; $rs.ThreadOptions = 'ReuseThread'
    $rs.Open()
    return $rs
}

# Starts a job. $Code runs in the background and gets $Data as its argument;
# $Done runs in the window with the result. Lanes: main (changes things, shown
# in the job bar), look (only reads), apps (asks winget), icons (gets the app logos),
# scan (the virus scan, which can take hours).
function Start-Work([string]$Name, [string]$Code, $Data, [scriptblock]$Done, [string]$Lane = 'main', [scriptblock]$Failed = $null, $Tag = $null) {
    $job = [hashtable]::Synchronized(@{ Name = $Name; Code = $Code; Data = $Data; Pct = -1; Label = $Name; Stop = 0; Result = $null; Error = ''
                                        Log = (New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]') })
    $w = [pscustomobject]@{ Job = $job; Lane = $Lane; Done = $Done; Failed = $Failed; Tag = $Tag; Ps = $null; Handle = $null; Since = $null; Told = $false; Page = $script:PageNow; Lines = (New-Object 'System.Collections.ObjectModel.ObservableCollection[string]') }
    $script:Waiting.Add($w)
    Step-Work
    return $w
}

function Test-Working([string]$Lane = 'main') {
    if ($script:Lanes[$Lane] -and $script:Lanes[$Lane].Work) { return $true }
    return (@($script:Waiting | Where-Object { $_.Lane -eq $Lane }).Count -gt 0)
}

# Called 10 times a second: takes finished jobs, starts waiting ones, draws the job bar
function Step-Work {
    foreach ($name in @($script:Lanes.Keys)) {
        $lane = $script:Lanes[$name]
        if ($lane -and $lane.Work) {
            $w = $lane.Work
            $line = $null
            while ($w.Job.Log.TryDequeue([ref]$line)) { $w.Lines.Add($line) }
            if (-not $w.Handle.IsCompleted) { continue }
            $lane.Work = $null
            try { [void]$w.Ps.EndInvoke($w.Handle) } catch { $w.Job.Error = $_.Exception.Message }
            try { $w.Ps.Dispose() } catch {}
            if ($name -eq 'main') { $script:LastLog = $w.Lines }
            try {
                if ($w.Job.Error) {
                    if ($w.Failed) { & $w.Failed $w.Job.Error $w.Tag }
                    elseif ($name -eq 'main') { Show-Ask -Title ($w.Job.Name + ' did not finish') -Text (Get-Sentence $w.Job.Error) }
                    else {
                        Show-Toast ('That did not work: ' + $w.Job.Error)
                        # The page this reading was for reads again on the next visit, wherever someone was when it started
                        $page = @{ 'Measuring what can go' = 'clean'; 'Looking for bloatware' = 'bloat'; 'Checking game files' = 'games'; 'Reading the DNS' = 'net'; 'Reading Windows settings' = 'windows' }[$w.Job.Name]
                        if (-not $page) { $page = $w.Page }
                        if ($page -and $page -ne 'tweaks') { $script:Seen[$page] = $false }
                    }
                }
                elseif ($w.Done) { & $w.Done $w.Job.Result $w.Tag }
            } catch { Show-Toast ('Something went wrong: ' + $_.Exception.Message) }
        }
        # Until it is known whose PC this is, only that first question runs
        if (-not $script:Shared.U -and $name -ne 'first') { continue }
        # Nothing new starts while Windows is counting down to a restart
        if ($name -eq 'main' -and $script:RestartSoon) { continue }
        $next = $null
        foreach ($x in $script:Waiting) { if ($x.Lane -eq $name) { $next = $x; break } }
        # What was just done above can have started the next one already
        if (-not $next -or ($script:Lanes[$name] -and $script:Lanes[$name].Work)) { continue }
        [void]$script:Waiting.Remove($next)
        if (-not $script:Lanes[$name]) { $script:Lanes[$name] = [pscustomobject]@{ Rs = (New-LaneRunspace); Work = $null } }
        $ps = [PowerShell]::Create()
        $ps.Runspace = $script:Lanes[$name].Rs
        [void]$ps.AddScript($script:LaneCode).AddArgument($next.Job).AddArgument($script:OwnText).AddArgument($script:WorkerCode).AddArgument($script:Shared)
        $next.Ps = $ps
        $script:Lanes[$name].Work = $next
        $next.Since = Get-Date
        $next.Handle = $ps.BeginInvoke()
    }
    Update-JobBar
    # Reading usually takes seconds. When a part of Windows does not answer, say it once.
    foreach ($name in 'first', 'look') {
        $x = if ($script:Lanes[$name]) { $script:Lanes[$name].Work } else { $null }
        if ($x -and -not $x.Told -and ((Get-Date) - $x.Since).TotalSeconds -gt 60) {
            $x.Told = $true
            Show-Toast ('"{0}" takes longer than usual on this PC. It goes on by itself. If nothing happens for some minutes, restart the PC and open RigCare again.' -f $x.Job.Name) 30
        }
    }
}

# The change that is running now, or the next one that waits
function Get-WorkName {
    if ($script:Lanes.main -and $script:Lanes.main.Work) { return [string]$script:Lanes.main.Work.Job.Name }
    $x = @($script:Waiting | Where-Object { $_.Lane -eq 'main' })[0]
    return $(if ($x) { [string]$x.Job.Name } else { '' })
}

# The details of a job. New lines come in at the bottom, unless someone scrolled up to read.
function Set-JobLog($Lines, [switch]$Top) {
    $new = -not [object]::ReferenceEquals($UI.JobLog.ItemsSource, $Lines)
    if ($new) { $UI.JobLog.ItemsSource = $Lines; $script:LogEnd = $true }
    [void]$UI.JobLog.ApplyTemplate()
    $s = $UI.JobLog.Template.FindName('Scroll', $UI.JobLog)
    if (-not $s) { return }
    if ($Top) { $script:LogEnd = $false; $s.ScrollToTop(); return }
    # Its size before the new lines were measured (it counts in lines): was the end in view?
    if (-not $new) { $script:LogEnd = ($s.VerticalOffset -ge $s.ScrollableHeight - 2) }
    if ($script:LogEnd) { $s.ScrollToEnd() }
}

# The list of what the last cleanup deleted, from its result
function Show-CleanList {
    if (-not $script:CleanLog) { return }
    $UI.JobBar.Visibility = 'Visible'; $UI.JobLog.Visibility = 'Visible'; $UI.JobMore.Content = 'Hide details'
    $UI.JobList.Visibility = Get-Vis $script:CleanList
    # Something else is running already: its own details stay
    if ($script:Lanes.main -and $script:Lanes.main.Work) { return }
    $UI.JobText.Text = 'What the last cleanup deleted'; $UI.JobPct.Text = ''; Set-Bar $UI.JobProg 100; $UI.JobProg.Visibility = 'Collapsed'
    $UI.JobStop.Content = 'Close'; $UI.JobStop.IsEnabled = $true
    $UI.JobLog.Height = [math]::Max(150, [math]::Min(340, [int]($UI.Root.ActualHeight * 0.4)))
    Set-JobLog $script:CleanLog -Top
    [void]$UI.JobLog.Focus()
}

function Copy-JobLog {
    $l = @($UI.JobLog.SelectedItems | ForEach-Object { ([string]$_).Trim() })
    if ($l.Count -eq 0) { return }
    try { [Windows.Clipboard]::SetText($l -join "`r`n"); Show-Toast $(if ($l.Count -eq 1) { '1 line copied.' } else { '{0} lines copied.' -f $l.Count }) 3 } catch { Show-Toast 'Another program is using the clipboard. Try again.' }
}

function Update-JobBar {
    $main = if ($script:Lanes.main) { $script:Lanes.main.Work } else { $null }
    if (-not $main) {
        if ($UI.JobBar.Visibility -ne 'Collapsed' -and $UI.JobLog.Visibility -ne 'Visible') { $UI.JobBar.Visibility = 'Collapsed' }
        if ($script:BarFor) {
            $script:BarFor = $null
            $UI.JobText.Text = 'Done'; $UI.JobPct.Text = ''; Set-Bar $UI.JobProg 100; $UI.JobStop.Content = 'Close'; $UI.JobStop.IsEnabled = $true
            Set-JobLog $script:LastLog
        }
        return
    }
    if ($script:BarFor -ne $main) {
        $script:BarFor = $main; $script:BarSince = Get-Date; $script:BarLen = -1; $UI.JobProg.Visibility = 'Visible'
        $UI.JobStop.Content = 'Stop'; $UI.JobStop.IsEnabled = $true
        $UI.JobList.Visibility = 'Collapsed'; $UI.JobLog.Height = 150
    }
    # Very short jobs (one switch) do not flash the bar
    if ($UI.JobBar.Visibility -ne 'Visible' -and ((Get-Date) - $script:BarSince).TotalMilliseconds -gt 350) { $UI.JobBar.Visibility = 'Visible'; Start-Move $UI.JobBar 180 -Y 16 -Fade 0 }
    $more = @($script:Waiting | Where-Object { $_.Lane -eq 'main' }).Count
    $t = [string]$main.Job.Label
    if ($main.Job.Stop -eq 1) { $t = 'Stopping after this step: ' + $t } elseif ($main.Job.Stop -ge 2) { $t = 'Stopping' }
    if ($more -gt 0) { $t += '   (' + $more + ' waiting)' }
    if ($UI.JobText.Text -ne $t) { $UI.JobText.Text = $t }
    $p = [int]$main.Job.Pct
    $t = if ($p -ge 0) { "$p%" } else { '' }
    if ($UI.JobPct.Text -ne $t) { $UI.JobPct.Text = $t }
    Set-Bar $UI.JobProg ([math]::Max(0, $p))
    if ($UI.JobLog.Visibility -eq 'Visible' -and $main.Lines.Count -ne $script:BarLen) {
        $script:BarLen = $main.Lines.Count
        Set-JobLog $main.Lines
    }
}
