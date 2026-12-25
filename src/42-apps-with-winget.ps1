# ---------------------------------------------------------------- apps (winget) --

# The apps of the Apps page, one per line: id | name | category | what it is |
# home page | flags (t = popular, u = installs without admin rights, b = has a
# paid version, x = free trial only). RigCare downloads nothing itself: winget,
# the app installer built into Windows, gets each app from its maker and checks
# the file before it runs.
function Get-AppCatalog {
    $cell = -1
    foreach ($line in ($script:AppText -split "`r?`n")) {
        $p = $line.Split('|')
        if ($p.Count -lt 6) { continue }
        $cell++
        [pscustomobject]@{ Cell = $cell; Id = $p[0]; Name = $p[1]; Cat = $p[2]; Desc = $p[3]; Url = $p[4]; Top = $p[5].Contains('t'); NoAdmin = $p[5].Contains('u')
                           Paid = $(if ($p[5].Contains('x')) { 'trial' } elseif ($p[5].Contains('b')) { 'paid extras' } else { '' }) }
    }
}

# The picture with the logos of the apps. Without it the list shows letters.
function Get-AppIcons([string]$Self, [bool]$Online = $true) { return , (Get-OwnFile 'app-icons.png' $script:IconHash $script:IconUrl $Self $Online) }

# The font of the window. Without it the window uses the one of Windows.
function Get-OwnFont([string]$Self, [bool]$Online = $true) { return , (Get-OwnFile 'font\inter.ttc' $script:FontHash $script:FontUrl $Self $Online) }

# A file that belongs to RigCare: from its own data folder, next to RigCare.bat, or once from
# its own GitHub page. Only the exact file is taken, which its checksum proves.
function Get-OwnFile([string]$Name, [string]$Hash, [string]$Url, [string]$Self, [bool]$Online = $true) {
    $ok = { param($b) if (-not $b -or $b.Length -eq 0) { return $false }
            $h = [Security.Cryptography.SHA256]::Create()
            try { return (-join ($h.ComputeHash([byte[]]$b) | ForEach-Object { $_.ToString('x2') })) -eq $Hash } finally { $h.Dispose() } }
    $kept = Join-Path (Split-Path -Parent $script:StateFile) $Name
    $near = if ($Self -match '^[A-Za-z]:\\') { Join-Path (Split-Path -Parent $Self) ('images\' + (Split-Path -Leaf $Name)) } else { '' }
    foreach ($f in @($kept, $near)) {
        try {
            if (-not $f -or -not [IO.File]::Exists($f) -or (New-Object IO.FileInfo $f).Length -gt 5MB) { continue }
            $b = [IO.File]::ReadAllBytes($f)
            if (& $ok $b) { if ($f -ne $kept) { Save-OwnFile $kept $b }; return , $b }
        } catch {}
    }
    if (-not $Online) { return $null }
    try {
        $b = Get-WebBytes ($Url -f $script:Version) 5MB
        if (& $ok $b) { Save-OwnFile $kept $b; return , $b }
    } catch {}
    return $null
}

# A small file from the internet, only in memory. With a label it shows how far it is and can be stopped.
function Get-WebBytes([string]$Url, [double]$Max, [string]$Label = '') {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $q = [Net.HttpWebRequest]::Create($Url)
    $q.UserAgent = 'RigCare-by-Temp'; $q.Timeout = 15000; $q.ReadWriteTimeout = 15000
    try { $a = $q.GetResponse() } catch { throw 'GitHub did not answer. Check your internet and try again' }
    try {
        if ($a.ResponseUri.Scheme -ne 'https') { throw 'the connection is not safe' }
        $all = [double]$a.ContentLength
        if ($all -gt $Max) { throw 'the file is bigger than it can be' }
        $until = (Get-Date).AddMinutes(3); $m = New-Object IO.MemoryStream; $s = $a.GetResponseStream(); $buf = New-Object byte[] 65536
        while (($n = $s.Read($buf, 0, $buf.Length)) -gt 0) {
            $m.Write($buf, 0, $n)
            if ($m.Length -gt $Max) { throw 'the file is bigger than it can be' }
            if ((Get-Date) -gt $until) { throw 'the download took too long' }
            if ($Label) { if (Test-JobStop) { throw 'you stopped it' }; if ($all -gt 0) { Show-Progress ([int]($m.Length / 1KB)) ([int]($all / 1KB)) $Label } }
        }
        if ($all -gt 0 -and $m.Length -ne $all) { throw 'the download was cut off' }
        return , $m.ToArray()
    }
    catch [Management.Automation.MethodInvocationException] { throw 'the connection to GitHub broke. Check your internet and try again' }
    finally { $a.Close() }
}

function Save-OwnFile([string]$File, [byte[]]$Bytes) {
    try { [void][IO.Directory]::CreateDirectory((Split-Path -Parent $File)); [IO.File]::WriteAllBytes($File, $Bytes) } catch {}
}

function Get-WingetExe {
    $c = Get-Command winget.exe -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    # The signed-in person can have it while the admin account does not
    $p = Join-Path $script:U.Local 'Microsoft\WindowsApps\winget.exe'
    if (-not $script:U.Other -and (Test-Path -LiteralPath $p)) { return $p }
    return $null
}

function Join-WingetArgs([string[]]$ArgList) {
    return (@($ArgList | ForEach-Object { if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '') + '"' } else { $_ } }) -join ' ')
}

