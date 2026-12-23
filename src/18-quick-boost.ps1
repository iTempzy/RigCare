# ------------------------------------------------------------- [Q] quick boost --

function Show-QuickHelp {
    Show-Help 'QUICK BOOST' @('The safe basics in one go. It shows the list first and changes nothing',
                              'until you press Y.') @(
        @('1. Cleanup', 'The same as PC Cleanup: temp files, caches, crash dumps and leftovers.',
          'Your files, game saves, passwords, logins and history are never touched.',
          'Apps that are open are skipped (press C to close them first).'),
        @('2. Old shader files', 'The same as Shader Cleanup: only shader files your games have not',
          'used for 30 days or more (90 on some PCs). Recent ones stay.'),
        @('3. Recommended tweaks', 'The tweaks Speed Tweaks ticks for this PC. The old settings are saved',
          'first, and Speed Tweaks > R puts them all back. A System Restore point',
          'is made first too, when Windows allows one.'),
        @('Not in Quick Boost', 'The Recycle Bin, Fortnite replays, the deep Windows Update cleanup, the',
          'telemetry and power plan tweaks, startup apps and bloatware. Those are',
          'your choice, so they stay in their own menus.'))
}

function Get-QuickMeaning($Freed, $Tweaks) {
    $l = @()
    if ($Freed -gt 0) { $l += 'More free space, so Windows has room for updates and its page file.' }
    if (@($Tweaks).Count -gt 0) { $l += 'The tweaks remove small slowdowns and make aim and input more steady.' }
    $l += 'None of this raises FPS by a lot by itself. Browsers and games can load a'
    $l += 'little slower the first time, while they rebuild their caches and shaders.'
    $l += 'The big wins are in Speed Tweaks > PC check: RAM speed (XMP / EXPO), the'
    $l += 'right refresh rate and an up-to-date graphics driver.'
    if (@($Tweaks).Count -gt 0) { $l += 'Undo the tweaks any time: Speed Tweaks > R.' }
    return $l
}

