# ------------------------------------------------------------------ home page --

function Update-Home {
    $s = Get-State
    # Say and Say2 are what the line shows. Later: it is on the list, but nothing is waiting for it.
    $pic = @{ 'Clean up' = 'iClean'; 'Virus scan' = 'iScan'; 'Old shader files' = 'iShader'; 'Tweaks' = 'iTweaks'; 'App updates' = 'iUpdate'; 'Windows health scan' = 'iHealth'; 'Restart' = 'iRestart' }
    $box = {
        param([string]$Name, [string]$When, [string]$Cmd, [string]$CmdText, [string]$State, [string]$Stamp, [string]$Stamp2, [string]$Say = $Stamp, [string]$Say2 = $Stamp2, [bool]$Later = $false)
        New-UiRow @{ Name = $Name; When = $When; Cmd = $Cmd; CmdText = $CmdText; State = $State; Stamp = $Stamp; Stamp2 = $Stamp2; Say = $(if ($State -eq 'wait') { 'Checking' } else { $Say }); Say2 = $Say2; Later = $Later; Shape = $script:Win.FindResource($pic[$Name]) }
    }
    $done = {
        param([string]$Name, [string]$When, $Last, [int]$Every, [string]$Cmd, [string]$CmdText)
        $d = Get-DaysSince $Last
        if ($null -eq $d) { & $box $Name $When $Cmd $CmdText 'due' 'Not done yet' '' }
        elseif ($d -ge $Every) { & $box $Name $When $Cmd $CmdText 'due' 'Due now' ('last done ' + (Get-AgoText $d)) 'Due now' ('Last done ' + (Get-AgoText $d)) }
        else { $t = Get-DateText ([datetime]$Last); & $box $Name $When $Cmd $CmdText 'done' 'SERVICED' $t.ToUpper() 'Done' $t }
    }
    $b = @()
    $b += & $done 'Clean up' 'Once a month' $s.LastPc 30 'go:clean' 'Clean up'
    $b += & $done 'Old shader files' 'Every 3 months' $s.LastShader 90 'go:clean' 'Clean up'
    $b += & $done 'Virus scan' 'Once a month' $s.LastScan 30 'go:scan' 'Scan'
    if ($script:TweakRows) {
        $rec = @($script:TweakRows | Where-Object { $_.Rec }); $left = @($rec | Where-Object { -not $_.On -and -not $_.Lock }).Count; $on = @($rec | Where-Object { $_.On }).Count
        if ($left -eq 0) { $b += & $box 'Tweaks' 'Once, and after a big Windows update' 'go:tweaks' 'Open tweaks' 'done' 'ALL SET' ('{0} OF {1} ON' -f $on, $rec.Count) 'All set' ('{0} of {1} on' -f $on, $rec.Count) }
        else { $b += & $box 'Tweaks' 'Once, and after a big Windows update' 'go:tweaks' 'Open tweaks' 'due' ('{0} to switch on' -f $left) ('{0} of {1} are on' -f $on, $rec.Count) }
    } else { $b += & $box 'Tweaks' 'Once, and after a big Windows update' 'go:tweaks' 'Open tweaks' 'wait' '' '' }
    if ($script:AppState) {
        $n = @($script:AppState.Updates).Count
        if (-not $script:AppState.Winget) { $b += & $box 'App updates' 'Once a month' 'go:repair' 'Fix winget' 'due' 'Cannot check' 'winget is missing' }
        elseif (-not $script:AppState.Ok) { $b += & $box 'App updates' 'Once a month' 'apps:reload' 'Check again' 'due' 'Cannot check' 'winget did not answer' }
        elseif ($n -eq 0) { $t = Get-DateText (Get-Date); $b += & $box 'App updates' 'Once a month' 'home:updates' 'Open apps' 'done' 'UP TO DATE' $t.ToUpper() 'Up to date' $t }
        else { $b += & $box 'App updates' 'Once a month' 'home:updates' 'See the updates' 'due' $(if ($n -eq 1) { '1 update' } else { "$n updates" }) 'ready to install' $(if ($n -eq 1) { '1 update' } else { "$n updates" }) 'Ready to install' }
    } else { $b += & $box 'App updates' 'Once a month' 'home:updates' 'See the updates' 'wait' '' '' }
    $h = Get-DaysSince $s.LastHealth
    if ($null -eq $h) { $b += & $box 'Windows health scan' 'When Windows crashes or acts strange' 'go:repair' 'Open repair' 'due' 'No scan yet' 'fine if all works well' 'No scan yet' 'Fine if all works well' $true }
    else { $t = Get-DateText ([datetime]$s.LastHealth); $b += & $box 'Windows health scan' 'When Windows crashes or acts strange' 'go:repair' 'Open repair' 'done' 'SCANNED' $t.ToUpper() 'Done' $t }
    $boot = $script:LastBoot
    $up = if ($boot) { [int][math]::Floor(((Get-Date) - $boot).TotalDays) } else { 0 }
    if (-not $boot) { $b += & $box 'Restart' 'Once a week. Shut down does not count' 'home:restart' 'Restart' 'wait' '' '' }
    elseif ($up -ge 7) { $b += & $box 'Restart' 'Once a week. Shut down does not count' 'home:restart' 'Restart' 'due' 'Due now' ('last one ' + (Get-AgoText $up)) 'Due now' ('Last one ' + (Get-AgoText $up)) }
    else { $t = Get-DateText $boot; $b += & $box 'Restart' 'Once a week. Shut down does not count' 'home:restart' 'Restart' 'done' 'RESTARTED' $t.ToUpper() 'Done' $t }
    # The first line: how this PC is doing, from the same list
    $due = @($b | Where-Object { $_.State -eq 'due' -and -not $_.Later } | ForEach-Object { ([string]$_.Name).ToLower() })
    $wait = @($b | Where-Object { $_.State -eq 'wait' }).Count
    $names = if ($due.Count -gt 1) { ($due[0..($due.Count - 2)] -join ', ') + ' and ' + $due[-1] } else { [string]$due }
    $UI.HomeTitle.Text = if ($due.Count -eq 0) { if ($wait) { 'Checking this PC' } else { 'This PC is up to date' } } elseif ($due.Count -eq 1) { '1 job is due on this PC' } else { "$($due.Count) jobs are due on this PC" }
    $UI.HomeSay.Text = if ($due.Count) { $names.Substring(0, 1).ToUpper() + $names.Substring(1) + $(if ($wait) { '. Still checking the rest.' } elseif ($due.Count -lt 5) { '. The rest is fine for now.' } else { '.' }) } elseif ($wait) { 'This takes a few seconds.' } else { 'No job on the list is due.' }
    Set-Rows $UI.HomeBoxes $b
    $UI.HomeFreed.Text = if ([double]$s.TotalFreed -gt 0) { 'RigCare has freed ' + (Format-Size ([double]$s.TotalFreed)) + ' on this PC so far.' } else { '' }
}