# A line winget wrote without the spinner and progress characters, or '' when nothing is left
function Get-WingetLine([string]$Line) {
    $clean = ($Line -replace '[\x08\r]', '' -replace '[^\x20-\x7E\u00A0-\uFFEF]', '').TrimEnd()
    if ($clean -match '^-{10,}$') { return $clean }
    if ($clean.Trim().Length -gt 1 -and $clean -notmatch '^[\s\-\\|/\u2580-\u259F]+(\d.*)?$') { return $clean }
    return ''
}

# Runs winget, sends its lines to the log and returns its exit code and text
function Invoke-Winget([string[]]$ArgList, [bool]$Quiet = $false) {
    $r = [pscustomobject]@{ Code = -1; Lines = @() }
    $exe = Get-WingetExe
    if (-not $exe) { $r.Code = 'nowinget'; return $r }
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $exe
    $psi.Arguments = Join-WingetArgs $ArgList
    $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [Text.Encoding]::UTF8; $psi.StandardErrorEncoding = [Text.Encoding]::UTF8
    try { $p = [Diagnostics.Process]::Start($psi) } catch { $r.Lines = @($_.Exception.Message); return $r }
    $err = $p.StandardError.ReadToEndAsync()
    $list = New-Object System.Collections.Generic.List[string]
    $task = $p.StandardOutput.ReadLineAsync()
    while ($true) {
        if (Test-JobStop 'now') { try { $p.Kill() } catch {}; $r.Code = 'stopped'; $r.Lines = $list.ToArray(); return $r }
        if (-not $task.Wait(400)) { continue }
        $line = $task.Result
        if ($null -eq $line) { break }
        $clean = Get-WingetLine $line
        if ($clean) { $list.Add($clean); if (-not $Quiet -and $clean -notmatch '^-{10,}$') { Write-JobLog $clean.Trim() } }
        $task = $p.StandardOutput.ReadLineAsync()
    }
    $p.WaitForExit()
    $r.Code = $p.ExitCode
    $r.Lines = $list.ToArray()
    try { if ($err.Wait(2000) -and $err.Result.Trim() -and -not $Quiet) { Write-JobLog $err.Result.Trim() } } catch {}
    return $r
}

# winget tells how far a download is only in a console, never to a program that reads its
# output. This window has a console, a hidden one: winget writes there, and this reads it.
function Test-OwnConsole {
    try { return [bool]($script:Con -and -not [Console]::IsOutputRedirected -and $script:Con.BufferSize.Width -ge 70 -and $script:Con.BufferSize.Height -ge 30) } catch { return $false }
}

