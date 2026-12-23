# ---------------------------------------------------------- [4] startup apps --

# Keys for picking items in a list: 1-9, then letters. Each screen leaves out
# the letters it uses for its own commands (N = back, R = restore...). Longer
# lists get pages (Left / Right arrow).
$script:AllKeys = @('1', '2', '3', '4', '5', '6', '7', '8', '9') + @('abcdefghijklmnopqrstuvwxyz'.ToCharArray() | ForEach-Object { [string]$_ })

function Get-ItemKeys([string[]]$Reserved) {
    return , @($script:AllKeys | Where-Object { $Reserved -notcontains $_ })
}

function Get-ExePath([string]$Command) {
    if (-not $Command) { return $null }
    $c = [Environment]::ExpandEnvironmentVariables($Command.Trim())
    if ($c.StartsWith('"')) {
        $e = $c.IndexOf('"', 1)
        if ($e -gt 1) { return $c.Substring(1, $e - 1) }
    }
    $m = [regex]::Match($c, '^(.+?\.exe)\b', 'IgnoreCase')
    if ($m.Success) { return $m.Groups[1].Value }
    return ($c -split ' ')[0]
}

function New-StartupApp([string]$Name, [string]$Command, [string]$Approved, [string]$Display = '') {
    $on = $true
    try {
        $v = (Get-Item -LiteralPath $Approved -ErrorAction Stop).GetValue($Name)
        if ($v -is [byte[]] -and $v.Length -gt 0) { $on = (($v[0] -band 1) -eq 0) }
    } catch {}
    $exe = Get-ExePath $Command
    $desc = ''; $company = ''
    try {
        $vi = (Get-Item -LiteralPath $exe -ErrorAction Stop).VersionInfo
        $desc = ([string]$vi.FileDescription).Trim(); $company = [string]$vi.CompanyName
    } catch {}
    $note = ''
    if ($Name -eq 'SecurityHealth' -or ($exe -and $exe -like "$env:SystemRoot\*") -or
        $company -match 'Realtek|NVIDIA|Advanced Micro Devices|Intel|Synaptics|ELAN|Dolby|Waves|Conexant|Cirrus') {
        $note = 'keep on: Windows / driver'
    } elseif ("$Name $desc $company" -match 'Vanguard|FACEIT|EasyAntiCheat|Easy Anti-Cheat|BattlEye|ESEA') {
        $note = 'keep on: game anti-cheat'
    } elseif ($company -match 'Logitech|Razer|SteelSeries|Corsair|HyperX|ASUSTeK|Micro-Star|GIGABYTE|NZXT|Wooting|Glorious') {
        $note = 'mouse / keyboard / RGB app'
    }
    if (-not $Display) { $Display = $Name }
    # Long ids like "MicrosoftEdgeAutoLaunch_8237AE..." read better as their description
    if ($Display.Length -gt 24 -and $desc) { $Display = $desc; $desc = '' }
    [pscustomobject]@{ Name = $Name; Display = $Display; Desc = $desc; Note = $note; Approved = $Approved; On = $on; New = $on
                       AllUsers = ($Approved -like 'HKLM:*') }
}

function Get-StartupApps {
    $apps = @(Get-StartupEntries)
    # The same app can start from two places: say which one is for all users
    foreach ($g in @($apps | Group-Object Display | Where-Object { $_.Count -gt 1 })) {
        foreach ($a in $g.Group) { if ($a.AllUsers) { $a.Display = $a.Display + ' (all users)' } }
    }
    return $apps
}

