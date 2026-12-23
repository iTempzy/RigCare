# ----------------------------------------------------- Windows health scan --

# Windows is waiting for a restart to finish a repair or update: SFC cannot work until then
function Test-RepairPending {
    return (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending')
}

# What a tool printed: SFC writes UTF-16, DISM the console code page
function ConvertFrom-ToolBytes([byte[]]$Bytes) {
    if (-not $Bytes -or $Bytes.Length -eq 0) { return '' }
    # Console text never holds a zero byte; UTF-16 always does (spaces, digits, line ends), in every language
    if ([Array]::IndexOf($Bytes, [byte]0) -ge 0) { return [Text.Encoding]::Unicode.GetString($Bytes).Replace([string][char]0, '') }
    $enc = [Text.Encoding]::Default
    try { $enc = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage) } catch {}
    return $enc.GetString($Bytes)
}

# Runs a Windows tool, shows its progress as a bar, and returns its exit code and text
function Invoke-ToolRun([string]$Exe, [string]$ArgLine, [string]$Label) {
    $r = [pscustomobject]@{ Code = $null; Text = '' }
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe; $psi.Arguments = $ArgLine
    $psi.UseShellExecute = $false; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    try { $p = [Diagnostics.Process]::Start($psi) } catch { $r.Text = $_.Exception.Message; return $r }
    # Error text is read in the background, so a full pipe never blocks the tool
    # and it does not print over the progress bar
    $errMs = New-Object IO.MemoryStream
    $errTask = $null
    try { $errTask = $p.StandardError.BaseStream.CopyToAsync($errMs) } catch {}
    $ms = New-Object IO.MemoryStream
    $buf = New-Object byte[] 8192
    $stream = $p.StandardOutput.BaseStream
    $t0 = Get-Date; $pct = 0.0
    $task = $stream.ReadAsync($buf, 0, $buf.Length)
    while ($true) {
        $got = $false
        try { $got = $task.Wait(500) } catch { break }
        if ($got) {
            $n = $task.Result
            if ($n -le 0) { break }
            $ms.Write($buf, 0, $n)
            # Only the newest 512 bytes are read for the percentage. They start on an even
            # byte, so UTF-16 text (SFC) is never cut in the middle of a letter.
            $start = [math]::Max(0, [int]$ms.Length - 512); $start -= $start % 2
            $tail = New-Object byte[] ([int]$ms.Length - $start)
            [Array]::Copy($ms.GetBuffer(), $start, $tail, 0, $tail.Length)
            $m = [regex]::Matches((ConvertFrom-ToolBytes $tail), '(\d{1,3}(?:[.,]\d+)?)\s?%')
            if ($m.Count -gt 0) {
                $v = 0.0
                if ([double]::TryParse($m[$m.Count - 1].Groups[1].Value.Replace(',', '.'), [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$v) -and $v -le 100) { $pct = $v }
            }
            $task = $stream.ReadAsync($buf, 0, $buf.Length)
        }
        Show-Progress ([int]($pct * 10)) 1000 ('{0}, {1} min' -f $Label, [int]((Get-Date) - $t0).TotalMinutes)
        # Stopping DISM or SFC is safe: Windows keeps the files it had
        if (Test-JobStop) { try { $p.Kill() } catch {}; break }
    }
    $p.WaitForExit()
    if ($errTask) { try { [void]$errTask.Wait(5000) } catch {} }
    $r.Code = $p.ExitCode
    $r.Text = ConvertFrom-ToolBytes $ms.ToArray()
    $errText = ''
    try { $errText = (ConvertFrom-ToolBytes $errMs.ToArray()).Trim() } catch {}
    if ($errText) { $r.Text = ($r.Text.TrimEnd() + "`r`n" + $errText).Trim() }
    Clear-ProgressLine
    return $r
}

# The result a tool printed after its progress (its first sentences), to show as-is
function Get-ToolLastWords([string]$Text, [int]$MaxChars = 160) {
    $lines = @($Text -split "[`r`n]+" | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $last = -1
    for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '\d{1,3}([.,]\d+)?\s?%') { $last = $i } }
    $tail = @($lines | Select-Object -Skip ($last + 1))
    if ($tail.Count -eq 0) { return }
    $out = @(); $len = 0
    foreach ($s in ((($tail -join ' ') -replace '\s+', ' ') -split '(?<=\.)\s+')) {
        if ($out.Count -gt 0 -and $len + $s.Length -gt $MaxChars) { break }
        $out += $s; $len += $s.Length
    }
    return $out
}