function Clear-OwnConsole {
    $all = New-Object Management.Automation.Host.Rectangle -ArgumentList @(-1, -1, -1, -1)
    $script:Con.SetBufferContents($all, (New-Object Management.Automation.Host.BufferCell -ArgumentList @([char]' ', $script:Con.ForegroundColor, $script:Con.BackgroundColor, [Management.Automation.Host.BufferCellType]::Complete)))
    $script:Con.CursorPosition = New-Object Management.Automation.Host.Coordinates -ArgumentList @(0, 0)
}

# The lines $From to $To of the console, as text
function Read-OwnConsole([int]$From, [int]$To) {
    $w = $script:Con.BufferSize.Width
    $b = $script:Con.GetBufferContents((New-Object Management.Automation.Host.Rectangle -ArgumentList @(0, $From, ($w - 1), $To)))
    for ($y = 0; $y -le $To - $From; $y++) {
        $s = New-Object Text.StringBuilder $w
        for ($x = 0; $x -lt $w; $x++) { $c = $b[$y, $x]; if ($c.BufferCellType -ne 'Trailing') { [void]$s.Append($c.Character) } }
        $s.ToString().TrimEnd()
    }
}

function ConvertFrom-WingetSize([string]$Number, [string]$Unit) {
    $v = 0.0
    [void][double]::TryParse($Number.Replace(',', '.'), [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$v)
    return $v * @{ B = 1; KB = 1KB; MB = 1MB; GB = 1GB; TB = 1TB }[$Unit]
}

# How far it is, from what winget wrote last: Part (0 to 1, or -1 when the size is not
# known) and Text. Nothing when there is no download on these lines.
function Read-WingetProgress([string]$Text) {
    $m = [regex]::Match($Text, '(\d+(?:[.,]\d+)?)\s*(TB|GB|MB|KB|B)\s*/\s*(\d+(?:[.,]\d+)?)\s*(TB|GB|MB|KB|B)')
    if ($m.Success) {
        $have = ConvertFrom-WingetSize $m.Groups[1].Value $m.Groups[2].Value; $all = ConvertFrom-WingetSize $m.Groups[3].Value $m.Groups[4].Value
        if ($all -gt 0) { return [pscustomobject]@{ Part = [math]::Min(1.0, $have / $all); Text = ('{0} of {1}' -f (Format-Size $have), (Format-Size $all)) } }
    }
    $m = [regex]::Match($Text, '^[\s\-\\|/\u2580-\u259F]*(\d+(?:[.,]\d+)?)\s*(TB|GB|MB|KB)\s*$')
    if ($m.Success) { return [pscustomobject]@{ Part = -1.0; Text = (Format-Size (ConvertFrom-WingetSize $m.Groups[1].Value $m.Groups[2].Value)) } }
}

function Get-MinuteText([datetime]$Since) { $m = [int][math]::Floor(((Get-Date) - $Since).TotalMinutes); return $(if ($m -lt 1) { '' } else { ", $m min" }) }

# The bar for app $At of $Of: a download fills most of its part, its installer the rest
function Show-AppStep([string]$Label, [int]$At, [int]$Of, [double]$Part, [string]$Step) {
    Show-Progress ([int](1000 * (($At - 1 + [math]::Min(0.99, $Part)) / [math]::Max(1, $Of)))) 1000 ($Label + ': ' + $Step)
}

# Runs winget in the hidden console and shows what it does: how much of the download is
# there, then how long the installer runs. $At, $Of: which app this is, of how many.
function Invoke-WingetLive([string[]]$ArgList, [string]$Label, [int]$At, [int]$Of) {
    $r = [pscustomobject]@{ Code = -1; Lines = @() }
    $exe = Get-WingetExe
    if (-not $exe) { $r.Code = 'nowinget'; return $r }
    $cp = $null
    try { $cp = [Console]::OutputEncoding; Clear-OwnConsole } catch { return (Invoke-Winget $ArgList) }
    try {
        $psi = New-Object Diagnostics.ProcessStartInfo
        $psi.FileName = $exe; $psi.Arguments = Join-WingetArgs $ArgList; $psi.UseShellExecute = $false
        try { $p = [Diagnostics.Process]::Start($psi) } catch { $r.Lines = @($_.Exception.Message); return $r }
        $t0 = Get-Date; $moved = $t0; $inst = $null; $was = ''; $bar = 0.02; $url = -1; $gone = 0
        while (-not $p.WaitForExit(400)) {
            # A download can be stopped at any time. An installer finishes first, unless Stop is pressed again
            if ((Test-JobStop 'now') -or (-not $inst -and (Test-JobStop))) { try { $p.Kill() } catch {}; $r.Code = 'stopped'; return $r }
            $lines = @(); $y = 0
            try { $y = $script:Con.CursorPosition.Y; $top = [math]::Max(0, $y - $(if ($url -lt 0) { 12 } else { 1 })); $lines = @(Read-OwnConsole $top $y) } catch {}
            if ($url -lt 0) { for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '\shttps?://') { $url = $top + $i } } }
            $now = $null; foreach ($l in @($lines | Select-Object -Last 2)) { $x = Read-WingetProgress $l; if ($x) { $now = $x } }
            if ($now) {
                $gone = 0; $inst = $null
                if ($now.Text -ne $was) { $was = $now.Text; $moved = Get-Date }
                # The bar never goes back, also when a second file (a part the app needs) starts at 0
                if ($now.Part -ge 0) { $bar = [math]::Max($bar, 0.02 + 0.83 * $now.Part) }
                $t = 'downloading, ' + $now.Text
                if (((Get-Date) - $moved).TotalSeconds -gt 45) { $t += '. Nothing has come for a while. winget tries another way by itself, or press Stop and try later.' }
                Show-AppStep $Label $At $Of $bar $t
                continue
            }
            # The line with the download is gone twice in a row, or winget wrote on below it
            $gone++
            if (-not $inst -and (($was -and $gone -ge 2) -or ($url -ge 0 -and $y -ge $url + 3))) { $inst = Get-Date }
            if ($inst) {
                $min = ((Get-Date) - $inst).TotalMinutes
                $t = 'its installer is running' + (Get-MinuteText $inst)
                if ($min -ge 10) { $t += '. That is long: it can be waiting for something. Press Stop twice to go on without it.' }
                $bar = [math]::Max($bar, 0.85 + 0.14 * (1 - [math]::Exp(-$min)))
                Show-AppStep $Label $At $Of $bar $t
            } elseif (-not $was) { Show-AppStep $Label $At $Of $bar ($(if ($url -ge 0) { 'starting the download' } else { 'getting ready' }) + (Get-MinuteText $t0)) }
        }
        $r.Code = $p.ExitCode
        try { $r.Lines = @(Read-OwnConsole 0 ([math]::Min(400, $script:Con.CursorPosition.Y)) | ForEach-Object { Get-WingetLine $_ } | Where-Object { $_ }) } catch {}
        foreach ($l in $r.Lines) { Write-JobLog $l.Trim() }
        return $r
    } finally { if ($cp) { try { [Console]::OutputEncoding = $cp } catch {} } }
}

