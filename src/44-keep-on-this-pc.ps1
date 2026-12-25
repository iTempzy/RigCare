# ------------------------------------------------------------------ keep on PC --

# RigCare can stay on this PC with a Start menu shortcut. It goes in Program
# Files, where only an admin can change it, because it runs as admin.
function Get-KeepPaths {
    $dir = Join-Path $env:ProgramFiles 'RigCare by Temp'
    [pscustomobject]@{ Dir = $dir; Bat = (Join-Path $dir 'RigCare.bat'); Icon = (Join-Path $dir 'RigCare.ico')
                       Menu = (Join-Path ([Environment]::GetFolderPath('CommonPrograms')) 'RigCare by Temp.lnk')
                       Desk = $(if ($script:U.Desktop) { Join-Path $script:U.Desktop 'RigCare by Temp.lnk' } else { '' }) }
}

function Test-Kept { return (Test-Path -LiteralPath (Get-KeepPaths).Bat) }

# Is this text really RigCare, complete and without errors?
function Test-RigCareText([string]$Text) {
    if ($Text.Length -lt 100000 -or -not $Text.StartsWith('<# : RigCare')) { return $false }
    if ($Text -notmatch "(?m)^\`$script:Version = '\d+(\.\d+){1,3}'") { return $false }
    if ($Text -match '[^\x09\x0A\x0D\x20-\x7E]' -or -not $Text.TrimEnd().EndsWith('# RigCare: end of file')) { return $false }
    $e = $null
    [void][Management.Automation.Language.Parser]::ParseInput($Text, [ref]$null, [ref]$e)
    return (@($e).Count -eq 0)
}

function Save-KeptText([string]$Text) {
    $k = Get-KeepPaths
    if (-not (Test-RigCareText $Text)) { throw 'the RigCare file is not complete, so nothing was changed' }
    if (-not (Test-Path -LiteralPath $k.Dir)) { [void](New-Item -ItemType Directory -Path $k.Dir -Force -ErrorAction Stop) }
    # A .bat file needs Windows line endings
    $crlf = $Text.Replace("`r`n", "`n").Replace("`n", "`r`n")
    $tmp = $k.Bat + '.new'
    [IO.File]::WriteAllText($tmp, $crlf, (New-Object Text.ASCIIEncoding))
    if (Test-Path -LiteralPath $k.Bat) { [IO.File]::Replace($tmp, $k.Bat, [NullString]::Value) } else { [IO.File]::Move($tmp, $k.Bat) }
}

function New-KeptShortcut([string]$Path) {
    $k = Get-KeepPaths
    $sh = New-Object -ComObject WScript.Shell
    try {
        $l = $sh.CreateShortcut($Path)
        $l.TargetPath = $k.Bat
        $l.WorkingDirectory = $k.Dir
        $l.Description = 'RigCare by Temp: cleans, tunes, checks and repairs this PC'
        if (Test-Path -LiteralPath $k.Icon) { $l.IconLocation = $k.Icon + ',0' }
        $l.WindowStyle = 7
        $l.Save()
    } finally { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($sh) }
}

function Invoke-Keep([string]$Text, [byte[]]$Icon, [bool]$Desktop) {
    Save-KeptText $Text
    $k = Get-KeepPaths
    if ($Icon -and $Icon.Length -gt 0) { try { [IO.File]::WriteAllBytes($k.Icon, $Icon) } catch {} }
    New-KeptShortcut $k.Menu
    if ($Desktop -and $k.Desk) { New-KeptShortcut $k.Desk }
    return $k.Bat
}

# Removes only the files RigCare put there. Your saved settings and undo data stay.
function Remove-Kept {
    $k = Get-KeepPaths
    foreach ($f in @($k.Menu, $k.Desk, $k.Icon, $k.Bat)) { if ($f -and (Test-Path -LiteralPath $f)) { Remove-Item -LiteralPath $f -Force -ErrorAction Stop } }
    try { [IO.Directory]::Delete($k.Dir) } catch {}    # only when it is empty
    return $true
}

# --------------------------------------------------------------- own updates --