function Update-Drives($Drives) {
    Set-Rows $UI.HomeDrives @(foreach ($d in @($Drives)) {
        $used = 100 - [double]$d.Free / [math]::Max(1.0, [double]$d.Size) * 100
        $n = if ($d.Label) { '{0} ({1})' -f $d.Label, $d.Id } else { $d.Id }
        New-UiRow @{ Name = $n; Text = ('{0} free of {1}' -f (Format-Size $d.Free), (Format-Size $d.Size)); Pct = [double]$used; Kind = $(if ($used -gt 88) { 'warn' } else { 'ok' }) }
    })
}

function Start-HomeLoad { Start-PcLoad; Start-TweakLoad; Start-AppLoad }

# How updates arrive can have changed: read it again for the Windows page and Home
function Update-UpdateInfo {
    if ($script:PageNow -eq 'windows') { Start-WindowsLoad } else { $script:Seen['windows'] = $false }
    Start-PcLoad $true
}

function Start-PcLoad([bool]$Again = $false) {
    [void](Start-Work 'Looking at this PC' @'
$pc = Get-PcInfo
$script:PcSeen = $pc; $script:PcSeenAge = [Diagnostics.Stopwatch]::StartNew()
$script:IsLaptop = $pc.Laptop
$dr = @(Get-Drives | ForEach-Object { [pscustomobject]@{ Id = $_.DeviceID; Label = [string]$_.VolumeName; Free = [double]$_.FreeSpace; Size = [double]$_.Size } })
$gpu = @($pc.Gpus | ForEach-Object { Get-ShortGpu $_.Name })
$boot = $null; try { $boot = (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).LastBootUpTime } catch {}
$upd = $null; try { $upd = Get-UpdateState } catch {}
[pscustomobject]@{ Boot = $boot; Update = $upd; Pc = $pc; Drives = $dr; Line = ('{0}, {1}, {2} GB RAM' -f $pc.Cpu, ($gpu -join ' + '), $pc.RamGB); Tier = (Get-GpuTier $pc); Checks = @(Get-PcChecks $pc) }
'@ $null {
        param($r, $again)
        $script:PcNow = $r
        $script:LastBoot = $r.Boot
        Update-Home
        $UI.HomePc.Text = $r.Line
        Update-Drives $r.Drives
        $UI.CheckWait.Visibility = 'Collapsed'
        # What needs a look comes first
        $order = @{ warn = 0; info = 2; ok = 1 }
        $upd = @(if ($r.Update -and $r.Update.Far) { New-UiRow @{ Kind = 'warn'; Name = ('Windows updates are paused until {0}' -f (Get-DateText $r.Update.Until)); Text = 'No security fixes arrive until then. Pick "Windows default" to end the pause.'; Cmd = 'go:windows'; CmdText = 'Open' } }
                 elseif ($r.Update -and $r.Update.Id -eq 'off') { New-UiRow @{ Kind = 'warn'; Name = 'Windows updates are switched off'; Text = 'Another tool switched the Windows Update service off, so no security fixes arrive. "Fix Windows Update" switches it on again.'; Cmd = 'go:repair'; CmdText = 'Open' } }
                 elseif ($r.Update -and @($r.Update.Found | Where-Object { $_ -match '^(WUServer = |(NoAutoUpdate|DisableWindowsUpdateAccess|DoNotConnect\w+) = 1$)' }).Count -gt 0) { New-UiRow @{ Kind = 'warn'; Name = 'A rule on this PC blocks Windows updates'; Text = 'No security fixes arrive. Pick "Windows default" to remove the rule.'; Cmd = 'go:windows'; CmdText = 'Open' } })
        Set-Rows $UI.HomeChecks @($upd + @($r.Checks | Where-Object { $_.Text -notmatch 'press G for the GPU guide' } | Sort-Object { $order[[string]$_.Kind] } | ForEach-Object {
            $h = ([string]$_.Hint).Replace('The "Page file back on" tweak below fixes it.', 'The "Page file back on" tweak fixes it.')
            New-UiRow @{ Kind = $_.Kind; Name = $_.Text; Text = $h } }))
        # Someone can have opened another guide since
        if ($r.Tier -and -not $again) { Show-Guide $r.Tier }
    } 'look' $null $Again)
}
