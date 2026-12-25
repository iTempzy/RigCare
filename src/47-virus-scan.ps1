# ------------------------------------------------------------------ virus scan --

# The scanning is done by the engine of Microsoft Defender. Every Windows has it, and it gets
# new virus descriptions several times a day. RigCare asks it to look only: then it names what
# it finds, also inside zip files and in folders Defender skips, and touches nothing. What
# happens to a file it names is decided by the person at the PC.

# What was removed and what is kept is written down here. Only an admin can change it, so
# a virus without admin rights cannot put itself on the list of kept files.
$script:SafeRoot = Join-Path $env:ProgramData 'RigCare by Temp'

function Get-ScanTool {
    $dirs = @()
    try { $dirs += [string](Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows Defender' -Name InstallLocation -ErrorAction Stop).InstallLocation } catch {}
    try { $dirs += @(Get-ChildItem -LiteralPath (Join-Path $env:ProgramData 'Microsoft\Windows Defender\Platform') -Directory -ErrorAction Stop | Sort-Object { [version]($_.Name -replace '-.*$', '') } -Descending | ForEach-Object { $_.FullName }) } catch {}
    $dirs += Join-Path $env:ProgramFiles 'Windows Defender'
    foreach ($d in $dirs) { if ($d) { $f = Join-Path $d 'MpCmdRun.exe'; if (Test-Path -LiteralPath $f) { return $f } } }
    return ''
}

# How this PC is protected right now. Engine: can it scan?
function Get-ScanShield {
    $r = [pscustomobject]@{ Engine = $false; Other = ''; Live = $false; Updated = $null; Tamper = $false; Known = $false }
    try {
        $r.Other = (@(Get-CimInstance -Namespace 'root/SecurityCenter2' -ClassName AntiVirusProduct -ErrorAction Stop | Where-Object {
            $_.displayName -notmatch '^(Windows|Microsoft) Defender' -and (([int]$_.productState -shr 12) -band 0xF) -eq 1 } | ForEach-Object { [string]$_.displayName } | Select-Object -Unique) -join ' and ')
    } catch {}
    $run = $false
    try { $run = ((Get-Service -Name WinDefend -ErrorAction Stop).Status -eq 'Running') } catch {}
    $r.Engine = ($run -and [bool](Get-ScanTool))
    if ($run) {
        try {
            $m = Get-MpComputerStatus -ErrorAction Stop
            $r.Known = $true
            $r.Live = [bool]$m.RealTimeProtectionEnabled
            $r.Tamper = [bool]$m.IsTamperProtected
            $r.Updated = $m.AntivirusSignatureLastUpdated
        } catch {}
    }
    return $r
}

# ---------------------------------------------------------- several at once --

function Start-Quiet([string]$File, [string]$Arguments) {
    $i = New-Object Diagnostics.ProcessStartInfo $File, $Arguments
    $i.UseShellExecute = $false; $i.CreateNoWindow = $true
    $i.RedirectStandardOutput = $true; $i.RedirectStandardError = $true
    # Byte for byte: Read-ScanText finds out which letters they are
    $i.StandardOutputEncoding = [Text.Encoding]::GetEncoding(28591); $i.StandardErrorEncoding = $i.StandardOutputEncoding
    $p = [Diagnostics.Process]::Start($i)
    return [pscustomobject]@{ Proc = $p; Out = $p.StandardOutput.ReadToEndAsync(); Err = $p.StandardError.ReadToEndAsync(); Item = $null }
}

# Runs one program for every item, some of them side by side. $Line makes the arguments,
# $End gets the item, what the program said, and its exit code. $false: it was stopped.
function Invoke-Side([string]$File, $Items, [int]$Beside, [scriptblock]$Line, [scriptblock]$End, [scriptblock]$Begin = $null) {
    $todo = New-Object System.Collections.Generic.Queue[object]
    foreach ($x in @($Items)) { $todo.Enqueue($x) }
    $live = New-Object System.Collections.Generic.List[object]
    try {
        while ($todo.Count -gt 0 -or $live.Count -gt 0) {
            if (Test-JobStop) { return $false }
            while ($todo.Count -gt 0 -and $live.Count -lt $Beside) {
                $x = $todo.Dequeue()
                if ($Begin) { & $Begin $x }
                $q = Start-Quiet $File (& $Line $x); $q.Item = $x
                $live.Add($q)
            }
            $done = @($live | Where-Object { $_.Proc.HasExited })
            if ($done.Count -eq 0) { Start-Sleep -Milliseconds 20; continue }
            foreach ($q in $done) {
                [void]$live.Remove($q)
                $say = [string]$q.Out.Result + [string]$q.Err.Result
                $code = $q.Proc.ExitCode
                $q.Proc.Dispose()
                & $End $q.Item $say $code
            }
        }
        return $true
    } finally {
        # Stopped: the engine stops with the program that asked it
        foreach ($q in $live) { try { $q.Proc.Kill() } catch {}; try { $q.Proc.Dispose() } catch {} }
    }
}

# ------------------------------------------------------- what the engine says --

# Longer paths than Windows' old limit need this in front
function Get-LongPath([string]$Path) { if ($Path.Length -gt 240 -and $Path -match '^[A-Za-z]:\\') { '\\?\' + $Path } else { $Path } }

function Get-ScanLine([string]$Path, [string]$More = '-DisableRemediation') {
    $Path = Get-LongPath $Path
    if ($Path.EndsWith('\')) { $Path += '\' }    # D:\ would take the quote after it along
    return ('-Scan -ScanType 3 -File "{0}" {1}' -f $Path, $More).Trim()
}

# Its answer: Ok (it looked at everything it was asked), Code (its error), and Found
function Read-ScanText([string]$Raw) {
    $by = [Text.Encoding]::GetEncoding(28591).GetBytes($Raw)
    # The newer versions write UTF-8, the older ones the letters of the console
    try { $t = (New-Object Text.UTF8Encoding $false, $true).GetString($by) }
    catch { $t = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage).GetString($by) }
    $r = [pscustomobject]@{ Ok = $false; Code = ''; Count = -1; Found = @() }
    if ($t -match '(?i)(?:hr = |\[Failed\]\[)(0x[0-9a-f]{8})') { $r.Code = $Matches[1].ToLower() }
    $r.Ok = (-not $r.Code -and $t -match 'Scan finished' -and $t -notmatch '(?m)^Scanning .+ was skipped')
    # How many it calls a threat. A hunch without a name is on its list, but not in this number.
    if ($t -match '(?m) found (no|\d+) threats?\.') { $r.Count = $(if ($Matches[1] -eq 'no') { 0 } else { [int]$Matches[1] }) }
    $name = ''
    $r.Found = @(foreach ($l in $t -split '\r?\n') {
        if ($l -match '^Threat\s*:\s*(\S.*)$') { $name = $Matches[1].Trim() }
        elseif ($name -and $l -match '^\s+(\w+)\s*:\s(.+)$') {
            $kind = $Matches[1].ToLower(); $path = $Matches[2].Trim(); $in = ''
            if ($path.StartsWith('\\?\')) { $path = $path.Substring(4) }
            $i = $path.IndexOf('->')
            if ($i -gt 0) { $in = $path.Substring($i + 2); $path = $path.Substring(0, $i) }
            if ($kind -eq 'webfile') { $path = $path.Split('|')[0] }
            [pscustomobject]@{ Threat = $name; Kind = $kind; Path = $path; Inside = $in }
        }
    })
    return $r
}

# The engine leaves out letters it cannot write (an emoji in a name): all files that can be meant.
# Also when the shorter name is there: "a.exe" can be another file than "a(emoji).exe".
function Find-Meant([string]$Path) {
    if ($Path -notmatch '^[A-Za-z]:\\[^"|<>*?]+$') { return $Path }
    $at = @($Path.Substring(0, 3))
    foreach ($part in $Path.Substring(3).Split([char[]]'\', [StringSplitOptions]::RemoveEmptyEntries)) {
        $at = @(foreach ($d in $at) {
            $l = $null; try { $l = [IO.Directory]::GetFileSystemEntries((Get-LongPath $d)) } catch {}
            if ($null -eq $l) { [IO.Path]::Combine($d, $part); continue }
            foreach ($e in $l) { $n = $e.Substring($e.LastIndexOf('\') + 1); if ($n.Length -ge $part.Length -and ($n -eq $part -or ($n -replace '[\uD800-\uDFFF]', '') -eq $part)) { [IO.Path]::Combine($d, $n) } }
        })
        if (-not $at.Count) { return $Path }
    }
    return $at
}

# A folder on the way can be a link (a Downloads folder that was moved to another drive): where the file really is
function Get-RealPath([string]$Path, [int]$Deep = 0) {
    if ($Path -notmatch '^[A-Za-z]:\\[^"|<>*?]+$') { return $Path }
    for ($d = New-Object IO.DirectoryInfo (Split-Path -Parent $Path); $d -and $Deep -lt 9; $d = $d.Parent) {
        if (-not $d.Exists -or -not (Test-FolderLink $d)) { continue }
        $to = [string]@((Get-Item -LiteralPath $d.FullName -Force).Target)[0]
        if ($to -notmatch '^[A-Za-z]:\\') { return $Path }
        return (Get-RealPath ($to.TrimEnd('\') + $Path.Substring($d.FullName.Length)) ($Deep + 1))
    }
    return $Path
}

# One line for the list, from what the engine named. A file is on the list once, also when
# several things were found in it.
function New-FileFind([string]$File, [string[]]$Threats, [string[]]$Inside) {
    $named = @($Threats | Where-Object { $_ -ne 'Unknown' })
    if ($named.Count) { $Threats = $named }
    $w = @($Threats | ForEach-Object { Get-ThreatWords $_ })
    if (-not $named.Count) {
        $w = @([pscustomobject]@{ Kind = 'Not sure'; Level = 'maybe'; Guess = $true; Url = ''; What = 'Something in it looks odd to the scanner, but it has no name for it.'
                                  Does = 'That is not known. It can be harmless, or so new that nobody has named it yet.'; Advice = 'Keep it only if you know where it came from.' })
    }
    $m = @(@($w | Where-Object { $_.Level -eq 'bad' }) + $w)[0]
    $size = 0.0; $at = ''; $day = ''
    # Only its size and date are read. Opening it would wake up the protection, which then decides by itself.
    try { $i = New-Object IO.FileInfo (Get-LongPath $File); if ($i.Exists) { $size = [double]$i.Length; $at = $i.LastWriteTimeUtc.Ticks.ToString(); $day = Get-DateText $i.LastWriteTime } } catch {}
    $what = $m.What
    $in = @($Inside | Where-Object { $_ } | Select-Object -Unique)
    if ($in.Count) { $what += ' It is inside this file: ' + (@($in | Select-Object -First 3) -join ', ') + $(if ($in.Count -gt 3) { ' and {0} more' -f ($in.Count - 3) } else { '' }) + '.' }
    return [pscustomobject]@{
        Source = 'file'; Key = ('file|{0}|{1}|{2}|{3}' -f $File.ToLowerInvariant(), (@($Threats | Sort-Object -Unique) -join ','), $size, $at)
        Level = $m.Level; Name = $File.Substring($File.LastIndexOf('\') + 1); Kind = $m.Kind; What = $what; Does = $m.Does; Advice = $m.Advice; Guess = [bool]$m.Guess
        Where = $File; File = $File; Threat = (@($Threats | Sort-Object -Unique) -join ', '); Url = $m.Url; Size = $size; Date = $day; Stamp = $at
        FixText = 'Remove'; FixSay = ''; Fix = $null }
}

# The same line for a hiding place
function New-PlaceFind($P) {
    $file = [string]$P.File; $fix = [string]$P.FixText
    # Nothing to switch off, but there is a file: then the file itself can go
    $byFile = (-not $fix -and $file -and $P.Level -ne 'info' -and [IO.File]::Exists($file))
    $size = 0.0; $at = ''; $day = ''
    if ($byFile) { try { $i = New-Object IO.FileInfo $file; $size = [double]$i.Length; $at = $i.LastWriteTimeUtc.Ticks.ToString(); $day = Get-DateText $i.LastWriteTime } catch {} }
    return [pscustomobject]@{
        Source = $(if ($byFile) { 'own' } else { 'place' }); Key = 'place|' + [string]$P.Key
        Level = [string]$P.Level; Name = [string]$P.Name; Kind = $(if ($P.Level -eq 'bad') { 'Dangerous' } elseif ($P.Level -eq 'maybe') { 'Suspicious' } else { 'Good to know' })
        What = [string]$P.What; Does = [string]$P.Does; Advice = $(if ($P.Level -eq 'info') { 'Fine if you set this up yourself.' } elseif ([string]$P.Key -match '^(defender\|off$|uac\|off$|firewall\|)') { 'Switch it on again, unless you switched it off on purpose. The place for it is below.' } elseif ($P.Level -eq 'maybe') { 'Keep it if you know what it belongs to. If not, it is safer without it.' } else { 'Normal programs do not do this. It is safer without it.' }); Guess = $false
        Where = [string]$P.Where; File = $file; Threat = ''; Url = ''; Size = $size; Date = $day; Stamp = $at
        FixText = $(if ($byFile) { 'Remove' } else { $fix }); FixSay = [string]$P.FixSay; Fix = $P.Fix }
}

# -------------------------------------------------------- what is scanned --

# A real link to another place. A folder of OneDrive looks like one, but is not.
function Test-FolderLink([IO.FileSystemInfo]$D) {
    if (-not ($D.Attributes -band [IO.FileAttributes]::ReparsePoint)) { return $false }
    try { return [bool](Get-Item -LiteralPath $D.FullName -Force -ErrorAction Stop).LinkType } catch { return $true }
}

# How many files and bytes are in these folders. Windows' own copy tool counts them, without copying.
function Measure-Places([string[]]$Dirs) {
    $script:Sizes = @{}
    $none = Join-Path ([IO.Path]::GetTempPath()) 'RigCare-nothing-here'
    [void](Invoke-Side (Join-Path $env:SystemRoot 'System32\robocopy.exe') $Dirs 6 {
        param($d) '"{0}" "{1}" /L /E /XJ /R:0 /W:0 /NFL /NDL /NJH /NC /NS /NP /BYTES' -f $d, $none
    } {
        param($d, $say)
        $n = @([regex]::Matches($say, '(?m)^\s*[^:\r\n]+:\s+(\d+)(?:\s+\d+){5}\s*$') | ForEach-Object { [double]$_.Groups[1].Value })
        $script:Sizes[$d] = @($(if ($n.Count -gt 1) { $n[1] } else { 0.0 }), $(if ($n.Count -gt 2) { $n[2] } else { 0.0 }))
    })
    return $script:Sizes
}

# These are always looked at folder by folder
$script:ScanOpen = '^[A-Z]:\\?$|^[A-Z]:\\(Windows|Program Files|Program Files \(x86\)|ProgramData|Users)$|^[A-Z]:\\Users\\[^\\]+$|\\AppData$|\\AppData\\(Local|Roaming)$|\\steamapps$|\\steamapps\\common$'
$script:ScanNever = '^[A-Z]:\\(pagefile\.sys|swapfile\.sys|hiberfil\.sys|DumpStack\.log(\.tmp)?|System Volume Information|ProgramData\\RigCare by Temp)$|^[A-Z]:\\Users\\[^\\]+\\ntuser\.(dat|ini|pol)[^\\]*$'
$script:GameDirs = '\\steamapps\\common$|\\(Epic Games|XboxGames|Riot Games|GOG Games|GOG Galaxy\\Games|EA Games|Ubisoft Game Launcher\\games|Battle\.net\\Games|Rockstar Games)$'

# Folders that hold the games of a launcher. They are only opened when games are left out.
function Test-GameParent([string]$Dir) { return ($Dir -match '\\(GOG Galaxy|Ubisoft|Ubisoft Game Launcher|Battle\.net|[^\\]*Games)$' -or [IO.Directory]::Exists($Dir + '\steamapps')) }

# Cuts big folders into parts, so there is a real percentage and Stop works at once.
# $Skip: a pattern of folders that were not ticked.
function Get-ScanParts([string[]]$Roots, [string]$Skip = '') {
    $out = New-Object System.Collections.Generic.List[object]
    $add = { param($path, $files, $bytes) $out.Add([pscustomobject]@{ Path = $path; Files = [double]$files; Bytes = [double]$bytes; Weight = 40 + $files + $bytes / 200KB; Again = $false; Look = $false }) }
    $level = @($Roots | ForEach-Object { if ($_ -match '^[A-Za-z]:$') { $_ + '\' } else { $_ } })
    for ($depth = 0; $level.Count -gt 0 -and $depth -lt 9; $depth++) {
        if (Test-JobStop) { break }
        $next = @(); $ask = @()
        foreach ($d in $level) {
            if ([IO.File]::Exists($d)) { & $add $d 1 (New-Object IO.FileInfo $d).Length; continue }
            $kids = $null
            try { $kids = (New-Object IO.DirectoryInfo $d).GetFileSystemInfos() } catch { & $add $d 0 0; continue }
            $files = @($kids | Where-Object { $_ -is [IO.FileInfo] })
            # Many small things in it: as one part. The engine cannot be asked for "only the files
            # here", so each loose file would be a question of its own.
            $most = if ($d -match '^[A-Z]:\\?$') { 5000 } elseif ($Skip -or $d -match $script:ScanOpen) { 300 } else { 60 }
            if ($files.Count -gt $most -or $kids.Count - $files.Count -gt [math]::Max(150, $most)) { if ($depth -gt 0) { $n = $script:Sizes[$d]; & $add $d $(if ($n) { $n[0] } else { $files.Count }) $(if ($n) { $n[1] } else { 0 }) } else { $n = if ($d -notmatch '^[A-Za-z]:\\?$') { (Measure-Places @($d))[$d] }; & $add $d $(if ($n) { $n[0] } else { $files.Count }) $(if ($n) { $n[1] } else { 0 }) }; continue }
            foreach ($f in $files) { if ($f.FullName -notmatch $script:ScanNever) { & $add $f.FullName 1 $f.Length } }
            foreach ($k in $kids) {
                if ($k -isnot [IO.DirectoryInfo] -or $k.FullName -match $script:ScanNever -or ($Skip -and $k.FullName -match $Skip) -or (Test-FolderLink $k)) { continue }
                if ($k.FullName -match $script:ScanOpen -or ($Skip -and (Test-GameParent $k.FullName))) { $next += $k.FullName } else { $ask += $k.FullName }
            }
        }
        if ($ask.Count) {
            $n = Measure-Places $ask
            foreach ($d in $ask) {
                $s = $n[$d]; if (-not $s) { $s = @(0.0, 0.0) }
                if (($s[0] -gt 60000 -or $s[1] -gt 60GB) -and $depth -lt 8) { $next += $d } else { & $add $d $s[0] $s[1] }
            }
        }
        $level = $next
    }
    foreach ($d in $level) { & $add $d 0 0 }
    return , $out.ToArray()
}

function Get-DownloadsFolder {
    try {
        $v = [string](Get-Item -LiteralPath "$($script:U.Reg)\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders" -ErrorAction Stop).GetValue('{374DE290-123F-4565-9164-39C4925E467B}', '', 'DoNotExpandEnvironmentNames')
        if ($v) { $v = $v -replace '(?i)%USERPROFILE%', $script:U.Profile.Replace('$', '$$'); if (Test-Path -LiteralPath $v) { return $v } }
    } catch {}
    return (Join-Path $script:U.Profile 'Downloads')
}

# The quick scan: what runs now, and where viruses mostly sit. Of the biggest app folders only
# the programs near the top, the rest of them is for the full scan.
function Get-QuickParts {
    $u = $script:U
    $dirs = @((Get-DownloadsFolder), $u.Desktop, $u.Temp, (Join-Path $env:SystemRoot 'Temp'), (Join-Path $env:PUBLIC ''), (Join-Path $env:SystemRoot 'System32\Tasks')) | ForEach-Object { ([string]$_).TrimEnd('\') } | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique
    $small = @(); $files = @()
    foreach ($top in $u.Local, $u.Roaming, $env:ProgramData) {
        try {
            foreach ($k in (New-Object IO.DirectoryInfo $top).GetFileSystemInfos()) {
                if ($k -is [IO.FileInfo]) { $files += $k.FullName }
                elseif (-not (Test-FolderLink $k) -and $dirs -notcontains $k.FullName -and $k.FullName -ne $script:SafeRoot) { $small += $k.FullName }
            }
        } catch {}
    }
    $n = Measure-Places (@($dirs) + $small)
    $out = New-Object System.Collections.Generic.List[object]
    $add = { param($path, $c, $b) $out.Add([pscustomobject]@{ Path = $path; Files = [double]$c; Bytes = [double]$b; Weight = 40 + $c + $b / 200KB; Again = $false; Look = $false }) }
    foreach ($d in $dirs) { $s = $n[$d]; if ($s) { & $add $d $s[0] $s[1] } }
    $kinds = '\.(exe|dll|scr|com|pif|bat|cmd|ps1|vbs|vbe|js|jse|wsf|hta|jar|msi|lnk|cpl|sys)$'
    foreach ($d in $small) {
        $s = $n[$d]; if (-not $s) { continue }
        if ($s[0] -le 2000 -and $s[1] -le 800MB) { if ($s[0] -gt 0) { & $add $d $s[0] $s[1] } }
        else {
            $near = @()
            try { $near = @([IO.Directory]::GetFiles($d)) } catch {}
            try { foreach ($k in [IO.Directory]::GetDirectories($d)) { try { $near += [IO.Directory]::GetFiles($k) } catch {} } } catch {}
            $files += @($near | Where-Object { $_ -match $kinds } | Select-Object -First 150)
        }
    }
    foreach ($p in @(Get-Process | ForEach-Object { try { $_.Path } catch {} })) { if ($p) { $files += $p } }
    return , @(Add-SingleFiles $out.ToArray() $files)
}

# Files that are not in one of the folders already
function Add-SingleFiles($Parts, [string[]]$Files) {
    $dirs = @($Parts | ForEach-Object { $_.Path.TrimEnd('\') + '\' })
    $have = New-Object System.Collections.Generic.HashSet[string] ([StringComparer]::OrdinalIgnoreCase)
    foreach ($p in $Parts) { [void]$have.Add($p.Path) }
    $Parts
    foreach ($f in $Files) {
        if (-not $f -or -not $have.Add($f)) { continue }
        $in = $false
        foreach ($d in $dirs) { if ($f.StartsWith($d, [StringComparison]::OrdinalIgnoreCase)) { $in = $true; break } }
        if ($in) { continue }
        try { $i = New-Object IO.FileInfo $f; if ($i.Exists) { [pscustomobject]@{ Path = $f; Files = 1.0; Bytes = [double]$i.Length; Weight = 40 + $i.Length / 200KB; Again = $false; Look = $false } } } catch {}
    }
}

# ------------------------------------------------------------------ the scan --

# $Plan: Kind (quick, full, custom), Paths, Skip (a pattern), Hide (look at the hiding places),
# Boot (the start of the drive), Easy (leave power for a game). Each find goes to the window at
# once, as a line in the job's log. The answer is only the sum.
function Invoke-VirusScan($Plan) {
    $time = [Diagnostics.Stopwatch]::StartNew()
    $script:Sum = [pscustomobject]@{ Kind = [string]$Plan.Kind; Files = 0.0; Bytes = 0.0; Found = 0; Kept = 0; Failed = @(); Stopped = $false; Engine = $false; Other = ''; Hide = [bool]$Plan.Hide; Boot = $false; Secs = 0; Updated = $null }
    $kept = New-Object System.Collections.Generic.HashSet[string]
    foreach ($k in @(Read-SafeList 'kept.json')) { [void]$kept.Add([string]$k.Key) }
    $script:SeenFinds = New-Object System.Collections.Generic.HashSet[string]
    $tell = {
        param($f)
        if (-not $script:SeenFinds.Add($f.Key)) { return }
        if ($kept.Contains($f.Key)) { $script:Sum.Kept++; return }
        $script:Sum.Found++
        Write-JobLog ('FOUND ' + ($f | ConvertTo-Json -Compress -Depth 6))
    }
    Show-Progress 0 100 'Getting ready'
    $shield = Get-ScanShield; $tool = Get-ScanTool
    $script:Sum.Engine = $shield.Engine; $script:Sum.Other = $shield.Other
    # The newest virus list first. Windows does the same by itself, only less often.
    if ($shield.Engine -and $script:IsAdmin -and $shield.Updated -and ((Get-Date) - $shield.Updated).TotalHours -gt 3) {
        Show-Progress 0 100 'Getting the newest virus list from Microsoft'
        $q = Start-Quiet $tool '-SignatureUpdate'
        $end = (Get-Date).AddSeconds(120)
        while (-not $q.Proc.HasExited -and (Get-Date) -lt $end -and -not (Test-JobStop)) { Start-Sleep -Milliseconds 100 }
        if (-not $q.Proc.HasExited) { try { $q.Proc.Kill() } catch {} }
        $shield = Get-ScanShield
    }
    $script:Sum.Updated = $shield.Updated
    $files = @()
    if ($Plan.Hide -and -not (Test-JobStop)) {
        foreach ($p in @(Get-HidingPlaces { param($t) Show-Progress 0 100 $t })) {
            if (-not $p) { continue }
            & $tell (New-PlaceFind $p)
            if ($p.File) { $files += [string]$p.File }
        }
    }
    if ($shield.Engine -and -not (Test-JobStop)) {
        Show-Progress 0 100 'Counting the files'
        foreach ($p in @($Plan.Paths)) { if ($p -and -not ([IO.File]::Exists((Get-LongPath $p)) -or [IO.Directory]::Exists((Get-LongPath $p + '\')))) { $script:Sum.Failed += [string]$p } }
        $parts = if ($Plan.Kind -eq 'quick') { Get-QuickParts } elseif (@($Plan.Paths).Count) { Get-ScanParts @($Plan.Paths) ([string]$Plan.Skip) } else { @() }
        $parts = @(Add-SingleFiles @($parts) $files)
        # The engine looks at the start of the drive only together with a file
        if ($Plan.Boot -and $script:IsAdmin -and -not $parts.Count) { $parts = @(Add-SingleFiles @() @((Join-Path $env:SystemRoot 'System32\ntoskrnl.exe'))) }
        $script:All = 0.0; foreach ($p in $parts) { $script:All += $p.Weight }
        $script:Ready = 0.0; $script:Retry = @(); $script:Look = @(); $script:BootNext = [bool]($Plan.Boot -and $script:IsAdmin)
        # One of them already uses several cores
        $beside = if ($Plan.Easy) { 1 } elseif ([Environment]::ProcessorCount -ge 8) { 3 } else { 2 }
        $line = {
            param($x)
            $more = '-DisableRemediation'
            if ($Plan.Easy) { $more += ' -CpuThrottling' }
            if ($script:BootNext) { $script:BootNext = $false; $script:Sum.Boot = $true; $more += ' -BootSectorScan' }
            Get-ScanLine $x.Path $more
        }
        $begin = { param($x) Show-Progress ([int](1000 * $script:Ready / [math]::Max(1, $script:All))) 1000 $x.Path }
        $end = {
            param($x, $say, $code)
            $r = Read-ScanText $say
            foreach ($g in @($r.Found | Group-Object Path)) {
                $names = @($g.Group | ForEach-Object { $_.Threat } | Select-Object -Unique)
                $hunch = (-not @($names | Where-Object { $_ -ne 'Unknown' }).Count)
                if ($x.Look -and $hunch -and $r.Count -eq 0) { continue }
                # Asked about one file it is this file, whatever letters are missing in the answer
                $file = @($(if (($x.Path -replace '[\uD800-\uDFFF]', '') -eq $g.Name) { $x.Path } else { Find-Meant $g.Name }) | ForEach-Object { Get-RealPath $_ })
                $there = [IO.File]::Exists((Get-LongPath $file[0]))
                if ($g.Group[0].Kind -match 'file$' -or $there) {
                    # In a whole folder the engine sometimes only has a hunch about a file, without a
                    # name. Asked about this one file it decides, and mostly the file is fine. It also
                    # gets each file alone when the name in its answer fits several.
                    if (-not $x.Look -and ($file.Count -gt 1 -or ($hunch -and $there))) {
                        foreach ($one in $file) { $script:Look += [pscustomobject]@{ Path = $one; Files = 0.0; Bytes = 0.0; Weight = 0.0; Again = $true; Look = $true } }
                    } else { & $tell (New-FileFind $file[0] $names @($g.Group | ForEach-Object { $_.Inside })) }
                } else { $f = New-FileFind $g.Name $names @(); $f.Source = 'place'; $f.File = ''; $f.FixText = ''; $f.Name = $f.Kind; & $tell $f }
            }
            if (-not $r.Ok -and -not $r.Found.Count -and ([IO.File]::Exists($x.Path) -or [IO.Directory]::Exists($x.Path))) {
                # Once more at the end: the engine can have been busy with an update
                if (-not $x.Again) { $x.Again = $true; $script:Retry += $x; return }
                $script:Sum.Failed += $x.Path
            } else { $script:Sum.Files += $x.Files; $script:Sum.Bytes += $x.Bytes }
            $script:Ready += $x.Weight
        }
        $ok = Invoke-Side $tool $parts $beside $line $end $begin
        if ($ok -and $script:Retry.Count) { $x = $script:Retry; $script:Retry = @(); $ok = Invoke-Side $tool $x 1 $line $end $begin }
        if ($ok -and $script:Look.Count) { [void](Invoke-Side $tool $script:Look $beside $line $end $begin) }
    }
    $script:Sum.Stopped = [bool](Test-JobStop)
    $script:Sum.Secs = [int]$time.Elapsed.TotalSeconds
    return $script:Sum
}

# -------------------------------------------------- what is kept and removed --

function Test-SafeOwner([string]$Path) {
    try {
        if ([IO.File]::GetAttributes($Path) -band [IO.FileAttributes]::ReparsePoint) { return $false }
        $a = (New-Object IO.DirectoryInfo $Path).GetAccessControl('Owner, Access'); $ok = 'S-1-5-32-544', 'S-1-5-18'
        if ($a.GetOwner([Security.Principal.SecurityIdentifier]).Value -notin $ok) { return $false }
        # A folder of an admin that others may write in, renamed to this name, is not ours
        foreach ($x in $a.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) { if ($x.AccessControlType -eq 'Allow' -and $x.IdentityReference.Value -notin $ok -and ([int]$x.FileSystemRights -band -bnot 0x1200a9)) { return $false } }
        return $true
    } catch { return $false }
}

function New-SafeFolder([string]$Path, [string]$Rights) {
    $a = New-Object Security.AccessControl.DirectorySecurity
    $a.SetSecurityDescriptorSddlForm($Rights)
    [void][IO.Directory]::CreateDirectory($Path, $a)
}

# Makes the folder when it is not there. One that somebody else made is moved out of the way, not used.
function Get-SafeFolder([string]$Sub = '') {
    $admins = 'O:BAG:BAD:P(A;OICI;FA;;;SY)(A;OICI;FA;;;BA)'
    if ((Test-Path -LiteralPath $script:SafeRoot) -and -not (Test-SafeOwner $script:SafeRoot)) {
        [IO.Directory]::Move($script:SafeRoot, ('{0} (not from RigCare {1})' -f $script:SafeRoot, (Get-Date).ToString('yyyyMMdd-HHmmss')))
    }
    if (-not (Test-Path -LiteralPath $script:SafeRoot)) { New-SafeFolder $script:SafeRoot ($admins + '(A;OICI;0x1200a9;;;BU)') }
    if (-not (Test-SafeOwner $script:SafeRoot)) { throw 'Windows did not let RigCare make its folder in ProgramData' }
    if (-not $Sub) { return $script:SafeRoot }
    $d = Join-Path $script:SafeRoot $Sub
    if (-not (Test-Path -LiteralPath $d)) { New-SafeFolder $d $admins }
    return $d
}

function Read-SafeList([string]$Name, [switch]$Strict) {
    try {
        $f = Join-Path $script:SafeRoot $Name
        if (-not (Test-Path -LiteralPath $f) -or -not (Test-SafeOwner $script:SafeRoot)) { return }
        foreach ($x in @((Read-SmallFile $f | ConvertFrom-Json).Items)) { if ($x) { $x } }
    } catch { if ($Strict -and $_.Exception.GetBaseException() -is [IO.IOException]) { throw } }
}

function Write-SafeList([string]$Name, $Items) {
    $f = Join-Path (Get-SafeFolder) $Name
    Write-SmallFile $f (ConvertTo-Json ([pscustomobject]@{ Items = @($Items | Where-Object { $_ }) }) -Depth 9)
}

function Add-KeptFind($Find) {
    $l = @(Read-SafeList 'kept.json' | Where-Object { $_.Key -cne $Find.Key })
    Write-SafeList 'kept.json' ($l + @([pscustomobject]@{ Key = $Find.Key; Name = $Find.Name; Kind = $Find.Kind; Threat = $Find.Threat; Where = $Find.Where; Day = (Get-Date).ToString('yyyy-MM-dd') }))
}

function Remove-KeptFind([string]$Key) { Write-SafeList 'kept.json' @(Read-SafeList 'kept.json' | Where-Object { $_.Key -cne $Key }) }

# RigCare's own quarantine, for what Defender does not take: the file is packed, so nothing can
# start it, and its checksum is compared before the file itself goes.
$script:VaultHead = [Text.Encoding]::ASCII.GetBytes("RIGCARE PACKED 1`n")

function Save-ToVault([IO.FileStream]$In, [string]$To) {
    $out = $null; $z = $null
    try {
        $out = New-Object IO.FileStream $To, ([IO.FileMode]::CreateNew), ([IO.FileAccess]::Write), ([IO.FileShare]::None)
        $out.Write($script:VaultHead, 0, $script:VaultHead.Length)
        $z = New-Object IO.Compression.DeflateStream $out, ([IO.Compression.CompressionLevel]::Fastest), $true
        $in.CopyTo($z); $z.Dispose(); $z = $null; $out.Flush($true)
        $in.Position = 0
        return (Get-StreamHash $in)
    } finally { foreach ($s in $z, $out) { if ($s) { $s.Dispose() } } }
}

# Opens the file so that nobody can change, move or swap it, and says where it really is
function Open-Held([string]$File) {
    if (-not ('RigCare.Held' -as [type])) {
        Add-Type -Namespace RigCare -Name Held -MemberDefinition @'
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] public static extern uint GetFinalPathNameByHandleW(Microsoft.Win32.SafeHandles.SafeFileHandle h, System.Text.StringBuilder s, uint n, uint f);
        [DllImport("kernel32.dll")] public static extern bool SetFileInformationByHandle(Microsoft.Win32.SafeHandles.SafeFileHandle h, int c, ref byte v, uint n);
'@
    }
    $s = New-Object IO.FileStream (Get-LongPath $File), ([IO.FileMode]::Open), ([Security.AccessControl.FileSystemRights]'Read, Delete'), ([IO.FileShare]::Read), 65536, ([IO.FileOptions]::None)
    $b = New-Object Text.StringBuilder 33000
    [void][RigCare.Held]::GetFinalPathNameByHandleW($s.SafeFileHandle, $b, 33000, 0)
    return [pscustomobject]@{ Stream = $s; Path = ($b.ToString() -replace '^\\\\\?\\', '') }
}

function Get-StreamHash($Stream) {
    $h = [Security.Cryptography.SHA256]::Create()
    try { return (-join ($h.ComputeHash($Stream) | ForEach-Object { $_.ToString('x2') })) } finally { $h.Dispose() }
}

function Open-Vault([string]$From) {
    $in = New-Object IO.FileStream $From, ([IO.FileMode]::Open), ([IO.FileAccess]::Read), ([IO.FileShare]::Read)
    $in.Position = $script:VaultHead.Length
    return (New-Object IO.Compression.DeflateStream $in, ([IO.Compression.CompressionMode]::Decompress))
}

# Somebody could have put a link in the way, so another file than the shown one would go
function Test-PlainPath([string]$Path) {
    for ($d = New-Object IO.DirectoryInfo (Split-Path -Parent $Path); $d; $d = $d.Parent) { if ($d.Exists -and (Test-FolderLink $d)) { return $false } }
    return $true
}

function Wait-Gone([string]$File, [int]$Seconds) {
    $end = (Get-Date).AddSeconds($Seconds)
    while ([IO.File]::Exists((Get-LongPath $File))) { if ((Get-Date) -gt $end) { return $false }; Start-Sleep -Milliseconds 100 }
    return $true
}

# Takes one file away. Defender's own quarantine first, RigCare's when Defender leaves it alone.
function Remove-FoundFile($F) {
    $no = { param($why) [pscustomobject]@{ Ok = $false; Why = $why; Entry = $null } }
    $file = [string]$F.File
    $entry = [pscustomobject]@{ Id = [guid]::NewGuid().ToString('N'); How = 'defender'; Name = $F.Name; Kind = $F.Kind; Threat = $F.Threat; Where = $file; Day = (Get-Date).ToString('yyyy-MM-dd'); Hash = ''; Size = $F.Size; Written = $F.Stamp; Undo = $null }
    $i = New-Object IO.FileInfo (Get-LongPath $file)
    if (-not $i.Exists -and -not $F.Stamp) { return (& $no 'RigCare cannot open this place, so the file is still there. Run the scan before Windows starts.') }
    if (-not $i.Exists) { return [pscustomobject]@{ Ok = $true; Why = 'It was already gone.'; Entry = $null } }
    if ($i.LastWriteTimeUtc.Ticks.ToString() -ne [string]$F.Stamp -or [double]$i.Length -ne [double]$F.Size) { return (& $no 'The file changed after the scan. Scan again first.') }
    if (-not (Test-PlainPath $file)) { return (& $no 'The folder is a link to another place, so RigCare leaves it alone.') }
    # A program that runs cannot be taken away
    $mine = @(Get-ProtectedIds)
    $win = $file.StartsWith($env:SystemRoot.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)
    foreach ($p in @(Get-Process | Where-Object { -not $win -and $mine -notcontains $_.Id -and $(try { $_.Path -eq $file } catch { $false }) })) { try { $p.Kill(); [void]$p.WaitForExit(3000) } catch {} }
    $tool = Get-ScanTool
    if ($F.Source -eq 'file' -and $tool -and (Get-ScanShield).Engine) {
        $q = Start-Quiet $tool (Get-ScanLine $file '')
        if (-not $q.Proc.WaitForExit(180000)) { try { $q.Proc.Kill() } catch {} }
        if (Wait-Gone $file 4) { return [pscustomobject]@{ Ok = $true; Why = ''; Entry = $entry } }
    }
    if ($win) { return (& $no 'It is in the Windows folder, and Defender did not take it. Run the scan before Windows starts.') }
    $to = ''; $held = $null
    try {
        $held = Open-Held $file
        if ($held.Path -ne [IO.Path]::GetFullPath($file)) { return (& $no 'The folder is a link to another place, so RigCare leaves it alone.') }
        if ([double]$held.Stream.Length -ne [double]$F.Size) { return (& $no 'The file changed after the scan. Scan again first.') }
        $to = Join-Path (Get-SafeFolder 'quarantine') ($entry.Id + '.bin')
        $entry.Hash = Save-ToVault $held.Stream $to
        $z = Open-Vault $to
        try { $same = ((Get-StreamHash $z) -eq $entry.Hash) } finally { $z.Dispose() }
        if (-not $same) { throw 'the copy is not the same' }
        # Written down before the file goes, so it can always be put back
        $entry.How = 'vault'
        Write-SafeList 'removed.json' (@($entry) + @(Read-SafeList 'removed.json' -Strict))
        $i.Refresh()
        if ($i.Attributes -band [IO.FileAttributes]::ReadOnly) { $i.Attributes = [IO.FileAttributes]::Normal }
        # The file that is held goes, not whatever has its name now
        $yes = [byte]1
        if (-not [RigCare.Held]::SetFileInformationByHandle($held.Stream.SafeFileHandle, 4, [ref]$yes, 1)) { throw 'Windows does not let go of it' }
        $held.Stream.Dispose()
        # From here on the copy stays, also when another program holds the old file open for a while
        if (-not (Wait-Gone $file 3)) { return (& $no 'It is in quarantine, but the old file goes only when the program that uses it is closed. Restart the PC and scan again.') }
        return [pscustomobject]@{ Ok = $true; Why = ''; Entry = $entry }
    } catch {
        $why = $_.Exception.GetBaseException()
        if ($held) { $held.Stream.Dispose() }
        if ($to) { try { [IO.File]::Delete($to) } catch {}; try { Write-SafeList 'removed.json' @(Read-SafeList 'removed.json' -Strict | Where-Object { $_.Id -ne $entry.Id }) } catch {} }
        # The protection of Windows can take it in this moment
        if (Wait-Gone $file 2) { $entry.How = 'defender'; return [pscustomobject]@{ Ok = $true; Why = ''; Entry = $entry } }
        if ($why.HResult -in -2147024784, -2147024857) { return (& $no ('Drive {0} has no room for the copy in quarantine. Make some room and try again.' -f $env:ProgramData.Substring(0, 2))) }
        return (& $no 'A program is using it, or Windows does not let go of it. Restart the PC and try again, or run the scan before Windows starts.')
    } finally { if ($held) { $held.Stream.Dispose() } }
}

# The button Remove, for one or several finds. What was done is written down after each one.
function Remove-Found($Finds) {
    $n = 0; $all = @($Finds)
    foreach ($f in $all) {
        if (Test-JobStop) { [pscustomobject]@{ Key = $f.Key; Name = $f.Name; Ok = $false; Why = 'Not started, because you stopped it.' }; continue }
        Show-Progress $n $all.Count ('Removing ' + $f.Name); $n++
        try {
            if ($f.Source -eq 'place') {
                $r = Repair-HidingPlace $f.Fix
                $r = [pscustomobject]@{ Ok = [bool]$r.Ok; Why = [string]$r.Why; Entry = [pscustomobject]@{ Id = [guid]::NewGuid().ToString('N'); How = 'place'; Name = $f.Name; Kind = $f.Kind; Threat = ''; Where = $f.Where; Day = (Get-Date).ToString('yyyy-MM-dd'); Hash = ''; Size = 0; Written = ''; Undo = $r.Undo } }
            } else { $r = Remove-FoundFile $f }
            if ($r.Ok -and $r.Entry -and $r.Entry.How -ne 'vault') { Write-SafeList 'removed.json' (@($r.Entry) + @(Read-SafeList 'removed.json' -Strict)) }
            Write-JobLog ($f.Where + $(if ($r.Ok) { '   removed' } else { '   not removed: ' + $r.Why }))
            [pscustomobject]@{ Key = $f.Key; Name = $f.Name; Ok = [bool]$r.Ok; Why = [string]$r.Why }
        } catch { [pscustomobject]@{ Key = $f.Key; Name = $f.Name; Ok = $false; Why = (Get-Sentence $_.Exception.Message) } }
    }
}

# The button Put back. The answer is empty when it worked, or it says why not.
function Restore-Removed([string]$Id) {
    $all = @(Read-SafeList 'removed.json'); $e = @($all | Where-Object { $_.Id -eq $Id })[0]
    if (-not $e) { return 'It is not on the list any more.' }
    $file = [string]$e.Where
    if ($e.How -eq 'place') { if (-not (Undo-HidingPlace $e.Undo)) { return 'Windows did not let RigCare change it back.' } }
    else {
        if ([IO.File]::Exists($file)) { return 'There is a file with this name again, so nothing was put back.' }
        if (-not (Test-PlainPath $file)) { return 'The folder is a link to another place now, so nothing was put back.' }
        if ($e.How -eq 'vault') {
            $from = Join-Path (Join-Path $script:SafeRoot 'quarantine') ($e.Id + '.bin'); $tmp = '{0}.{1}.rigcare' -f $file, [guid]::NewGuid().ToString('N')
            try {
                [void][IO.Directory]::CreateDirectory((Split-Path -Parent $file))
                $z = Open-Vault $from
                try { $o = New-Object IO.FileStream $tmp, ([IO.FileMode]::CreateNew), ([IO.FileAccess]::ReadWrite), ([IO.FileShare]::None); try { if (-not (Test-PlainPath $tmp)) { throw 'the folder is a link to another place now' }; $z.CopyTo($o); $o.Position = 0; $h = Get-StreamHash $o } finally { $o.Dispose() } } finally { $z.Dispose() }
                if ($h -ne $e.Hash) { throw 'the saved copy is damaged' }
                if ($e.Written) { [IO.File]::SetLastWriteTimeUtc($tmp, (New-Object DateTime ([long]$e.Written), ([DateTimeKind]::Utc))) }
                [IO.File]::Move($tmp, $file); [IO.File]::Delete($from)
            } catch { try { [IO.File]::Delete($tmp) } catch {}; return ('It was not put back: ' + (Get-Sentence $_.Exception.Message)) }
        } else {
            $q = Start-Quiet (Get-ScanTool) ('-Restore -FilePath "{0}"' -f $file)
            if (-not $q.Proc.WaitForExit(60000)) { try { $q.Proc.Kill() } catch {} }
            Start-Sleep -Milliseconds 1500
            if (-not [IO.File]::Exists($file)) { return 'Defender did not give it back. Look in Windows Security, under Protection history: there you can allow it.' }
        }
    }
    Write-SafeList 'removed.json' @($all | Where-Object { $_.Id -ne $Id })
    return ''
}

# Gone for good: only RigCare's own packed copy. Defender empties its quarantine by itself.
function Clear-Removed([string]$Id) {
    $all = @(Read-SafeList 'removed.json'); $e = @($all | Where-Object { $_.Id -eq $Id })[0]
    if ($e -and $e.How -eq 'vault') { [IO.File]::Delete((Join-Path (Join-Path $script:SafeRoot 'quarantine') ($e.Id + '.bin'))) }
    if ($e -and $e.How -eq 'place' -and $e.Undo.Kind -eq 'file' -and ([string]$e.Undo.From).StartsWith((Join-Path $script:SafeRoot 'startup') + '\', [StringComparison]::OrdinalIgnoreCase)) { [IO.File]::Delete([string]$e.Undo.From) }
    Write-SafeList 'removed.json' @($all | Where-Object { $_.Id -ne $Id })
}

function Get-ScanLists {
    $drives = @(foreach ($d in [IO.DriveInfo]::GetDrives()) { try { if ($d.DriveType -in 'Fixed', 'Removable' -and $d.IsReady) { [pscustomobject]@{ Id = $d.Name.Substring(0, 2); Label = [string]$d.VolumeLabel; Usb = ($d.DriveType -eq 'Removable'); Used = [double]($d.TotalSize - $d.TotalFreeSpace) } } } catch {} })
    [pscustomobject]@{ Shield = (Get-ScanShield); Drives = $drives; Kept = @(Read-SafeList 'kept.json'); Removed = @(Read-SafeList 'removed.json') }
}

# Windows restarts at once and scans before anything else has started
function Start-OfflineScan { Start-MpWDOScan -ErrorAction Stop }