# What DISM's result means: ok, source (no repair files), admin, or fail
function Get-DismVerdict($Run) {
    if ($null -eq $Run.Code) { return 'fail' }
    $c = [int]$Run.Code
    if ($c -eq 0 -or $c -eq 3010) { return 'ok' }
    if ($c -eq 740) { return 'admin' }
    # 0x800F081F, 0x800F0906, 0x800F0907, 0x800F0915, 0x800F0950: no repair files (internet, or a policy)
    if (@(-2146498529, -2146498298, -2146498297, -2146498283, -2146498224) -contains $c) { return 'source' }
    return 'fail'
}

# What SFC's result means. Its own sentence is read, because its exit code does
# not say. On Windows in another language, unknown: then its words are shown.
function Get-SfcVerdict($Run) {
    $t = [string]$Run.Text
    if ($t -match 'did not find any integrity violations') { return 'clean' }
    if ($t -match 'successfully repaired') { return 'repaired' }
    if ($t -match 'unable to fix some') { return 'notfixed' }
    if ($t -match 'requires reboot|pending') { return 'pending' }
    if ($t -match 'must be an administrator') { return 'admin' }
    if ($t -match 'could not perform the requested operation') { return 'fail' }
    if ($null -eq $Run.Code) { return 'fail' }
    return 'unknown'
}

# Asks Windows to restart in 30 seconds (A cancels), or cancels a restart
function Invoke-Shutdown([string[]]$ToolArgs) {
    & "$env:SystemRoot\System32\shutdown.exe" @ToolArgs 2>$null | Out-Null
    return $LASTEXITCODE
}

# Waits up to $Ms for a key. True if A was pressed.
function Wait-CancelKey([int]$Ms) {
    $until = (Get-Date).AddMilliseconds($Ms)
    while ((Get-Date) -lt $until) {
        $ready = $false
        try { $ready = [Console]::KeyAvailable } catch {}
        if ($ready -and (Read-Key) -eq 'a') { return $true }
        Start-Sleep -Milliseconds 100
    }
    return $false
}

function Start-Restart([string]$Why) {
    $code = Invoke-Shutdown @('/r', '/t', '30', '/c', ('RigCare: ' + $Why))
    if ($code -ne 0) {
        Say ''
        Say ('   Windows did not start the restart (code {0}). Restart from Start > Power.' -f $code) Yellow
        return
    }
    Say ''
    Say "   Closing this window or Ctrl+C won't cancel it. Press A or run: shutdown /a" Yellow
    for ($s = 30; $s -gt 0; $s--) {
        Write-Host ("`r   Restarting in {0,2} seconds. Save your work now. Press A to cancel. " -f $s) -ForegroundColor Yellow -NoNewline
        if (Wait-CancelKey 1000) {
            [void](Invoke-Shutdown @('/a'))
            Clear-ProgressLine
            Say '   Restart canceled. Restart later from Start > Power > Restart.' Green
            return
        }
    }
    Say ''
}

# "Restart now or later?" R starts a 30-second countdown that A can cancel.
function Ask-Restart([string]$Question, [string]$Why) {
    Say ''
    Say ('   ' + $Question) White
    Show-Keys 'R' 'Restart now' 'L' 'Later'
    $k = Read-Choice @('r', 'l', 'n', 'esc')
    if ($k -eq 'r') { Start-Restart $Why; return }
    Say '   OK. Restart when you are ready: Start > Power > Restart.' DarkGray
}