# How this RigCare was opened decides what an update can do:
#   file     a downloaded RigCare.bat: that file is replaced
#   kept     the copy in Program Files: that one is replaced
#   temp     a file in a temp folder, mostly straight from inside a zip: replacing it helps nobody
#   command  the one-line command, which gets the newest version every time
function Get-StartKind([string]$From) {
    if ($From -notmatch '^([A-Za-z]:\\|\\\\)') { return 'command' }
    if ($From -eq (Get-KeepPaths).Bat) { return 'kept' }
    foreach ($t in @([IO.Path]::GetTempPath(), [string]$script:U.Temp)) {
        if (-not $t) { continue }
        $t = $t.TrimEnd('\') + '\'
        if ($From.StartsWith($t + 'RigCare\', 'OrdinalIgnoreCase')) { return 'command' }
        if ($From.StartsWith($t, 'OrdinalIgnoreCase')) { return 'temp' }
    }
    if ($From -match '\\AppData\\Local\\Temp\\') { return $(if ($From -match '\\Temp\\RigCare\\') { 'command' } else { 'temp' }) }
    return 'file'
}

function Get-TextVersion([string]$Text) { return [regex]::Match($Text, "(?m)^\`$script:Version = '(\d{1,5}(\.\d{1,5}){1,3})'").Groups[1].Value }

# RigCare.bat of one version, from its own GitHub page. Nothing is saved here: it gives
# back the text, or stops with the reason. Only a complete file without a changed letter counts.
function Get-NewRigCare([string]$Version) {
    Show-Progress 0 100 'Asking GitHub'
    $hash = ''
    # GitHub knows the checksum. When it does not answer that, the checks below still count.
    try {
        $j = [Text.Encoding]::UTF8.GetString((Get-WebBytes ($script:RepoApi -f $Version) 2MB)) | ConvertFrom-Json
        $x = @($j.assets | Where-Object { $_.name -eq 'RigCare.bat' })[0]
        if ([string]$x.digest -match '^sha256:([0-9a-f]{64})$') { $hash = $Matches[1] }
    } catch {}
    $b = Get-WebBytes ($script:RepoFile -f $Version) 10MB ('Downloading RigCare v' + $Version)
    Show-Progress 100 100 'Checking the download'
    if ($hash) {
        $h = New-Object Security.Cryptography.SHA256CryptoServiceProvider
        try { $is = -join ($h.ComputeHash([byte[]]$b) | ForEach-Object { $_.ToString('x2') }) } finally { $h.Dispose() }
        if ($is -ne $hash) { throw 'the download is damaged, so nothing was changed. Try again in some minutes' }
    }
    $t = ''
    try { $t = [Text.Encoding]::GetEncoding('us-ascii', [Text.EncoderFallback]::ExceptionFallback, [Text.DecoderFallback]::ExceptionFallback).GetString($b) } catch {}
    if (-not (Test-RigCareText $t)) { throw 'the download is not complete, so nothing was changed. Try again in some minutes' }
    if ((ConvertTo-Version4 (Get-TextVersion $t)) -ne (ConvertTo-Version4 $Version)) { throw 'the download is another version, so nothing was changed' }
    # A .bat file needs Windows line endings
    return $t.Replace("`r`n", "`n").Replace("`n", "`r`n")
}

# Puts the new text in place of an older RigCare.bat, in one step, so there is never half a file.
# Any other file stays as it is, whatever the path says.
function Set-NewRigCare([string]$File, [string]$Text) {
    $p = Get-LongPath $File; $old = ''
    try { if ((New-Object IO.FileInfo $p).Length -lt 10MB) { $old = [IO.File]::ReadAllText($p) } }
    catch { throw 'the file is not there any more, or RigCare cannot open that place (a network drive, for example)' }
    $v = Get-TextVersion $old
    if (-not $old.StartsWith('<# : RigCare') -or -not $v) { throw 'the file there is not RigCare any more, so it was left alone' }
    # Somebody was faster
    if ((ConvertTo-Version4 $v) -ge (ConvertTo-Version4 (Get-TextVersion $Text))) { return }
    $tmp = '{0}.{1}.new' -f $p, [guid]::NewGuid().ToString('N').Substring(0, 8)
    $b = [Text.Encoding]::ASCII.GetBytes($Text)
    try {
        $s = New-Object IO.FileStream $tmp, ([IO.FileMode]::CreateNew), ([IO.FileAccess]::Write), ([IO.FileShare]::None)
        try { $s.Write($b, 0, $b.Length); $s.Flush($true) } finally { $s.Dispose() }
        $a = [IO.File]::GetAttributes($p)
        if ($a -band [IO.FileAttributes]::ReadOnly) { [IO.File]::SetAttributes($p, ($a -band -bnot [IO.FileAttributes]::ReadOnly)) }
        # An antivirus can hold a new file for a moment
        for ($i = 0; ; $i++) {
            try { [IO.File]::Replace($tmp, $p, [NullString]::Value, $true); break } catch { if ($i -ge 20) { throw } }
            Start-Sleep -Milliseconds 100
        }
    } catch {
        $e = $_.Exception.GetBaseException()
        # The ransomware protection of Windows answers "file not found" when it stops a new file
        if ($e -is [UnauthorizedAccessException] -or $e -is [IO.FileNotFoundException]) { throw 'Windows does not allow changes in that folder' }
        throw $e
    } finally { try { if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) } } catch {} }
    if ([IO.File]::ReadAllText($p) -cne $Text) { throw 'the new file is not the way it was written' }
}

# The whole update: the file RigCare was opened from, and the copy that is kept on this PC
function Update-RigCare($D) {
    $r = [pscustomobject]@{ Version = [string]$D.Version; Text = (Get-NewRigCare $D.Version); Files = @(); Why = '' }
    $kept = (Get-KeepPaths).Bat
    foreach ($f in @($(if ((Get-StartKind $D.From) -eq 'file') { $D.From }), $(if (Test-Kept) { $kept }))) {
        if (-not $f) { continue }
        try { Set-NewRigCare $f $r.Text; $r.Files += [string]$f } catch { $r.Why += $f + ': ' + (Get-Sentence $_.Exception.Message) + ' ' }
    }
    $r.Why = $r.Why.Trim()
    return $r
}