# With the progress when this window has its console, else without it
function Invoke-WingetApp([string[]]$ArgList, [string]$Label, [int]$At, [int]$Of) {
    if (Test-OwnConsole) { return (Invoke-WingetLive $ArgList $Label $At $Of) }
    return (Invoke-Winget $ArgList)
}

# winget's result codes, in plain words. The codes are the same in every language.
function Get-WingetText($Code) {
    if ($Code -is [string]) { if ($Code -eq 'nowinget') { return 'winget is missing: Repair > Fix winget' } else { return 'stopped. If its installer had already started, it finishes by itself.' } }
    switch ([int]$Code) {
        0 { return 'done' }
        -1978335189 { return 'winget had nothing to install. The app may be up to date already. If not, update it inside the app.' }
        -1978335090 { return 'winget cannot update this kind of install. Update it inside the app, or uninstall it and install it again.' }
        -1978335135 { return 'already installed' }
        -1978334963 { return 'a version is already installed' }
        -1978334962 { return 'a newer version is already installed' }
        -1978335212 { return 'not found by winget' }
        -1978335210 { return 'it is on this PC more than once: use Settings > Apps' }
        -1978335224 { return 'the download failed: check the internet and try again' }
        -1978335215 { return 'the download did not match its checksum, so it was not run. Try again in a day or two.' }
        -1978335216 { return 'there is no version for this PC' }
        -1978335226 { return 'its installer stopped with an error' }
        -1978335184 { return 'its uninstaller stopped with an error: use Settings > Apps' }
        -1978335185 { return 'winget does not know how to uninstall it: use Settings > Apps' }
        -1978335157 { return 'winget could not read its app list: check the internet and try again' }
        -1978335146 { return 'it does not install with admin rights' }
        -1978334975 { return 'it is open: close it and try again' }
        -1978334974 { return 'another install is running: try again in a minute' }
        -1978334973 { return 'a file is in use: close the app and try again' }
        -1978334972 { return 'something it needs is missing: get it from its website' }
        -1978334971 { return 'the drive is full' }
        -1978334970 { return 'the PC has not enough memory for it' }
        -1978334969 { return 'no internet' }
        -1978334967 { return 'installed: restart the PC to finish' }
        -1978334966 { return 'restart the PC, then install it again' }
        -1978334965 { return 'done: its installer restarts the PC' }
        -1978334964 { return 'canceled' }
        -1978334961 { return 'blocked by a policy on this PC' }
        -1978335174 { return 'winget is blocked by a policy on this PC' }
        -1978335137 { return 'it needs a folder picked by you: get it from its website' }
        -1978335107 { return 'it only uninstalls without admin rights: use Settings > Apps' }
    }
    return ('winget stopped with code 0x{0:X8}' -f [int]$Code)
}