function Show-HealthHelp {
    Show-Help 'WINDOWS HEALTH SCAN' @('Two repair tools that come with Windows, run one after the other.') @(
        @('1. DISM', 'Checks the copy Windows keeps to repair itself, and fixes it with files from',
          'Windows Update. Needs internet. SFC uses this copy, so it runs first.'),
        @('2. SFC (sfc /scannow)', 'Checks every Windows system file and replaces the damaged ones with good',
          'copies.'),
        @('When to run it', 'When Windows crashes, freezes, shows errors, or an update keeps failing.',
          'Not needed on a PC that works fine: it does not make a healthy PC faster.'),
        @('Safe', 'Only Windows'' own files are checked. Your files, apps, games and settings',
          'are not touched. You can keep using the PC while it runs.'),
        @('Restart', 'After a repair, a restart finishes it. It asks you: now or later.'))
}

function Invoke-HealthScan {
  while ($true) {
    Show-Screen 'WINDOWS HEALTH SCAN' $true
    Say '   Checks Windows'' own system files and repairs the damaged ones, with two'
    Say '   tools built into Windows. Your files, apps, games and settings are not touched.'
    Say ''
    Show-Step 'wait' 'DISM' 'repairs the copy Windows fixes itself from     5-15 min'
    Show-Step 'wait' 'SFC' 'checks every Windows file, fixes broken ones    5-15 min'
    Say ''
    if (-not $script:IsAdmin) {
        Say '   This needs admin rights: start RigCare with the .bat file.' Yellow
        Wait-Back 'Press any key to go back'
        return
    }
    if (Test-RepairPending) {
        Say '   Windows is waiting for a restart to finish an update or repair. Restart' Yellow
        Say '   first, then run the scan: until then SFC cannot repair anything.' Yellow
        Ask-Restart 'Restart now or later?' 'restarting to finish a Windows update.'
        Wait-Back 'Press any key to go back'
        return
    }
    Say '   You can keep using the PC. Do not turn it off. Laptops: plug in the charger.' DarkGray
    Say '   Closing this window stops the scan: that is safe, it just repairs nothing.' DarkGray
    Say ''
    Show-Keys 'Y' 'Start the scan' '?' 'Help' 'N' 'Back'
    $k = Read-Choice @('y', '?', 'n', 'esc')
    if ($k -eq '?') { Show-HealthHelp; continue }
    if ($k -ne 'y') { return }
    break
  }

    $sys = "$env:SystemRoot\System32"
    Show-Screen 'WINDOWS HEALTH SCAN' $true
    Show-Step 'run' 'DISM' 'repairs the copy Windows fixes itself from     5-15 min'
    Show-Step 'wait' 'SFC' 'checks every Windows file, fixes broken ones    5-15 min'
    Say ''
    $dism = Invoke-ToolRun "$sys\dism.exe" '/Online /Cleanup-Image /RestoreHealth' 'Step 1 of 2: DISM'
    $dv = Get-DismVerdict $dism

    Show-Screen 'WINDOWS HEALTH SCAN' $true
    $dText = switch ($dv) { 'ok' { 'OK: the repair copy is healthy' } 'source' { 'could not get repair files from Windows Update' } default { 'did not finish' } }
    Show-Step 'done' 'DISM' $dText $(if ($dv -eq 'ok') { 'OK' } else { '!' }) $(if ($dv -eq 'ok') { 'Green' } else { 'Yellow' })
    Show-Step 'run' 'SFC' 'checks every Windows file, fixes broken ones    5-15 min'
    Say ''
    $sfc = Invoke-ToolRun "$sys\sfc.exe" '/scannow' 'Step 2 of 2: SFC'
    $sv = Get-SfcVerdict $sfc

    $s = Get-State; $s.LastHealth = (Get-Date).ToString('s'); Save-State $s

    # The result
    Show-Screen 'WINDOWS HEALTH SCAN' $true
    Show-Step 'done' 'DISM' $dText $(if ($dv -eq 'ok') { 'OK' } else { '!' }) $(if ($dv -eq 'ok') { 'Green' } else { 'Yellow' })
    switch ($sv) {
        'clean'    { Show-Step 'done' 'SFC' 'OK: no damaged Windows files' 'OK' Green }
        'repaired' { Show-Step 'done' 'SFC' 'found damaged Windows files and repaired them' 'FIXED' Cyan }
        'notfixed' { Show-Step 'done' 'SFC' 'found damaged files it could not repair' '!' Red }
        'pending'  { Show-Step 'done' 'SFC' 'Windows needs a restart before it can repair' '!' Yellow }
        'unknown'  { Show-Step 'done' 'SFC' 'finished: see what Windows says below' 'DONE' Cyan }
        default    { Show-Step 'done' 'SFC' 'could not run the check' '!' Yellow }
    }
    $words = @(Get-ToolLastWords $sfc.Text)
    if ($words.Count -gt 0) {
        Say ''
        Say '   Windows says:' DarkGray
        foreach ($w in $words) { foreach ($l in (Format-Wrap $w 72)) { Say ('      ' + $l) DarkGray } }
    }
    $sum = Get-HealthSummary $dv $sv $dism
    Show-Box $sum.Big $sum.Small $sum.Color
    $tips = $sum.Tips
    Say ''
    Say '   WHAT THIS MEANS FOR YOU' Cyan
    foreach ($t in $tips) { foreach ($l in (Format-Wrap $t 76)) { Say ('   ' + $l) } }

    $need = $sv -in 'repaired', 'pending', 'notfixed' -or (Test-RepairPending)
    $q = if ($need) { 'A restart is needed to finish. Restart now or later?' } else { 'No restart is needed, but you can. Restart now or later?' }
    Ask-Restart $q 'restarting to finish the Windows repair.'
    Wait-Back
}

