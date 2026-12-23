# ------------------------------------------------------------------- cleanup --

# Everything the Clean page lists, measured
function Get-CleanScan {
    $targets = @(Get-CleanupTargets)
    Measure-Targets $targets
    $shaders = $null
    if (@(Get-ShaderFolders).Count -gt 0) { $shaders = Get-OldShaders }
    $st = Get-State
    # Looked, and no old shader files are there: that is as good as cleaned
    if (-not $shaders -or $shaders.OldBytes -le 0) { $st.LastShader = (Get-Date).ToString('s'); Save-State $st }
    $days = Get-DaysSince $st.LastDeep
    return [pscustomobject]@{ Targets = $targets; Shaders = $shaders; Recycle = (Get-RecycleBytes)
                              DeepDays = $days; WindowsOld = (Test-Path -LiteralPath "$env:SystemDrive\Windows.old") }
}

# What a cleanup deleted, one line per file with its full path: shown in the details
# while it runs, and saved as last-clean.txt next to RigCare's other data (only the last one).
# GoneN counts what was really deleted: a cleanup that deleted nothing replaces no list
$script:Gone = $null; $script:GoneN = 0; $script:GoneSum = 0.0; $script:GoneTime = $null

function Add-GoneLine([string]$Line) { $script:Gone.Add($Line); Write-JobLog $Line }

# -1 bytes: a folder that is empty now, or a link to one
function Add-Gone([string]$Path, [double]$Bytes) {
    $script:GoneN++; $script:GoneSum += [math]::Max(0.0, $Bytes)
    $s = if ($Bytes -lt 0) { 'folder' } elseif ($Bytes -eq 0) { '0 KB' } else { Format-Size $Bytes }
    Add-GoneLine ('{0,9}   {1}' -f $s, $Path)
}

function Add-GoneEnd([double]$Bytes, [int]$Files, [int]$Busy) {
    $t = '{0,9}   {1} in {2}' -f 'Total', $(if ($Bytes -gt 0) { Format-Size $Bytes } else { '0 KB' }), $(if ($Files -eq 1) { '1 file' } else { '{0:N0} files' -f $Files })
    if ($Busy -gt 0) { $t += $(if ($Busy -eq 1) { '. 1 more is in use or protected, so it stays' } else { '. {0:N0} more are in use or protected, so they stay' -f $Busy }) }
    Add-GoneLine $t
}

# The name and place a file or folder in the Recycle Bin had: its $I file knows it
function Get-RecycleName([IO.FileSystemInfo]$Item) {
    try {
        $b = [IO.File]::ReadAllBytes((Join-Path (Split-Path -Parent $Item.FullName) ('$I' + $Item.Name.Substring(2))))
        # Windows 10 and later write the length of the path first, older ones always 520 bytes
        if ([BitConverter]::ToInt64($b, 0) -eq 2) { $at = 28; $n = [BitConverter]::ToInt32($b, 24) * 2 } else { $at = 24; $n = 520 }
        $p = [Text.Encoding]::Unicode.GetString($b, $at, [math]::Max(0, [math]::Min($n, $b.Length - $at))).Split([char]0)[0]
        if ($p) { return $p }
    } catch {}
    return $Item.FullName + ' (its old name is not known)'
}