function Invoke-QuickBoost {
    $targets = $null; $shaders = $null; $tweaks = @(); $script:CloseNote = ''
    while ($true) {
        Show-Screen 'QUICK BOOST' $true
        Say '   The safe basics in one go: cleanup, old shader files and the recommended'
        Say '   tweaks for this PC. It shows the list first. Nothing changes until you press Y.'
        Say ''

        if ($null -eq $targets) {
            $targets = @(Get-CleanupTargets)
            Measure-Targets $targets
            $shaders = $null
            if (@(Get-ShaderFolders).Count -gt 0) { $shaders = Get-OldShaders }
            Clear-ProgressLine
            $script:PagefileOff = Test-PagefileOff
            # Telemetry and the power plan stay a choice in Speed Tweaks
            $tweaks = @(Get-Tweaks (Get-PcInfo) | Where-Object { $_.Selected -and -not $_.Done -and $_.Id -ne 'telemetry' -and $_.Id -ne 'power' })
        }

        $main = @($targets | Where-Object { -not $_.Optional })
        $clean = 0.0
        foreach ($t in $main) { $clean += $t.Bytes }
        $shBytes = 0.0; $shDays = 30
        if ($shaders) { $shBytes = $shaders.OldBytes; $shDays = $shaders.Days }
        $openApps = @($main | Where-Object { $_.Open } | ForEach-Object { $_.App } | Select-Object -Unique)

        Say '   What it will do' White
        $c = if ($clean -gt 0) { 'Green' } else { 'DarkGray' }
        Show-Row '1. Clean temp files, caches and leftovers' (Format-Col $clean) $c 'Gray' 46
        $c = if ($shBytes -gt 0) { 'Green' } else { 'DarkGray' }
        Show-Row ('2. Old shader files (not used {0}+ days)' -f $shDays) (Format-Col $shBytes) $c 'Gray' 46
        if ($tweaks.Count -gt 0) {
            Show-Row '3. Recommended tweaks' ('{0,9}' -f ('{0} to do' -f $tweaks.Count)) Cyan 'Gray' 46
            foreach ($t in $tweaks) {
                Write-Host ('      {0,-34}' -f $t.Name) -ForegroundColor White -NoNewline
                Write-Host $t.Why -ForegroundColor DarkGray
            }
            Say ''
            Say '   The old settings are saved first (Speed Tweaks > R puts them back), and' DarkGray
            Say '   a System Restore point is made first when Windows allows one.' DarkGray
            if (@($tweaks | Where-Object { $_.Restart }).Count -gt 0) { Say '   Some of these tweaks need a restart to finish.' DarkGray }
        } else {
            Show-Row '3. Recommended tweaks' ('{0,9}' -f 'all done') DarkGray 'Gray' 46
        }
        if ($script:CloseNote) {
            Say ''
            Say ('   ' + $script:CloseNote) Green
            $script:CloseNote = ''
        }
        if ($openApps.Count -gt 0) {
            Say ''
            Say ('   Open right now, so their caches are skipped: ' + ($openApps -join ', ')) Yellow
            Say '   Press C to close them first (it asks before closing anything).' Yellow
        }
        Say ''
        $keys = @('n', 'esc', '?')
        $opts = @()
        if ($clean -le 0 -and $shBytes -le 0 -and $tweaks.Count -eq 0) {
            if ($openApps.Count -eq 0) { Say '   Nothing to do: this PC is already boosted.' Green; Say '' }
        } else {
            $keys += 'y'
            $opts += 'Y', 'Boost now'
        }
        if ($openApps.Count -gt 0) { $keys += 'c'; $opts += 'C', 'Close open apps' }
        $opts += '?', 'What does this do?', 'N', 'Back'
        Show-Keys @opts
        $k = Read-Choice $keys
        if ($k -eq '?') { Show-QuickHelp; continue }
        if ($k -eq 'c') {
            $closed = @(Close-OpenApps @($main | Where-Object { $_.Open }))
            if ($closed.Count -gt 0) {
                Show-Screen 'QUICK BOOST' $true
                Measure-Targets $closed 'Scanning again'
                Clear-ProgressLine
            }
            continue
        }
        if ($k -ne 'y') { return }
        break
    }

    Show-Screen 'QUICK BOOST' $true
    if ($tweaks.Count -gt 0) { Invoke-RestorePoint; Say '' }

    # 1. Cleanup (each app is checked again: one opened since the scan is skipped)
    $run = @($main | Where-Object { $_.Bytes -gt 0 })
    $cleanFreed = 0.0
    $i = 0
    foreach ($t in $run) {
        $i++
        Show-Progress $i $run.Count ('Cleaning: ' + $t.Name)
        $t.Open = Get-OpenApp $t
        if ($t.Open) { continue }
        $t.Freed = Invoke-Target $t $true
        $cleanFreed += $t.Freed
    }
    Clear-ProgressLine

    # 2. Old shader files
    $sh = $null
    if ($shaders -and $shaders.Old.Count -gt 0) {
        $sh = Remove-OldShaders $shaders
        Clear-ProgressLine
    }

    # 3. Tweaks
    $tw = $null
    if ($tweaks.Count -gt 0) {
        Say '   Applying the tweaks...' White
        Say ''
        $tw = Invoke-TweakList $tweaks
    }

    Show-Screen 'QUICK BOOST DONE' $true
    Show-Row 'Cleanup' (Format-Col $cleanFreed) Green 'Gray' 46
    $shFreed = 0.0
    if ($sh) {
        $shFreed = $sh.Bytes
        Show-Row 'Old shader files' (Format-Col $shFreed) Green 'Gray' 46
    }
    $small = ('{0} now has {1} free' -f $env:SystemDrive, (Format-Size (Get-FreeBytes)))
    if ($tw) {
        Say ''
        foreach ($t in $tweaks) {
            if ($tw.Done -contains $t) { Say-Parts '   OK  ' Green $t.Name White }
            else { Say-Parts '   !!  ' Red $t.Name White '   could not be changed on this PC' DarkGray }
        }
        $small = ('{0} tweaks applied' -f $tw.Good)
    }
    $freed = $cleanFreed + $shFreed
    Show-Box ('FREED ' + (Format-Size $freed)) $small
    if ($tw -and $tw.Restart) { Say ''; Say '   Restart your PC to finish the tweaks.' Yellow }
    $doneTweaks = @()
    if ($tw) { $doneTweaks = $tw.Done }
    Show-Meaning (Get-QuickMeaning $freed $doneTweaks)

    # Read after the tweaks, which save their own date
    $state = Get-State
    $state.LastPc = (Get-Date).ToString('s')
    if ($shaders) { $state.LastShader = (Get-Date).ToString('s') }
    $state.TotalFreed = [double]$state.TotalFreed + $freed
    Save-State $state
    Wait-Back
}