$script:WingetGood = @(0, -1978335189, -1978335135, -1978334967, -1978334965)
$script:WingetArgs = @('--exact', '--source', 'winget', '--silent', '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')

# A few apps (Spotify...) refuse to install with admin rights. Windows' Task
# Scheduler can start winget as the signed-in person without them: the task is
# made, run once and removed again.
function Invoke-WingetAsUser([string[]]$ArgList, [string]$Label = 'Installing', [int]$At = 1, [int]$Of = 1) {
    $r = [pscustomobject]@{ Code = -1; Lines = @() }
    $task = 'RigCare install as user'
    $log = Join-Path $script:U.Temp 'rigcare-winget.log'
    try {
        $who = (New-Object Security.Principal.SecurityIdentifier $script:U.Sid).Translate([Security.Principal.NTAccount]).Value
        $cmd = '/d /c title RigCare is installing an app & winget.exe ' + ($ArgList -join ' ') + ' > "' + $log + '" 2>&1'
        $act = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\cmd.exe" -Argument $cmd -ErrorAction Stop
        $pri = New-ScheduledTaskPrincipal -UserId $who -LogonType Interactive -RunLevel Limited -ErrorAction Stop
        $set = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 30)
        [void](Register-ScheduledTask -TaskName $task -Action $act -Principal $pri -Settings $set -Force -ErrorAction Stop)
        Start-ScheduledTask -TaskName $task -ErrorAction Stop
        Start-Sleep -Seconds 2
        $t0 = Get-Date; $until = $t0.AddMinutes(30)
        while ((Get-Date) -lt $until) {
            # In this way winget tells nothing until it is done, so only the time is shown
            Show-AppStep $Label $At $Of (0.9 * (1 - [math]::Exp(-((Get-Date) - $t0).TotalMinutes / 2))) ('downloading and installing' + (Get-MinuteText $t0))
            $st = [string](Get-ScheduledTask -TaskName $task -ErrorAction Stop).State
            if ($st -ne 'Running' -and $st -ne 'Queued') { break }
            if (Test-JobStop 'now') { Stop-ScheduledTask -TaskName $task -ErrorAction SilentlyContinue; $r.Code = 'stopped'; return $r }
            Start-Sleep -Milliseconds 700
        }
        $raw = [int64](Get-ScheduledTaskInfo -TaskName $task -ErrorAction Stop).LastTaskResult
        $r.Code = [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]($raw -band 0xFFFFFFFFL)), 0)
        try { $r.Lines = @([IO.File]::ReadAllLines($log) | ForEach-Object { ($_ -replace '[^\x20-\x7E]', '').Trim() } | Where-Object { $_.Length -gt 1 -and $_ -notmatch '^[-\\|/ ]+$' }) } catch {}
        foreach ($l in @($r.Lines | Select-Object -Last 6)) { Write-JobLog $l }
    } catch { Write-JobLog $_.Exception.Message }
    finally {
        try { Unregister-ScheduledTask -TaskName $task -Confirm:$false -ErrorAction Stop } catch {}
        try { Remove-Item -LiteralPath $log -Force -ErrorAction Stop } catch {}
    }
    return $r
}

