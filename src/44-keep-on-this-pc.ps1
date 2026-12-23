# ------------------------------------------------------------------ keep on PC --

# RigCare can stay on this PC with a Start menu shortcut. It goes in Program
# Files, where only an admin can change it, because it runs as admin.
function Get-KeepPaths {
    $dir = Join-Path $env:ProgramFiles 'RigCare by Temp'
    [pscustomobject]@{ Dir = $dir; Bat = (Join-Path $dir 'RigCare.bat'); Icon = (Join-Path $dir 'RigCare.ico')
                       Menu = (Join-Path ([Environment]::GetFolderPath('CommonPrograms')) 'RigCare by Temp.lnk')
                       Desk = (Join-Path $script:U.Desktop 'RigCare by Temp.lnk') }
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
    if ($Desktop) { New-KeptShortcut $k.Desk }
    return $k.Bat
}

# Removes only the files RigCare put there. Your saved settings and undo data stay.
function Remove-Kept {
    $k = Get-KeepPaths
    foreach ($f in @($k.Menu, $k.Desk, $k.Icon, $k.Bat)) { if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f -Force -ErrorAction Stop } }
    try { [IO.Directory]::Delete($k.Dir) } catch {}    # only when it is empty
    return $true
}

# Gets the newest RigCare from its own GitHub page and puts it in place of the kept copy
function Update-Kept {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    Show-Progress 1 3 'Downloading the new RigCare'
    $wc = New-Object Net.WebClient
    try { $wc.Headers.Add('User-Agent', 'RigCare-by-Temp'); $text = [Text.Encoding]::ASCII.GetString($wc.DownloadData($script:RepoFile)) } finally { $wc.Dispose() }
    Show-Progress 2 3 'Checking it'
    Save-KeptText $text
    Show-Progress 3 3 'Done'
    return [regex]::Match($text, "(?m)^\`$script:Version = '([\d.]+)'").Groups[1].Value
}
