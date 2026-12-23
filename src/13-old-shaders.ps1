# ------------------------------------------------------ [2] shader cleanup --

function Test-AccessTracking {
    # Is Windows recording when files are opened? (NtfsDisableLastAccessUpdate, lowest bit 0 = yes)
    try {
        $v = (Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' -ErrorAction Stop).NtfsDisableLastAccessUpdate
        if ($null -eq $v) { return $false }
        return (([int64]$v -band 1) -eq 0)
    } catch { return $false }
}

function Get-ShaderFolders {
    $L = $script:U.Local
    $LL = Join-Path $script:U.Profile 'AppData\LocalLow'
    $all = @(
        @('NVIDIA DirectX cache', "$L\NVIDIA\DXCache"),
        @('NVIDIA OpenGL/Vulkan cache', "$L\NVIDIA\GLCache"),
        @('NVIDIA DirectX cache', "$LL\NVIDIA\PerDriverVersion\DXCache"),
        @('NVIDIA OpenGL/Vulkan cache', "$LL\NVIDIA\PerDriverVersion\GLCache"),
        @('NVIDIA cache (old drivers)', "$L\NVIDIA Corporation\NV_Cache"),
        @('AMD DirectX cache', "$L\AMD\DxCache"),
        @('AMD DirectX 12 cache', "$L\AMD\DxcCache"),
        @('AMD Vulkan cache', "$L\AMD\VkCache"),
        @('AMD OpenGL cache', "$L\AMD\GLCache"),
        @('AMD OpenGL cache', "$L\AMD\OglCache"),
        @('Intel shader cache', "$LL\Intel\ShaderCache"))
    foreach ($a in $all) {
        $d = Get-Item -LiteralPath $a[1] -Force -ErrorAction SilentlyContinue
        if ($d -is [IO.DirectoryInfo] -and -not ($d.Attributes -band [IO.FileAttributes]::ReparsePoint)) { [pscustomobject]@{ Name = $a[0]; Path = $a[1] } }
    }
}

# Finds the shader files games stopped using. Kept: every file used in the
# last 30 days (90, by last change, when Windows does not record file use).
function Get-OldShaders {
    $track = Test-AccessTracking
    $days = if ($track) { 30 } else { 90 }
    $scan = [pscustomobject]@{ Track = $track; Days = $days; Cut = (Get-Date).AddDays(-$days)
                               Old = (New-Object System.Collections.Generic.List[IO.FileInfo])
                               OldBytes = 0.0; KeepFiles = 0; KeepBytes = 0.0; Rows = @(); Folders = 0 }
    $folders = @(Get-ShaderFolders)
    $scan.Folders = $folders.Count
    $i = 0
    foreach ($f in $folders) {
        $i++
        Show-Progress $i $folders.Count ('Scanning: ' + $f.Name)
        $files = Get-FilesSafe (Get-Item -LiteralPath $f.Path -Force)
        $fb = 0.0
        foreach ($x in $files) {
            $fb += $x.Length
            $used = $x.LastWriteTime
            if ($track -and $x.LastAccessTime -gt $used) { $used = $x.LastAccessTime }
            if ($used -lt $scan.Cut) { $scan.Old.Add($x); $scan.OldBytes += $x.Length }
            else { $scan.KeepFiles++; $scan.KeepBytes += $x.Length }
        }
        $scan.Rows += [pscustomobject]@{ Name = $f.Name; Files = @($files).Count; Bytes = $fb }
    }
    return $scan
}

# Deletes the files Get-OldShaders found. Each file is checked again first:
# if a game used it in the meantime, it stays. Files in use are skipped.
function Remove-OldShaders($Scan) {
    $res = [pscustomobject]@{ Files = 0; Bytes = 0.0; Busy = 0 }
    $total = $Scan.Old.Count
    $i = 0
    foreach ($x in $Scan.Old) {
        $i++
        if ($i % 20 -eq 0 -or $i -eq $total) { Show-Progress $i $total 'Removing old shader files' }
        if (Test-JobStop 'now') { break }
        try {
            $x.Refresh()
            if (-not $x.Exists) { continue }
            $used = $x.LastWriteTime
            if ($Scan.Track -and $x.LastAccessTime -gt $used) { $used = $x.LastAccessTime }
            if ($used -ge $Scan.Cut) { continue }
            $len = [double]$x.Length
            if ($x.Attributes -band [IO.FileAttributes]::ReadOnly) { $x.Attributes = [IO.FileAttributes]::Normal }
            $x.Delete()
            $res.Files++; $res.Bytes += $len
            if ($null -ne $script:Gone) { Add-Gone $x.FullName $len }
        } catch { $res.Busy++ }
    }
    return $res
}

function Get-ShaderMeaning {
    @('Games you played lately keep their shaders, so they load the same.',
      'A game you have not played for a while can stutter a little in its first',
      'minutes while it builds them again. It does not raise FPS by itself.')
}

function Invoke-ShaderCleanup {
    $track = Test-AccessTracking
    $days = if ($track) { 30 } else { 90 }

    Show-Screen 'SHADER CLEANUP'
    Say '   Games save compiled "shaders" so they load faster and stutter less.'
    Say ('   This keeps every file a game used in the last {0} days and removes the' -f $days)
    Say '   rest. A game you have not played in that time rebuilds its shaders'
    Say '   once, the next time you open it.'
    if (-not $track) {
        Say '   (This PC does not record when files are opened, so it goes by when' DarkGray
        Say '   each file last changed, with a safer 90-day limit.)' DarkGray
    }
    Say ''

    if (@(Get-ShaderFolders).Count -eq 0) {
        Say '   No GPU shader caches found on this PC.' Yellow
        Wait-Back
        return
    }
    $scan = Get-OldShaders
    Clear-ProgressLine

    Say '   Found on this PC' White
    foreach ($r in $scan.Rows) { Show-Row $r.Name ('{0,6} files {1}' -f $r.Files, (Format-Col $r.Bytes)) }
    Show-Line
    Show-Row ('Keep: used in the last {0} days' -f $days) ('{0,6} files {1}' -f $scan.KeepFiles, (Format-Col $scan.KeepBytes)) Green
    Show-Row ('Remove: not used for {0}+ days' -f $days) ('{0,6} files {1}' -f $scan.Old.Count, (Format-Col $scan.OldBytes)) Yellow

    $state = Get-State
    if ($scan.Old.Count -eq 0) {
        Say ''
        Say '   Nothing to remove: your games used all of these recently.' Green
        $state.LastShader = (Get-Date).ToString('s')
        Save-State $state
        Wait-Back
        return
    }
    Say ''
    Say '   Close your games first.' Yellow
    Say ''
    Show-Keys 'Y' 'Remove old files' 'N' 'Back'
    if ((Read-Choice @('y', 'n', 'esc')) -ne 'y') { return }

    Show-Screen 'SHADER CLEANUP'
    $res = Remove-OldShaders $scan
    Clear-ProgressLine

    Show-Screen 'SHADER CLEANUP DONE'
    Show-Row 'Old shader files removed' ('{0,6} files {1}' -f $res.Files, (Format-Col $res.Bytes)) Green
    Show-Row 'Kept, used by your games' ('{0,6} files {1}' -f $scan.KeepFiles, (Format-Col $scan.KeepBytes)) White
    if ($res.Busy -gt 0) { Show-Row 'In use right now, kept' ('{0,6} files' -f $res.Busy) DarkYellow }
    Show-Box ('FREED ' + (Format-Size $res.Bytes)) ('{0} now has {1} free' -f $env:SystemDrive, (Format-Size (Get-FreeBytes)))
    Show-Meaning (Get-ShaderMeaning)
    Say ''
    Say-Parts '   Next Shader Cleanup: ' White ('around ' + (Get-DateText ((Get-Date).AddDays(90)))) Cyan '   (or after a big GPU driver update)' DarkGray

    $state.LastShader = (Get-Date).ToString('s')
    $state.TotalFreed = [double]$state.TotalFreed + $res.Bytes
    Save-State $state
    Wait-Back
}