# Chrome's download address always has the newest file. When Google was faster than winget's
# list, the check of the file fails. winget has a second Chrome with a fixed file for that.
$script:AppTwin = @{ 'Google.Chrome' = 'Google.Chrome.EXE' }

# Installs, updates or removes the picked apps, one after the other
function Invoke-AppJob([string]$What, $Apps) {
    $out = @(); $i = 0; $n = @($Apps).Count
    $verb = switch ($What) { 'install' { 'Installing' } 'upgrade' { 'Updating' } default { 'Removing' } }
    foreach ($a in @($Apps)) {
        if (Test-JobStop) { break }
        $i++
        $label = '{0} {1}' -f $verb, $a.Name; if ($n -gt 1) { $label += ' ({0} of {1})' -f $i, $n }
        Show-Progress ($i - 1) $n $label
        Write-JobLog ('--- {0} {1}' -f $verb, $a.Name)
        if ($What -eq 'uninstall') { $al = @('uninstall', '--id', $a.Id, '--exact', '--source', 'winget', '--silent', '--accept-source-agreements', '--disable-interactivity') }
        else { $al = @($What, '--id', $a.Id) + $script:WingetArgs }
        # winget would only unpack this one: its installer has to run. And it takes a part that
        # games from the Store bring (DirectXRuntime) for this one: without --force it would do
        # nothing then. The check of the file stays on.
        if ($a.Id -eq 'Microsoft.DirectX' -and $What -eq 'install') { $al += @('--installer-type', 'exe', '--force') }
        # This one has to be told its folder: the one its own installer offers
        if ($a.Id -eq 'Blizzard.BattleNet' -and $What -eq 'install') { $al += @('--location', (Join-Path ${env:ProgramFiles(x86)} 'Battle.net')) }
        $r = $null
        if ($a.NoAdmin -and $script:IsAdmin -and $What -ne 'uninstall') { $r = Invoke-WingetAsUser $al $label $i $n }
        else {
            $r = Invoke-WingetApp $al $label $i $n
            # Windows installs one thing at a time: wait up to 2 minutes for the other one
            for ($k = 0; $k -lt 6 -and $r.Code -eq -1978334974; $k++) {
                Show-AppStep $label $i $n 0.85 'waiting until another install on this PC is done'
                for ($j = 0; $j -lt 40 -and -not (Test-JobStop); $j++) { Start-Sleep -Milliseconds 500 }
                if (Test-JobStop) { break }
                $r = Invoke-WingetApp $al $label $i $n
            }
            # The internet or the maker's server did not answer: once more
            if ($r.Code -in -1978335224, -1978335157 -and -not (Test-JobStop)) { Write-JobLog 'The download failed. Trying it once more.'; $r = Invoke-WingetApp $al $label $i $n }
            $twin = $script:AppTwin[[string]$a.Id]
            if ($twin -and -not (Test-JobStop) -and (($What -eq 'install' -and $r.Code -eq -1978335215) -or ($What -eq 'uninstall' -and $r.Code -eq -1978335212))) {
                Write-JobLog 'Trying winget''s second package of this app.'
                $r = Invoke-WingetApp @($al | ForEach-Object { if ($_ -eq $a.Id) { $twin } else { $_ } }) $label $i $n
            }
            if ($r.Code -in -1978335146, -1978335107 -and $script:IsAdmin) {
                Write-JobLog 'It does not install with admin rights: trying again without them.'
                $r = Invoke-WingetAsUser $al $label $i $n
            }
        }
        # "Nothing to install" is fine for an install, but an update that was offered was not made
        $ok = ($script:WingetGood -contains $r.Code) -and -not ($What -eq 'upgrade' -and $r.Code -eq -1978335189)
        $out += [pscustomobject]@{ Id = $a.Id; Name = $a.Name; Ok = $ok; Code = $r.Code; Text = (Get-WingetText $r.Code); Restart = ($r.Code -in -1978334967, -1978334965) }
        Write-JobLog ('    ' + (Get-WingetText $r.Code))
        Show-Progress $i $n $label
        if ($r.Code -is [string]) { break }
    }
    return $out
}