# One file or folder with everything in it, as it was called before: what is inside first
function Add-RecycleItem($List, [IO.FileSystemInfo]$Item, [string]$Path) {
    $x = [pscustomobject]@{ Path = $Path; Now = $Item.FullName; Folder = ($Item -is [IO.DirectoryInfo]); Bytes = -1.0 }
    if (-not $x.Folder) { $x.Bytes = [double]$Item.Length }
    elseif (-not ($Item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        $kids = @(); try { $kids = $Item.GetFileSystemInfos() } catch { $x.Path += ' (could not be read, so its files are not listed)' }
        foreach ($k in $kids) { Add-RecycleItem $List $k ($Path + '\' + $k.Name) }
    }
    $List.Add($x)
}

# What is in the Recycle Bin, with the place each file came from
function Get-RecycleItems {
    $list = New-Object System.Collections.Generic.List[object]
    foreach ($dir in @(Get-RecycleFolders)) {
        $kids = @(); try { $kids = $dir.GetFileSystemInfos() } catch {}
        foreach ($k in $kids) { if ($k.Name -ne 'desktop.ini' -and $k.Name -notlike '$I*') { Add-RecycleItem $list $k (Get-RecycleName $k) } }
    }
    return , $list
}

# Returns the path of the saved list, or '' when nothing was deleted or it could not be saved
function Save-GoneList([double]$Freed) {
    if ($script:GoneN -eq 0 -and $Freed -le 0) { return '' }
    $f = Join-Path (Split-Path -Parent $script:StateFile) 'last-clean.txt'
    $head = @(('RigCare by Temp: what the cleanup of {0} deleted' -f (Get-Date).ToString('yyyy-MM-dd HH:mm')), ('Freed: ' + (Format-Size $Freed)), 'This list is only on this PC. The next cleanup replaces it.', '')
    $script:GoneTime = Get-Date
    try { Write-SmallFile $f ([string][char]0xFEFF + (@($head) + $script:Gone.ToArray() -join "`r`n") + "`r`n"); return $f } catch { return '' }
}

# Cleans what was ticked. Each app is checked again right before its turn: one
# opened since the scan is skipped.
function Invoke-CleanRun($Targets, $Shaders, [bool]$Recycle, [bool]$Deep) {
    $script:Gone = New-Object System.Collections.Generic.List[string]
    $script:GoneN = 0; $script:GoneSum = 0.0; $script:GoneTime = Get-Date
    try { return (Invoke-CleanSteps $Targets $Shaders $Recycle $Deep) }
    catch { [void](Save-GoneList $script:GoneSum); throw }
    finally { $script:Gone = $null }
}

# Between two steps, at most every 3 seconds: when the PC goes off now, the list is not lost
function Save-GoneSoFar([switch]$Now) {
    if ($script:GoneN -gt 0 -and ($Now -or ((Get-Date) - $script:GoneTime).TotalSeconds -ge 3)) { [void](Save-GoneList $script:GoneSum) }
}

function Invoke-CleanSteps($Targets, $Shaders, [bool]$Recycle, [bool]$Deep) {
    $res = [pscustomobject]@{ Freed = 0.0; Rows = @(); Skipped = @(); Stopped = $false; Files = 0; List = '' }
    $i = 0
    foreach ($t in @($Targets)) {
        if (Test-JobStop) { $res.Stopped = $true; break }
        $i++
        Show-Progress $i @($Targets).Count ('Cleaning: ' + $t.Name)
        $t.Open = Get-OpenApp $t
        if ($t.Open) { $res.Skipped += $t.App; continue }
        $script:Files = 0; $script:InUse = 0
        Add-GoneLine ('--- ' + $t.Name)
        $t.Freed = Invoke-Target $t $true
        $res.Freed += $t.Freed; $res.Files += $script:Files
        $res.Rows += [pscustomobject]@{ Name = $t.Name; Bytes = $t.Freed }
        if ($t.Special -eq 'do') { Add-GoneLine ('{0,9}   removed by Windows itself, which does not say which files they were' -f (Format-Size $t.Freed)) }
        else { Add-GoneEnd $t.Freed $script:Files $script:InUse }
        Save-GoneSoFar
    }
    if (Test-JobStop 'now') { $res.Stopped = $true }
    $state = Get-State
    if (@($Targets).Count -gt 0 -and -not $res.Stopped) { $state.LastPc = (Get-Date).ToString('s') }
    # Stop during the last step means: nothing after it either
    if (($Shaders -or $Recycle -or $Deep) -and (Test-JobStop)) { $res.Stopped = $true }
    if ($Shaders -and -not $res.Stopped) {
        if (@($Shaders.Old).Count -gt 0) {
            Add-GoneLine '--- Old shader files'
            $x = Remove-OldShaders $Shaders
            $res.Freed += $x.Bytes; $res.Files += $x.Files
            $res.Rows += [pscustomobject]@{ Name = 'Old shader files'; Bytes = $x.Bytes }
            Add-GoneEnd $x.Bytes $x.Files $x.Busy
            Save-GoneSoFar
        }
        $state.LastShader = (Get-Date).ToString('s')
    }
    if (($Recycle -or $Deep) -and (Test-JobStop)) { $res.Stopped = $true }
    if ($Recycle -and -not $res.Stopped) {
        Show-Progress 1 1 'Cleaning: Recycle Bin'
        $before = Get-RecycleBytes
        Add-GoneLine '--- Recycle Bin (where each one was before)'
        $was = Get-RecycleItems
        # Listed below with the names they had, not the ones they have in the bin
        $list = $script:Gone; $script:Gone = $null
        try { Clear-Recycle } finally { $script:Gone = $list }
        $n = 0; $busy = 0
        foreach ($x in $was) {
            if ($(if ($x.Folder) { [IO.Directory]::Exists($x.Now) } else { [IO.File]::Exists($x.Now) })) { if (-not $x.Folder) { $busy++ }; continue }
            Add-Gone $x.Path $x.Bytes
            if (-not $x.Folder) { $n++ }
        }
        $b = [math]::Max(0.0, $before - (Get-RecycleBytes))
        $res.Freed += $b
        $res.Rows += [pscustomobject]@{ Name = 'Recycle Bin'; Bytes = $b }
        $res.Files += $n
        Add-GoneEnd $b $n $busy
    }
    if ($Deep -and (Test-JobStop)) { $res.Stopped = $true }
    if ($Deep -and -not $res.Stopped) {
        # This one can take many minutes
        Save-GoneSoFar -Now
        $c0 = Get-FreeBytes
        Add-GoneLine '--- Deep Windows Update cleanup'
        $run = Invoke-ToolRun "$env:SystemRoot\System32\dism.exe" '/Online /Cleanup-Image /StartComponentCleanup /NoRestart' 'Deep Windows Update cleanup'
        if (Test-JobStop) { $res.Stopped = $true }
        if ((Get-DismVerdict $run) -eq 'ok') {
            $b = [math]::Max(0.0, (Get-FreeBytes) - $c0)
            $res.Freed += $b
            $res.Rows += [pscustomobject]@{ Name = 'Deep Windows Update cleanup'; Bytes = $b }
            $state.LastDeep = (Get-Date).ToString('s')
            Add-GoneLine ('{0,9}   removed by Windows'' own tool, which does not say which files they were' -f (Format-Size $b))
        } elseif (-not $res.Stopped) { $res.Rows += [pscustomobject]@{ Name = 'Deep Windows Update cleanup did not finish'; Bytes = 0.0 } }
    }
    $state.TotalFreed = [double]$state.TotalFreed + $res.Freed
    Save-State $state
    $res.Skipped = @($res.Skipped | Select-Object -Unique)
    foreach ($n in $res.Skipped) { Add-GoneLine ('--- {0} was open, so nothing of it was deleted' -f $n) }
    $res.List = Save-GoneList $res.Freed
    return $res
}

# Closes apps by process name: asks each one to close like clicking its X.
# With $Force, what is still open after that is ended. Windows parts, anti-cheat and
# what this window runs in are never closed. $Cache: only Google's own chrome.exe counts
# as Chrome. Returns what is still open, each with the reason.
function Close-ByName([string[]]$Names, [bool]$Force, [bool]$Cache = $false) {
    $safe = @($Names | Where-Object { $_ -and $script:NeverClose -notcontains $_ })
    if ($safe.Count -eq 0) { return @($Names | Where-Object { $_ } | ForEach-Object { [pscustomobject]@{ Name = $_; Why = 'never' } }) }
    $protect = Get-ProtectedIds
    $all = { @(Get-Process -Name $safe -ErrorAction SilentlyContinue |
               Where-Object { $_.SessionId -eq $script:U.Session -and $script:NeverClose -notcontains $_.ProcessName -and -not ($Cache -and (Test-OtherChrome $_)) }) }
    $get = { @(& $all | Where-Object { $protect -notcontains $_.Id }) }
    # A browser with many windows closes them one by one: while they get fewer it has more
    # time, at most 20 seconds
    $end = (Get-Date).AddSeconds(20); $until = (Get-Date).AddSeconds(6); $n = [int]::MaxValue
    while ((Get-Date) -lt $until -and (Get-Date) -lt $end) {
        $left = @(& $get)
        if ($left.Count -eq 0) { break }
        if ($left.Count -lt $n) { $until = (Get-Date).AddSeconds(6); $n = $left.Count }
        foreach ($p in $left) { if ($p.MainWindowHandle -ne [IntPtr]::Zero) { try { [void]$p.CloseMainWindow() } catch {} } }
        Start-Sleep -Milliseconds 700
    }
    $why = 'open'
    if ($Force -and @(& $get).Count -gt 0) { $w = Stop-AppProcs $get; if ($w) { $why = $w } }
    $mine = @(& $get | ForEach-Object { $_.ProcessName })
    return @(& $all | ForEach-Object { $_.ProcessName } | Select-Object -Unique | ForEach-Object { [pscustomobject]@{ Name = $_; Why = $(if ($mine -contains $_) { $why } else { 'inside' }) } })
}

# Quick Boost: what it would do on this PC. The tweaks are the ones the Tweaks
# page recommends and that are not on yet.
function Get-QuickPlan {
    $scan = Get-CleanScan
    $tw = @(Get-TweakRows | Where-Object { $_.Rec -and -not $_.On -and -not $_.Lock })
    return [pscustomobject]@{ Scan = $scan; Tweaks = $tw }
}

function Invoke-QuickRun($Plan, [bool]$RestorePoint) {
    $tw = Invoke-TweakSet $Plan.Tweaks ($RestorePoint -and @($Plan.Tweaks).Count -gt 0)
    $run = @($Plan.Scan.Targets | Where-Object { -not $_.Optional -and $_.Bytes -gt 0 })
    $cl = Invoke-CleanRun $run $Plan.Scan.Shaders $false $false
    return [pscustomobject]@{ Tweaks = $tw; Clean = $cl }
}