# What the results of DISM ($dv) and SFC ($sv) mean, in plain words
function Get-HealthSummary([string]$dv, [string]$sv, $dism) {
    $big = switch ($sv) { 'clean' { if ($dv -eq 'ok') { 'HEALTHY' } else { 'MOSTLY OK' } } 'repaired' { 'REPAIRED' } 'unknown' { 'SCAN DONE' } default { 'NEEDS A LOOK' } }
    $small = switch ($sv) { 'clean' { 'Windows files are fine' } 'repaired' { 'restart to finish the repair' } 'unknown' { 'see what Windows itself says' } default { 'see the steps below' } }
    $col = switch ($sv) { 'clean' { if ($dv -eq 'ok') { 'Green' } else { 'Yellow' } } 'repaired' { 'Cyan' } 'unknown' { 'Cyan' } default { 'Yellow' } }
    $tips = @()
    if ($dv -eq 'source') { $tips += 'DISM could not get the repair files. Check the internet, install all Windows updates, restart, and run the scan again.' }
    elseif ($dv -ne 'ok') { $code = if ($null -ne $dism.Code) { '0x{0:X8}' -f [int]$dism.Code } else { 'none' }; $tips += ('DISM stopped (code {0}). Restart the PC and run the scan again.' -f $code) }
    switch ($sv) {
        'clean'    { $tips += 'No repair was needed. If Windows still has problems, they come from a driver or an app, not from damaged Windows files.' }
        'repaired' { $tips += 'Windows replaced the damaged files with good copies. Restart to finish, then run the scan once more to confirm.' }
        'notfixed' { $tips += 'Restart, then run the scan again: the second run often repairs the rest. If it still cannot, Settings > System > Recovery > "Fix problems using Windows Update" reinstalls Windows and keeps your files and apps.' }
        'pending'  { $tips += 'Restart the PC, then run the scan again.' }
        'unknown'  { $tips += 'Windows is not in English here, so RigCare cannot read the result. Windows'' own message says if files were damaged and repaired.' }
        default    { $tips += 'Restart the PC and run the scan again.' }
    }
    return [pscustomobject]@{ Big = $big; Small = $small; Color = $col; Tips = @($tips) }
}