function Get-StartupEntries {
    $ua = $script:U.Reg + '\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved'
    $ma = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved'
    $runs = @(
        @(($script:U.Reg + '\Software\Microsoft\Windows\CurrentVersion\Run'), "$ua\Run"),
        @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run', "$ma\Run"),
        @('HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run', "$ma\Run32"))
    foreach ($r in $runs) {
        $key = $null
        try { $key = Get-Item -LiteralPath $r[0] -ErrorAction Stop } catch { continue }
        foreach ($n in $key.GetValueNames()) {
            if ($n) { New-StartupApp $n ([string]$key.GetValue($n)) $r[1] }
        }
    }
    $folders = @(
        @("$($script:U.Roaming)\Microsoft\Windows\Start Menu\Programs\Startup", "$ua\StartupFolder"),
        @("$env:ProgramData\Microsoft\Windows\Start Menu\Programs\StartUp", "$ma\StartupFolder"))
    $shell = $null
    try {
        $shell = New-Object -ComObject WScript.Shell
        foreach ($f in $folders) {
            foreach ($file in @(Get-ChildItem -LiteralPath $f[0] -File -Force -ErrorAction SilentlyContinue)) {
                if ($file.Name -eq 'desktop.ini') { continue }
                $target = $file.FullName
                if ($file.Extension -eq '.lnk' -and $shell) {
                    $lnk = $null
                    try { $lnk = $shell.CreateShortcut($file.FullName); $target = $lnk.TargetPath } catch {}
                    finally { if ($lnk) { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($lnk) } }
                }
                New-StartupApp $file.Name ('"' + $target + '"') $f[1] ([IO.Path]::GetFileNameWithoutExtension($file.Name))
            }
        }
    } finally {
        if ($shell) { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($shell) }
    }
}

# Draws one page of a long list (Startup Apps, Bloatware). Returns the index
# of the first item on the page. Left / Right arrow (or Page Up / Down) flip pages.
function Get-PageStart([int]$Count, [int]$Per, [ref]$Page) {
    $pages = [math]::Max(1, [int][math]::Ceiling($Count / [double]$Per))
    if ($Page.Value -ge $pages) { $Page.Value = $pages - 1 }
    if ($Page.Value -lt 0) { $Page.Value = 0 }
    return ($Page.Value * $Per)
}

function Show-PageLine([int]$Count, [int]$Per, [int]$Page, [string]$What) {
    $pages = [math]::Max(1, [int][math]::Ceiling($Count / [double]$Per))
    if ($pages -le 1) { return }
    $from = $Page * $Per + 1
    $to = [math]::Min($Count, ($Page + 1) * $Per)
    Say ''
    Say ('   Page {0} of {1}: {2} {3}-{4} of {5}. Left / Right arrow for the other page(s).' -f ($Page + 1), $pages, $What, $from, $to, $Count) Cyan
}

function Save-StartupChanges($Changed) {
    $off = @(); $on = @()
    foreach ($a in $Changed) {
        try {
            if (-not (Test-Path -LiteralPath $a.Approved)) { [void](New-Item -Path $a.Approved -Force) }
            # Same format Task Manager uses: 02 = on, 03 = off + when it was turned off
            $bytes = New-Object byte[] 12
            if ($a.New) { $bytes[0] = 2 }
            else { $bytes[0] = 3; [Array]::Copy([BitConverter]::GetBytes((Get-Date).ToFileTime()), 0, $bytes, 4, 8) }
            [void](New-ItemProperty -LiteralPath $a.Approved -Name $a.Name -Value $bytes -PropertyType Binary -Force)
            $a.On = $a.New
            if ($a.New) { $on += $a.Display } else { $off += $a.Display }
        } catch {}
    }
    Show-Screen 'STARTUP APPS' $true
    if ($off.Count -gt 0) { Say-Parts '   Turned off:  ' White ($off -join ', ') Gray }
    if ($on.Count -gt 0) { Say-Parts '   Turned on:   ' White ($on -join ', ') Green }
    Say ''
    Say '   This takes effect the next time you start your PC.' Cyan
    Say '   Changed your mind? Switch them back here, or in Task Manager > Startup apps.' DarkGray
    if ($off.Count -gt 0) {
        Show-Meaning @('Windows starts faster and has more free RAM after the next restart.',
                       'The apps you turned off do not open by themselves: open them when you need',
                       'them. Until then they do not show messages or download updates.')
    }
    Wait-Back
}

