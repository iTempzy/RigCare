# ------------------------------------------------------------------- start --

# Only one RigCare at a time: two could lose each other's saved old settings
function Enter-Single {
    try {
        $m = [Threading.Mutex]::new($false, 'Local\RigCare by Temp')
        $ok = $false
        try { $ok = $m.WaitOne(1500) } catch [Threading.AbandonedMutexException] { $ok = $true }
        if ($ok) { $script:Single = $m } else { $m.Dispose() }
        return $ok
    } catch {
        # Not allowed to see it: the open one runs with admin rights
        return ($_.Exception.GetBaseException() -isnot [UnauthorizedAccessException])
    }
}

function Exit-Single {
    if ($script:Single) { try { $script:Single.ReleaseMutex(); $script:Single.Dispose() } catch {}; $script:Single = $null }
}

# The same work in a plain text window, for a PC where the window does not work
function Open-TextVersion {
    $self = if ($script:SelfPath) { $script:SelfPath } else { [string]$env:RIGCARE_SELF }
    if (-not $self -or -not (Test-Path -LiteralPath $self)) { return $false }
    Exit-Single
    try { Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\cmd.exe') -ArgumentList ('/d /c ""' + $self + '" /text"') -ErrorAction Stop; return $true } catch { return $false }
}

try {
    if ($env:RIGCARE_MODE -eq 'text') {
        if (Enter-Single) { Start-Main }
        else { Write-Host ''; Write-Host '   RigCare is already open. Look for it on the taskbar.' -ForegroundColor Yellow; Start-Sleep -Seconds 4 }
    }
    # The hidden rest of a closed window can take some seconds to end: a new start does not wait for
    # that, unless a change is still running
    elseif (Enter-Single) { try { Start-Window } finally { if (-not (Test-Working)) { Exit-Single } } }
    else { [void](New-Object -ComObject WScript.Shell).Popup('RigCare is already open. Look for it on the taskbar.', 20, 'RigCare', 4160) }
} catch {
    $why = $_.Exception.Message
    if ($env:RIGCARE_MODE -eq 'text') {
        Write-Host ''
        Write-Host ('   Something went wrong: ' + $why) -ForegroundColor Red
        Write-Host '   Nothing else was changed. Close this window and start RigCare again.' -ForegroundColor Yellow
        try { [void][Console]::ReadKey($true) } catch {}
    } else {
        # The window could not open on this PC: the text version does the same work
        try { [void](New-Object -ComObject WScript.Shell).Popup(("RigCare could not open its window.`n`n" + $why + "`n`nThe text version opens now."), 0, 'RigCare', 4144) } catch {}
        [void](Open-TextVersion)
    }
}
# RigCare: end of file