# The update list winget prints, read without relying on its language: the id is
# the word that is a package id on this PC (or looks like one), the two versions
# follow it.
function Read-UpgradeLines([string[]]$Lines, $Known) {
    $on = $false
    foreach ($l in @($Lines)) {
        if ($l -match '^-{10,}\s*$') { $on = $true; continue }
        if (-not $on) { continue }
        $w = @($l -split '\s+' | Where-Object { $_ })
        if ($w.Count -lt 4) { continue }
        $at = 0
        for ($i = 1; $i -lt $w.Count - 1; $i++) { if ($Known.ContainsKey($w[$i])) { $at = $i; break } }
        if (-not $at) {
            for ($i = 1; $i -lt $w.Count - 1; $i++) {
                if ($w[$i] -match '^[A-Za-z0-9][\w+-]*(\.[\w+-]+)+$' -and $w[$i] -match '[A-Za-z]{2}' -and $w[$i] -notmatch '^v?\d+\.\d') { $at = $i; break }
            }
        }
        if (-not $at) { continue }
        $v = @($w | Select-Object -Skip ($at + 1))
        [pscustomobject]@{ Id = $w[$at]; Name = (@($w | Select-Object -First $at) -join ' '); New = $v[$v.Count - 1]; Now = (@($v | Select-Object -First ($v.Count - 1)) -join ' ') }
    }
}

# Which apps are on this PC and which have a newer version, by winget id
function Get-AppState {
    $r = [pscustomobject]@{ Winget = [bool](Get-WingetExe); Ok = $false; Installed = @{}; Updates = @() }
    if (-not $r.Winget) { return $r }
    $f = Join-Path $script:U.Temp ('rigcare-apps-' + [guid]::NewGuid().ToString('N') + '.json')
    $read = $false
    try {
        [void](Invoke-Winget @('export', '-o', $f, '--source', 'winget', '--accept-source-agreements', '--disable-interactivity') $true)
        $j = [IO.File]::ReadAllText($f) | ConvertFrom-Json -ErrorAction Stop
        $read = $true
        foreach ($s in @($j.Sources)) { foreach ($p in @($s.Packages)) { if ($p.PackageIdentifier) { $r.Installed[[string]$p.PackageIdentifier] = $true } } }
    } catch {} finally { try { Remove-Item -LiteralPath $f -Force -ErrorAction Stop } catch {} }
    $u = Invoke-Winget @('upgrade', '--source', 'winget', '--accept-source-agreements', '--disable-interactivity') $true
    # No answer is not the same as "nothing to update". The two other codes mean: nothing found
    $r.Ok = $read -and ($u.Code -in 0, -1978335212, -1978335189)
    # winget offers the old Epic launcher (1.x) as an update for the new one (0.x)
    # An app that is on this PC twice (64-bit and 32-bit) has two lines, but it is one update
    $seen = @{}
    $r.Updates = @(Read-UpgradeLines $u.Lines $r.Installed | Where-Object { -not ($_.Id -eq 'EpicGames.EpicGamesLauncher' -and $_.Now -like '0.*') -and -not $seen.ContainsKey($_.Id) -and ($seen[$_.Id] = $true) })
    foreach ($x in $r.Updates) { $r.Installed[$x.Id] = $true }
    foreach ($k in @($script:AppTwin.Keys)) { if ($r.Installed[$script:AppTwin[$k]]) { $r.Installed[$k] = $true } }
    # winget takes a part that Store games bring for the whole DirectX package: only the files count
    if ($r.Installed['Microsoft.DirectX'] -and @(Get-DxMissing (Get-SysDirs)).Count -gt 0) { [void]$r.Installed.Remove('Microsoft.DirectX') }
    return $r
}