function Show-StartupHelp {
    Show-Help 'STARTUP APPS' @('Turning an app off here only stops it from starting with Windows.',
                               'It stays installed, and you can still open it yourself.') @(
        @('Usually fine to turn off', 'Game launchers (Steam, Epic, EA, Ubisoft, Battle.net), Discord, Spotify,',
          'Teams, Skype, and app updaters. You open them when you need them.'),
        @('Better to keep on', 'Your antivirus, sound and graphics card apps (Realtek, NVIDIA, AMD),',
          'game anti-cheat (Vanguard, FACEIT), the touchpad, mouse or keyboard app',
          'you use, and your cloud backup. The list marks many of these "keep on".'),
        @('What you notice', 'Windows starts faster and has more free RAM, after the next restart.',
          'An app that is off does not show messages or update until you open it.'),
        @('Undo', 'Switch it back ON here, or in Task Manager > Startup apps.'))
}

function Show-StartupApps {
    Show-Screen 'STARTUP APPS' $true
    Say '   Looking for startup apps...' DarkGray
    $apps = @(Get-StartupApps | Sort-Object @{ Expression = { $_.Note -like 'keep*' } }, Display)
    $keys = Get-ItemKeys @('n')
    $per = [math]::Min($keys.Count, 24)
    $page = 0
    while ($true) {
        Show-Screen 'STARTUP APPS' $true
        if ($apps.Count -eq 0) { Say '   No startup apps found.' Green; Wait-Back; return }
        $onCount = @($apps | Where-Object { $_.New }).Count
        Say ('   {0} apps can start with Windows, {1} are on. Each one slows down startup' -f $apps.Count, $onCount)
        Say '   and uses RAM in the background. Turning one off does not uninstall it:'
        Say '   you can still open it yourself, and turn it back on here any time.'
        Say ''
        $start = Get-PageStart $apps.Count $per ([ref]$page)
        $end = [math]::Min($apps.Count, $start + $per) - 1
        for ($i = $start; $i -le $end; $i++) {
            $a = $apps[$i]
            Write-Host '   [' -ForegroundColor DarkGray -NoNewline
            Write-Host $keys[$i - $start].ToUpper() -ForegroundColor Cyan -NoNewline
            Write-Host '] ' -ForegroundColor DarkGray -NoNewline
            if ($a.New) { Write-Host 'ON ' -ForegroundColor Green -NoNewline } else { Write-Host 'OFF' -ForegroundColor DarkGray -NoNewline }
            $mark = if ($a.New -ne $a.On) { '* ' } else { '  ' }
            Write-Host $mark -ForegroundColor Yellow -NoNewline
            $nm = $a.Display; if ($nm.Length -gt 24) { $nm = $nm.Substring(0, 23) + '~' }
            Write-Host ('{0,-25}' -f $nm) -ForegroundColor White -NoNewline
            $d = $a.Desc; if ($d -eq $a.Display) { $d = '' }; if ($d.Length -gt 30) { $d = $d.Substring(0, 29) + '~' }
            Write-Host ('{0,-31}' -f $d) -ForegroundColor DarkGray -NoNewline
            Write-Host $a.Note -ForegroundColor DarkYellow
        }
        Show-PageLine $apps.Count $per $page 'apps'
        $changed = @($apps | Where-Object { $_.New -ne $_.On })
        Say ''
        Say '   Press a number or letter to switch an app ON or OFF.  * = not saved yet' DarkGray
        Say '   Store apps (like Spotify from the Store) are only in Task Manager > Startup apps.' DarkGray
        Say ''
        if ($changed.Count -gt 0) { Show-Keys 'Enter' ('Save ' + $changed.Count + ' change(s)') '?' 'Which can I turn off?' 'Esc' 'Back' }
        else { Show-Keys '?' 'Which can I turn off?' 'Esc' 'Back' }
        $k = Read-Key
        if ($k -eq '?') { Show-StartupHelp; continue }
        if ($k -eq 'enter' -and $changed.Count -gt 0) { Save-StartupChanges $changed; return }
        if ($k -eq 'esc' -or $k -eq 'n') {
            if ($changed.Count -gt 0 -and (Ask-YesNo ('Save your {0} change(s) first?' -f $changed.Count))) { Save-StartupChanges $changed }
            return
        }
        if ($k -eq 'left') { $page--; continue }
        if ($k -eq 'right') { $page++; continue }
        $idx = [array]::IndexOf($keys, $k)
        if ($idx -ge 0 -and $idx -lt $per -and ($start + $idx) -le $end) { $apps[$start + $idx].New = -not $apps[$start + $idx].New }
    }
}
