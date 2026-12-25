<# : RigCare - made by Temp
@echo off
setlocal
set "RIGCARE_SELF=%~f0"
title RigCare - made by Temp
rem ---- always the normal 64-bit PowerShell of Windows, also when a 32-bit program starts this
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if exist "%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe" set "PS=%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe"
if /i "%~1"=="/text" goto text

rem ---- the window: Windows asks for admin rights once. If you click No, it
rem ---- still opens, but it can only look and not change anything. A copy in the
rem ---- temp folder is started, so it also works from a zip, a network drive or
rem ---- a USB stick. The admin part checks that it got exactly this file.
echo.
echo   Starting RigCare. Click "Yes" on the Windows prompt.
echo   (No window? Run it like this for the text version:  RigCare.bat /text)
"%PS%" -NoProfile -ExecutionPolicy Bypass -Command "if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') { Write-Host '  Windows does not let scripts run on this PC (Smart App Control or a work policy), so RigCare cannot start.' -ForegroundColor Yellow; exit 3 }; $g={param($z) [BitConverter]::ToString((New-Object Security.Cryptography.SHA256CryptoServiceProvider).ComputeHash($z)).Replace('-','')}; $f=[string]$env:RIGCARE_SELF; if (-not $w) { $w=$f }; $h=''; try { if (-not $b) { $b=[IO.File]::ReadAllBytes($f) }; $h=& $g $b; $c=[IO.Path]::Combine([IO.Path]::GetTempPath(),'RigCare',$h.Substring(0,16),'RigCare.bat'); $o=$null; try { $o=[IO.File]::ReadAllBytes($c) } catch {}; if (-not $o -or (& $g $o) -ne $h) { [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($c)); [IO.File]::WriteAllBytes($c,$b) }; foreach ($n in 'inter.ttc','app-icons.png') { try { $i=[IO.Path]::Combine([IO.Path]::GetDirectoryName($f),'images',$n); $j=[IO.Path]::Combine([IO.Path]::GetDirectoryName($c),'images'); if ([IO.File]::Exists($i)) { [void][IO.Directory]::CreateDirectory($j); [IO.File]::Copy($i,[IO.Path]::Combine($j,$n),$true) } } catch {} }; $f=$c } catch { if (-not $f) { throw } }; $d=[string][char]34; $x=$env:SystemRoot+'\System32\WindowsPowerShell\v1.0\powershell.exe'; $a='-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -Command '+$d+'$env:PSModulePath=$env:SystemRoot+''\System32\WindowsPowerShell\v1.0\Modules''; $env:RIGCARE_SELF='''+($f -replace '[\x27\u2018-\u201B]','$0$0')+'''; $env:RIGCARE_FROM='''+($w -replace '[\x27\u2018-\u201B]','$0$0')+'''; try { $b=[IO.File]::ReadAllBytes($env:RIGCARE_SELF); if ('''+$h+''' -and [BitConverter]::ToString((New-Object Security.Cryptography.SHA256CryptoServiceProvider).ComputeHash($b)).Replace(''-'','''') -ne '''+$h+''') { throw ''the file was changed while it was starting'' }; $s=[ScriptBlock]::Create([Text.Encoding]::ASCII.GetString($b)) } catch { [void](New-Object -ComObject WScript.Shell).Popup((''RigCare could not start: '' + $_.Exception.Message + ''. Copy RigCare.bat to your desktop and start it from there.''),0,''RigCare'',4144); exit }; . $s'+$d; try { Start-Process -FilePath $x -ArgumentList $a -Verb RunAs -WindowStyle Hidden -ErrorAction Stop } catch { if ($only) { throw }; Start-Process -FilePath $x -ArgumentList $a -WindowStyle Hidden }"
if errorlevel 3 pause
exit /b

:text
"%SystemRoot%\System32\fltmc.exe" >nul 2>&1 || (
    echo.
    echo   RigCare needs admin rights to clean Windows' own temp folders.
    echo   Click "Yes" on the Windows prompt.
    "%PS%" -NoProfile -ExecutionPolicy Bypass -Command "$d=[string][char]34; $f=$env:RIGCARE_SELF; try { $c=[IO.Path]::Combine([IO.Path]::GetTempPath(),'RigCare','text-'+[IO.File]::GetLastWriteTimeUtc($f).Ticks.ToString('x'),'RigCare.bat'); [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($c)); [IO.File]::Copy($f,$c,$true); $f=$c } catch {}; try { Start-Process -FilePath ($env:SystemRoot+'\System32\cmd.exe') -ArgumentList ('/d /c '+$d+$d+$f+$d+' /text'+$d) -Verb RunAs -ErrorAction Stop } catch { exit 1 }" || (
        echo.
        echo   Nothing was done, because admin rights were not given.
        echo   Run it again and click "Yes" on the Windows prompt.
        echo.
        pause
    )
    exit /b
)
set "RIGCARE_MODE=text"
"%PS%" -NoProfile -ExecutionPolicy Bypass -Command "& ([ScriptBlock]::Create([IO.File]::ReadAllText($env:RIGCARE_SELF)))"
exit /b
#>

# =============================================================================
#  RIGCARE  -  made by Temp
#  Copyright (c) 2026 Temp. All rights reserved. See the LICENSE file.
#
#  The lines above only start this file. Everything below is the PowerShell
#  that does the work. Open the file in Notepad to read all of it.
#  It is joined from the smaller files in the "src" folder on GitHub.
#
#  Two ways to start it:
#    - double-click RigCare.bat
#    - paste this into PowerShell (it gets the same file from GitHub):
#        irm https://github.com/iTempzy/RigCare/releases/latest/download/RigCare.bat | iex
#
#  What is where in this file:
#    part 1   settings, helpers, and the text version (RigCare.bat /text):
#             cleanup, old shaders, PC check, tweaks, startup apps, bloatware,
#             game check, DNS, Windows health scan
#    part 2   the lists: apps, tweaks, repairs, Windows features
#    part 3   the work behind the window: one switch per tweak with its own
#             undo, installing apps with winget, repairs, updates
#    part 4   the window: how it looks, and what each button does
#
#  How it stays safe:
#    - it shows what it will do and asks first
#    - the old value of every setting is saved before it is changed, and each
#      change is read back after
#    - your files, passwords, logins and game saves are never touched. The virus
#      scan only looks: a file goes when you click Remove on it
#    - apps come from winget, which checks each download before it runs
#
#  Internet: each time it opens, it asks GitHub for RigCare's newest version
#  number. The update comes from there when you click Update, and the font and
#  the picture with the app logos once, if they are not next to this file. winget is asked for app updates when you open the
#  window. The virus scan gets Microsoft's newest virus list. Nothing about you
#  or your PC is sent.
# =============================================================================

# Started with the one-line command: it runs inside someone's own PowerShell
# window, so nothing is defined or changed there. The file is saved in the temp
# folder and started like a downloaded one, in its own process.
if (-not $env:RIGCARE_SELF -and -not (Test-Path variable:global:RigCareJob)) {
    & {
        if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') { Write-Host '  Windows does not let scripts run on this PC (Smart App Control or a work policy), so RigCare cannot start.' -ForegroundColor Yellow; return }
        if ([Environment]::OSVersion.Platform -ne 'Win32NT') { Write-Host '  RigCare is for Windows 10 and 11.'; return }
        $own = {}.Ast
        while ($own.Parent) { $own = $own.Parent }
        $own = $own.Extent.Text
        if ($own.Length -lt 100000 -or $own -notmatch '(?m)^# RigCare: end of file') {
            Write-Host '  The download was cut off. Check your internet and run the command again.' -ForegroundColor Yellow
            return
        }
        Write-Host ''
        Write-Host '  Starting RigCare. Click "Yes" on the Windows prompt.' -ForegroundColor Cyan
        # A .bat file needs Windows line endings
        $b = [Text.Encoding]::ASCII.GetBytes($own.Replace("`r`n", "`n").Replace("`n", "`r`n")); $only = $false; $w = ''
        try {
            if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) {
                # This is the 32-bit PowerShell: the saved file starts the normal one
                $f = Join-Path ([IO.Path]::GetTempPath()) 'RigCare\RigCare.bat'
                [void][IO.Directory]::CreateDirectory((Split-Path -Parent $f))
                [IO.File]::WriteAllBytes($f, $b)
                Start-Process -FilePath (Join-Path $env:SystemRoot 'Sysnative\cmd.exe') -ArgumentList ('/d /c ""' + $f + '""') -WindowStyle Hidden -ErrorAction Stop
            } else {
                # The same start as in the first lines of this file, with the text that was just downloaded
                & ([ScriptBlock]::Create([regex]::Match($own, '(?m)^"%PS%" -NoProfile -ExecutionPolicy Bypass -Command "(if \(.+)"\r?$').Groups[1].Value))
            }
        } catch {
            Write-Host ('  RigCare could not start: ' + $_.Exception.Message) -ForegroundColor Yellow
            Write-Host '  Is the drive full? Free some space, or download the zip from GitHub.' -ForegroundColor Yellow
        }
    }
    return
}

$script:RepoFile = 'https://github.com/iTempzy/RigCare/releases/download/v{0}/RigCare.bat'

# This file's own text, whichever way it was started
$ownAst = {}.Ast
while ($ownAst.Parent) { $ownAst = $ownAst.Parent }

# Many checks below expect missing folders, apps or settings, so errors are
# quiet by default. Every change is checked after it is made (each tweak is
# read back, each deleted file is counted), so a failure is shown, not hidden.
$ErrorActionPreference = 'SilentlyContinue'
$ProgressPreference    = 'SilentlyContinue'
# Only modules that need admin rights to change are loaded
$env:PSModulePath = "$env:ProgramFiles\WindowsPowerShell\Modules;$env:SystemRoot\System32\WindowsPowerShell\v1.0\Modules"
# On some PCs a part of Windows never answers: ask 15 seconds, then go on without it
$PSDefaultParameterValues['Get-CimInstance:OperationTimeoutSec'] = 15

$script:Version = '2.4'
$script:IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
$script:Files = 0

# Drawing characters, made from their codes so this file stays plain text
$script:BLK = [string][char]0x2588
$script:SHD = [string][char]0x2591
$script:HL  = [string][char]0x2500
$script:HHL = [string][char]0x2501
$script:DHL = [string][char]0x2550
$script:ARW = [string][char]0x2192

$script:Font = @{
    'R' = @('#### ', '#   #', '#### ', '#  # ', '#   #')
    'I' = @('#####', '  #  ', '  #  ', '  #  ', '#####')
    'G' = @(' ####', '#    ', '#  ##', '#   #', ' ####')
    'C' = @(' ####', '#    ', '#    ', '#    ', ' ####')
    'A' = @(' ### ', '#   #', '#####', '#   #', '#   #')
    'E' = @('#####', '#    ', '#### ', '#    ', '#####')
}

$script:GroupOrder = @(
    'Temporary files', 'Windows Update leftovers', 'Crash dumps and error reports', 'Browser caches',
    'Discord cache', 'Game and launcher caches', 'App caches', 'Leftover installers')

# ----------------------------------------------------------------- screen --

function Say([string]$Text = '', [string]$Color = 'Gray') {
    Write-Host $Text -ForegroundColor $Color
}

# Say-Parts 'text' Color 'text' Color ...  (one line, several colors)
function Say-Parts {
    for ($i = 0; $i -lt $args.Count; $i += 2) {
        Write-Host $args[$i] -ForegroundColor $args[$i + 1] -NoNewline
    }
    Write-Host ''
}

function Show-Line([string]$Color = 'DarkGray') {
    Write-Host ('  ' + ($script:HL * 55)) -ForegroundColor $Color
}

function Show-Logo {
    Write-Host ''
    for ($r = 0; $r -lt 5; $r++) {
        $a = (@('R', 'I', 'G') | ForEach-Object { $script:Font[$_][$r] }) -join ' '
        $b = (@('C', 'A', 'R', 'E') | ForEach-Object { $script:Font[$_][$r] }) -join ' '
        Write-Host '  ' -NoNewline
        Write-Host ($a.Replace('#', $script:BLK)) -ForegroundColor Magenta -NoNewline
        Write-Host '   ' -NoNewline
        Write-Host ($b.Replace('#', $script:BLK)) -ForegroundColor Cyan
    }
    $left = 'v' + $script:Version
    Write-Host ('  ' + $left + (' ' * (55 - $left.Length - 12))) -ForegroundColor DarkGray -NoNewline
    Write-Host 'made by ' -ForegroundColor Gray -NoNewline
    Write-Host 'Temp' -ForegroundColor Magenta
}

function Show-Title([string]$Title) {
    Write-Host ''
    Write-Host ('  ' + ($script:DHL * 3) + ' ') -ForegroundColor Magenta -NoNewline
    Write-Host $Title -ForegroundColor White -NoNewline
    Write-Host (' ' + ($script:DHL * [math]::Max(3, 50 - $Title.Length))) -ForegroundColor Magenta
    Write-Host ''
}

# One-line logo, for the screens with long lists
function Show-SmallLogo {
    Write-Host ''
    Write-Host '  RIG' -ForegroundColor Magenta -NoNewline
    Write-Host 'CARE' -ForegroundColor Cyan -NoNewline
    $left = 'RIGCARE  v' + $script:Version
    Write-Host ('  v' + $script:Version + (' ' * (55 - $left.Length - 12))) -ForegroundColor DarkGray -NoNewline
    Write-Host 'made by ' -ForegroundColor Gray -NoNewline
    Write-Host 'Temp' -ForegroundColor Magenta
}

function Show-Screen([string]$Title, [bool]$Small = $false) {
    try { Clear-Host } catch {}
    if ($Small) { Show-SmallLogo } else { Show-Logo }
    if ($Title) { Show-Title $Title } else { Write-Host '' }
}

# A row like:   Browser caches ...................   730 MB
function Show-Row([string]$Label, [string]$Value, [string]$ValueColor = 'White', [string]$LabelColor = 'Gray', [int]$Width = 40) {
    $n = [math]::Max(2, $Width - $Label.Length)
    Write-Host ('   ' + $Label + ' ') -ForegroundColor $LabelColor -NoNewline
    Write-Host ('.' * $n) -ForegroundColor DarkGray -NoNewline
    Write-Host (' ' + $Value) -ForegroundColor $ValueColor
}

function Show-Box([string]$Big, [string]$Small, [string]$Color = 'Green') {
    $line = '  ' + ($script:DHL * 55)
    Write-Host ''
    Write-Host $line -ForegroundColor $Color
    Write-Host '     ' -NoNewline
    Write-Host $Big -ForegroundColor $Color -NoNewline
    Write-Host ('      ' + $Small) -ForegroundColor White
    Write-Host $line -ForegroundColor $Color
}

# Show-Keys 'Y' 'Clean now' 'N' 'Back'
function Show-Keys {
    Write-Host '   ' -NoNewline
    for ($i = 0; $i -lt $args.Count; $i += 2) {
        Write-Host (' ' + $args[$i] + ' ') -ForegroundColor Black -BackgroundColor DarkCyan -NoNewline
        Write-Host (' ' + $args[$i + 1] + '   ') -ForegroundColor White -NoNewline
    }
    Write-Host ''
}

function Show-Progress([int]$Done, [int]$Total, [string]$Label) {
    $w = 30
    $pct = $Done / [math]::Max(1, $Total)
    $f = [int][math]::Round($w * $pct)
    if ($Label.Length -gt 30) { $Label = $Label.Substring(0, 30) }
    Write-Host "`r   " -NoNewline
    Write-Host ($script:BLK * $f) -ForegroundColor Cyan -NoNewline
    Write-Host ($script:SHD * ($w - $f)) -ForegroundColor DarkGray -NoNewline
    Write-Host (' {0,3}%  {1,-30}' -f [int](100 * $pct), $Label) -ForegroundColor DarkGray -NoNewline
}

function Clear-ProgressLine {
    Write-Host ("`r" + (' ' * 78) + "`r") -NoNewline
}

function Read-Key {
    try { while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) } } catch {}
    return (Convert-Key ([Console]::ReadKey($true)))
}

# Turns a key press into the short name the menus use
function Convert-Key([ConsoleKeyInfo]$k) {
    if ($k.Key -eq [ConsoleKey]::Escape) { return 'esc' }
    if ($k.Key -eq [ConsoleKey]::Enter) { return 'enter' }
    if ($k.Key -eq [ConsoleKey]::LeftArrow -or $k.Key -eq [ConsoleKey]::PageUp) { return 'left' }
    if ($k.Key -eq [ConsoleKey]::RightArrow -or $k.Key -eq [ConsoleKey]::PageDown) { return 'right' }
    if ($k.Key -eq [ConsoleKey]::F1) { return '?' }
    $ch = [string]$k.KeyChar
    if ($ch -eq '?') { return '?' }
    if ($ch -match '^[0-9]$') { return $ch }
    # Number keys also count by the key itself, so they work without Shift on
    # AZERTY keyboards (where the top row types & e " ' ( first)
    $code = [int]$k.Key
    if ($code -ge 48 -and $code -le 57) { return [string]($code - 48) }     # 0-9 above the letters
    if ($code -ge 96 -and $code -le 105) { return [string]($code - 96) }    # 0-9 on the number pad
    # Letter keys on non-Latin keyboards (Russian, Greek...): go by the key
    if ([int][char]$k.KeyChar -gt 127 -and $code -ge 65 -and $code -le 90) { return ([string][char]$code).ToLower() }
    return $ch.ToLower()
}

function Read-Choice([string[]]$Keys) {
    while ($true) {
        $k = Read-Key
        if ($Keys -contains $k) { return $k }
    }
}

function Ask-YesNo([string]$Question) {
    Write-Host ''
    Write-Host ('   ' + $Question + '  ') -ForegroundColor White -NoNewline
    Write-Host '[Y/N] ' -ForegroundColor Cyan -NoNewline
    $k = Read-Choice @('y', 'n', 'esc')
    if ($k -eq 'y') { Write-Host 'Yes' -ForegroundColor Green; return $true }
    Write-Host 'No' -ForegroundColor DarkGray
    return $false
}

function Wait-Back([string]$Text = 'Press any key to go back to the menu') {
    Write-Host ''
    Write-Host ('   ' + $Text) -ForegroundColor DarkGray
    [void](Read-Key)
}

# After a job: what to expect from it, honestly (no "+50% FPS" promises)
function Show-Meaning([string[]]$Lines) {
    $Lines = @($Lines | Where-Object { $_ })
    if ($Lines.Count -eq 0) { return }
    Say ''
    Say '   WHAT THIS MEANS FOR YOU' Cyan
    foreach ($l in $Lines) { Say ('   ' + $l) }
}

# A "?" page: each item with what it does, what you notice, and the downside.
# $Items is a list of string lists: the first string is the title.
function Show-Help([string]$Title, [string[]]$Intro, $Items) {
    Show-Screen ('HELP: ' + $Title) $true
    foreach ($l in @($Intro)) { Say ('   ' + $l) }
    if (@($Intro).Count -gt 0) { Say '' }
    foreach ($it in $Items) {
        Say ('   ' + $it[0]) Cyan
        for ($i = 1; $i -lt $it.Count; $i++) { Say ('      ' + $it[$i]) }
    }
    Wait-Back 'Press any key to go back'
}

# ----------------------------------------------------------------- helpers --

function Format-Size([double]$Bytes) {
    if ($Bytes -ge 1TB) { return ('{0:N2} TB' -f ($Bytes / 1TB)) }
    if ($Bytes -ge 10GB) { return ('{0:N1} GB' -f ($Bytes / 1GB)) }
    if ($Bytes -ge 1GB) { return ('{0:N2} GB' -f ($Bytes / 1GB)) }
    if ($Bytes -ge 1MB) { return ('{0:N0} MB' -f ($Bytes / 1MB)) }
    if ($Bytes -gt 0) { return ('{0:N0} KB' -f [math]::Max(1, $Bytes / 1KB)) }
    return '0 MB'
}

function Format-Col([double]$Bytes) { '{0,9}' -f (Format-Size $Bytes) }

function Get-DateText([datetime]$Date) {
    $Date.ToString('d MMM yyyy', [Globalization.CultureInfo]::InvariantCulture)
}

function Get-FreeBytes {
    try { return [double](New-Object IO.DriveInfo $env:SystemDrive).TotalFreeSpace } catch { return 0.0 }
}

function Get-Drives {
    @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | Where-Object { $_.Size -gt 1GB } | Sort-Object DeviceID)
}

# Whose caches to clean: the person signed in to this desktop (even when an
# admin account had to approve the admin prompt).
function Get-TargetUser {
    $me = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $session = [Diagnostics.Process]::GetCurrentProcess().SessionId
    $sid = $null
    if ($script:IsAdmin) {
        # Get-Process also works on a PC where the slower way below never answers
        try {
            $p = @(Get-Process -Name explorer -IncludeUserName -ErrorAction Stop | Where-Object { $_.SessionId -eq $session -and $_.UserName })[0]
            if ($p) { $sid = ([Security.Principal.NTAccount]$p.UserName).Translate([Security.Principal.SecurityIdentifier]).Value }
        } catch {}
        if (-not $sid) {
            try {
                $explorer = @(Get-CimInstance Win32_Process -Filter "Name='explorer.exe'" -ErrorAction Stop | Where-Object { $_.SessionId -eq $session })[0]
                if ($explorer) { $sid = [string](Invoke-CimMethod -InputObject $explorer -MethodName GetOwnerSid -OperationTimeoutSec 15 -ErrorAction Stop).Sid }
            } catch {}
        }
    }
    # Without admin rights it is always your own account that runs this
    if (-not $sid) { $sid = $me }
    if ($sid -ne $me) {
        $prof = $null
        try { $prof = (Get-ItemProperty -LiteralPath "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\$sid" -ErrorAction Stop).ProfileImagePath } catch {}
        if ($prof -and (Test-Path -LiteralPath $prof)) {
            $hive = "Registry::HKEY_USERS\$sid"
            $sf = $null
            try { $sf = Get-ItemProperty -LiteralPath "$hive\Software\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders" -ErrorAction Stop } catch {}
            $local = if ($sf -and $sf.'Local AppData') { $sf.'Local AppData' } else { Join-Path $prof 'AppData\Local' }
            $roam = if ($sf -and $sf.AppData) { $sf.AppData } else { Join-Path $prof 'AppData\Roaming' }
            $desk = if ($sf -and $sf.Desktop) { $sf.Desktop } else { Join-Path $prof 'Desktop' }
            return [pscustomobject]@{ Sid = $sid; Profile = $prof; Local = $local; Roaming = $roam; Desktop = $desk
                                      Temp = (Join-Path $local 'Temp'); Reg = $hive; Other = $true; Session = $session }
        }
    }
    return [pscustomobject]@{ Sid = $me; Profile = $env:USERPROFILE; Local = $env:LOCALAPPDATA; Roaming = $env:APPDATA
                              Desktop = [Environment]::GetFolderPath('Desktop')
                              Temp = $env:TEMP; Reg = 'HKCU:'; Other = $false; Session = $session }
}

# Remembers when each cleanup last ran, for the reminders in the menu.
# Where RigCare keeps its data. Before v1.3 it was called PC Cleaner: that folder
# is renamed once (nothing deleted), so the saved settings and undo backups come
# along. Directory.Move renames in one step: it moves everything or changes
# nothing (Move-Item can leave an empty new folder behind when it fails).
# If it cannot be renamed (a file in it is open), the old folder is used.
function Get-DataFolder([string]$Local) {
    $new = Join-Path $Local 'RigCare by Temp'
    $old = Join-Path $Local 'PC Cleaner by Temp'
    if (-not (Test-Path -LiteralPath $old)) { return $new }
    if (@(Get-ChildItem -LiteralPath $new -Force -ErrorAction SilentlyContinue).Count -gt 0) { return $new }
    try {
        # an empty new folder is in the way: Directory.Delete without -Recurse refuses one with files in it
        if (Test-Path -LiteralPath $new) { [IO.Directory]::Delete($new) }
        [IO.Directory]::Move($old, $new)
        return $new
    } catch { return $old }
}

# Reads a small file. Another part of RigCare, or an antivirus, can hold it for
# a moment: then it tries again for up to half a second.
function Read-SmallFile([string]$Path) {
    for ($i = 0; ; $i++) {
        try { return [IO.File]::ReadAllText($Path) }
        catch [IO.IOException] { if ($i -ge 15 -or $_.Exception -is [IO.FileNotFoundException] -or $_.Exception -is [IO.DirectoryNotFoundException]) { throw } }
        Start-Sleep -Milliseconds 35
    }
}

# Is it there? While it is being swapped for a newer one it can be gone for a moment.
function Test-SmallFile([string]$Path) {
    if (Test-Path -LiteralPath $Path) { return $true }
    if (-not (Test-Path -LiteralPath (Split-Path -Parent $Path))) { return $false }
    Start-Sleep -Milliseconds 40
    return (Test-Path -LiteralPath $Path)
}

# Written to a new file first and then swapped in one step, so a crash or a full
# drive never leaves half a file
function Write-SmallFile([string]$Path, [string]$Text) {
    $dir = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $dir)) { [void](New-Item -ItemType Directory -Path $dir -Force -ErrorAction Stop) }
    $tmp = '{0}.{1}.new' -f $Path, [Threading.Thread]::CurrentThread.ManagedThreadId
    # Flush: really on the drive before the swap, so a power cut cannot leave an empty file
    $by = (New-Object Text.UTF8Encoding $false).GetBytes($Text)
    $fs = New-Object IO.FileStream $tmp, ([IO.FileMode]::Create), ([IO.FileAccess]::Write), ([IO.FileShare]::None)
    try { $fs.Write($by, 0, $by.Length); $fs.Flush($true) } finally { $fs.Dispose() }
    for ($i = 0; ; $i++) {
        try { if (Test-Path -LiteralPath $Path) { [IO.File]::Replace($tmp, $Path, [NullString]::Value) } else { [IO.File]::Move($tmp, $Path) }; return }
        catch [IO.IOException] { if ($i -ge 15) { throw } }
        Start-Sleep -Milliseconds 35
    }
}

function Get-State([switch]$Strict) {
    $s = [ordered]@{ LastPc = ''; LastShader = ''; LastDeep = ''; LastTweaks = ''; TotalFreed = 0.0
                     LastUpdateCheck = ''; LatestVersion = ''; LastHealth = ''; DnsBackup = ''; Theme = ''; Motion = ''; DamagedTold = ''; LastScan = '' }
    $text = ''
    # Not readable right now is not the same as empty: with -Strict it is an error
    try { if (Test-SmallFile $script:StateFile) { $text = Read-SmallFile $script:StateFile } } catch { if ($Strict) { throw } }
    try {
        if ($text) {
            $j = $text | ConvertFrom-Json
            foreach ($k in @($s.Keys)) {
                if ($null -ne $j.$k -and '' -ne [string]$j.$k) { $s[$k] = $j.$k }
            }
        }
    } catch {}
    # How it was when it was read: saving writes only what changed since
    $was = @{}
    foreach ($k in @($s.Keys)) { $was[$k] = [string]$s[$k] }
    $s['Was'] = $was
    return $s
}

# Several parts of RigCare can save at the same time. Each writes only its own
# change, one after the other, so none of them undoes what another one saved.
function Save-State($State) {
    $lock = $null; $mine = $false
    try {
        try {
            $lock = New-Object Threading.Mutex $false, 'Local\RigCare state'
            try { $mine = $lock.WaitOne(3000) } catch [Threading.AbandonedMutexException] { $mine = $true }
        } catch {}
        $now = Get-State -Strict
        $now.Remove('Was')
        foreach ($k in @($now.Keys)) {
            if (-not $State.Was -or [string]$State.$k -cne [string]$State.Was[$k]) { $now[$k] = $State.$k }
        }
        Write-SmallFile $script:StateFile ([pscustomobject]$now | ConvertTo-Json)
        if ($State.Was) { foreach ($k in @($now.Keys)) { $State.Was[$k] = [string]$State.$k } }
    } catch {}
    finally { if ($lock) { if ($mine) { try { $lock.ReleaseMutex() } catch {} }; $lock.Dispose() } }
}

function Get-DaysSince($Value) {
    if (-not $Value) { return $null }
    try {
        $d = if ($Value -is [datetime]) { $Value } else { [datetime]::Parse([string]$Value, [Globalization.CultureInfo]::InvariantCulture) }
        return [int]((Get-Date).Date - $d.Date).TotalDays
    } catch { return $null }
}

function Get-AgoText($Days) {
    if ($null -eq $Days) { return 'never run' }
    if ($Days -le 0) { return 'today' }
    if ($Days -eq 1) { return 'yesterday' }
    return "$Days days ago"
}

# ------------------------------------------------------------ file walking --

# All files under a folder. Folder links (junctions) are not followed.
function Get-FilesSafe([IO.DirectoryInfo]$Dir) {
    $list = New-Object System.Collections.Generic.List[IO.FileInfo]
    $stack = New-Object System.Collections.Generic.Stack[IO.DirectoryInfo]
    $stack.Push($Dir)
    while ($stack.Count -gt 0) {
        $d = $stack.Pop()
        $kids = @()
        try { $kids = $d.GetFileSystemInfos() } catch {}
        foreach ($k in $kids) {
            if ($k.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
            if ($k -is [IO.DirectoryInfo]) { $stack.Push($k) } else { $list.Add($k) }
        }
    }
    return , $list
}

# Measures (or deletes) a file or folder tree and returns its size in bytes.
# A folder link is removed as a link only, never followed.
# With a cutoff time, every single file and folder made or changed after it is
# kept (an app may still need it), however deep it sits: a folder's own date
# does not always change when a file inside it changes.
function Invoke-Tree([IO.FileSystemInfo]$Item, [bool]$Delete, $Cutoff = $null) {
    if ($null -ne $Cutoff) {
        if ($Item.CreationTime -gt $Cutoff) { return 0.0 }                                  # made recently (a new folder too)
        if ($Item -is [IO.FileInfo] -and $Item.LastWriteTime -gt $Cutoff) { return 0.0 }   # changed recently
    }
    # The window was closed in the middle of a cleanup: nothing more is deleted
    if ($Delete -and (Test-JobStop 'now')) { return 0.0 }
    if ($Item -is [IO.DirectoryInfo]) {
        $bytes = 0.0
        if (-not ($Item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            $kids = @()
            try { $kids = $Item.GetFileSystemInfos() } catch {}
            foreach ($c in $kids) { $bytes += Invoke-Tree $c $Delete $Cutoff }
        }
        # Delete() without "recursive" only removes an EMPTY folder: a folder
        # that still holds a kept or locked file stays where it is.
        if ($Delete) { try { $Item.Delete(); if ($null -ne $script:Gone) { Add-Gone $Item.FullName -1 } } catch {} }
        return $bytes
    }
    $len = [double]$Item.Length
    if (-not $Delete) { $script:Files++; return $len }
    try {
        if ($Item.Attributes -band [IO.FileAttributes]::ReadOnly) { $Item.Attributes = [IO.FileAttributes]::Normal }
        $Item.Delete()
        $script:Files++
        if ($null -ne $script:Gone) { Add-Gone $Item.FullName $len }
        return $len
    } catch { $script:InUse++; return 0.0 }
}

# The text version writes short notes in small letters; here they are sentences
function Get-Sentence([string]$Text) {
    $t = $Text.Trim()
    if (-not $t) { return '' }
    $t = $t.Substring(0, 1).ToUpper() + $t.Substring(1)
    if ($t -notmatch '[.!?)"]$') { $t += '.' }
    return $t
}

# ---------------------------------------------------------- PC Cleanup list --

function New-Target {
    param([string]$Group, [string]$Name, [string[]]$Paths = @(), [string[]]$Procs = @(), [double]$MinAge = 0,
          [string[]]$Exclude = @(), [string]$Filter = '*', [string]$App = '', [string]$Special = '',
          [switch]$Admin, [switch]$Optional, [switch]$Game)
    if (-not $App) { $App = $Name }
    [pscustomobject]@{ Group = $Group; Name = $Name; Paths = $Paths; Procs = $Procs; MinAge = $MinAge
                       Exclude = $Exclude; Filter = $Filter; App = $App; Special = $Special; Game = [bool]$Game
                       Admin = [bool]$Admin; Optional = [bool]$Optional; Bytes = 0.0; Files = 0; Freed = 0.0; Open = $null }
}

function Get-CleanupTargets {
    $L = $script:U.Local
    $R = $script:U.Roaming
    $W = $env:SystemRoot
    $list = @()

    # Windows. Temp files newer than 24 hours are left alone (an app may still need them).
    # The "claude" folder holds the live work files of the Claude desktop app and
    # Claude Code (AI assistants); it is skipped so a running session never breaks.
    $list += New-Target 'Temporary files' 'Temp files (your account)' @($script:U.Temp) -MinAge 24 -Exclude @('claude')
    $list += New-Target 'Temporary files' 'Temp files (Windows)' @("$W\Temp") -MinAge 24 -Admin
    $list += New-Target 'Temporary files' 'Installer temp files' @("$L\SquirrelTemp") -MinAge 24
    $list += New-Target 'Windows Update leftovers' 'Windows Update downloads' @("$W\SoftwareDistribution\Download") -MinAge 240 -Admin    # 10 days: a newer one may still wait to install
    $list += New-Target 'Windows Update leftovers' 'Delivery Optimization cache' -Special 'do' -Admin
    # The Windows Update repair sets its old files aside. After 10 days they can go.
    $aside = @('SoftwareDistribution.rigcare-*', 'System32\catroot2.rigcare-*' | ForEach-Object { Get-Item -Path (Join-Path $W $_) -Force -ErrorAction SilentlyContinue })
    if ($aside.Count -gt 0) {
        $list += New-Target 'Windows Update leftovers' 'Old update files set aside by a repair' @($W, "$W\System32") -Filter '*.rigcare-2*' -Special 'aside' -Admin
    }
    $list += New-Target 'Crash dumps and error reports' 'Crash dumps and error reports' @(
        "$L\CrashDumps", "$L\Microsoft\Windows\WER\ReportArchive", "$L\Microsoft\Windows\WER\ReportQueue",
        "$env:ProgramData\Microsoft\Windows\WER\ReportArchive", "$env:ProgramData\Microsoft\Windows\WER\ReportQueue",
        "$W\Minidump", "$W\MEMORY.DMP")

    # Browsers: cache only. History, passwords, logins (cookies) and bookmarks stay.
    $parts = @('Cache', 'Code Cache', 'GPUCache', 'DawnCache', 'DawnGraphiteCache', 'DawnWebGPUCache',
               'Service Worker\CacheStorage', 'Service Worker\ScriptCache')
    $chromium = @(
        @('Brave', "$L\BraveSoftware\Brave-Browser\User Data", 'brave'),
        @('Chrome', "$L\Google\Chrome\User Data", 'chrome'),
        @('Edge', "$L\Microsoft\Edge\User Data", 'msedge'),
        @('Vivaldi', "$L\Vivaldi\User Data", 'vivaldi'))
    foreach ($b in $chromium) {
        if (-not (Test-Path -LiteralPath $b[1])) { continue }
        $p = @($parts | ForEach-Object { Join-Path $b[1] "*\$_" }) + @(Join-Path $b[1] 'component_crx_cache')
        $list += New-Target 'Browser caches' "$($b[0]) cache" $p -Procs @($b[2]) -App $b[0]
    }
    foreach ($o in @(@('Opera', 'Opera Stable'), @('Opera GX', 'Opera GX Stable'))) {
        $roots = @("$R\Opera Software\$($o[1])", "$L\Opera Software\$($o[1])") | Where-Object { Test-Path -LiteralPath $_ }
        if (-not $roots) { continue }
        $p = foreach ($root in $roots) { foreach ($x in $parts) { Join-Path $root $x; Join-Path $root "*\$x" } }
        $list += New-Target 'Browser caches' "$($o[0]) cache" @($p) -Procs @('opera') -App $o[0]
    }
    if (Test-Path -LiteralPath "$L\Mozilla\Firefox\Profiles") {
        $list += New-Target 'Browser caches' 'Firefox cache' @("$L\Mozilla\Firefox\Profiles\*\cache2") -Procs @('firefox') -App 'Firefox'
    }

    foreach ($d in @(@('Discord', 'discord', 'Discord'), @('Discord PTB', 'discordptb', 'DiscordPTB'), @('Discord Canary', 'discordcanary', 'DiscordCanary'))) {
        $root = Join-Path $R $d[1]
        if (-not (Test-Path -LiteralPath $root)) { continue }
        $list += New-Target 'Discord cache' "$($d[0]) cache" @("$root\Cache", "$root\Code Cache", "$root\GPUCache") -Procs @($d[2]) -App $d[0]
    }

    # Games and launchers
    $steam = $null
    try { $steam = (Get-ItemProperty -LiteralPath ($script:U.Reg + '\Software\Valve\Steam') -ErrorAction Stop).SteamPath } catch {}
    # The small browser inside a launcher keeps site logins next to its cache: only the cache folders go
    $web = { param([string]$Root) foreach ($x in $parts + @('GrShaderCache', 'ShaderCache', 'GraphiteDawnCache')) { "$Root\$x"; "$Root\*\$x" } }
    $sp = @(& $web "$L\Steam\htmlcache")
    if ($steam) { $steam = $steam -replace '/', '\'; $sp += @("$steam\appcache\httpcache", "$steam\logs", "$steam\dumps") }
    $list += New-Target 'Game and launcher caches' 'Steam web cache and logs' $sp -Procs @('steam', 'steamwebhelper') -App 'Steam'
    $list += New-Target 'Game and launcher caches' 'Epic Games web cache' @(& $web "$L\EpicGamesLauncher\Saved\webcache*") -Procs @('EpicGamesLauncher', 'EpicWebHelper') -App 'Epic Games'
    $list += New-Target 'Game and launcher caches' 'Roblox update downloads' @("$L\Roblox\Downloads") -Procs @('RobloxPlayerBeta', 'RobloxStudioBeta') -App 'Roblox' -Game
    $list += New-Target 'Game and launcher caches' 'Minecraft launcher web cache' @(& $web "$R\.minecraft\webcache2") -Procs @('MinecraftLauncher', 'Minecraft') -App 'Minecraft Launcher' -Game
    $list += New-Target 'Game and launcher caches' 'Medal cache' @("$R\Medal\Cache", "$R\Medal\Code Cache", "$R\Medal\GPUCache") -Procs @('Medal*') -App 'Medal'
    $list += New-Target 'Game and launcher caches' 'Overwolf cache' @(& $web "$L\Overwolf\CefBrowserCache") -Procs @('Overwolf*') -App 'Overwolf'

    $list += New-Target 'App caches' 'VS Code cache' @("$R\Code\Cache", "$R\Code\CachedData", "$R\Code\Code Cache", "$R\Code\GPUCache", "$R\Code\CachedExtensionVSIXs", "$R\Code\logs") -Procs @('Code') -App 'VS Code'

    # Installers that already finished
    $list += New-Target 'Leftover installers' 'LM Studio update files' @("$L\lm-studio-updater\pending", "$L\lm-studio-updater\installer.exe") -MinAge 24 -Procs @('LM Studio') -App 'LM Studio'
    $list += New-Target 'Leftover installers' 'CurseForge update files' @("$L\curseforge-updater\pending", "$L\curseforge-updater\installer.exe") -MinAge 24 -Procs @('CurseForge') -App 'CurseForge'
    # Driver packages unpacked in the last 24 hours are kept: the install may not be finished
    $list += New-Target 'Leftover installers' 'AMD driver installer files' @("$env:SystemDrive\AMD") -MinAge 24 -Admin
    $list += New-Target 'Leftover installers' 'NVIDIA driver installer files' @("$env:SystemDrive\NVIDIA") -MinAge 24 -Admin

    # Asked separately
    $list += New-Target 'Fortnite' 'Fortnite auto-saved replays' @("$L\FortniteGame\Saved\Demos") -Filter 'UnsavedReplay-*' -Procs @('FortniteClient*', 'FortniteLauncher') -App 'Fortnite' -Special 'fortnite' -Optional -Game
    return $list
}

# Never closed by this tool, whatever a cleanup target lists: Windows itself,
# consoles (this window runs in one) and game anti-cheat.
$script:NeverClose = @('explorer', 'dwm', 'csrss', 'winlogon', 'lsass', 'services', 'svchost', 'sihost', 'ctfmon',
                       'powershell', 'pwsh', 'cmd', 'conhost', 'WindowsTerminal', 'OpenConsole', 'msedgewebview2',
                       'vgc', 'vgtray', 'EasyAntiCheat', 'EasyAntiCheat_EOS', 'BEService', 'FACEIT', 'faceitservice')

# The processes of a cleanup target that run on THIS desktop (the signed-in person's session)
function Get-AppProcs($Target) {
    if (@($Target.Procs).Count -eq 0) { return @() }
    @(Get-Process -Name $Target.Procs -ErrorAction SilentlyContinue |
      Where-Object { $_.SessionId -eq $script:U.Session -and $script:NeverClose -notcontains $_.ProcessName -and -not (Test-OtherChrome $_) })
}

# Other programs bring a chrome.exe of their own (Chromium, test browsers). Only Google's
# own one uses Chrome's cache. When Windows does not say where it is, it counts as Chrome.
function Test-OtherChrome($Proc) {
    if ($Proc.ProcessName -ne 'chrome') { return $false }
    $f = ''; try { $f = [string]$Proc.Path } catch {}
    return [bool]($f -and $f -notmatch '\\Google\\Chrome')
}

function Get-OpenApp($Target) {
    if (@(Get-AppProcs $Target).Count -gt 0) { return $Target.App }
    return $null
}

# These can start RigCare (a click on the download), but it never runs inside of them
$script:OnlyStarters = @('chrome', 'msedge', 'brave', 'opera', 'vivaldi', 'firefox', 'librewolf', 'waterfox', 'zen', 'steam', 'Discord')

# This window and every program it runs inside of (a terminal, VS Code...): never closed.
# Windows gives the number of a closed program to a new one. So a "parent" that is younger
# than its child is some other program, and is not protected.
function Get-ProtectedIds {
    $all = @{}
    foreach ($p in @(Get-CimInstance Win32_Process)) { $all[[int]$p.ProcessId] = $p }
    $ids = @([int]$PID)
    $at = $all[[int]$PID]
    while ($at -and $ids.Count -lt 32) {
        $up = $all[[int]$at.ParentProcessId]
        if (-not $up -or $ids -contains [int]$up.ProcessId) { break }
        if ($up.CreationDate -and $at.CreationDate -and $up.CreationDate -gt $at.CreationDate) { break }
        if ($script:OnlyStarters -contains ([string]$up.Name -replace '\.exe$', '')) { break }
        $ids += [int]$up.ProcessId
        $at = $up
    }
    return , $ids
}

# Ends programs by force, and again when they come back, for up to 12 seconds. $Find
# returns them. The oldest one goes first: in a browser that one starts all the others.
# Returns '' when all are closed, or why not: denied, again (they start themselves) or open.
function Stop-AppProcs([scriptblock]$Find) {
    $first = $null; $no = @{}; $calm = 0
    $end = (Get-Date).AddSeconds(12)
    while ((Get-Date) -lt $end) {
        $now = @(& $Find)
        # Closed means: nothing of it came back for a moment
        if ($now.Count -eq 0) { $calm++; if ($calm -ge 3) { return '' }; Start-Sleep -Milliseconds 300; continue }
        $calm = 0
        if ($null -eq $first) { $first = @($now | ForEach-Object { $_.Id }) }
        foreach ($p in @($now | Sort-Object { try { $_.StartTime } catch { [datetime]::MaxValue } })) {
            try { Stop-Process -Id $p.Id -Force -ErrorAction Stop } catch { $no[$p.Id] = 1 + [int]$no[$p.Id] }
        }
        Start-Sleep -Milliseconds 400
    }
    $now = @(& $Find)
    if ($now.Count -eq 0) { return '' }
    if (@($now | Where-Object { [int]$no[$_.Id] -ge 3 }).Count -gt 0) { return 'denied' }
    if (@($now | Where-Object { $first -contains $_.Id }).Count -eq 0) { return 'again' }
    return 'open'
}

# Closes the apps that kept caches from being cleaned: politely first, then
# (only if you say yes) by force for apps that stay in the tray. Returns the
# targets whose apps are closed now. Each step asks first.
function Close-OpenApps($Open) {
    Show-Screen 'CLOSE OPEN APPS'
    $protect = Get-ProtectedIds
    $todo = @(); $kept = @()
    foreach ($t in $Open) {
        $procs = @(Get-AppProcs $t)
        if (@($procs | Where-Object { $protect -contains $_.Id }).Count -gt 0) { $kept += $t.App } else { $todo += $t }
    }
    $apps = @($todo | Where-Object { -not $_.Game } | ForEach-Object { $_.App } | Select-Object -Unique)
    $games = @($todo | Where-Object { $_.Game } | ForEach-Object { $_.App } | Select-Object -Unique)
    if ($kept.Count -gt 0) {
        Say ('   Staying open: ' + (($kept | Select-Object -Unique) -join ', ') + ' (this RigCare window runs inside it).') DarkGray
        Say ''
    }
    if ($apps.Count + $games.Count -eq 0) {
        Say '   Nothing else to close.' Green
        Wait-Back
        return @()
    }
    Say '   These apps are open, so their caches were skipped:' White
    Say ('      ' + (@($apps) + @($games) -join ', ')) Cyan
    Say ''
    Say '   Closing an app can lose work you have not saved (in a browser or an' Yellow
    Say '   editor), stop downloads and updates (Steam, Epic) and end Discord calls.' Yellow
    Say '   Save your work first.' Yellow
    if ($games.Count -gt 0) {
        Say ''
        Say ('   ' + ($games -join ', ') + ' is running: closing it ends your match or session.') Red
    }
    $chosen = @()
    if ($apps.Count -gt 0 -and (Ask-YesNo ('Close ' + ($apps -join ', ') + ' now?'))) {
        $chosen += @($todo | Where-Object { -not $_.Game })
    }
    if ($games.Count -gt 0 -and (Ask-YesNo ('Close ' + ($games -join ', ') + ' too? A match in progress ends.'))) {
        $chosen += @($todo | Where-Object { $_.Game })
    }
    if ($chosen.Count -eq 0) { return @() }

    # 1. Ask each app to close, like clicking its X (it can still ask to save)
    Say ''
    Say '   Asking the apps to close...' DarkGray
    $until = (Get-Date).AddSeconds(6)
    while ((Get-Date) -lt $until) {
        $left = @($chosen | Where-Object { @(Get-AppProcs $_).Count -gt 0 })
        if ($left.Count -eq 0) { break }
        foreach ($t in $left) {
            foreach ($p in @(Get-AppProcs $t)) {
                if ($protect -notcontains $p.Id -and $p.MainWindowHandle -ne [IntPtr]::Zero) { try { [void]$p.CloseMainWindow() } catch {} }
            }
        }
        Start-Sleep -Milliseconds 700
    }

    # 2. Apps that only went to the tray: force them, if you say yes
    $left = @($chosen | Where-Object { @(Get-AppProcs $_).Count -gt 0 })
    if ($left.Count -gt 0) {
        Say ('   Still running (often in the tray next to the clock): ' + (($left | ForEach-Object { $_.App } | Select-Object -Unique) -join ', ')) Yellow
        if (Ask-YesNo 'Force them to close? Anything unsaved in them is lost.') {
            foreach ($t in $left) { [void](Stop-AppProcs { @(Get-AppProcs $t | Where-Object { $protect -notcontains $_.Id }) }) }
        }
    }
    Start-Sleep -Seconds 2    # lets Windows release the files they had open

    $closed = @($chosen | Where-Object { @(Get-AppProcs $_).Count -eq 0 })
    $still = @($chosen | Where-Object { @(Get-AppProcs $_).Count -gt 0 } | ForEach-Object { $_.App } | Select-Object -Unique)
    $names = @($closed | ForEach-Object { $_.App } | Select-Object -Unique)
    $script:CloseNote = ''
    if ($names.Count -gt 0) { $script:CloseNote = 'Closed: ' + ($names -join ', ') + '. Their caches are counted below now.' }
    if ($still.Count -gt 0) { $script:CloseNote += ' Still open, so still skipped: ' + ($still -join ', ') + '.' }
    return $closed
}

# Clears the CONTENTS of each folder (the folder itself stays), or a single file.
function Invoke-Target($Target, [bool]$Delete) {
    if ($Target.Special -eq 'do') {
        $snap = $null
        try { $snap = Get-DeliveryOptimizationPerfSnap -ErrorAction Stop } catch {}
        if (-not $snap) { return 0.0 }
        $b = [double]$snap.CacheSizeBytes
        if (-not $Delete) { return $b }
        try { Delete-DeliveryOptimizationCache -Force -ErrorAction Stop } catch { return 0.0 }
        $after = 0.0
        try { $after = [double](Get-DeliveryOptimizationPerfSnap -ErrorAction Stop).CacheSizeBytes } catch {}
        return [math]::Max(0.0, $b - $after)
    }
    $filter = if ($Target.Filter) { $Target.Filter } else { '*' }
    $cutoff = $null
    if ([double]$Target.MinAge -gt 0) { $cutoff = (Get-Date).AddHours(-[double]$Target.MinAge) }
    $bytes = 0.0
    foreach ($pattern in @($Target.Paths)) {
        if (-not $pattern) { continue }
        if ($pattern -match '[\*\?]') { $items = @(Get-Item -Path $pattern -Force -ErrorAction SilentlyContinue) }
        else { $items = @(Get-Item -LiteralPath $pattern -Force -ErrorAction SilentlyContinue) }
        foreach ($it in $items) {
            if (-not $it) { continue }
            # A cleanup folder that is a link to another place is left alone (only your own Temp
            # folder may be moved with one), and so is a wrong setting that makes it a whole drive
            if (($it.Attributes -band [IO.FileAttributes]::ReparsePoint) -and ($script:U.Other -or $pattern -ne $script:U.Temp)) { continue }
            if ($it -is [IO.DirectoryInfo]) {
                if ($null -eq $it.Parent) { continue }
                $kids = @()
                try { $kids = $it.GetFileSystemInfos($filter) } catch {}
                foreach ($c in $kids) {
                    if ($Target.Exclude -contains $c.Name) { continue }
                    # Set aside by a repair: only after 10 days, whatever was scanned before
                    if ($Target.Special -eq 'aside' -and -not ($c.Name -match '\.rigcare-(\d{8})-\d{6}$' -and $Matches[1] -le (Get-Date).AddDays(-10).ToString('yyyyMMdd'))) { continue }
                    $bytes += Invoke-Tree $c $Delete $cutoff
                }
            } else {
                $bytes += Invoke-Tree $it $Delete $cutoff
            }
        }
    }
    return $bytes
}

function Get-RecycleFolders {
    foreach ($d in Get-Drives) {
        $p = Join-Path ($d.DeviceID + '\') ('$Recycle.Bin\' + $script:U.Sid)
        try { Get-Item -LiteralPath $p -Force -ErrorAction Stop } catch {}
    }
}

function Get-RecycleBytes {
    $sum = 0.0
    foreach ($dir in @(Get-RecycleFolders)) {
        foreach ($f in (Get-FilesSafe $dir)) { if ($f.Name -ne 'desktop.ini') { $sum += $f.Length } }
    }
    return $sum
}

function Clear-Recycle {
    if (-not $script:U.Other) {
        try { Clear-RecycleBin -Force -ErrorAction Stop; return } catch {}
    }
    foreach ($dir in @(Get-RecycleFolders)) {
        $kids = @()
        try { $kids = $dir.GetFileSystemInfos() } catch {}
        foreach ($c in $kids) { if ($c.Name -ne 'desktop.ini' -and $c.Name -notlike '$I*') { [void](Invoke-Tree $c $true) } }
        # The small $I file holds the old name and place. It goes last, and stays when its
        # file is in use: then that file can still be seen and put back
        foreach ($c in $kids) {
            if ($c.Name -notlike '$I*') { continue }
            $r = Join-Path $dir.FullName ('$R' + $c.Name.Substring(2))
            if (-not [IO.File]::Exists($r) -and -not [IO.Directory]::Exists($r)) { [void](Invoke-Tree $c $true) }
        }
    }
}

function Show-Groups($Items, [string]$Prop) {
    $shown = 0
    foreach ($g in $script:GroupOrder) {
        $grp = @($Items | Where-Object { $_.Group -eq $g })
        if ($grp.Count -eq 0) { continue }
        $b = 0.0
        foreach ($x in $grp) { $b += [double]$x.$Prop }
        $open = @($grp | Where-Object { $_.Open } | ForEach-Object { $_.App } | Select-Object -Unique)
        if ($b -le 0 -and $open.Count -eq 0) { continue }
        $col = if ($Prop -eq 'Freed') { 'Green' } else { 'White' }
        if ($b -le 0) { Show-Row $g ('{0,9}' -f 'skipped') DarkYellow }
        else { Show-Row $g (Format-Col $b) $col }
        if ($open.Count -gt 0) { Say ('      open right now: ' + ($open -join ', ')) DarkYellow }
        $shown++
    }
    if ($shown -eq 0) { Say '   Nothing here.' DarkGray }
}

# ------------------------------------------------------------- [1] cleanup --

function Show-CleanupHelp {
    Show-Help 'PC CLEANUP' @('Each kind of file it cleans, and what happens after.') @(
        @('Temporary files', 'Files Windows and apps leave behind while they install or work.',
          'Files from the last 24 hours are kept, in case an app still needs them.',
          'Downside: none. Apps make new ones when they need them.'),
        @('Windows Update leftovers', 'Update files Windows downloaded more than 10 days ago, and its copies',
          'for sharing updates with other PCs. Downside: an old update that is',
          'not installed yet downloads again.'),
        @('Crash dumps and error reports', 'Reports Windows saved after an app or Windows crashed.',
          'Downside: those old reports can no longer be sent to Microsoft.'),
        @('Browser and Discord caches', 'Copies of pictures, videos and website code, kept to load faster.',
          'Logins, passwords, history, bookmarks, tabs and messages all stay.',
          'Downside: sites and chats load a little slower the first time.'),
        @('Game, launcher and app caches', 'Web pages, logs and update downloads of Steam, Epic, Roblox and',
          'other launchers. Your games, saves, clips and logins stay.'),
        @('Leftover installers', 'Installer files of updates that already finished. Files from the last',
          '24 hours are kept. Downside: to reinstall that version, download it again.'),
        @('Asked one by one', 'Fortnite auto-saved replays, the Recycle Bin (its files cannot come',
          'back after) and the deep Windows Update cleanup (5-15 minutes).'),
        @('Open apps', 'An open app is using its cache, so it is skipped. Press C to close',
          'apps first: it warns you about unsaved work and asks before closing.'))
}

# Honest notes for after a cleanup
function Get-CleanMeaning([double]$Freed) {
    $l = @()
    if ($Freed -gt 0) { $l += 'More free space: Windows needs room for updates and its page file.' }
    $l += 'Cleaning does not raise FPS by itself. Browsers and apps can open a little'
    $l += 'slower the first time, while they rebuild their caches.'
    try {
        $d = New-Object IO.DriveInfo $env:SystemDrive
        if ($d.TotalSize -gt 0 -and ([double]$d.TotalFreeSpace / [double]$d.TotalSize) -lt 0.15) {
            $l += ('{0} is still almost full: move big games or videos to another drive.' -f $env:SystemDrive)
        }
    } catch {}
    return $l
}

# Measures each target (or notes that its app is open), with a progress bar
function Measure-Targets($List, [string]$Verb = 'Scanning') {
    $i = 0
    foreach ($t in $List) {
        $i++
        Show-Progress $i @($List).Count ($Verb + ': ' + $t.Name)
        $t.Bytes = 0.0; $t.Files = 0; $t.Open = $null
        if ($t.Admin -and -not $script:IsAdmin) { continue }
        $t.Open = Get-OpenApp $t
        if ($t.Open) { continue }
        $script:Files = 0
        $t.Bytes = Invoke-Target $t $false
        $t.Files = $script:Files
    }
}

function Invoke-PcCleanup {
    $targets = $null; $rbBytes = 0.0; $script:CloseNote = ''
    while ($true) {
        Show-Screen 'PC CLEANUP'
        Say '   Cleans temp files, browser and app caches, crash dumps, Windows Update'
        Say '   leftovers and old installer files. It shows you what it found first.'
        Say '   Your files, game saves, passwords, logins and history are never touched.' DarkGray
        Say ''

        if ($null -eq $targets) {
            $targets = @(Get-CleanupTargets)
            Measure-Targets $targets
            $rbBytes = Get-RecycleBytes
            Clear-ProgressLine
        }

        $main = @($targets | Where-Object { -not $_.Optional })
        $fort = @($targets | Where-Object { $_.Special -eq 'fortnite' })[0]
        $state = Get-State
        $deepDays = Get-DaysSince $state.LastDeep
        $deepDue = $script:IsAdmin -and ($null -eq $deepDays -or $deepDays -ge 90)
        $hasFort = [bool]($fort -and $fort.Bytes -gt 0)
        $total = 0.0
        foreach ($t in $main) { $total += $t.Bytes }
        $openApps = @($targets | Where-Object { $_.Open } | ForEach-Object { $_.App } | Select-Object -Unique)

        Say '   Found on this PC' White
        Show-Groups $main 'Bytes'
        Show-Line
        Show-Row 'Ready to clean' (Format-Col $total) Green White

        if ($hasFort -or $rbBytes -gt 0 -or $deepDue) {
            Say ''
            Say '   Also found (you choose, one by one)' White
            if ($hasFort) { Show-Row ('Fortnite auto-saved replays ({0})' -f $fort.Files) (Format-Col $fort.Bytes) }
            if ($rbBytes -gt 0) { Show-Row 'Recycle Bin' (Format-Col $rbBytes) }
            if ($deepDue) { Show-Row 'Deep Windows Update cleanup' ('{0,9}' -f '5-15 min') }
        }
        if ($script:CloseNote) {
            Say ''
            Say ('   ' + $script:CloseNote) Green
            $script:CloseNote = ''
        }
        if ($openApps.Count -gt 0) {
            Say ''
            Say ('   Open right now, so skipped: ' + ($openApps -join ', ')) Yellow
            Say '   Press C to close them first (it asks before closing anything),' Yellow
            Say '   or Y to clean everything else.' Yellow
        }
        Say ''
        Say-Parts '   Windows crashing or acting strange? ' DarkGray 'H' Cyan ' runs Windows'' own health scan (SFC + DISM).' DarkGray
        Say ''
        $keys = @('r', 'h', 'n', 'esc', '?')
        $opts = @()
        if ($total -le 0 -and -not $hasFort -and $rbBytes -le 0 -and -not $deepDue) {
            if ($openApps.Count -eq 0) { Say '   Already clean. Nothing to delete right now.' Green; Say '' }
        } else {
            $keys += 'y'
            $opts += 'Y', 'Clean now'
        }
        if ($openApps.Count -gt 0) { $keys += 'c'; $opts += 'C', 'Close open apps' }
        $opts += 'H', 'Health scan', 'R', 'Scan again', '?', 'What gets cleaned?', 'N', 'Back'
        Show-Keys @opts
        $k = Read-Choice $keys
        if ($k -eq '?') { Show-CleanupHelp; continue }
        if ($k -eq 'h') { Invoke-HealthScan; continue }
        if ($k -eq 'r') { $targets = $null; continue }
        if ($k -eq 'c') {
            $closed = @(Close-OpenApps @($targets | Where-Object { $_.Open }))
            if ($closed.Count -gt 0) {
                # Only the apps that were just closed are scanned again
                Show-Screen 'PC CLEANUP'
                Measure-Targets $closed 'Scanning again'
                Clear-ProgressLine
            }
            continue
        }
        if ($k -ne 'y') { return }
        break
    }

    $doFort = $false; $doRb = $false; $doDeep = $false
    if ($hasFort) { $doFort = Ask-YesNo ('Delete the {0} Fortnite auto-saved replays ({1})?' -f $fort.Files, (Format-Size $fort.Bytes)) }
    if ($rbBytes -gt 0) { $doRb = Ask-YesNo ('Empty the Recycle Bin ({0})? Its files cannot be restored after.' -f (Format-Size $rbBytes)) }
    if ($deepDue) { $doDeep = Ask-YesNo 'Run the deep Windows Update cleanup too? It takes 5-15 min.' }

    Show-Screen 'PC CLEANUP'
    Say '   Cleaning...' White
    Say ''
    $run = @($main | Where-Object { $_.Bytes -gt 0 })
    if ($doFort) { $run += $fort }
    $freed = 0.0
    $i = 0
    foreach ($t in $run) {
        $i++
        Show-Progress $i $run.Count ('Cleaning: ' + $t.Name)
        $t.Open = Get-OpenApp $t
        if ($t.Open) { continue }
        $t.Freed = Invoke-Target $t $true
        $freed += $t.Freed
    }
    $rbFreed = 0.0
    if ($doRb) {
        Show-Progress 1 1 'Cleaning: Recycle Bin'
        Clear-Recycle
        $rbFreed = [math]::Max(0.0, $rbBytes - (Get-RecycleBytes))
        $freed += $rbFreed
    }
    Clear-ProgressLine

    $deepFreed = 0.0
    if ($doDeep) {
        Say '   Deep Windows Update cleanup is running. This takes 5-15 minutes.' Cyan
        Say '   Keep this window open.' Cyan
        Say ''
        $c0 = Get-FreeBytes
        try {
            Start-Process -FilePath "$env:SystemRoot\System32\Dism.exe" -NoNewWindow -Wait `
                -ArgumentList '/Online', '/Cleanup-Image', '/StartComponentCleanup', '/NoRestart'
        } catch {}
        $deepFreed = [math]::Max(0.0, (Get-FreeBytes) - $c0)
        $freed += $deepFreed
        $state.LastDeep = (Get-Date).ToString('s')
    }

    Show-Screen 'PC CLEANUP DONE'
    Show-Groups $run 'Freed'
    if ($doFort) { Show-Row 'Fortnite auto-saved replays' (Format-Col $fort.Freed) Green }
    if ($doRb) { Show-Row 'Recycle Bin' (Format-Col $rbFreed) Green }
    if ($doDeep) { Show-Row 'Deep Windows Update cleanup' (Format-Col $deepFreed) Green }
    Show-Box ('FREED ' + (Format-Size $freed)) ('{0} now has {1} free' -f $env:SystemDrive, (Format-Size (Get-FreeBytes)))

    if (Test-Path -LiteralPath "$env:SystemDrive\Windows.old") {
        Say ''
        Say '   Tip: an old copy of Windows (Windows.old) is still on this PC, often' Yellow
        Say '   10-30 GB. Remove it in Settings > System > Storage > Temporary files >' Yellow
        Say '   "Previous Windows installation(s)".' Yellow
    }
    Show-Meaning (Get-CleanMeaning $freed)
    Say ''
    Say-Parts '   Next PC Cleanup: ' White ('around ' + (Get-DateText ((Get-Date).AddDays(30)))) Cyan '   (once a month is perfect)' DarkGray

    $state.LastPc = (Get-Date).ToString('s')
    $state.TotalFreed = [double]$state.TotalFreed + $freed
    Save-State $state
    Wait-Back
}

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

# ---------------------------------------------------------- [3] speed tweaks --

$script:GuidRx = '[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}'
$script:HighPerf = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$script:Balanced = '381b4222-f694-41f0-9685-ff5bb260df2e'
$script:OwnPlan = '52696743-6172-4502-8e54-656d70000001'    # only on a PC without High performance
$script:AccessKeys = @(@('StickyKeys', '510'), @('Keyboard Response', '126'), @('ToggleKeys', '62'))
$script:Backup = @{}

# Small Windows API helper: display refresh rates and the live mouse setting
$script:NativeSrc = @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public static class PccNative {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct DEVMODE {
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmDeviceName;
        public short dmSpecVersion, dmDriverVersion, dmSize, dmDriverExtra;
        public int dmFields, dmPositionX, dmPositionY, dmDisplayOrientation, dmDisplayFixedOutput;
        public short dmColor, dmDuplex, dmYResolution, dmTTOption, dmCollate;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmFormName;
        public short dmLogPixels;
        public int dmBitsPerPel, dmPelsWidth, dmPelsHeight, dmDisplayFlags, dmDisplayFrequency;
        public int dmICMMethod, dmICMIntent, dmMediaType, dmDitherType, dmReserved1, dmReserved2, dmPanningWidth, dmPanningHeight;
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct DISPLAY_DEVICE {
        public int cb;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string DeviceName;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceString;
        public int StateFlags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceID;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceKey;
    }

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern bool EnumDisplayDevices(string device, uint devNum, ref DISPLAY_DEVICE dd, uint flags);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern bool EnumDisplaySettings(string device, int modeNum, ref DEVMODE dm);
    [DllImport("user32.dll")]
    public static extern bool SystemParametersInfo(uint action, uint param, int[] data, uint winIni);

    // One line per active display: adapter|WIDTHxHEIGHT|current Hz|best Hz at that size
    public static string[] Displays() {
        var list = new List<string>();
        for (uint i = 0; ; i++) {
            var dd = new DISPLAY_DEVICE();
            dd.cb = Marshal.SizeOf(typeof(DISPLAY_DEVICE));
            if (!EnumDisplayDevices(null, i, ref dd, 0)) break;
            if ((dd.StateFlags & 1) == 0) continue;
            var cur = new DEVMODE();
            cur.dmSize = (short)Marshal.SizeOf(typeof(DEVMODE));
            if (!EnumDisplaySettings(dd.DeviceName, -1, ref cur)) continue;
            int best = cur.dmDisplayFrequency;
            var m = new DEVMODE();
            m.dmSize = cur.dmSize;
            for (int j = 0; EnumDisplaySettings(dd.DeviceName, j, ref m); j++) {
                if (m.dmPelsWidth == cur.dmPelsWidth && m.dmPelsHeight == cur.dmPelsHeight &&
                    (m.dmDisplayFlags & 2) == 0 && m.dmDisplayFrequency > best) best = m.dmDisplayFrequency;
            }
            list.Add(dd.DeviceString + "|" + cur.dmPelsWidth + "x" + cur.dmPelsHeight + "|" + cur.dmDisplayFrequency + "|" + best);
        }
        return list.ToArray();
    }
}
'@

function Initialize-Native {
    if ('PccNative' -as [type]) { return $true }
    try { Add-Type -TypeDefinition $script:NativeSrc -ErrorAction Stop; return $true } catch { return $false }
}

function Get-RegValue([string]$Path, [string]$Name) {
    try { return (Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction Stop).$Name } catch { return $null }
}

function Get-PcInfo {
    $cpu = @(Get-CimInstance Win32_Processor)[0]
    $gpus = @(Get-CimInstance Win32_VideoController | Where-Object { $_.Name -notmatch 'Parsec|Virtual|Remote|Basic|Meta|Citrix|Mirage|Indirect' })
    $mem = @(Get-CimInstance Win32_PhysicalMemory)
    $chassis = @((Get-CimInstance Win32_SystemEnclosure).ChassisTypes)
    # A battery alone is not enough: a desktop on a UPS reports one too
    $portable = @($chassis | Where-Object { $_ -in 8, 9, 10, 11, 12, 14, 18, 21, 30, 31, 32 }).Count -gt 0
    $desktop = @($chassis | Where-Object { $_ -in 3, 4, 5, 6, 7, 13, 15, 16, 24, 34, 35, 36 }).Count -gt 0
    $laptop = $portable -or ((-not $desktop) -and @(Get-CimInstance Win32_Battery).Count -gt 0)
    $name = ([string]$cpu.Name -replace '\(R\)|\(TM\)', '' -replace '\s+\d+-Core Processor.*$', '' -replace '\s+CPU\s+@.*$', '' -replace '\s+(w/|with)\s.*$', '' -replace '\s{2,}', ' ').Trim()
    [pscustomobject]@{
        Cpu = $name; Cores = [int]$cpu.NumberOfCores; Gpus = $gpus; Mem = $mem; Laptop = $laptop
        RamGB = [int][math]::Round((($mem | Measure-Object Capacity -Sum).Sum) / 1GB)
    }
}

function Get-ShortGpu([string]$Name) { ($Name -replace '\(R\)|\(TM\)', '' -replace '\s{2,}', ' ').Trim() }

function Test-PagefileOff {
    try {
        $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
        return (-not $cs.AutomaticManagedPagefile -and @(Get-CimInstance Win32_PageFileUsage).Count -eq 0)
    } catch { return $false }
}

function New-Check([string]$Kind, [string]$Text, [string]$Hint = '') {
    [pscustomobject]@{ Kind = $Kind; Text = $Text; Hint = $Hint }
}

# Things worth knowing that a setting can't fix: shown as a list, nothing is changed
function Get-PcChecks($Pc) {
    $c = @()
    $mem = @($Pc.Mem)
    if ($mem.Count -gt 0) {
        $cfg = [int](($mem | Measure-Object ConfiguredClockSpeed -Minimum).Minimum)
        $rated = [int](($mem | Measure-Object Speed -Maximum).Maximum)
        $type = [int]$mem[0].SMBIOSMemoryType
        $kind = if ($type -eq 26) { 'DDR4' } elseif ($type -eq 34) { 'DDR5' } elseif ($type -eq 24) { 'DDR3' } else { '' }
        $text = ('RAM: {0} GB {1} at {2} MT/s' -f $Pc.RamGB, $kind, $cfg) -replace '\s{2,}', ' '
        $slow = ($rated -gt $cfg + 100) -or ((-not $Pc.Laptop) -and (($type -eq 26 -and $cfg -le 2666) -or ($type -eq 34 -and $cfg -le 4800)))
        if ($cfg -gt 0 -and $slow) {
            $c += New-Check 'warn' ($text + ', slower than gaming RAM usually runs.') 'If the sticker on your RAM says faster, turn on XMP / EXPO in the BIOS (often +5-15% FPS).'
        } elseif ($cfg -gt 0) { $c += New-Check 'ok' $text }
        if (-not $Pc.Laptop -and $mem.Count -eq 1) {
            $c += New-Check 'warn' 'Only 1 RAM stick, so the RAM runs in single channel.' 'A 2nd matching stick (dual channel) can raise FPS a lot.'
        }
        if ($Pc.RamGB -gt 0 -and $Pc.RamGB -lt 16) {
            $c += New-Check 'warn' ('{0} GB RAM: most new games want 16 GB.' -f $Pc.RamGB) 'Close your browser and other apps while gaming.'
        }
    }
    if (Initialize-Native) {
        $n = 0
        foreach ($line in @([PccNative]::Displays())) {
            $p = $line -split '\|'
            if ($p[0] -match 'Parsec|Virtual|Remote|Meta|Citrix|Mirage|Indirect') { continue }
            $n++
            $cur = [int]$p[2]; $best = [int]$p[3]
            if ($cur -le 1) { continue }
            if ($best -gt $cur + 1) {
                $c += New-Check 'warn' ('Display {0} runs at {1} Hz but can do {2} Hz.' -f $n, $cur, $best) 'Settings > System > Display > Advanced display > Choose a refresh rate.'
            } else { $c += New-Check 'ok' ('Display {0}: {1} at {2} Hz, its best' -f $n, $p[1], $cur) }
        }
    }
    foreach ($g in @($Pc.Gpus)) {
        $d = $g.DriverDate
        if (-not $d) { continue }
        $short = Get-ShortGpu $g.Name
        if ($d -lt (Get-Date).AddDays(-180)) {
            $how = if ($g.Name -match 'NVIDIA') { 'Update it in the NVIDIA App.' } elseif ($g.Name -match 'AMD|Radeon') { 'Update it in AMD Software: Adrenalin Edition.' } else { 'Update it with Intel Driver & Support Assistant.' }
            $c += New-Check 'warn' ('{0} driver is from {1}, over 6 months old.' -f $short, (Get-DateText $d)) $how
        } else { $c += New-Check 'ok' ('{0} driver: {1}' -f $short, (Get-DateText $d)) }
    }
    $script:PagefileOff = Test-PagefileOff
    if ($script:PagefileOff) {
        $c += New-Check 'warn' 'The page file is off, so games can crash when RAM fills up.' 'The "Page file back on" tweak below fixes it.'
    }
    $sys = @(Get-Drives | Where-Object { $_.DeviceID -eq $env:SystemDrive })[0]
    if ($sys -and ([double]$sys.FreeSpace / [double]$sys.Size) -lt 0.15) {
        $c += New-Check 'warn' ('{0} is almost full ({1} free).' -f $env:SystemDrive, (Format-Size ([double]$sys.FreeSpace))) 'Clean up this PC, and keep big games on another drive.'
    }
    # Restarts: with Fast Startup on, "Shut down" does not reset Windows, only Restart does
    try {
        $days = [int][math]::Floor(((Get-Date) - (Get-CimInstance Win32_OperatingSystem).LastBootUpTime).TotalDays)
        $fast = (Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled') -eq 1
        if ($days -gt 7) {
            $hint = 'Use Restart (not Shut down) about once a week.'
            if ($fast) { $hint += ' Fast Startup is on: Shut down does not reset Windows.' }
            $c += New-Check 'warn' ('Windows has run for {0} days without a restart.' -f $days) $hint
        } else {
            $when = if ($days -le 0) { 'today' } elseif ($days -eq 1) { 'yesterday' } else { "$days days ago" }
            $c += New-Check 'ok' ('Windows restarted ' + $when)
        }
    } catch {}
    # Drive health, as the drives report it themselves (S.M.A.R.T.)
    foreach ($d in @(Get-PhysicalDisk -ErrorAction SilentlyContinue | Sort-Object DeviceId)) {
        $name = ([string]$d.FriendlyName).Trim()
        $health = [string]$d.HealthStatus
        $rel = $null
        try { $rel = $d | Get-StorageReliabilityCounter -ErrorAction Stop } catch {}
        $wear = if ($rel -and $null -ne $rel.Wear) { [int]$rel.Wear } else { 0 }
        $extra = @()
        if ($wear -gt 0) { $extra += ('{0}% of its rated life used' -f $wear) }
        if ($rel -and [int]$rel.Temperature -gt 0) { $extra += ('{0} C' -f [int]$rel.Temperature) }
        $text = ('Drive {0}: {1}' -f $name, $health.ToLower()) + $(if ($extra.Count) { ', ' + ($extra -join ', ') } else { '' })
        if ($health -eq 'Healthy' -and $wear -lt 80) { $c += New-Check 'ok' $text }
        elseif ($health -eq 'Healthy') { $c += New-Check 'warn' $text 'This SSD is near the end of its rated life: back up your files and plan a new one.' }
        elseif ($health -eq 'Unknown' -or -not $health) { $c += New-Check 'info' ('Drive {0}: health not reported' -f $name) }
        else { $c += New-Check 'warn' $text 'Windows reports a problem with this drive: back up your files from it soon.' }
    }
    $tier = Get-GpuTier $Pc
    if ($tier) { $c += New-Check 'info' ('Best driver settings for your {0}: press G for the GPU guide.' -f $script:TierNames[$tier]) }
    if (-not $Pc.Laptop -and $Pc.Cpu -match 'X3D' -and $Pc.Cores -gt 8) {
        $c += New-Check 'info' 'Power plan stays on Balanced: your X3D CPU needs it to pick the right cores.'
    }
    if ($Pc.Laptop) {
        $c += New-Check 'info' 'Laptop: plug it in while gaming and set Power mode to "Best performance".' 'Settings > System > Power & battery.'
    }
    return $c
}

function Get-ActivePlan {
    [regex]::Match(((& powercfg.exe /getactivescheme 2>$null) -join ' '), $script:GuidRx).Value
}

function Get-ActivePlanName {
    $m = [regex]::Match(((& powercfg.exe /getactivescheme 2>$null) -join ' '), '\(([^)]+)\)\s*$')
    if ($m.Success) { return $m.Groups[1].Value }
    return 'current plan'
}

# True when the active plan keeps the CPU at full speed (minimum processor state 100% when plugged in)
function Test-PerformancePlan {
    $g = Get-ActivePlan
    if (-not $g) { return $false }
    if ($g -in @($script:HighPerf, $script:OwnPlan, 'e9a42b02-d5df-448d-aa00-03f14749eb61')) { return $true }
    $q = (& powercfg.exe /q $g 54533251-82be-4824-96c1-47b60b740d00 893dee8e-2bef-41e0-89c6-b55d0929964c 2>$null) -join "`n"
    $hex = @([regex]::Matches($q, '0x[0-9a-fA-F]{8}') | ForEach-Object { $_.Value })
    if ($hex.Count -lt 2) { return $false }
    return ([Convert]::ToInt32($hex[$hex.Count - 2], 16) -ge 100)
}

function Test-Tweak([string]$Id) {
    $HK = $script:U.Reg
    switch ($Id) {
        'power' { return (Test-PerformancePlan) }
        'gamemode' {
            $a = Get-RegValue "$HK\Software\Microsoft\GameBar" 'AutoGameModeEnabled'
            $b = Get-RegValue "$HK\Software\Microsoft\GameBar" 'AllowAutoGameMode'
            return (($null -eq $a -or $a -ne 0) -and ($null -eq $b -or $b -ne 0))
        }
        'recording' { return ((Get-RegValue "$HK\System\GameConfigStore" 'GameDVR_Enabled') -eq 0) }
        'mouse' { return ([string](Get-RegValue "$HK\Control Panel\Mouse" 'MouseSpeed') -eq '0') }
        'sticky' {
            foreach ($k in $script:AccessKeys) {
                $f = Get-RegValue "$HK\Control Panel\Accessibility\$($k[0])" 'Flags'
                if ($null -eq $f) { $f = $k[1] }
                if (([int]$f -band 4) -ne 0) { return $false }
            }
            return $true
        }
        'telemetry' {
            $s = Get-Service -Name DiagTrack -ErrorAction SilentlyContinue
            return [bool]($s -and [string]$s.StartType -eq 'Disabled')
        }
        'hags' { return ((Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode') -eq 2) }
        'windowed' { return ((Get-DxSettings)['SwapEffectUpgradeEnable'] -eq '1') }
        'animations' {
            return ((Get-RegValue "$HK\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" 'EnableTransparency') -eq 0 -and
                    (Get-RegValue "$HK\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" 'TaskbarAnimations') -eq 0)
        }
        'pagefile' { try { return [bool](Get-CimInstance Win32_ComputerSystem).AutomaticManagedPagefile } catch { return $false } }
    }
    $def = Get-TweakDef $Id
    if ($def) { return (Test-TweakData $def) }
    return $false
}

# What a tweak changes, as "now -> after", for the preview before anything is applied
function Get-TweakChange([string]$Id) {
    $a = ' ' + $script:ARW + ' '
    switch ($Id) {
        'power' { return ('Power plan: ' + (Get-ActivePlanName) + $a + 'High performance') }
        'gamemode' { return ('Game Mode: off' + $a + 'on') }
        'recording' { return ('Xbox Game Bar recording: on' + $a + 'off') }
        'mouse' { return ('Enhance pointer precision: on' + $a + 'off') }
        'sticky' { return ('Shift x5 / hold Shift / hold Num Lock shortcuts: on' + $a + 'off') }
        'telemetry' {
            $s = Get-Service -Name DiagTrack -ErrorAction SilentlyContinue
            return ('Service "Connected User Experiences and Telemetry": ' + [string]$s.StartType + $a + 'Disabled')
        }
        'hags' { return ('Hardware-accelerated GPU scheduling: off' + $a + 'on') }
        'windowed' {
            $v = (Get-DxSettings)['SwapEffectUpgradeEnable']
            $now = if ($null -eq $v) { 'Windows default' } elseif ($v -eq '0') { 'off' } else { $v }
            return ('Optimizations for windowed games: ' + $now + $a + 'on')
        }
        'animations' { return ('Transparency, taskbar and window animations: on' + $a + 'off') }
        'pagefile' { return ('Page file: off' + $a + 'managed by Windows') }
    }
    return ''
}

# What each tweak does, what you notice, and the downside (the "?" page)
$script:TweakHelp = @{
    power      = @('Does: switches to the High performance power plan, so the CPU stays at',
                   'higher speeds instead of slowing down to save power.',
                   'You notice: steadier FPS in some CPU-heavy games. On many modern PCs,',
                   'no difference at all.',
                   'Downside: more heat, fan noise and power use when the PC is idle.')
    gamemode   = @('Does: turns on Windows Game Mode. While a game runs, Windows gives it',
                   'priority and holds back updates and background work.',
                   'You notice: fewer random stutters from Windows working in the background.',
                   'Downside: none. It is already on for most PCs.')
    recording  = @('Does: turns off Xbox Game Bar captures, including the background',
                   'recording that keeps the last minutes of your game.',
                   'You notice: a few more FPS on weaker PCs, if it was recording before.',
                   'Downside: Game Bar cannot record clips, and its screenshots may stop',
                   'too, until you undo it. NVIDIA, AMD and Medal clips still work.')
    mouse      = @('Does: turns off "Enhance pointer precision", which moves the pointer',
                   'farther when you move the mouse faster.',
                   'You notice: aim feels the same every time: the same hand move always',
                   'moves the same distance.',
                   'Downside: the pointer can feel slower on the desktop at first.')
    sticky     = @('Does: turns off the shortcuts that open Sticky Keys, Filter Keys and',
                   'Toggle Keys (Shift 5 times, holding Shift, holding Num Lock).',
                   'You notice: no popup in the middle of a game when you spam Shift.',
                   'Downside: none for most people. The features still work from',
                   'Settings > Accessibility > Keyboard.')
    telemetry  = @('Does: stops the "Connected User Experiences and Telemetry" service,',
                   'which sends usage data to Microsoft.',
                   'You notice: a bit less background activity. It does not add FPS.',
                   'Downside: Xbox achievements in PC games may stop unlocking. Feedback',
                   'Hub and Windows Insider builds may not work until you undo it.')
    hags       = @('Does: turns on Hardware-accelerated GPU scheduling: the graphics card',
                   'manages its own work instead of Windows doing it.',
                   'You notice: RTX 40 and 50 need it for DLSS Frame Generation. Other',
                   'cards: little difference, sometimes a bit less lag.',
                   'Downside: needs a restart. If a game or recording app acts up after,',
                   'undo it.')
    windowed   = @('Does: turns on "Optimizations for windowed games" (Windows 11), so',
                   'windowed and borderless games use the fast full-screen path.',
                   'You notice: less input lag in windowed and borderless games.',
                   'Downside: none for most games. Other DirectX settings are kept.')
    animations = @('Does: turns off transparency and window and taskbar animations.',
                   'You notice: Windows feels quicker on slower PCs.',
                   'Downside: Windows looks plainer. Needs a restart to fully apply.')
    pagefile   = @('Does: turns the page file back on, sized by Windows. It is extra memory',
                   'on your drive that Windows uses when RAM is full.',
                   'You notice: games stop crashing or closing when RAM fills up.',
                   'Downside: uses some drive space. Needs a restart.')
}

function Show-TweakHelp($Tweaks) {
    $items = @(foreach ($t in $Tweaks) { , (@($t.Name) + @($script:TweakHelp[$t.Id])) })
    Show-Help 'SPEED TWEAKS' @('Each tweak on this PC. Speed Tweaks > R puts back every setting it changed.') $items
}

# Honest notes for after tweaks are applied
function Get-TweakMeaning($Done) {
    $l = @()
    foreach ($t in @($Done)) { $l += ('- ' + $t.Name + ': ' + $t.Why) }
    if ($l.Count -gt 0) {
        $l += 'Each tweak is a small gain. The big wins are in the PC check: RAM speed'
        $l += '(XMP / EXPO), the right refresh rate and an up-to-date graphics driver.'
    }
    return $l
}

function New-Tweak([string]$Id, [string]$Name, [string]$Why, [string]$DoneText, [bool]$Default, [bool]$Restart) {
    [pscustomobject]@{ Id = $Id; Name = $Name; Why = $Why; DoneText = $DoneText; Selected = $Default; Restart = $Restart; Done = (Test-Tweak $Id) }
}

function Get-Tweaks($Pc) {
    $dgpu = @($Pc.Gpus | Where-Object { $_.Name -match 'GeForce|Quadro|RTX|Radeon RX|Radeon Pro|Arc(?:\(TM\))?\s+[AB]\d' })
    $weak = ($Pc.RamGB -gt 0 -and $Pc.RamGB -le 8) -or $dgpu.Count -eq 0
    $t = @()
    if (-not $Pc.Laptop -and -not ($Pc.Cpu -match 'X3D' -and $Pc.Cores -gt 8)) {
        # Not ticked by default: on most modern desktops Balanced games just as well
        $t += New-Tweak 'power' 'High performance power plan' 'steadier clocks, more heat and power at idle' 'already on' $false $false
    }
    $t += New-Tweak 'gamemode' 'Game Mode on' 'Windows gives the game priority' 'already on' $true $false
    $t += New-Tweak 'recording' 'Xbox background recording off' 'helps if Game Bar was recording in the background' 'already off' $true $false
    $t += New-Tweak 'mouse' 'Mouse acceleration off' 'same hand move = same aim, every time' 'already off' $true $false
    $t += New-Tweak 'sticky' 'Sticky Keys popup off' 'no popup when you spam Shift in a game' 'already off' $true $true
    if (Get-Service -Name DiagTrack -ErrorAction SilentlyContinue) {
        $t += New-Tweak 'telemetry' 'Windows telemetry service off' 'less background activity, not more FPS' 'already off' $false $false
    }
    if (@($Pc.Gpus | Where-Object { $_.Name -match 'RTX|GTX 1[06]\d\d|Radeon RX [5-9]\d{3}|Arc(?:\(TM\))?\s+[AB]\d' }).Count -gt 0) {
        $fg = @($Pc.Gpus | Where-Object { $_.Name -match 'RTX [45]0\d\d' }).Count -gt 0
        $t += New-Tweak 'hags' 'GPU scheduling on (HAGS)' 'needed for DLSS Frame Generation' 'already on' $fg $true
    }
    if ([Environment]::OSVersion.Version.Build -ge 22000) {
        $t += New-Tweak 'windowed' 'Optimizations for windowed games' 'lower lag in windowed and borderless games' 'already on' $true $false
    }
    $t += New-Tweak 'animations' 'Animations and transparency off' 'helps slower PCs; Windows looks plainer' 'already off' $weak $true
    if ($script:PagefileOff) {
        $t += New-Tweak 'pagefile' 'Page file back on' 'stops crashes when RAM fills up' 'already on' $true $true
    }
    return $t
}

# ---- saving the old values, so every tweak can be reverted
function Get-BackupFile { Join-Path (Split-Path -Parent $script:StateFile) 'tweaks-backup.json' }

function Read-Backup {
    $script:Backup = @{}
    $script:BackupDamaged = $false
    $f = Get-BackupFile
    if (-not (Test-SmallFile $f)) { return }
    # Not readable right now is not the same as empty: then nothing may be changed
    try { $text = Read-SmallFile $f } catch { throw 'the saved old settings could not be read, so nothing was changed. Try again in a moment' }
    $ok = $false
    try {
        if ($text.Trim([char[]]" `t`r`n`0")) {
            $parsed = $text | ConvertFrom-Json -ErrorAction Stop
            foreach ($e in $parsed) {
                if (-not $e.Key) { continue }
                if ([string]$e.Kind -eq 'reg') {
                    # Always the registry part of the person who is signed in now, whatever the
                    # file says, and the key is made from the path that will really be written
                    $e.Path = [string]$e.Path -replace '^(HKCU:|Registry::HKEY_USERS\\S-1-[\d-]+)(?=\\)', $script:U.Reg
                    $e.Key = 'reg|' + $e.Path + '|' + $e.Name
                    # The only such key RigCare makes is empty. One that names a program is never put back.
                    if ($e.Existed -and $e.Path -like '*\InprocServer32' -and [string]$e.Value) { continue }
                    # An update server goes back only as an empty one, whatever the file says. That holds updates
                    # back just like before, but no file can point Windows to a server (also not one on this PC)
                    if ($e.Existed -and [string]$e.Name -in 'WUServer', 'WUStatusServer') {
                        $e | Add-Member -NotePropertyName Type -NotePropertyValue 'String' -Force
                        $e | Add-Member -NotePropertyName Value -NotePropertyValue ' ' -Force
                    }
                }
                if (-not $script:Backup.ContainsKey([string]$e.Key)) { $script:Backup[[string]$e.Key] = $e }
            }
            $ok = $true
        }
    } catch {}
    if (-not $ok) {
        # Damaged (a power cut can do that). It is put aside, never deleted: some values can still be read from it
        $script:Backup = @{}
        try { [IO.File]::Move($f, ('{0}.damaged-{1:yyyy-MM-dd-HHmmss}' -f $f, (Get-Date))) }
        catch { throw 'the file with the saved old settings is damaged and could not be put aside, so nothing was changed' }
        $script:BackupDamaged = $true
    }
}

# The newest damaged file, once: the window says it one time
function Get-DamagedBackup {
    $f = Get-BackupFile
    $d = @(Get-ChildItem -LiteralPath (Split-Path -Parent $f) -Filter ((Split-Path -Leaf $f) + '.damaged-*') -File -ErrorAction SilentlyContinue | Sort-Object Name -Descending)[0]
    if (-not $d) { return '' }
    $s = Get-State
    if ([string]$s.DamagedTold -eq $d.Name) { return '' }
    $s.DamagedTold = $d.Name
    Save-State $s
    return $d.Name
}

# Says if it worked
function Write-Backup {
    try { Write-SmallFile (Get-BackupFile) (ConvertTo-Json -InputObject @($script:Backup.Values) -Depth 4); return $true }
    catch { return $false }
}

# Only the FIRST original is kept, so applying twice never loses the real old
# value. It is on disk before the change is made: if it cannot be saved, the
# change is not made.
function Save-Original([string]$Key, $Entry) {
    if ($script:Backup.ContainsKey($Key)) { return }
    $script:Backup[$Key] = $Entry
    if (-not (Write-Backup)) {
        $script:Backup.Remove($Key)
        throw 'the old setting could not be saved, so nothing was changed'
    }
}

# Saves something that is not a registry value as it is now
function Save-Special([string]$Key) {
    if ($script:Backup.ContainsKey($Key)) { return }
    $e = switch ($Key) {
        'power' { [pscustomobject]@{ Key = 'power'; Kind = 'power'; Guid = (Get-ActivePlan) } }
        'svc|DiagTrack' {
            $s = Get-Service -Name DiagTrack -ErrorAction Stop
            [pscustomobject]@{ Key = 'svc|DiagTrack'; Kind = 'svc'; Name = 'DiagTrack'; StartType = [string]$s.StartType; Running = ([string]$s.Status -eq 'Running') }
        }
        'hiber' {
            $k = 'HKLM:\SYSTEM\CurrentControlSet\Control\Power'
            [pscustomobject]@{ Key = 'hiber'; Kind = 'hiber'; On = (Test-Hibernation); Type = (Get-RegValue $k 'HiberFileType'); Size = (Get-RegValue $k 'HiberFileSizePercent') }
        }
        'domode' { [pscustomobject]@{ Key = 'domode'; Kind = 'domode'; Mode = [string](Get-DODownloadMode -ErrorAction Stop) } }
    }
    Save-Original $Key $e
}

# Saves one registry value as it is now (or that it was not there)
function Save-RegValue([string]$Path, [string]$Name) {
    $key = "reg|$Path|$Name"
    if ($script:Backup.ContainsKey($key)) { return }
    $existed = $false; $old = $null; $kind = $null
    $vn = if ($Name -eq '(default)') { '' } else { $Name }
    if (Test-Path -LiteralPath $Path) {
        # Not readable means not known: then it is not changed either
        $item = Get-Item -LiteralPath $Path -ErrorAction Stop
        if ($item.GetValueNames() -contains $vn) {
            $existed = $true
            $old = $item.GetValue($vn, $null, 'DoNotExpandEnvironmentNames')
            $kind = [string]$item.GetValueKind($vn)
            if ($old -is [byte[]]) { $old = [Convert]::ToBase64String($old) }
        }
    }
    if ($Path -like '*\InprocServer32' -and [string]$old) { throw 'another program has put its own file there, so RigCare leaves it alone' }
    Save-Original $key ([pscustomobject]@{ Key = $key; Kind = 'reg'; Path = $Path; Name = $Name; Existed = $existed; Type = $kind; Value = $old })
}

function Set-Reg([string]$Path, [string]$Name, $Value, [string]$Type) {
    Save-RegValue $Path $Name
    Write-Reg $Path $Name $Value $Type
}

# The key itself is never replaced ("New-Item -Force" on a key that is there would empty it).
# '(default)' is the key's own unnamed value.
function Write-Reg([string]$Path, [string]$Name, $Value, [string]$Type) {
    if (-not (Test-Path -LiteralPath $Path)) { [void](New-Item -Path $Path -Force -ErrorAction Stop) }
    if ($Name -eq '(default)') { Set-Item -LiteralPath $Path -Value ([string]$Value) -ErrorAction Stop; return }
    [void](New-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -PropertyType $Type -Force -ErrorAction Stop)
}

function Remove-Reg([string]$Path, [string]$Name) {
    if ($Name -eq '(default)') {
        # PowerShell cannot take away an empty unnamed value, .NET can
        if (Test-Path -LiteralPath $Path) {
            $k = (Get-Item -LiteralPath $Path -ErrorAction Stop).OpenSubKey('', $true)
            try { $k.DeleteValue('', $false) } finally { $k.Close() }
        }
    } elseif ($null -ne (Get-RegValue $Path $Name)) { Remove-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction Stop }
    # The classic right-click menu works by its keys being there at all, so those
    # (and only those) are removed too
    if ($Name -eq '(default)' -and $Path.EndsWith('\InprocServer32')) {
        $key = Split-Path -Parent $Path
        foreach ($k in $script:ClassicKeys) { if ($key.EndsWith($k) -and (Test-Path -LiteralPath $key)) { Remove-Item -LiteralPath $key -Recurse -Force -ErrorAction Stop } }
    }
}

# "Optimizations for windowed games" lives in one text value shared with other
# Windows graphics settings ("Key=Value;Key=Value;"). Read it as a list so a
# change keeps every other setting in it (Auto HDR, VRR...).
function ConvertTo-DxMap([string]$Text) {
    $map = [ordered]@{}
    foreach ($part in ($Text -split ';')) {
        $kv = $part.Split([char[]]@('='), 2)
        if ($kv.Count -eq 2 -and $kv[0].Trim()) { $map[$kv[0].Trim()] = $kv[1].Trim() }
    }
    return $map
}

function Join-DxMap($Map) {
    if ($Map.Count -eq 0) { return '' }
    return (@($Map.Keys | ForEach-Object { $_ + '=' + $Map[$_] }) -join ';') + ';'
}

function Get-DxSettings {
    return (ConvertTo-DxMap ([string](Get-RegValue "$($script:U.Reg)\Software\Microsoft\DirectX\UserGpuPreferences" 'DirectXUserGlobalSettings')))
}

function Set-DxSetting([string]$Name, [string]$Value) {
    $map = Get-DxSettings
    $map[$Name] = $Value
    $text = Join-DxMap $map
    # Set-Reg saves the exact old text (or that there was none), so Revert puts it back as it was
    Set-Reg "$($script:U.Reg)\Software\Microsoft\DirectX\UserGpuPreferences" 'DirectXUserGlobalSettings' $text 'String'
}

function Update-MouseNow {
    if ($script:U.Other -or -not (Initialize-Native)) { return }
    $p = "$($script:U.Reg)\Control Panel\Mouse"
    $v = [int[]]@([int](Get-RegValue $p 'MouseThreshold1'), [int](Get-RegValue $p 'MouseThreshold2'), [int](Get-RegValue $p 'MouseSpeed'))
    try { [void][PccNative]::SystemParametersInfo(4, 0, $v, 2) } catch {}
}

function Invoke-Tweak($Tweak) {
    $HK = $script:U.Reg
    Save-Original "tweak|$($Tweak.Id)" ([pscustomobject]@{ Key = "tweak|$($Tweak.Id)"; Kind = 'tweak'; Name = $Tweak.Name })
    switch ($Tweak.Id) {
        'power' {
            Save-Special 'power'
            & powercfg.exe /setactive $script:HighPerf 2>$null | Out-Null
            if ((Get-ActivePlan) -ne $script:HighPerf) {
                # High performance is not on this PC: a copy made from Windows' defaults, always
                # with the same id, so it can be removed again and there is never a second one
                & powercfg.exe /duplicatescheme $script:HighPerf $script:OwnPlan 2>$null | Out-Null
                & powercfg.exe /setactive $script:OwnPlan 2>$null | Out-Null
            }
        }
        'gamemode' {
            Set-Reg "$HK\Software\Microsoft\GameBar" 'AutoGameModeEnabled' 1 'DWord'
            Set-Reg "$HK\Software\Microsoft\GameBar" 'AllowAutoGameMode' 1 'DWord'
        }
        'recording' {
            Set-Reg "$HK\System\GameConfigStore" 'GameDVR_Enabled' 0 'DWord'
            Set-Reg "$HK\Software\Microsoft\Windows\CurrentVersion\GameDVR" 'AppCaptureEnabled' 0 'DWord'
            Set-Reg "$HK\Software\Microsoft\Windows\CurrentVersion\GameDVR" 'HistoricalCaptureEnabled' 0 'DWord'
        }
        'mouse' {
            foreach ($n in @('MouseSpeed', 'MouseThreshold1', 'MouseThreshold2')) { Set-Reg "$HK\Control Panel\Mouse" $n '0' 'String' }
            Update-MouseNow
        }
        'sticky' {
            foreach ($k in $script:AccessKeys) {
                $p = "$HK\Control Panel\Accessibility\$($k[0])"
                $f = Get-RegValue $p 'Flags'
                if ($null -eq $f) { $f = $k[1] }
                Set-Reg $p 'Flags' ([string]([int]$f -band (-bnot 4))) 'String'
            }
        }
        'telemetry' {
            Save-Special 'svc|DiagTrack'
            Stop-Service -Name DiagTrack -Force -ErrorAction SilentlyContinue
            Set-Service -Name DiagTrack -StartupType Disabled -ErrorAction Stop
        }
        'hags' { Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 2 'DWord' }
        'windowed' { Set-DxSetting 'SwapEffectUpgradeEnable' '1' }
        'animations' {
            Set-Reg "$HK\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" 'EnableTransparency' 0 'DWord'
            Set-Reg "$HK\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" 'TaskbarAnimations' 0 'DWord'
            Set-Reg "$HK\Control Panel\Desktop\WindowMetrics" 'MinAnimate' '0' 'String'
        }
        'pagefile' {
            $cs = Get-CimInstance Win32_ComputerSystem
            Save-Original 'pagefile' ([pscustomobject]@{ Key = 'pagefile'; Kind = 'pagefile'; Auto = [bool]$cs.AutomaticManagedPagefile })
            Set-CimInstance -InputObject $cs -Property @{ AutomaticManagedPagefile = $true } -ErrorAction Stop
        }
        default { $def = Get-TweakDef $Tweak.Id; if ($def) { Set-TweakData $def } }
    }
}

# RigCare's own power plan goes again, once another one is in use
function Remove-OwnPlan {
    if ((Get-ActivePlan) -ne $script:OwnPlan) { & powercfg.exe /delete $script:OwnPlan 2>$null | Out-Null }
}

function Restore-Plan([string]$Guid) {
    $list = (& powercfg.exe /list 2>$null) -join ' '
    # Your old plan was removed since (its tool was uninstalled): Windows' own plan instead
    if ($list -match $script:GuidRx -and $list -notlike "*$Guid*") {
        if ($list -notlike "*$($script:Balanced)*") { return $true }
        $Guid = $script:Balanced
    }
    & powercfg.exe /setactive $Guid 2>$null | Out-Null
    if ((Get-ActivePlan) -ne $Guid) { return $false }
    Remove-OwnPlan
    return $true
}

# These two values hold several settings at once. Only RigCare's own part goes
# back: what you changed in the others since then stays. Says if it did that.
function Restore-SharedValue($e) {
    $now = Get-RegValue $e.Path $e.Name
    if ($null -eq $now) { return $false }
    if ($e.Name -eq 'DirectXUserGlobalSettings') {
        $k = 'SwapEffectUpgradeEnable'
        $map = ConvertTo-DxMap ([string]$now)
        $old = ConvertTo-DxMap $(if ($e.Existed) { [string]$e.Value } else { '' })
        if ($old.Contains($k)) { $map[$k] = $old[$k] } elseif ($map.Contains($k)) { $map.Remove($k) }
        $text = Join-DxMap $map
        if ($map.Count -eq 0 -and -not $e.Existed) { Remove-Reg $e.Path $e.Name }
        elseif ($text -eq (Join-DxMap $old)) { Write-Reg $e.Path $e.Name ([string]$e.Value) 'String' }
        else { Write-Reg $e.Path $e.Name $text 'String' }
        return $true
    }
    if ($e.Name -eq 'Flags' -and $e.Path -like '*\Control Panel\Accessibility\*') {
        $n = 0; $o = 4
        if (-not [int]::TryParse([string]$now, [ref]$n)) { return $false }
        if ($e.Existed -and -not [int]::TryParse([string]$e.Value, [ref]$o)) { return $false }
        $new = [string](($n -band (-bnot 4)) -bor ($o -band 4))
        $std = @($script:AccessKeys | Where-Object { $e.Path.EndsWith('\' + $_[0]) } | ForEach-Object { $_[1] })[0]
        if (-not $e.Existed -and $new -eq $std) { Remove-Reg $e.Path $e.Name } else { Write-Reg $e.Path $e.Name $new 'String' }
        return $true
    }
    return $false
}

# Puts one saved value back. Says if it worked. Only values RigCare's own
# tweaks can write are accepted (Test-KnownEntry).
function Restore-Entry($e) {
    if (-not (Test-KnownEntry $e)) { return $false }
    try {
        switch ([string]$e.Kind) {
            'reg' {
                if (Restore-SharedValue $e) { return $true }
                if ($e.Existed) {
                    # Already right: Windows guards a few values, and then even writing the same one fails
                    $now = Get-RegValue $e.Path $e.Name
                    if ($null -ne $now -and [string]$e.Type -in 'String', 'DWord' -and [string]$now -ceq [string]$e.Value) { return $true }
                    $v = $e.Value
                    if ($e.Type -eq 'Binary') { $v = [Convert]::FromBase64String([string]$v) }
                    elseif ($e.Type -eq 'MultiString') { $v = [string[]]@($v) }
                    Write-Reg $e.Path $e.Name $v ([string]$e.Type)
                } else { Remove-Reg $e.Path $e.Name }
            }
            'power' { if ($e.Guid) { return (Restore-Plan ([string]$e.Guid)) } }
            'svc' {
                Set-Service -Name $e.Name -StartupType $e.StartType -ErrorAction Stop
                if ($e.Running) { Start-Service -Name $e.Name -ErrorAction SilentlyContinue }
            }
            'pagefile' {
                $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
                Set-CimInstance -InputObject $cs -Property @{ AutomaticManagedPagefile = [bool]$e.Auto } -ErrorAction Stop
            }
            'hiber' { return (Restore-Hibernation $e) }
            'domode' { Set-DODownloadMode -DownloadMode ([string]$e.Mode) -ErrorAction Stop; return ([string](Get-DODownloadMode) -eq [string]$e.Mode) }
        }
        return $true
    } catch { return $false }
}

# Puts every saved value back. A value that could not be put back stays in the
# backup, so it can be tried again later. Returns how many are left.
function Invoke-Revert {
    Read-Backup
    if ($script:BackupDamaged) { throw 'the file with the saved old settings is damaged, so nothing was put back. It is kept in the folder with RigCare''s saved data' }
    foreach ($e in @($script:Backup.Values)) {
        if ($e.Kind -eq 'tweak') { continue }
        if (Restore-Entry $e) { $script:Backup.Remove([string]$e.Key) }
    }
    # A tweak whose values are all back is not "changed by RigCare" any more, also when another one is left
    foreach ($e in @($script:Backup.Values | Where-Object { $_.Kind -eq 'tweak' })) {
        if (-not (Test-TweakSaved ([string]$e.Key).Substring(6))) { $script:Backup.Remove([string]$e.Key) }
    }
    Update-MouseNow
    $left = @($script:Backup.Values | Where-Object { $_.Kind -ne 'tweak' }).Count
    if ($left -eq 0) {
        $script:Backup = @{}
        # Empty first: if it cannot be deleted, it does not offer the old values a second time
        [void](Write-Backup)
        try { Remove-Item -LiteralPath (Get-BackupFile) -Force -ErrorAction Stop } catch {}
    } else { [void](Write-Backup) }
    return $left
}

function Get-AppliedNames {
    $names = @($script:Backup.Values | Where-Object { $_.Kind -eq 'tweak' } | ForEach-Object { $_.Name })
    # Values saved by a tweak that did not fully apply have no name: still say they are there
    if ($names.Count -eq 0 -and $script:Backup.Count -gt 0) {
        $names = @('{0} setting(s) that were changed back to the Windows default' -f $script:Backup.Count)
    }
    return $names
}

function Show-TweakList($Pc, $Checks, $Tweaks, $Keys, [string]$Message) {
    Show-Screen 'SPEED TWEAKS' $true
    $gpuText = (@($Pc.Gpus | ForEach-Object { Get-ShortGpu $_.Name }) -join ' + ')
    $kind = if ($Pc.Laptop) { 'laptop' } else { 'desktop' }
    Say-Parts '   This PC   ' DarkGray ('{0}  |  {1}  |  {2} GB RAM  |  {3}' -f $Pc.Cpu, $gpuText, $Pc.RamGB, $kind) White
    Say ''
    Say '   PC CHECK' Cyan
    foreach ($c in $Checks) {
        if ($c.Kind -eq 'ok') { Write-Host '   OK  ' -ForegroundColor Green -NoNewline; Write-Host $c.Text -ForegroundColor Gray }
        elseif ($c.Kind -eq 'warn') { Write-Host '   !   ' -ForegroundColor Yellow -NoNewline; Write-Host $c.Text -ForegroundColor White }
        else { Write-Host '   i   ' -ForegroundColor Cyan -NoNewline; Write-Host $c.Text -ForegroundColor Gray }
        if ($c.Hint) { Write-Host ('       ' + $c.Hint) -ForegroundColor DarkGray }
    }
    Say ''
    Say-Parts '   TWEAKS' Cyan '   press a number to tick or untick' DarkGray
    for ($i = 0; $i -lt $Tweaks.Count; $i++) {
        $t = $Tweaks[$i]
        Write-Host '   [' -ForegroundColor DarkGray -NoNewline
        Write-Host $Keys[$i].ToUpper() -ForegroundColor Cyan -NoNewline
        Write-Host '] ' -ForegroundColor DarkGray -NoNewline
        if ($t.Done) { Write-Host ' ok ' -ForegroundColor Green -NoNewline }
        elseif ($t.Selected) { Write-Host '[x] ' -ForegroundColor Cyan -NoNewline }
        else { Write-Host '[ ] ' -ForegroundColor DarkGray -NoNewline }
        $nameColor = if ($t.Done) { 'DarkGray' } else { 'White' }
        Write-Host ('{0,-34}' -f $t.Name) -ForegroundColor $nameColor -NoNewline
        $note = if ($t.Done) { $t.DoneText } else { $t.Why }
        Write-Host $note -ForegroundColor DarkGray
    }
    if (@($Tweaks | Where-Object { $_.Id -eq 'power' -and -not $_.Done }).Count -gt 0) {
        Say ''
        Say '   About the power plan: High performance keeps the CPU awake, so it runs' DarkGray
        Say '   warmer and uses more power at idle. On most modern desktops, Balanced with' DarkGray
        Say '   Power mode "Best performance" (Settings > System > Power) games as well.' DarkGray
    }
    $applied = @(Get-AppliedNames)
    if ($applied.Count -gt 0) {
        Say ''
        Say ('   Applied by this tool (Revert puts them back): ' + ($applied -join ', ')) DarkCyan
    }
    if ($Message) { Say ''; Say ('   ' + $Message) Yellow }
    Say ''
}

function Invoke-SpeedTweaks {
    Show-Screen 'SPEED TWEAKS' $true
    Say '   Checking this PC...' DarkGray
    $pc = Get-PcInfo
    $checks = @(Get-PcChecks $pc)
    $tweaks = @(Get-Tweaks $pc)
    $keys = Get-ItemKeys @('a', 'd', 'g', 'n', 'r')
    Read-Backup
    $msg = ''
    $lost = Get-DamagedBackup
    if ($lost) { $msg = "The saved old settings were damaged (a power cut can do that).`n   Revert cannot put back what was changed before that. The file is kept as`n   " + $lost }
    while ($true) {
        Show-TweakList $pc $checks $tweaks $keys $msg
        $msg = ''
        $todo = @($tweaks | Where-Object { $_.Selected -and -not $_.Done })
        $opts = @()
        if ($todo.Count -gt 0) { $opts += 'A', ('Apply ' + $todo.Count + ' ticked') }
        if ($script:Backup.Count -gt 0) { $opts += 'R', 'Revert all tweaks' }
        $opts += 'N', 'Back'
        Show-Keys @opts
        Show-Keys 'G' 'GPU guide for your card' 'D' 'Save a PC report to the Desktop' '?' 'What each tweak does'
        $k = Read-Key
        if ($k -eq 'n' -or $k -eq 'esc') { return }
        if ($k -eq '?') { Show-TweakHelp $tweaks; continue }
        if ($k -eq 'g') { Show-GpuGuide $pc; continue }
        if ($k -eq 'd') {
            $path = Save-Report $pc $checks
            if ($path) { $msg = 'Report saved: ' + $path + '  (no names, passwords or files in it)' }
            else { $msg = 'The report could not be saved to the Desktop.' }
            continue
        }
        if ($k -eq 'a' -and $todo.Count -gt 0) {
            if (Confirm-Tweaks $todo) { Invoke-ApplyTweaks $todo; return }
            continue
        }
        if ($k -eq 'r' -and $script:Backup.Count -gt 0) {
            $names = @(Get-AppliedNames)
            Say ''
            Say ('   This puts back: ' + ($names -join ', ')) White
            if (Ask-YesNo 'Revert all tweaks to how they were before?') {
                $left = Invoke-Revert
                $s = Get-State; $s.LastTweaks = ''; Save-State $s
                if ($left -gt 0) { Show-Box 'ALMOST DONE' ('{0} setting(s) could not be put back: try again.' -f $left) Yellow }
                else { Show-Box 'REVERTED' 'Everything is back to how it was.' Cyan }
                Say ''
                Say '   Restart your PC to finish.' Yellow
                Wait-Back
                return
            }
            continue
        }
        $idx = [array]::IndexOf($keys, $k)
        if ($idx -ge 0 -and $idx -lt $tweaks.Count) {
            $t = $tweaks[$idx]
            if ($t.Done) { $msg = '"' + $t.Name + '" is already done on this PC.' }
            else { $t.Selected = -not $t.Selected }
        }
    }
}

# Shows exactly what will change, and asks
function Confirm-Tweaks($Todo) {
    Show-Screen 'SPEED TWEAKS' $true
    Say '   These changes will be made:' White
    Say ''
    foreach ($t in $Todo) {
        Write-Host ('   {0,-34}' -f $t.Name) -ForegroundColor White -NoNewline
        Write-Host (Get-TweakChange $t.Id) -ForegroundColor Cyan
    }
    if (@($Todo | Where-Object { $_.Id -eq 'telemetry' }).Count -gt 0) {
        Say ''
        Say '   Telemetry off means less background activity, not more FPS. Xbox' DarkGray
        Say '   achievements in PC games may stop unlocking, and Feedback Hub and Windows' DarkGray
        Say '   Insider builds may not work until you Revert it.' DarkGray
    }
    Say ''
    Say '   The old settings are saved first. If you do not notice a difference,' DarkGray
    Say '   open Speed Tweaks again and press R to revert everything.' DarkGray
    Say ''
    Show-Keys 'Y' 'Apply' 'N' 'Back'
    return ((Read-Choice @('y', 'n', 'esc')) -eq 'y')
}

# A Windows System Restore point. Returns ok, recent (Windows allows one a day) or off.
function New-RestorePoint {
    $last = { [int](@(Get-ComputerRestorePoint -ErrorAction SilentlyContinue | ForEach-Object { [int]$_.SequenceNumber }) + 0 | Measure-Object -Maximum).Maximum }
    $before = & $last
    $w = @()
    try {
        Checkpoint-Computer -Description 'RigCare before tweaks' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop -WarningAction SilentlyContinue -WarningVariable w
    } catch { return 'off' }
    if ((& $last) -gt $before) { return 'ok' }
    if (@($w).Count -gt 0) { return 'recent' }
    return 'off'
}

function Invoke-RestorePoint {
    Say '   Making a System Restore point (up to a minute)...' DarkGray
    switch (New-RestorePoint) {
        'ok' { Say-Parts '   OK  ' Green 'Restore point made: "RigCare before tweaks"' White }
        'recent' { Say '   Windows made a restore point in the last 24 hours, so it did not make another' Yellow
                   Say '   (it allows one a day). Revert in Speed Tweaks still works.' Yellow }
        default { Say '   No restore point: System Restore is off on this PC, or Windows could not make' Yellow
                  Say '   one right now. Revert in Speed Tweaks still works without it.' Yellow }
    }
}

# Applies each tweak, then reads it back to check it really changed. The old
# values are saved before anything changes, so Revert can put them back.
function Invoke-TweakList($Todo) {
    Read-Backup
    $res = [pscustomobject]@{ Good = 0; Restart = $false; Done = @() }
    foreach ($t in $Todo) {
        $change = Get-TweakChange $t.Id
        try { Invoke-Tweak $t } catch {}
        if (Test-Tweak $t.Id) {
            $res.Good++
            $res.Done += $t
            if ($t.Restart) { $res.Restart = $true }
            Say-Parts '   OK  ' Green $t.Name White
            Say ('       ' + $change) DarkGray
        } else {
            # Not listed as applied, but any value it did change is still saved for Revert
            $script:Backup.Remove("tweak|$($t.Id)")
            Say-Parts '   !!  ' Red $t.Name White '   could not be changed on this PC' DarkGray
        }
        [void](Write-Backup)
    }
    if ($res.Good -gt 0) {
        $s = Get-State
        $s.LastTweaks = (Get-Date).ToString('s')
        Save-State $s
    }
    return $res
}

function Invoke-ApplyTweaks($Todo) {
    Show-Screen 'SPEED TWEAKS' $true
    Say '   Extra safety: a System Restore point lets Windows undo these changes too,'
    Say '   even if something else goes wrong later. It takes up to a minute.'
    if (Ask-YesNo 'Make a System Restore point first?') { Invoke-RestorePoint }
    Say ''
    Say '   Applying...' White
    Say ''
    $res = Invoke-TweakList $Todo
    Show-Box ('{0} TWEAKS APPLIED' -f $res.Good) 'Revert any time: Speed Tweaks > R' Cyan
    if ($res.Restart) { Say ''; Say '   Restart your PC to finish.' Yellow }
    Show-Meaning (Get-TweakMeaning $res.Done)
    Wait-Back
}

# ---- GPU guide: driver settings for each kind of card. Nothing is changed
# here: the settings live in the vendor's own app, the guide says what to pick.

$script:TierNames = @{ gtx = 'GeForce GTX'; rtx2030 = 'GeForce RTX 20 / 30'; rtx4050 = 'GeForce RTX 40 / 50'
                       amd = 'AMD Radeon'; intel = 'Intel graphics' }

function Get-GpuTier($Pc) {
    $names = @($Pc.Gpus | ForEach-Object { [string]$_.Name })
    if ($names -match 'GeForce RTX\s*[45]0\d\d') { return 'rtx4050' }
    if ($names -match 'GeForce RTX\s*[23]0\d\d') { return 'rtx2030' }
    if ($names -match 'GeForce GTX') { return 'gtx' }
    if ($names -match 'Radeon') { return 'amd' }
    if ($names -match 'Intel|Arc') { return 'intel' }
    return ''
}

# Windows shows NVIDIA drivers as e.g. 32.0.16.2140: the last 5 digits are the version NVIDIA uses (621.40)
function Get-NvidiaVersion([string]$DriverVersion) {
    $d = $DriverVersion -replace '\D', ''
    if ($d.Length -lt 5) { return $DriverVersion }
    $x = $d.Substring($d.Length - 5)
    return ($x.Substring(0, 3) + '.' + $x.Substring(3))
}

function Find-StartShortcut([string[]]$Patterns) {
    $dirs = @("$env:ProgramData\Microsoft\Windows\Start Menu\Programs", "$($script:U.Roaming)\Microsoft\Windows\Start Menu\Programs")
    $all = @(Get-ChildItem -LiteralPath $dirs -Recurse -Filter '*.lnk' -ErrorAction SilentlyContinue)
    foreach ($p in $Patterns) {
        $hit = @($all | Where-Object { $_.BaseName -like $p })[0]
        if ($hit) { return $hit.FullName }
    }
    return $null
}

function Get-VendorApp([string]$Tier) {
    $name = ''; $pats = @()
    if ($Tier -in @('gtx', 'rtx2030', 'rtx4050')) { $name = 'NVIDIA App'; $pats = @('NVIDIA App') }
    elseif ($Tier -eq 'amd') { $name = 'AMD Software'; $pats = @('AMD Software*', 'AMD Radeon Software*') }
    elseif ($Tier -eq 'intel') { $name = 'Intel graphics app'; $pats = @('Intel*Graphics Software*', 'Intel*Arc*', 'Intel*Graphics Command*') }
    $path = Find-StartShortcut $pats
    if (-not $path) { return $null }
    return [pscustomobject]@{ Name = $name; Path = $path }
}

# Opened through Explorer, so the app runs as you and not as admin
function Open-ForUser([string]$Target) {
    try { Start-Process -FilePath (Join-Path $env:SystemRoot 'explorer.exe') -ArgumentList ('"' + $Target + '"') -ErrorAction Stop } catch {}
}

function Show-Set([string]$Name, [string]$Value) { Show-Row $Name $Value 'White' 'Gray' 32 }
function Say-Note([string]$Text) { Say ('      ' + $Text) DarkGray }

function Write-GpuTier([string]$Tier, [bool]$Mine) {
    $tag = if ($Mine) { '   (your card)' } else { '' }
    Say-Parts '   ' White $script:TierNames[$Tier] Cyan $tag Green
    Say '   Checked December 2026. Drivers change: if a setting moved, search its name.' DarkGray
    Say ''
    switch ($Tier) {
        'gtx' {
            Say '   WHERE: NVIDIA App > Graphics > Global Settings (with older drivers:'
            Say '   NVIDIA Control Panel > Manage 3D settings).'
            Say ''
            Say '   GTX 900 and GTX 10: the 580 driver series was the last with Game Ready' Yellow
            Say '   updates. Keep the newest driver NVIDIA offers for your card. GTX 16 is' Yellow
            Say '   still supported. No DLSS, Frame Generation or Smooth Motion (they need' Yellow
            Say '   RTX): use FSR or XeSS in your games instead.' Yellow
            Say ''
            Show-Set 'Power management mode' 'Normal'
            Say-Note '"Prefer maximum performance" only on a desktop with stutter: it keeps'
            Say-Note 'the card at full clocks, so more heat and power at idle.'
            Show-Set 'Low Latency Mode' 'On'
            Say-Note 'Ultra only in games without NVIDIA Reflex. Off when a game has Reflex on.'
            Show-Set 'Shader Cache Size' '10 GB'
            Say-Note 'Unlimited if your SSD has room. Less stutter in DirectX 12 games.'
            Show-Set 'Vertical sync' 'Off'
            Say-Note 'With G-SYNC: On, plus an FPS cap 3 below your refresh rate, in-game V-Sync off.'
            Show-Set 'Texture filtering - Quality' 'High performance'
            Say-Note 'A small gain on older cards. Quality if you prefer the looks.'
            Show-Set 'Threaded optimization' 'Auto'
            Show-Set 'Triple buffering' 'Off'
        }
        'rtx2030' {
            Say '   WHERE: NVIDIA App > Graphics. NVIDIA retired the old Control Panel in'
            Say '   driver 610.47 (May 2026): its settings are in the NVIDIA App now.'
            Say ''
            Show-Set 'Low Latency Mode' 'On'
            Say-Note 'Ultra in games without NVIDIA Reflex. In games with Reflex, turn Reflex on.'
            Show-Set 'Power management mode' 'Normal'
            Say-Note '"Prefer maximum performance" per game, if a desktop stutters in CPU-heavy'
            Say-Note 'games. It means more heat and power at idle.'
            Show-Set 'Shader Cache Size' '10 GB or more'
            Show-Set 'Auto Shader Compilation' 'On'
            Say-Note 'Beta. Global Settings > Shader Cache (driver 595.97 or newer). It rebuilds'
            Say-Note 'DirectX 12 shaders while the PC is idle after a driver update.'
            Show-Set 'DLSS Super Resolution' 'Preset K'
            Say-Note 'DLSS Override - Model Presets > Custom. The newer DLSS 4.5 model (Preset M'
            Say-Note 'or L) looks sharper but costs about 20% FPS or more on RTX 20 / 30.'
            Show-Set 'DLSS Ray Reconstruction' 'newest model'
            Say-Note 'DLSS 4.5 Ray Reconstruction works on every RTX card, in ray-traced games that have it.'
            Show-Set 'HAGS (GPU scheduling)' 'your choice'
            Say-Note 'Test it per game: RTX 20 / 30 have no DLSS Frame Generation that needs it.'
            Show-Set 'G-SYNC' 'On (System > Displays)'
            Say-Note 'Driver V-Sync On, in-game V-Sync Off, FPS cap 3 below your refresh rate.'
            Say ''
            Say '   Not on RTX 20 / 30: DLSS Frame Generation and Smooth Motion.' DarkGray
        }
        'rtx4050' {
            Say '   WHERE: NVIDIA App > Graphics. NVIDIA retired the old Control Panel in'
            Say '   driver 610.47 (May 2026): its settings are in the NVIDIA App now.'
            Say ''
            Show-Set 'HAGS (GPU scheduling)' 'On'
            Say-Note 'DLSS Frame Generation needs it (the HAGS tweak).'
            Show-Set 'Low Latency Mode' 'On'
            Say-Note 'In games with NVIDIA Reflex, turn Reflex on: it takes over from this.'
            Show-Set 'DLSS Super Resolution' 'Recommended'
            Say-Note 'DLSS 4.5: Preset M for Performance mode, Preset L for Ultra Performance.'
            Show-Set 'DLSS Frame Generation' 'newest model'
            Say-Note 'Pick the newest Frame Generation model in DLSS Override (RTX 40 and 50).'
            Show-Set 'DLSS Ray Reconstruction' 'newest model'
            Say-Note 'DLSS 4.5 Ray Reconstruction, in ray-traced games that have it.'
            Show-Set 'Smooth Motion' 'Off, turn on per game'
            Say-Note 'Driver frame generation for games without their own. Single-player games'
            Say-Note 'only: it adds lag, so keep it off in competitive shooters.'
            Show-Set 'Multi Frame Generation (RTX 50)' 'Dynamic, single-player'
            Say-Note 'Up to 6X, it picks the multiplier to match your screen. Best on high'
            Say-Note 'refresh rate screens in single-player games. Off in competitive shooters.'
            Show-Set 'Shader Cache Size' '10 GB or more'
            Show-Set 'Auto Shader Compilation' 'On'
            Say-Note 'Beta. Global Settings > Shader Cache (driver 595.97 or newer).'
            Show-Set 'Power management mode' 'Normal'
            Show-Set 'G-SYNC' 'On (System > Displays)'
            Say-Note 'Driver V-Sync On, in-game V-Sync Off, FPS cap 3 below your refresh rate.'
            Say ''
            Say '   In a game, Alt+R shows FPS and latency: check what each change does.' DarkGray
        }
        'amd' {
            Say '   WHERE: AMD Software: Adrenalin Edition > Gaming > Graphics. Its Reset'
            Say '   button puts every setting back if something feels worse.'
            Say ''
            Show-Set 'Radeon Anti-Lag' 'On'
            Say-Note 'Use Anti-Lag 2 in games that support it: the lowest input lag.'
            Show-Set 'Radeon Chill' 'Off'
            Show-Set 'Radeon Boost' 'Off'
            Say-Note 'It lowers the resolution during fast motion.'
            Show-Set 'Wait for Vertical Refresh' 'Off, unless app specifies'
            Show-Set 'FreeSync' 'On'
            Say-Note 'In the monitor menu and in Adrenalin (Display tab). Cap FPS 3 below your'
            Say-Note 'refresh rate in the game, with in-game V-Sync off.'
            Show-Set 'Surface Format Optimization' 'On'
            Show-Set 'Tessellation Mode' 'AMD optimized'
            Show-Set 'Texture Filtering Quality' 'Standard'
            Say-Note 'Performance for a few more FPS.'
            Show-Set 'Radeon Image Sharpening' 'On, to taste'
            Show-Set 'Radeon Super Resolution' 'Off, turn on per game'
            Say-Note 'Only for old games without FSR. FSR inside the game looks better.'
            Show-Set 'HYPR-RX' 'Off for competitive games'
            Say-Note 'It turns on several features at once (Boost, Super Resolution, Frames).'
            Show-Set 'Fluid Motion Frames (AFMF)' 'Per game'
            Say-Note 'Single-player games only: it adds lag.'
            Show-Set 'FSR 4.1' 'In games that have it'
            Say-Note 'RX 9000 (driver 26.3.1 or newer) and RX 7000 (26.6.2 or newer).'
            Say-Note 'Adrenalin can upgrade games with FSR 3.1 to it.'
            Say ''
            Say '   BIOS: turn on Smart Access Memory (Resizable BAR) and EXPO / XMP. With' DarkGray
            Say '   an AMD CPU, get chipset drivers from amd.com, not Windows Update.' DarkGray
        }
        'intel' {
            Say '   WHERE: Intel Graphics Software (Arc cards and new laptops), or Intel'
            Say '   Graphics Command Center on older laptops.'
            Say ''
            Say '   Keep the driver up to date with the Intel Driver & Support Assistant'
            Say '   app. Use XeSS or FSR in the games that have them.'
            Say '   Built-in graphics: two RAM sticks (dual channel) make a big difference.'
            Say '   Laptops with two GPUs: in the Windows graphics settings you can set a'
            Say '   game to "High performance", so it runs on the stronger GPU.'
        }
    }
    Say ''
    Say '   Windows: "Optimizations for windowed games" (Windows 11) is a tweak in Speed' DarkGray
    Say '   Tweaks. Per-game GPU choice: Settings > System > Display > Graphics.' DarkGray
}

function Show-GpuGuide($Pc) {
    $mine = Get-GpuTier $Pc
    $tier = if ($mine) { $mine } else { 'rtx4050' }
    $picks = @{ '1' = 'gtx'; '2' = 'rtx2030'; '3' = 'rtx4050'; '4' = 'amd'; '5' = 'intel' }
    while ($true) {
        Show-Screen 'GPU GUIDE' $true
        if (-not $mine) { Say '   Your graphics card was not recognized: press 1-5 to pick yours.' Yellow; Say '' }
        Write-GpuTier $tier ($tier -eq $mine)
        Say ''
        Say '   Other cards:  [1] GTX   [2] RTX 20/30   [3] RTX 40/50   [4] AMD Radeon   [5] Intel' DarkGray
        $app = Get-VendorApp $tier
        $opts = @()
        if ($app) { $opts += 'O', ('Open ' + $app.Name) }
        $opts += 'W', 'Windows graphics settings', 'Esc', 'Back'
        Show-Keys @opts
        $k = Read-Key
        if ($k -eq 'esc' -or $k -eq 'n') { return }
        if ($picks.ContainsKey($k)) { $tier = $picks[$k] }
        elseif ($k -eq 'o' -and $app) { Open-ForUser $app.Path }
        elseif ($k -eq 'w') { Open-ForUser 'ms-settings:display-advancedgraphics' }
    }
}

# ---- PC report: hardware and settings in a text file, to paste when asking
# for help on Discord or Reddit. No names, accounts, passwords or files.
function Save-Report($Pc, $Checks) {
    try {
        $L = New-Object System.Collections.Generic.List[string]
        $inv = [Globalization.CultureInfo]::InvariantCulture
        $os = Get-CimInstance Win32_OperatingSystem
        $cv = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
        $cpu = @(Get-CimInstance Win32_Processor)[0]
        $days = [int][math]::Floor(((Get-Date) - $os.LastBootUpTime).TotalDays)
        $fast = if ((Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled') -eq 1) { 'on' } else { 'off' }
        $L.Add('RigCare by Temp v' + $script:Version + ' - PC report, ' + (Get-Date).ToString('d MMM yyyy HH:mm', $inv))
        $L.Add('Hardware and settings only: no names, accounts, passwords or files.')
        $L.Add('')
        $L.Add(('Windows    {0} {1} (build {2}.{3}), restarted {4} day(s) ago, Fast Startup {5}' -f ([string]$os.Caption -replace '^Microsoft\s+', ''), $cv.DisplayVersion, $cv.CurrentBuild, $cv.UBR, $days, $fast))
        $L.Add(('CPU        {0}, {1} cores / {2} threads' -f $Pc.Cpu, $cpu.NumberOfCores, $cpu.NumberOfLogicalProcessors))
        $mem = @($Pc.Mem)
        if ($mem.Count -gt 0) {
            $type = [int]$mem[0].SMBIOSMemoryType
            $kind = if ($type -eq 26) { 'DDR4' } elseif ($type -eq 34) { 'DDR5' } elseif ($type -eq 24) { 'DDR3' } else { 'RAM' }
            $cfg = [int](($mem | Measure-Object ConfiguredClockSpeed -Minimum).Minimum)
            $rated = [int](($mem | Measure-Object Speed -Maximum).Maximum)
            $L.Add(('RAM        {0} GB {1}, {2} stick(s), running at {3} MT/s (stick rating {4} MT/s)' -f $Pc.RamGB, $kind, $mem.Count, $cfg, $rated))
        }
        foreach ($g in @($Pc.Gpus)) {
            $ver = if ($g.Name -match 'NVIDIA') { Get-NvidiaVersion ([string]$g.DriverVersion) } else { [string]$g.DriverVersion }
            $date = if ($g.DriverDate) { Get-DateText $g.DriverDate } else { 'unknown date' }
            $L.Add(('GPU        {0}, driver {1} ({2})' -f (Get-ShortGpu $g.Name), $ver, $date))
        }
        if (Initialize-Native) {
            $n = 0
            foreach ($line in @([PccNative]::Displays())) {
                $p = $line -split '\|'
                if ($p[0] -match 'Parsec|Virtual|Remote|Meta|Citrix|Mirage|Indirect') { continue }
                $n++
                $L.Add(('Display {0}  {1} at {2} Hz (best at this size: {3} Hz)' -f $n, $p[1], $p[2], $p[3]))
            }
        }
        foreach ($d in Get-Drives) {
            $L.Add(('Drive {0}   {1} free of {2}' -f $d.DeviceID, (Format-Size ([double]$d.FreeSpace)), (Format-Size ([double]$d.Size))))
        }
        $L.Add(('Power plan {0}' -f (Get-ActivePlanName)))
        $applied = @(Get-AppliedNames)
        $L.Add(('Tweaks     ' + $(if ($applied.Count -gt 0) { 'applied by RigCare: ' + ($applied -join ', ') } else { 'none applied by RigCare' })))
        $L.Add('')
        $L.Add('PC check')
        foreach ($c in $Checks) {
            $mark = if ($c.Kind -eq 'ok') { 'OK ' } elseif ($c.Kind -eq 'warn') { '!  ' } else { 'i  ' }
            $L.Add('  ' + $mark + $c.Text)
            if ($c.Hint) { $L.Add('       ' + $c.Hint) }
        }
        $path = Join-Path $script:U.Desktop 'RigCare-Report.txt'
        [IO.File]::WriteAllText($path, (($L -join "`r`n") + "`r`n"))
        return $path
    } catch { return $null }
}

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

# ------------------------------------------------------------- [5] bloatware --

# Package name, the name people know it by, ticked by default (1) or your call (0).
# Never listed: Store, Xbox apps (games need them), Photos, Paint, Notepad,
# Calculator, Media Player, Snipping Tool, Terminal, codecs, Windows Security.
# Not ticked by default: apps some people use, and four Microsoft took out of its Store
# (Paint 3D, 3D Viewer, 3D Builder, Maps), because those may not come back.
$script:BloatList = @(
    @('Microsoft.BingNews', 'Microsoft News', 1), @('Microsoft.BingWeather', 'Weather', 1),
    @('Microsoft.Getstarted', 'Tips', 1), @('Microsoft.MicrosoftSolitaireCollection', 'Solitaire Collection', 1),
    @('Microsoft.People', 'People', 1), @('Microsoft.WindowsFeedbackHub', 'Feedback Hub', 1),
    @('Microsoft.WindowsMaps', 'Maps', 0), @('Microsoft.ZuneVideo', 'Movies & TV', 1),
    @('Microsoft.MicrosoftOfficeHub', 'Microsoft 365 (Office) hub', 1), @('Microsoft.PowerAutomateDesktop', 'Power Automate', 1),
    @('Microsoft.549981C3F5F10', 'Cortana', 1), @('Clipchamp.Clipchamp', 'Clipchamp', 1),
    @('Microsoft.Windows.DevHome', 'Dev Home', 1), @('microsoft.windowscommunicationsapps', 'Mail and Calendar (old)', 1),
    @('Microsoft.SkypeApp', 'Skype', 1), @('MicrosoftTeams', 'Teams (personal)', 1),
    @('Microsoft.MixedReality.Portal', 'Mixed Reality Portal', 1), @('Microsoft.3DBuilder', '3D Builder', 0),
    @('Microsoft.Microsoft3DViewer', '3D Viewer', 0), @('Microsoft.Print3D', 'Print 3D', 1),
    @('Microsoft.MSPaint', 'Paint 3D', 0), @('Microsoft.OneConnect', 'Mobile Plans', 1),
    @('Microsoft.Wallet', 'Microsoft Pay', 1), @('Microsoft.Messaging', 'Messaging', 1),
    @('MicrosoftCorporationII.MicrosoftFamily', 'Microsoft Family', 1),
    # Store apps are named Publisher.AppName: these match the app name right after
    # the publisher, so an unrelated app with the same word in it is never picked up.
    @('king.com.CandyCrush*', 'Candy Crush', 1), @('king.com.BubbleWitch*', 'Bubble Witch', 1), @('*.MarchofEmpires', 'March of Empires', 1),
    @('*.RoyalRevolt*', 'Royal Revolt', 1), @('*.HiddenCity*', 'Hidden City', 1), @('*.FarmVille*', 'FarmVille', 1),
    @('*.CaesarsSlots*', 'Caesars Slots', 1),
    @('Microsoft.BingSearch', 'Microsoft Bing', 0), @('Microsoft.GetHelp', 'Get Help', 0),
    @('Microsoft.Todos', 'Microsoft To Do', 0), @('Microsoft.OutlookForWindows', 'Outlook (new)', 0),
    @('MSTeams', 'Teams (work or school)', 0), @('Microsoft.YourPhone', 'Phone Link', 0),
    @('MicrosoftCorporationII.QuickAssist', 'Quick Assist', 0), @('Microsoft.Copilot', 'Copilot', 0),
    @('Disney.*', 'Disney+', 0), @('*.Netflix', 'Netflix', 0), @('AmazonVideo.PrimeVideo', 'Prime Video', 0),
    @('*.TikTok', 'TikTok', 0), @('Facebook.Facebook', 'Facebook', 0), @('Facebook.Instagram*', 'Instagram', 0),
    @('*.Twitter', 'Twitter / X', 0), @('7EE7776C.LinkedInforWindows', 'LinkedIn', 0),
    @('*.Duolingo*', 'Duolingo', 0), @('*.PicsArt*', 'Picsart', 0), @('HULULLC.*', 'Hulu', 0))

function Get-UserApps {
    try {
        if ($script:U.Other) { return @(Get-AppxPackage -User $script:U.Sid -ErrorAction Stop) }
        return @(Get-AppxPackage -ErrorAction Stop)
    } catch { return @() }
}

function Get-BloatApps($Installed) {
    $all = @($Installed | Where-Object { -not $_.IsFramework -and -not $_.NonRemovable })
    foreach ($b in $script:BloatList) {
        $pk = @($all | Where-Object { $_.Name -like $b[0] })
        if ($pk.Count -gt 0) {
            [pscustomobject]@{ Name = $b[1]; Packages = $pk; Selected = [bool]$b[2]; Junk = [bool]$b[2] }
        }
    }
}

# ---- the list of removed apps, so they can be put back
function Get-RemovedFile { Join-Path (Split-Path -Parent $script:StateFile) 'removed-apps.json' }

# An error when it is there but cannot be read: an empty list would lose the others
function Read-Removed {
    $f = Get-RemovedFile
    if (-not (Test-SmallFile $f)) { return @() }
    try { $text = Read-SmallFile $f } catch { throw 'the list of removed apps could not be read. Try again in a moment' }
    $list = @()
    try { $list = @($text | ConvertFrom-Json | ForEach-Object { $_ }) } catch {}
    return @($list | Where-Object { $_.Pkg })
}

function Write-Removed($List) {
    $f = Get-RemovedFile
    if (@($List).Count -eq 0) { if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f -Force -ErrorAction Stop }; return }
    Write-SmallFile $f (ConvertTo-Json -InputObject @($List | Select-Object Name, Pkg, Family))
}

function Show-BloatHelp {
    Show-Help 'REMOVE BLOATWARE' @('It uninstalls apps that came with Windows or the PC, for your account.',
                                   'Windows itself and the Microsoft Store are never removed.') @(
        @('Ticked', 'Trial games, ads and old apps nobody needs, like Candy Crush, Tips,',
          'Mixed Reality Portal, Skype or Teams (personal).'),
        @('Not ticked', 'Apps some people do use, like Phone Link, Copilot, Outlook, Netflix',
          'or Teams for work or school. Tick one only if you never open it.'),
        @('What you notice', 'A cleaner Start menu and fewer apps updating in the background. It frees',
          'a little space. It does not raise FPS.'),
        @('Undo', 'Remove Bloatware > R puts them back while Windows still has a copy. If it',
          'does not, get the app from the Microsoft Store. A few old ones are no',
          'longer there: Paint 3D, 3D Viewer, 3D Builder and Maps.'))
}

function Show-Bloatware {
    Show-Screen 'REMOVE BLOATWARE' $true
    Say '   Looking for preinstalled apps...' DarkGray
    $installed = @(Get-UserApps)
    $apps = @(Get-BloatApps $installed)
    # Apps put back from the Store since they were removed are taken off the "removed" list
    $names = @($installed | ForEach-Object { $_.Name })
    $before = @(Read-Removed)
    $after = @($before | Where-Object { $names -notcontains $_.Pkg })
    if ($installed.Count -gt 0 -and $after.Count -ne $before.Count) { Write-Removed $after }
    $keys = Get-ItemKeys @('n', 'r')
    $per = [math]::Min($keys.Count, 24)
    $page = 0
    while ($true) {
        $removed = @(Read-Removed)
        $removedNames = @($removed | ForEach-Object { $_.Name } | Select-Object -Unique)
        Show-Screen 'REMOVE BLOATWARE' $true
        $start = 0; $end = -1
        if ($apps.Count -eq 0) {
            Say '   No bloatware found. This PC is clean.' Green
        } else {
            Say '   Preinstalled apps found on this PC. Ticked = pure junk, the rest is your call.'
            Say '   Nothing is removed until you press Enter and say Yes.' DarkGray
            Say ''
            $start = Get-PageStart $apps.Count $per ([ref]$page)
            $end = [math]::Min($apps.Count, $start + $per) - 1
            for ($i = $start; $i -le $end; $i++) {
                $a = $apps[$i]
                Write-Host '   [' -ForegroundColor DarkGray -NoNewline
                Write-Host $keys[$i - $start].ToUpper() -ForegroundColor Cyan -NoNewline
                Write-Host '] ' -ForegroundColor DarkGray -NoNewline
                if ($a.Selected) { Write-Host '[x] ' -ForegroundColor Cyan -NoNewline } else { Write-Host '[ ] ' -ForegroundColor DarkGray -NoNewline }
                Write-Host ('{0,-30}' -f $a.Name) -ForegroundColor White -NoNewline
                $note = if ($a.Junk) { 'preinstalled, nobody needs it' } else { 'remove only if you never use it' }
                Write-Host $note -ForegroundColor DarkGray
            }
            Show-PageLine $apps.Count $per $page 'apps'
            Say ''
            Say '   Press a number or letter to tick or untick.' DarkGray
        }
        if ($removedNames.Count -gt 0) {
            Say ''
            Say ('   Removed by this tool: ' + ($removedNames -join ', ')) DarkCyan
        }
        $sel = @($apps | Where-Object { $_.Selected })
        Say ''
        $opts = @()
        if ($sel.Count -gt 0) { $opts += 'Enter', ('Remove ' + $sel.Count + ' app(s)') }
        if ($removedNames.Count -gt 0) { $opts += 'R', 'Restore removed apps' }
        $opts += '?', 'What is safe to remove?', 'Esc', 'Back'
        Show-Keys @opts
        $k = Read-Key
        if ($k -eq 'esc' -or $k -eq 'n') { return }
        if ($k -eq '?') { Show-BloatHelp; continue }
        if ($k -eq 'enter' -and $sel.Count -gt 0) {
            Say ''
            Say ('   Will remove: ' + (($sel | ForEach-Object { $_.Name }) -join ', ')) White
            if (-not (Ask-YesNo ('Remove these {0} app(s)?' -f $sel.Count))) { continue }
            Remove-BloatApps $sel
            return
        }
        if ($k -eq 'r' -and $removedNames.Count -gt 0) {
            Say ''
            Say ('   Will put back: ' + ($removedNames -join ', ')) White
            if (-not (Ask-YesNo 'Restore these apps?')) { continue }
            Restore-BloatApps $removed
            return
        }
        if ($k -eq 'left') { $page--; continue }
        if ($k -eq 'right') { $page++; continue }
        $idx = [array]::IndexOf($keys, $k)
        if ($idx -ge 0 -and $idx -lt $per -and ($start + $idx) -le $end) { $apps[$start + $idx].Selected = -not $apps[$start + $idx].Selected }
    }
}

function Remove-BloatApps($Sel) {
    Show-Screen 'REMOVE BLOATWARE' $true
    $done = Invoke-BloatRemove $Sel
    Clear-ProgressLine
    foreach ($a in $Sel) {
        if ($a.Ok) { Say-Parts '   OK  ' Green $a.Name White }
        else { Say-Parts '   !!  ' Red $a.Name White '   Windows would not remove it' DarkGray }
    }
    Show-Box ('{0} APPS REMOVED' -f $done) 'Changed your mind? Remove Bloatware > R' Cyan
    if ($done -gt 0) {
        Show-Meaning @('A cleaner Start menu and fewer apps updating in the background.',
                       'It frees a little space. It does not raise FPS.')
    }
    Wait-Back
}

# Removes the picked apps for this account and notes each one, so it can be put
# back. Each app gets .Ok; returns how many are gone.
function Invoke-BloatRemove($Sel) {
    # What came back since (from the Store, or with a Windows update) goes off the list
    $have = @(Get-UserApps | ForEach-Object { $_.Name })
    $removed = @(Read-Removed | Where-Object { $have -notcontains $_.Pkg })
    $done = 0; $i = 0
    foreach ($a in @($Sel)) {
        if (Test-JobStop) { break }
        $i++
        Show-Progress $i @($Sel).Count ('Removing: ' + $a.Name)
        $ok = $true
        foreach ($p in $a.Packages) {
            # On the list first, so it can always be put back. Not on the list: not removed.
            $new = [pscustomobject]@{ Name = $a.Name; Pkg = $p.Name; Family = $p.PackageFamilyName }
            $was = @($removed | Where-Object { $_.Pkg -ne $new.Pkg })
            Write-Removed (@($was) + @($new))
            try {
                if ($script:U.Other) { Remove-AppxPackage -Package $p.PackageFullName -User $script:U.Sid -ErrorAction Stop }
                else { Remove-AppxPackage -Package $p.PackageFullName -ErrorAction Stop }
                $removed = @($was) + @($new)
            } catch { $ok = $false; Write-Removed $removed }
        }
        if ($ok) { $done++ }
        $a | Add-Member -NotePropertyName Ok -NotePropertyValue $ok -Force
    }
    return $done
}

# A bundle (several packages in one) lists its app package for each kind of
# CPU. The app package Windows installed sits next to the bundle folder, named
# Name_Version_Arch__PublisherId: that folder holds the AppxManifest.xml.
function Resolve-BundleManifest([string]$BundleManifest) {
    try {
        [xml]$x = [IO.File]::ReadAllText($BundleManifest)
        $bundleDir = Split-Path -Parent (Split-Path -Parent $BundleManifest)   # ...\Name_Ver_neutral_~_Id
        $root = Split-Path -Parent $bundleDir
        $pubId = ((Split-Path -Leaf $bundleDir) -split '_')[-1]
        $name = [string]$x.Bundle.Identity.Name
        $arch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
        $arch = switch ($arch) { 'AMD64' { 'x64' } 'ARM64' { 'arm64' } default { 'x86' } }
        $pkgs = @($x.Bundle.Packages.Package | Where-Object { $_.Type -eq 'application' } |
                  Sort-Object @{ Expression = { if ($_.Architecture -eq $arch) { 0 } elseif ($_.Architecture -eq 'neutral') { 1 } else { 2 } } })
        foreach ($p in $pkgs) {
            $m = Join-Path $root ('{0}_{1}_{2}__{3}\AppxManifest.xml' -f $name, $p.Version, $p.Architecture, $pubId)
            if (Test-Path -LiteralPath $m -PathType Leaf) { return $m }
        }
    } catch {}
    return $null
}

# Windows' own copy of an app can be given as the manifest file, its folder or
# a bundle manifest: returns the AppxManifest.xml to register, if it exists.
function Resolve-Manifest([string]$Location) {
    if (-not $Location) { return $null }
    $loc = [Environment]::ExpandEnvironmentVariables($Location)
    if (Test-Path -LiteralPath $loc -PathType Leaf) {
        $leaf = Split-Path -Leaf $loc
        if ($leaf -eq 'AppxManifest.xml') { return $loc }
        if ($leaf -eq 'AppxBundleManifest.xml') { return (Resolve-BundleManifest $loc) }
        $loc = Split-Path -Parent $loc
    }
    if (Test-Path -LiteralPath $loc -PathType Container) {
        $m = Join-Path $loc 'AppxManifest.xml'
        if (Test-Path -LiteralPath $m -PathType Leaf) { return $m }
        $b = Join-Path $loc 'AppxMetadata\AppxBundleManifest.xml'
        if (Test-Path -LiteralPath $b -PathType Leaf) { return (Resolve-BundleManifest $b) }
    }
    return $null
}

# Puts removed apps back from the copy Windows keeps, or sends you to the Store
function Restore-BloatApps($Removed) {
    Show-Screen 'REMOVE BLOATWARE' $true
    $left = @(Invoke-BloatRestore $Removed)
    Clear-ProgressLine
    $back = @($Removed | Where-Object { $_.Ok } | ForEach-Object { $_.Name } | Select-Object -Unique)
    $store = @($left | ForEach-Object { $_.Name } | Select-Object -Unique)
    foreach ($n in $back) { Say-Parts '   OK  ' Green $n White }
    foreach ($n in $store) { Say-Parts '   >>  ' Yellow $n White '   get it from the Microsoft Store' DarkGray }
    $sub = if ($back.Count -gt 0) { 'They are back in the Start menu.' } else { 'See below for the others.' }
    Show-Box ('{0} APPS RESTORED' -f $back.Count) $sub Cyan
    if ($store.Count -gt 0) {
        Say ''
        if ($script:U.Other) {
            Say '   This window runs as the admin account, and Windows only puts an app back' DarkGray
            Say '   for the account that asks. Sign in to this PC as the person who uses it,' DarkGray
            Say '   open the Microsoft Store, search for the ones marked >> and click Get.' DarkGray
        } else {
            Say '   Windows no longer had a copy of the ones marked >>. Search for them in' DarkGray
            Say '   the Microsoft Store app and click Get. If one is not there, Microsoft' DarkGray
            Say '   does not offer it any more.' DarkGray
        }
        Say '   Once installed from the Store, they leave this list by themselves.' DarkGray
        if (Ask-YesNo 'Forget them here instead (the list of removed apps is cleared)?') { Write-Removed @() }
    }
    Wait-Back
}

# Puts removed apps back from the copy Windows keeps. Each app gets .Ok;
# returns the ones Windows has no copy of any more.
# $Keep: the others on the list, which stay on it.
function Invoke-BloatRestore($Removed, $Keep = @()) {
    $installed = @(Get-UserApps | ForEach-Object { $_.Name })
    $left = @(); $i = 0
    if (-not $script:U.Other) {
        $prov = @()
        try { $prov = @(Get-AppxProvisionedPackage -Online -ErrorAction Stop) } catch {}
    }
    foreach ($r in $Removed) {
        $i++
        Show-Progress $i @($Removed).Count ('Restoring: ' + $r.Name)
        $ok = $installed -contains $r.Pkg
        # Windows puts an app back only for the account that asks. When this window
        # runs as a separate admin account, that would be the wrong account.
        if (-not $ok -and -not $script:U.Other) {
            $manifests = @()
            try { $manifests += @(Get-AppxPackage -AllUsers -Name $r.Pkg -ErrorAction Stop | ForEach-Object { Resolve-Manifest ([string]$_.InstallLocation) }) } catch {}
            $manifests += @($prov | Where-Object { $_.DisplayName -eq $r.Pkg } | ForEach-Object { Resolve-Manifest ([string]$_.InstallLocation) })
            foreach ($m in @($manifests | Where-Object { $_ } | Select-Object -Unique)) {
                try { Add-AppxPackage -Register $m -DisableDevelopmentMode -ErrorAction Stop; $ok = $true; break } catch {}
            }
        }
        $r | Add-Member -NotePropertyName Ok -NotePropertyValue $ok -Force
        if (-not $ok) { $left += $r }
    }
    # Only the apps that are back come off the list: the rest can still be restored later
    Write-Removed (@($Keep) + @($left))
    return $left
}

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

# ------------------------------------------------------------ [6] game check --

function Show-GameCheck {
    while ($true) {
        Show-Screen 'GAME CHECK'
        Say '   Quick checks for when games run badly. They only look: nothing is'
        Say '   changed unless you ask for it.'
        Say ''
        Say-Parts '   [' DarkGray '1' Cyan ']  ' DarkGray 'What is slowing me down   ' White 'apps using the CPU, RAM and graphics card now' DarkGray
        Say-Parts '   [' DarkGray '2' Cyan ']  ' DarkGray 'Internet check            ' White 'ping, lag spikes, lost packets, Wi-Fi or cable' DarkGray
        Say-Parts '   [' DarkGray '3' Cyan ']  ' DarkGray 'Game files check          ' White 'Visual C++ and DirectX files that games need' DarkGray
        Say-Parts '   [' DarkGray '4' Cyan ']  ' DarkGray 'DNS                       ' White 'flush it, or pick Cloudflare, Google or Quad9' DarkGray
        Say-Parts '   [' DarkGray '0' Cyan ']  ' DarkGray 'Back' White
        Say ''
        Say '   Press a number' DarkGray
        $k = Read-Choice @('1', '2', '3', '4', '0', 'n', 'esc')
        try {
            if ($k -eq '1') { Show-SlowApps }
            elseif ($k -eq '2') { Show-NetCheck }
            elseif ($k -eq '3') { Show-GameFiles }
            elseif ($k -eq '4') { Show-Dns }
            else { return }
        } catch {
            Say ''
            Say ('   Something went wrong: ' + $_.Exception.Message) Red
            Wait-Back 'Press any key to go back'
        }
    }
}

# ---- what is slowing me down: CPU, RAM and graphics card use per app

# GPU use per process id: the busiest engine of each process, like Task Manager.
# Also returns the busiest engine of the whole card as 'total'.
function Get-GpuUse {
    $byPid = @{}; $byEngine = @{}
    try {
        foreach ($e in @(Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine -Property Name, UtilizationPercentage -ErrorAction Stop)) {
            $m = [regex]::Match([string]$e.Name, '^pid_(\d+)_(luid_\w+?_phys_\d+_eng_\d+)')
            if (-not $m.Success) { continue }
            $id = [int]$m.Groups[1].Value
            $v = [double]$e.UtilizationPercentage
            if (-not $byPid.ContainsKey($id) -or $v -gt $byPid[$id]) { $byPid[$id] = $v }
            $eng = $m.Groups[2].Value
            if ($byEngine.ContainsKey($eng)) { $byEngine[$eng] += $v } else { $byEngine[$eng] = $v }
        }
    } catch { return $null }
    $total = 0.0
    foreach ($v in $byEngine.Values) { if ($v -gt $total) { $total = $v } }
    return [pscustomobject]@{ ByPid = $byPid; Total = [math]::Min(100.0, $total) }
}

# Private memory per process id (what Task Manager shows as Memory)
function Get-PrivateRam {
    $r = @{}
    try {
        foreach ($x in @(Get-CimInstance Win32_PerfRawData_PerfProc_Process -Property Name, IDProcess, WorkingSetPrivate -ErrorAction Stop)) {
            if ($x.Name -eq '_Total' -or [int]$x.IDProcess -eq 0) { continue }
            $r[[int]$x.IDProcess] = [double]$x.WorkingSetPrivate
        }
    } catch {}
    return $r
}

# Windows parts, this window and anti-cheat are never offered for closing
function Test-Closable($Group, $Protect) {
    if ($script:NeverClose -contains $Group.Name) { return $false }
    $mine = @($Group.Procs | Where-Object { $_.SessionId -eq $script:U.Session })
    if ($mine.Count -eq 0) { return $false }
    if (@($Group.Procs | Where-Object { $Protect -contains $_.Id }).Count -gt 0) { return $false }
    $path = ''
    foreach ($p in $mine) { if ($p.Path) { $path = [string]$p.Path; break } }
    if (-not $path) { return $false }
    $win = $env:SystemRoot.TrimEnd('\') + '\'
    return -not $path.StartsWith($win, [StringComparison]::OrdinalIgnoreCase)
}

function Get-SlowApps {
    $cores = [Environment]::ProcessorCount
    $t0 = Get-Date
    $cpu0 = @{}
    foreach ($p in @(Get-Process)) { $c = $p.TotalProcessorTime; if ($null -ne $c) { $cpu0[$p.Id] = $c.TotalMilliseconds } }
    [void](Get-GpuUse)                    # the first reading only warms the counters up
    $ram = Get-PrivateRam
    $left = 1500 - ((Get-Date) - $t0).TotalMilliseconds
    if ($left -gt 0) { Start-Sleep -Milliseconds ([int]$left) }
    $gpu = Get-GpuUse
    $procs = @(Get-Process)
    $ms = ((Get-Date) - $t0).TotalMilliseconds

    $groups = @{}
    $cpuAll = 0.0
    foreach ($p in $procs) {
        if ($p.Id -eq 0 -or $p.Id -eq $PID) { continue }
        $c = 0.0
        $now = $p.TotalProcessorTime
        if ($null -ne $now -and $cpu0.ContainsKey($p.Id)) { $c = [math]::Max(0.0, ($now.TotalMilliseconds - $cpu0[$p.Id]) / $ms / $cores * 100) }
        $cpuAll += $c
        $g = 0.0
        if ($gpu -and $gpu.ByPid.ContainsKey($p.Id)) { $g = $gpu.ByPid[$p.Id] }
        $r = if ($ram.ContainsKey($p.Id)) { $ram[$p.Id] } else { [double]$p.WorkingSet64 }
        $n = $p.ProcessName
        if (-not $groups.ContainsKey($n)) { $groups[$n] = [pscustomobject]@{ Name = $n; Procs = @(); Cpu = 0.0; Ram = 0.0; Gpu = 0.0; Display = $n; Closable = $false; Score = 0.0 } }
        $x = $groups[$n]
        $x.Procs += $p; $x.Cpu += $c; $x.Ram += $r; $x.Gpu += $g
    }
    $os = $null
    try { $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop } catch {}
    $total = 16GB; $used = 0.0
    if ($os) { $total = [double]$os.TotalVisibleMemorySize * 1KB; $used = $total - [double]$os.FreePhysicalMemory * 1KB }
    foreach ($x in $groups.Values) {
        $x.Cpu = [math]::Min(100.0, $x.Cpu); $x.Gpu = [math]::Min(100.0, $x.Gpu)
        $x.Score = $x.Cpu + $x.Gpu + ($x.Ram / $total * 100)
    }
    $top = @($groups.Values | Sort-Object Score -Descending | Select-Object -First 8)
    $protect = Get-ProtectedIds
    foreach ($x in $top) {
        foreach ($p in $x.Procs) { $d = [string]$p.Description; if ($d.Trim()) { $x.Display = $d.Trim(); break } }
        if ($x.Display.Length -gt 30) { $x.Display = $x.Display.Substring(0, 30) }
        $x.Closable = Test-Closable $x $protect
    }
    $gpuTotal = $null
    if ($gpu) { $gpuTotal = $gpu.Total }
    [pscustomobject]@{ Top = $top; Cpu = [math]::Min(100.0, $cpuAll); RamUsed = $used; RamTotal = $total; Gpu = $gpuTotal }
}

function Show-SlowHelp {
    Show-Help 'WHAT IS SLOWING ME DOWN' @('It measures for 2 seconds what each app uses right now.') @(
        @('CPU', 'How busy the processor is. Near 100 % causes stutters and low FPS,',
          'mostly in games with many players or units.'),
        @('RAM', 'Memory in use. When RAM is almost full, Windows moves data to the',
          'drive, which causes stutters. Browsers with many tabs use a lot.'),
        @('GPU', 'How busy the graphics card is. Your game using most of it is normal.',
          'Another app using it takes FPS away from the game.'),
        @('Closing an app', 'Press its number. It asks first, then asks the app to close, like',
          'clicking its X, so it can still ask you to save. Only if it stays open',
          'does it ask to force it. Windows parts, anti-cheat and this window are',
          'never closed. To stop an app from starting with Windows, use Startup Apps.'))
}

function Close-SlowApp($App) {
    Show-Screen 'CLOSE AN APP' $true
    Say ('   ' + $App.Display) Cyan
    Say ''
    Say '   Closing an app can lose work you have not saved, stop downloads and' Yellow
    Say '   updates, and end calls or matches. Save your work first.' Yellow
    if (-not (Ask-YesNo ('Close ' + $App.Display + ' now?'))) { return }
    $protect = Get-ProtectedIds
    $name = $App.Name
    $get = { @(Get-Process -Name $name -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $script:U.Session -and $protect -notcontains $_.Id }) }
    Say ''
    Say '   Asking it to close...' DarkGray
    $until = (Get-Date).AddSeconds(6)
    while ((Get-Date) -lt $until) {
        $left = & $get
        if ($left.Count -eq 0) { break }
        foreach ($p in $left) { if ($p.MainWindowHandle -ne [IntPtr]::Zero) { try { [void]$p.CloseMainWindow() } catch {} } }
        Start-Sleep -Milliseconds 700
    }
    $left = & $get
    if ($left.Count -gt 0) {
        Say '   It is still running (often in the tray next to the clock).' Yellow
        if (Ask-YesNo 'Force it to close? Anything unsaved in it is lost.') {
            [void](Stop-AppProcs $get)
        }
    }
    Say ''
    if (@(& $get).Count -eq 0) { Say-Parts '   OK  ' Green ($App.Display + ' is closed.') White }
    else { Say ('   ' + $App.Display + ' is still open.') Yellow }
    Wait-Back 'Press any key to go back'
}

function Show-SlowApps {
    while ($true) {
        Show-Screen 'WHAT IS SLOWING ME DOWN' $true
        Say '   Measuring for 2 seconds...' DarkGray
        $m = Get-SlowApps
        Show-Screen 'WHAT IS SLOWING ME DOWN' $true
        $ramPct = 0
        if ($m.RamTotal -gt 0) { $ramPct = [int]($m.RamUsed / $m.RamTotal * 100) }
        $gpuText = if ($null -eq $m.Gpu) { 'unknown' } else { '{0} %' -f [int]$m.Gpu }
        Say-Parts '   Whole PC   ' DarkGray ('CPU {0} %     RAM {1} of {2} ({3} %)     GPU {4}' -f [int]$m.Cpu, (Format-Size $m.RamUsed), (Format-Size $m.RamTotal), $ramPct, $gpuText) White
        Say ''
        Say ('   {0,-3}{1,-31}{2,6}{3,10}{4,7}' -f '', 'App', 'CPU', 'RAM', 'GPU') DarkGray
        $keys = @(); $byKey = @{}; $n = 0
        foreach ($x in $m.Top) {
            $key = ''
            if ($x.Closable) { $n++; $key = [string]$n; $keys += $key; $byKey[$key] = $x }
            $label = $x.Display
            if (-not $x.Closable) { $label = $label + ' *' }
            $col = if ($x.Closable) { 'White' } else { 'Gray' }
            Write-Host ('   {0,-3}' -f $key) -ForegroundColor Cyan -NoNewline
            Write-Host ('{0,-31}' -f $label) -ForegroundColor $col -NoNewline
            Write-Host ('{0,4} %{1,10}{2,5} %' -f [int]$x.Cpu, (Format-Size $x.Ram), [int]$x.Gpu) -ForegroundColor $col
        }
        Say '   * not closed here: part of Windows, protected (like games with anti-cheat) or this window' DarkGray
        Say ''
        $v = @()
        if ($m.Cpu -ge 85) { $v += 'The CPU is almost fully busy. Close apps at the top of the list that you do not need.' }
        if ($ramPct -ge 85) { $v += 'RAM is almost full, which causes stutters. Close apps you do not need, like browsers.' }
        if ($null -ne $m.Gpu -and $m.Gpu -ge 90) { $v += 'The graphics card is fully busy. If that is your game, it is normal: for more FPS,'
                                                   $v += 'lower the graphics settings or turn on DLSS / FSR in the game.' }
        if ($v.Count -eq 0) {
            Say '   Nothing is using a lot right now. If games still stutter, try the Internet' Green
            Say '   check (online games) and the PC check in Speed Tweaks.' Green
        } else { foreach ($l in $v) { Say ('   ' + $l) Yellow } }
        Say ''
        $opts = @()
        if ($n -eq 1) { $opts += '1', 'Close that app' }
        elseif ($n -gt 1) { $opts += ('1-' + $n), 'Close that app' }
        $opts += 'R', 'Measure again', '?', 'What do these mean?', 'N', 'Back'
        Show-Keys @opts
        $k = Read-Choice (@($keys) + @('r', '?', 'n', 'esc'))
        if ($k -eq 'r') { continue }
        if ($k -eq '?') { Show-SlowHelp; continue }
        if ($byKey.ContainsKey($k)) { Close-SlowApp $byKey[$k]; continue }
        return
    }
}

# ---- internet check: Wi-Fi or cable, ping, jitter and lost packets

function Get-NetLink {
    $r = [pscustomobject]@{ Kind = 'unknown'; Name = ''; Mbps = 0.0; Gateway = ''; Signal = $null; Band = ''; Adapter = ''; V6 = $false
                            IfIndex = 0; Guid = '' }
    try {
        $up = @{}
        foreach ($a in @(Get-NetAdapter -ErrorAction Stop | Where-Object { $_.Status -eq 'Up' })) { $up[[int]$a.ifIndex] = $a }
        $route = @(Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | Where-Object { $up.ContainsKey([int]$_.ifIndex) } |
                   Sort-Object { [int]$_.RouteMetric + [int]$_.InterfaceMetric })[0]
        if (-not $route) {
            # No IPv4 internet route: some networks use only IPv6
            $route = @(Get-NetRoute -DestinationPrefix '::/0' -ErrorAction SilentlyContinue | Where-Object { $up.ContainsKey([int]$_.ifIndex) } |
                       Sort-Object { [int]$_.RouteMetric + [int]$_.InterfaceMetric })[0]
            if (-not $route) { return $r }
            $r.V6 = $true
        }
        $a = $up[[int]$route.ifIndex]
        $r.Adapter = [string]$a.Name
        $r.IfIndex = [int]$a.ifIndex
        $r.Guid = [string]$a.InterfaceGuid
        $r.Name = [string]$a.InterfaceDescription
        $r.Mbps = [double]$a.ReceiveLinkSpeed / 1e6
        if (-not $r.V6 -and $route.NextHop -and $route.NextHop -ne '0.0.0.0') { $r.Gateway = [string]$route.NextHop }
        $media = [string]$a.PhysicalMediaType
        if ($media -match '802\.11') { $r.Kind = 'wifi' } elseif ($media -match '802\.3') { $r.Kind = 'cable' } else { $r.Kind = 'other' }
    } catch {}
    if ($r.Kind -eq 'wifi') {
        $w = Read-WifiText ((& netsh.exe wlan show interfaces 2>$null) -join "`n")
        $r.Signal = $w.Signal; $r.Band = $w.Band
    }
    return $r
}

# The labels netsh prints are in the language of Windows, so this reads the values
function Read-WifiText([string]$Text) {
    $r = [pscustomobject]@{ Signal = $null; Band = '' }
    $m = [regex]::Match($Text, ':\s*(\d{1,3})\s*%')
    if ($m.Success) { $r.Signal = [int]$m.Groups[1].Value }
    $m = [regex]::Match($Text, ':\s*(2[.,]4|5|6)\s*GHz', 'IgnoreCase')
    if ($m.Success) { $r.Band = $m.Groups[1].Value -replace ',', '.' }
    return $r
}

# Test servers that stand in these cities and nowhere else. 1.1.1.1 and 8.8.8.8 are no good for
# this: they answer from the city closest to you, so the ping looks great even when the servers
# of your games are far away. The first city that answers is the one the verdict is about.
$script:NetPlaces = @(
    [pscustomobject]@{ City = 'Frankfurt'; Server = 'fra-de-ping.vultr.com'; Spare = $false }
    [pscustomobject]@{ City = 'Amsterdam'; Server = 'ams-nl-ping.vultr.com'; Spare = $false }
    [pscustomobject]@{ City = 'Paris'; Server = 'par-fr-ping.vultr.com'; Spare = $false }
    [pscustomobject]@{ City = 'London'; Server = 'lon-gb-ping.vultr.com'; Spare = $false }
    [pscustomobject]@{ City = 'Madrid'; Server = 'mad-es-ping.vultr.com'; Spare = $false }
    # Other companies, for when none of the ones above answers
    [pscustomobject]@{ City = 'Nuremberg'; Server = 'nbg1-speed.hetzner.com'; Spare = $true }
    [pscustomobject]@{ City = 'northern France'; Server = 'proof.ovh.net'; Spare = $true }
)

# The addresses of these servers, all asked at the same time: a table from name to address
function Get-Addresses([string[]]$Names, [bool]$V6 = $false) {
    $want = if ($V6) { [Net.Sockets.AddressFamily]::InterNetworkV6 } else { [Net.Sockets.AddressFamily]::InterNetwork }
    $ask = @{}; $out = @{}
    foreach ($n in $Names) { try { $ask[$n] = [Net.Dns]::GetHostAddressesAsync($n) } catch {} }
    try { [void][Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($ask.Values), 5000) } catch {}
    foreach ($n in $ask.Keys) {
        if ($ask[$n].Status -ne 'RanToCompletion') { continue }
        $ip = @($ask[$n].Result | Where-Object { $_.AddressFamily -eq $want })[0]
        if ($ip) { $out[$n] = [string]$ip }
    }
    return $out
}

# Only the ones that can really be these servers. The sign-in page of a hotel answers every name with
# its own address, and some VPN apps with a made-up one: a ping to that says nothing about Europe.
function Select-RealAddresses($Table) {
    $out = @{}
    foreach ($n in $Table.Keys) {
        $a = [string]$Table[$n]
        if ($a -match '^(0|10|127)\.|^169\.254\.|^192\.168\.|^172\.(1[6-9]|2\d|3[01])\.|^100\.(6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.|^198\.1[89]\.|^::1$|^f[cd]|^fe[89ab]') { continue }
        if (@($Table.Values | Where-Object { $_ -eq $a }).Count -gt 1) { continue }
        $out[$n] = $a
    }
    return $out
}

# $Count pings to every address, all addresses at the same time: a table from address to its numbers
function Get-PingRounds([string[]]$Addresses, [int]$Count, [string]$Label) {
    $all = @(foreach ($a in @($Addresses | Where-Object { $_ } | Select-Object -Unique)) { [pscustomobject]@{ To = $a; Ping = (New-Object Net.NetworkInformation.Ping); Task = $null; Lost = 0; Times = (New-Object System.Collections.Generic.List[double]) } })
    $out = @{}
    if ($all.Count -eq 0) { return $out }
    for ($i = 1; $i -le $Count; $i++) {
        Show-Progress $i $Count $Label
        # No answer at all to 4 tries: do not ask that one again, the rest counts as lost
        $ask = @($all | Where-Object { $i -le 4 -or $_.Times.Count -gt 0 })
        if ($ask.Count -eq 0) { break }
        foreach ($p in $ask) { try { $p.Task = $p.Ping.SendPingAsync($p.To, 1000) } catch { $p.Task = $null } }
        try { [void][Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($ask | ForEach-Object { $_.Task } | Where-Object { $_ }), 2500) } catch {}
        foreach ($p in $ask) {
            $r = if ($p.Task -and $p.Task.Status -eq 'RanToCompletion') { $p.Task.Result } else { $null }
            if ($r -and $r.Status -eq [Net.NetworkInformation.IPStatus]::Success) { $p.Times.Add([double]$r.RoundtripTime) }
            elseif ($p.Task -and -not $p.Task.IsCompleted) { $p.Ping = New-Object Net.NetworkInformation.Ping }
        }
        Start-Sleep -Milliseconds 150
    }
    foreach ($p in $all) { $out[$p.To] = Measure-Ping $p.Times.ToArray() ($Count - $p.Times.Count) $Count $p.To; try { $p.Ping.Dispose() } catch {} }
    return $out
}

# The whole test: the router, five cities in Europe, and what the numbers mean
function Invoke-NetTest {
    $link = Get-NetLink
    $rx0 = $null
    try { $rx0 = [double](Get-NetAdapterStatistics -Name $link.Adapter -ErrorAction Stop).ReceivedBytes } catch {}
    $t0 = Get-Date
    Show-Progress 0 20 'Finding the servers'
    $all = Get-Addresses @($script:NetPlaces | ForEach-Object { $_.Server }) $link.V6
    $ip = Select-RealAddresses $all
    $main = @($script:NetPlaces | Where-Object { -not $_.Spare }); $spare = @($script:NetPlaces | Where-Object { $_.Spare })
    $got = Get-PingRounds (@($link.Gateway) + @($main | ForEach-Object { $ip[$_.Server] })) 20 'Testing your router and Europe'
    $gw = if ($link.Gateway) { $got[$link.Gateway] } else { $null }
    $look = { param($List) foreach ($p in $List) { $s = if ($ip[$p.Server]) { $got[$ip[$p.Server]] } else { $null }; if ($s -and $s.Ok) { $s.City = $p.City; $s } } }
    $places = @(& $look $main)
    if ($places.Count -eq 0 -and $ip.Count -gt 0) {
        $got = Get-PingRounds @($spare | ForEach-Object { $ip[$_.Server] }) 15 'Testing other servers in Europe'
        $places = @(& $look $spare)
    }
    $net = if ($places.Count) { $places[0] } else { Measure-Ping @() 20 20 '' }
    # Nothing in Europe answered: does the internet work at all?
    $near = $null
    if (-not $net.Ok) {
        $hosts = if ($link.V6) { @('2606:4700:4700::1111', '2001:4860:4860::8888') } else { @('1.1.1.1', '8.8.8.8') }
        $near = @((Get-PingRounds $hosts 6 'Testing the internet').Values | Where-Object { $_.Ok } | Sort-Object Avg)[0]
    }
    $rate = 0.0
    try {
        $rx1 = [double](Get-NetAdapterStatistics -Name $link.Adapter -ErrorAction Stop).ReceivedBytes
        if ($null -ne $rx0) { $rate = [math]::Max(0.0, ($rx1 - $rx0) / [math]::Max(1.0, ((Get-Date) - $t0).TotalSeconds)) }
    } catch {}
    return [pscustomobject]@{ Link = $link; Gw = $gw; Net = $net; Places = @($places | Sort-Object Avg); Near = $near; Verdicts = (Get-NetVerdicts $link $gw $net $rate $near ($all.Count -gt 0) ($all.Count -gt 0 -and $ip.Count -eq 0)) }
}

function Measure-Ping([double[]]$Times, [int]$Lost, [int]$Count, [string]$Target) {
    $r = [pscustomobject]@{ Target = $Target; City = ''; Ok = $false; Avg = 0.0; Min = 0.0; Max = 0.0; Jitter = 0.0; Loss = 100.0 }
    $Times = @($Times)
    if ($Times.Count -eq 0) { return $r }
    $r.Ok = $true
    $r.Loss = [math]::Round($Lost / [math]::Max(1, $Count) * 100, 1)
    $s = $Times | Measure-Object -Average -Minimum -Maximum
    $r.Avg = [double]$s.Average; $r.Min = [double]$s.Minimum; $r.Max = [double]$s.Maximum
    if ($Times.Count -gt 1) {
        $d = 0.0
        for ($i = 1; $i -lt $Times.Count; $i++) { $d += [math]::Abs($Times[$i] - $Times[$i - 1]) }
        $r.Jitter = $d / ($Times.Count - 1)
    }
    return $r
}

# Plain verdicts from the numbers: a list of (kind, text) pairs
function Get-NetVerdicts($Link, $Gw, $Net, [double]$Rate, $Near = $null, [bool]$Names = $true, [bool]$Faked = $false) {
    $v = @()
    $gwBad = $false
    if ($Gw -and $Gw.Ok) {
        $gwBad = $Gw.Loss -gt 0 -or $Gw.Avg -gt 10 -or $Gw.Jitter -gt 8
        if ($gwBad -and $Link.Kind -eq 'wifi') {
            $v += , @('warn', 'Wi-Fi is the problem: even the short trip to your router is slow or unsteady.')
            $v += , @('hint', 'Use a cable if you can, move closer to the router, or use 5 GHz Wi-Fi.')
        } elseif ($gwBad) {
            $v += , @('warn', 'The connection to your router is unsteady. Try another cable or router port.')
        } else {
            $v += , @('ok', 'The connection from this PC to your router is good.')
        }
    } elseif ($Gw -and -not $Gw.Ok -and $Net.Ok) {
        $v += , @('info', 'Your router does not answer ping (some do not). That is fine.')
    }
    if ($Net.Ok) {
        if ($Net.Avg -le 50) { $v += , @('ok', 'Ping to Europe is good for online games.') }
        elseif ($Net.Avg -le 100) { $v += , @('info', 'Ping to Europe is OK. Fast shooters can feel a little delayed.') }
        else {
            $v += , @('warn', 'Ping to Europe is high: games on servers there will feel delayed.')
            $v += , @('hint', 'If you live far from Europe this is normal. Pick a server near you in the game.')
        }
        if ($Net.Jitter -gt 15) { $v += , @('warn', 'Ping jumps around a lot (jitter): this causes lag spikes and rubber-banding.') }
        if ($Net.Loss -gt 2) { $v += , @('warn', 'Packets are lost: this causes teleporting players and missed shots.') }
        elseif ($Net.Loss -gt 0) { $v += , @('info', 'A few packets were lost. Run the check again to see if it repeats.') }
        $netBad = $Net.Jitter -gt 15 -or $Net.Loss -gt 2
        if ($netBad -and $Gw -and $Gw.Ok -and -not $gwBad) {
            $v += , @('hint', 'The problem is after your router: your internet line or provider. Restart the')
            $v += , @('hint', 'router, and check if someone else is downloading or streaming.')
        }
    } elseif ($Faked) {
        $v += , @('warn', 'This network leads the test servers to another place: a sign-in page or a VPN app.')
        $v += , @('hint', 'Sign in to the network, or switch the VPN off, then test again.')
    } elseif ($Near -and -not $Names) {
        $v += , @('warn', 'The internet works, but names do not. That is a DNS problem.')
        $v += , @('hint', 'Flush the DNS, or pick another one.')
    } elseif ($Near) {
        $v += , @('info', ('The test servers in Europe did not answer. The internet works: the closest server answered in {0:N0} ms.' -f $Near.Avg))
        $v += , @('hint', 'Try again in a few minutes.')
    } else {
        $v += , @('warn', 'No test server answered. The internet may be down, or your network blocks ping.')
        $v += , @('hint', 'If games and sites work, it is only the ping that is blocked.')
    }
    if ($Rate -ge 1MB) {
        $v += , @('warn', ('This PC was downloading at {0}/s during the test (Steam, Windows Update or a' -f (Format-Size $Rate)))
        $v += , @('hint', 'browser). Downloads raise ping: pause them while you play.')
    }
    if ($Link.Kind -eq 'wifi' -and $null -ne $Link.Signal -and $Link.Signal -lt 60) {
        $v += , @('warn', ('The Wi-Fi signal is weak ({0} %). Move closer to the router or use a cable.' -f $Link.Signal))
    }
    if ($Link.Kind -eq 'wifi' -and $Link.Band -eq '2.4') {
        $v += , @('hint', '2.4 GHz Wi-Fi is slower and busier. Use 5 GHz if your router has it.')
    }
    if ($Link.Kind -eq 'cable' -and $Link.Mbps -gt 0 -and $Link.Mbps -le 100) {
        $v += , @('hint', 'The cable runs at 100 Mbps or less. If your internet is faster, try a Cat 5e or')
        $v += , @('hint', 'better cable and another port.')
    }
    return , $v
}

function Show-NetCheck {
    while ($true) {
        Show-Screen 'INTERNET CHECK' $true
        Say '   Sends small test messages (ping) to your router and to servers in five'
        Say '   European cities. Takes about 7 seconds. Nothing about you is sent.'
        Say ''
        $r = Invoke-NetTest
        $link = $r.Link; $gw = $r.Gw; $net = $r.Net
        $kind = switch ($link.Kind) { 'wifi' { 'Wi-Fi' } 'cable' { 'Cable (Ethernet)' } 'other' { 'Other (VPN or mobile)' } default { 'Not connected' } }
        Clear-ProgressLine

        Show-Screen 'INTERNET CHECK' $true
        $extra = ''
        if ($link.Kind -eq 'wifi' -and $null -ne $link.Signal) { $extra = '   signal {0} %' -f $link.Signal }
        if ($link.Kind -eq 'wifi' -and $link.Band) { $extra += ('   {0} GHz' -f $link.Band) }
        Show-Set 'Connection' ($kind + $extra)
        if ($link.Name) { Show-Set 'Adapter' $link.Name }
        if ($link.Mbps -gt 0) { Show-Set 'Link speed' ('{0} Mbps' -f [math]::Round($link.Mbps)) }
        Say ''
        foreach ($p in @(@($gw, 'To your router'), @($net, ('To ' + $net.City)))) {
            $s = $p[0]
            if (-not $s) { continue }
            if ($s.Ok) { Show-Set $p[1] ('{0} ms   jitter {1} ms   lost {2} %' -f [math]::Round($s.Avg), [math]::Round($s.Jitter), $s.Loss) }
            else { Show-Row $(if ($p[1] -eq 'To ') { 'To Europe' } else { $p[1] }) 'no answer' 'Yellow' 'Gray' 32 }
        }
        foreach ($s in @($r.Places | Where-Object { $_.City -ne $net.City })) { Show-Set ('To ' + $s.City) ('{0} ms' -f [math]::Round($s.Avg)) }
        Say ''
        foreach ($l in $r.Verdicts) {
            switch ($l[0]) {
                'ok' { Say-Parts '   OK  ' Green $l[1] Gray }
                'warn' { Say-Parts '   !   ' Yellow $l[1] White }
                'info' { Say-Parts '   i   ' Cyan $l[1] Gray }
                default { Say ('       ' + $l[1]) DarkGray }
            }
        }
        Say ''
        Say '   Everyone is tested against the same cities, so you can compare. In a game,' DarkGray
        Say '   your ping depends on the city its server is in.' DarkGray
        Say ''
        Show-Keys 'R' 'Test again' 'D' 'DNS: flush or change' 'N' 'Back'
        $k = Read-Choice @('r', 'd', 'n', 'esc')
        if ($k -eq 'd') { Show-Dns; return }
        if ($k -ne 'r') { return }
    }
}

# ---- game files check: Visual C++ and the older DirectX files

$script:VcUrl = 'https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist'
$script:DxUrl = 'https://www.microsoft.com/download/details.aspx?id=35'
# Every file of Microsoft's DirectX End-User Runtime (June 2010): older games load one of these
$script:DxFiles = @((24..43 | ForEach-Object { "d3dx9_$_.dll" }) + @('d3dx10.dll') + (33..43 | ForEach-Object { "d3dx10_$_.dll" }) +
                    @('d3dx11_42.dll', 'd3dx11_43.dll', 'd3dcsx_42.dll', 'd3dcsx_43.dll') + (33..43 | ForEach-Object { "d3dcompiler_$_.dll" }) +
                    @('xinput1_1.dll', 'xinput1_2.dll', 'xinput1_3.dll') + (0..7 | ForEach-Object { "XAudio2_$_.dll" }) +
                    (0..7 | ForEach-Object { "X3DAudio1_$_.dll" }) + (0..5 | ForEach-Object { "XAPOFX1_$_.dll" }) +
                    (0..10 | ForEach-Object { "xactengine2_$_.dll" }) + (0..7 | ForEach-Object { "xactengine3_$_.dll" }))
# Older Visual C++ versions some games still need, and a file that shows each is there
$script:OldVc = @(@('2013', 'msvcr120.dll', 'msvcp120.dll'), @('2012', 'msvcr110.dll', 'msvcp110.dll'), @('2010', 'msvcr100.dll', 'msvcp100.dll'))

# Visual C++ 2005 and 2008 live in WinSxS, not in System32. Windows 11 brings a part of them
# itself (msvcr80.dll, msvcr90.dll), so that part proves nothing: look for the package in the
# list of installed programs, then for a file only the package brings
function Test-VcSxs([string]$Year, [string]$Arch) {
    $keys = @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*')
    if (@(Get-ItemProperty -Path $keys -ErrorAction SilentlyContinue | Where-Object { $d = [string]$_.DisplayName
           # The 32-bit one of 2005 has no "x86" in its name
           $d -match ('Visual C\+\+ ' + $Year + ' ') -and $d -notmatch 'Express|Edition|Studio' -and $(if ($Arch -eq 'x64') { $d -match 'x64' } else { $d -notmatch 'x64|ia64' }) }).Count -gt 0) { return $true }
    $n = if ($Year -eq '2005') { '80' } else { '90' }
    $pre = if ($Arch -eq 'x64') { 'amd64_' } else { 'x86_' }
    foreach ($top in "$env:SystemRoot\WinSxS", "$env:SystemRoot\WinSxS\Fusion") {
        foreach ($d in @(Get-ChildItem -LiteralPath $top -Directory -Filter ($pre + ('microsoft.vc{0}.mfc_*' -f $n)) -ErrorAction SilentlyContinue)) {
            if (@(Get-ChildItem -LiteralPath $d.FullName -Recurse -File -Filter ('mfc{0}.dll' -f $n) -ErrorAction SilentlyContinue).Count -gt 0) { return $true }
        }
    }
    return $false
}

# One older Visual C++ version: which kinds (64-bit, 32-bit) are missing
function Get-OldVcMissing($Dirs, [string]$Year, [string[]]$Files) {
    $miss = @()
    foreach ($k in @(@('64-bit', $Dirs.X64, 'x64'), @('32-bit', $Dirs.X86, 'x86'))) {
        if (-not $k[1]) { continue }
        $ok = $true
        if ($Year -in '2008', '2005') { $ok = Test-VcSxs $Year $k[2] }
        else { foreach ($f in $Files) { if (-not (Test-Path -LiteralPath (Join-Path $k[1] $f))) { $ok = $false } } }
        if (-not $ok) { $miss += $k[0] }
    }
    return , $miss
}

# The 64-bit and 32-bit system folders, as seen from this PowerShell
function Get-SysDirs {
    $w = $env:SystemRoot
    if (-not [Environment]::Is64BitOperatingSystem) { return [pscustomobject]@{ X64 = $null; X86 = "$w\System32" } }
    $native = if ([Environment]::Is64BitProcess) { "$w\System32" } else { "$w\Sysnative" }
    return [pscustomobject]@{ X64 = $native; X86 = "$w\SysWOW64" }
}

# Visual C++ 2015-2026 for one kind of PC (x64 or x86): its version, or why not
function Get-VcState([string]$Dir, [string[]]$Files) {
    $r = [pscustomobject]@{ Ok = $false; Version = ''; Missing = @() }
    foreach ($f in $Files) { if (-not (Test-Path -LiteralPath (Join-Path $Dir $f))) { $r.Missing += $f } }
    if ($r.Missing.Count -gt 0) { return $r }
    $r.Ok = $true
    try {
        $v = (Get-Item -LiteralPath (Join-Path $Dir 'vcruntime140.dll')).VersionInfo.FileVersionRaw
        $r.Version = '{0}.{1}' -f $v.Major, $v.Minor
    } catch {}
    return $r
}

# What Fix would install: Microsoft's own Visual C++ package in winget for each
# missing (or too old) one. Only these fixed Microsoft package names are used.
function Get-VcFixList($Dirs) {
    $l = @()
    $kinds = @()
    if ($Dirs.X64) { $kinds += , @('x64', '64-bit', $Dirs.X64, @('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')) }
    $kinds += , @('x86', '32-bit', $Dirs.X86, @('msvcp140.dll', 'vcruntime140.dll'))
    foreach ($k in $kinds) {
        $s = Get-VcState $k[2] $k[3]
        if (-not $s.Ok -or ($s.Version -and [version]$s.Version -lt [version]'14.40')) {
            $l += [pscustomobject]@{ Id = ('Microsoft.VCRedist.2015+.' + $k[0]); Name = ('Visual C++ 2015-2026 ' + $k[1]) }
        }
    }
    foreach ($v in @(@($script:OldVc) + , @('2008') + , @('2005'))) {
        foreach ($m in (Get-OldVcMissing $Dirs $v[0] @($v | Select-Object -Skip 1))) {
            $arch = if ($m -eq '64-bit') { 'x64' } else { 'x86' }
            $l += [pscustomobject]@{ Id = ('Microsoft.VCRedist.{0}.{1}' -f $v[0], $arch); Name = ('Visual C++ {0} {1}' -f $v[0], $m) }
        }
    }
    # Callers wrap this in @(): an empty list must give an empty array, not one empty item
    return $l
}

# Installs the missing Visual C++ packages from Microsoft through winget, after
# showing the list and asking. Then it checks the files again: only what is
# really on the PC counts as fixed.
function Install-VcFix($List) {
    Show-Screen 'FIX GAME FILES' $true
    $wg = Get-Command winget.exe -ErrorAction SilentlyContinue
    if (-not $wg) {
        Say '   winget (the app installer built into Windows) is not available for this' Yellow
        Say '   account. Press V on the last screen and install them from Microsoft''s page.' Yellow
        Wait-Back 'Press any key to go back'
        return
    }
    Say '   These will be installed from Microsoft''s own servers, through winget (the'
    Say '   app installer built into Windows). winget checks each download before it'
    Say '   runs it. Nothing else is installed or changed.'
    Say ''
    foreach ($p in $List) { Show-Row ('   ' + $p.Name) $p.Id 'Cyan' 'White' 34 }
    Say ''
    Say '   Saying Yes accepts Microsoft''s license terms for these packages. It takes' DarkGray
    Say '   a few minutes. Close your games first. Apps you have keep working.' DarkGray
    if (-not (Ask-YesNo ('Install {0} package(s) from Microsoft now?' -f $List.Count))) { return }
    $wgArgs = '--exact --source winget --silent --accept-package-agreements --accept-source-agreements --disable-interactivity'
    foreach ($p in $List) {
        Say ''
        Say-Parts '   Installing ' White $p.Name Cyan
        try { & $wg.Source install --id $p.Id @($wgArgs -split ' ') } catch { Say '   winget could not start.' Yellow }
    }
    $left = @(Get-VcFixList (Get-SysDirs))
    Show-Screen 'FIX GAME FILES' $true
    $good = 0
    foreach ($p in $List) {
        if (@($left | Where-Object { $_.Id -eq $p.Id }).Count -eq 0) { $good++; Say-Parts '   OK  ' Green $p.Name White }
        else { Say-Parts '   !!  ' Red $p.Name White '   still missing' DarkGray }
    }
    $color = if ($good -eq $List.Count) { 'Green' } else { 'Yellow' }
    Show-Box ('{0} OF {1} INSTALLED' -f $good, $List.Count) 'Checked on the PC after installing' $color
    if ($good -lt $List.Count) {
        Say ''
        Say '   For the ones still missing: restart the PC and check again. If they are' Yellow
        Say '   still missing, press V and install them from Microsoft''s page.' Yellow
    }
    if ($good -gt 0) {
        Show-Meaning @('Games that said a file like MSVCP140.dll or MSVCR120.dll was missing',
                       'should start now. If one still does not, restart the PC and try again.')
    }
    Wait-Back 'Press any key to go back'
}

function Show-GameFiles {
    while ($true) {
        Show-Screen 'GAME FILES CHECK' $true
        Say '   Games need some Microsoft files to start. When one is missing, a game'
        Say '   says a file like MSVCP140.dll or d3dx9_43.dll is missing, or just crashes.'
        Say ''
        $dirs = Get-SysDirs
        Say '   Visual C++ 2015-2026 (most games and apps need it)' White
        $kinds = @()
        if ($dirs.X64) { $kinds += , @('64-bit', $dirs.X64, @('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')) }
        $kinds += , @('32-bit', $dirs.X86, @('msvcp140.dll', 'vcruntime140.dll'))
        foreach ($k in $kinds) {
            $s = Get-VcState $k[1] $k[2]
            if (-not $s.Ok) {
                Show-Row ('   ' + $k[0]) ('missing: ' + ($s.Missing -join ', ')) Yellow 'Gray' 32
            } elseif ($s.Version -and [version]$s.Version -lt [version]'14.40') {
                Show-Row ('   ' + $k[0]) ('version {0}, old: newer games may need the latest' -f $s.Version) Yellow 'Gray' 32
            } else {
                $ver = if ($s.Version) { 'version ' + $s.Version } else { 'installed' }
                Show-Row ('   ' + $k[0]) ('OK, ' + $ver) Green 'Gray' 32
            }
        }
        Say ''
        Say '   Older Visual C++ (only some older games need these)' White
        $oldBad = $false
        foreach ($v in @(@($script:OldVc) + , @('2008') + , @('2005'))) {
            $miss = Get-OldVcMissing $dirs $v[0] @($v | Select-Object -Skip 1)
            if ($miss.Count -eq 0) { Show-Row ('   ' + $v[0]) 'OK' Green 'Gray' 32 }
            else { $oldBad = $true; Show-Row ('   ' + $v[0]) ('missing: ' + ($miss -join ' and ')) DarkYellow 'Gray' 32 }
        }
        if ($oldBad) {
            Say '      They matter only if a game says a file like MSVCR120.dll or MSVCP100.dll' DarkGray
            Say '      is missing (120 = 2013, 110 = 2012, 100 = 2010).' DarkGray
        }
        Say ''
        Say '   DirectX files for older games (DirectX 9, 10 and 11 era)' White
        $dxMissing = 0; $dxAll = 0
        foreach ($d in @($dirs.X64, $dirs.X86)) {
            if (-not $d) { continue }
            foreach ($f in $script:DxFiles) { $dxAll++; if (-not (Test-Path -LiteralPath (Join-Path $d $f))) { $dxMissing++ } }
        }
        if ($dxMissing -eq 0) {
            Show-Row '   Older DirectX files' ('OK, all {0} files' -f $dxAll) Green 'Gray' 32
        } else {
            $txt = if ($dxMissing -eq $dxAll) { 'not installed' } else { 'partly installed ({0} of {1} files missing)' -f $dxMissing, $dxAll }
            Show-Row '   Older DirectX files' $txt Yellow 'Gray' 32
            Say '      Only older games need these, and many install them by themselves. Get' DarkGray
            Say '      them (press D) if a game says a file like d3dx9_43.dll or xinput1_3.dll' DarkGray
            Say '      is missing. It adds the old files and does not change DirectX 12.' DarkGray
        }
        Show-Row '   DirectX 12' 'part of Windows, updated by Windows Update' Green 'Gray' 32
        Say ''
        $fix = @(Get-VcFixList $dirs)
        if ($fix.Count -gt 0) {
            Say ('   F installs the {0} missing Visual C++ package(s) from Microsoft, after you say yes.' -f $fix.Count) Cyan
        }
        Say '   V and D open Microsoft''s own pages in your browser. Download only from there.' DarkGray
        Say ''
        $opts = @(); $keys = @('v', 'd', 'n', 'esc')
        if ($fix.Count -gt 0) { $opts += 'F', 'Fix Visual C++'; $keys += 'f' }
        $opts += 'V', 'Visual C++ page', 'D', 'DirectX page', 'N', 'Back'
        $redraw = $false
        while (-not $redraw) {
            Show-Keys @opts
            $k = Read-Choice $keys
            if ($k -eq 'f') { Install-VcFix $fix; $redraw = $true }
            elseif ($k -eq 'v') { Open-ForUser $script:VcUrl; Say '   Opened in your browser.' DarkGray }
            elseif ($k -eq 'd') { Open-ForUser $script:DxUrl; Say '   Opened in your browser.' DarkGray }
            else { return }
        }
    }
}

# ------------------------------------------------------------- look helpers --

$script:RUN = [string][char]0x25BA    # a step that is running
$script:CIR = [string][char]0x25CB    # a step that is waiting

# A small colored label, like  OK  or  FIXED
function Show-Badge([string]$Text, [string]$Color = 'Green') {
    Write-Host (' ' + $Text + ' ') -ForegroundColor Black -BackgroundColor $Color -NoNewline
}

# One step of a job: waiting, running, or done with a badge
function Show-Step([string]$State, [string]$Name, [string]$Text, [string]$Badge = '', [string]$Color = 'Green') {
    Write-Host '   ' -NoNewline
    switch ($State) {
        'run'  { Write-Host ('   ' + $script:RUN + '    ') -ForegroundColor Cyan -NoNewline; $tc = 'White' }
        'wait' { Write-Host ('   ' + $script:CIR + '    ') -ForegroundColor DarkGray -NoNewline; $tc = 'DarkGray' }
        default {
            $b = $Badge.PadLeft([int][math]::Ceiling((5 + $Badge.Length) / 2)).PadRight(5)
            Show-Badge $b $Color; Write-Host ' ' -NoNewline; $tc = 'Gray'
        }
    }
    Write-Host ('{0,-6}' -f $Name) -ForegroundColor White -NoNewline
    Write-Host $Text -ForegroundColor $tc
}

# Long text from Windows, cut into lines that fit the window
function Format-Wrap([string]$Text, [int]$Width = 72) {
    $out = @(); $line = ''
    foreach ($w in ($Text -split '\s+' | Where-Object { $_ })) {
        if ($line.Length -gt 0 -and ($line.Length + 1 + $w.Length) -gt $Width) { $out += $line; $line = $w }
        elseif ($line.Length -gt 0) { $line += ' ' + $w }
        else { $line = $w }
    }
    if ($line) { $out += $line }
    return , $out
}

# ------------------------------------------------------------------- [6] DNS --

# The DNS servers you can pick. Automatic = the router or internet provider.
$script:DnsList = @(
    [pscustomobject]@{ Id = 'auto'; Name = 'Automatic'; V4 = @(); V6 = @()
                       Note = 'your router or internet provider (Windows default)' },
    [pscustomobject]@{ Id = 'cloudflare'; Name = 'Cloudflare'; V4 = @('1.1.1.1', '1.0.0.1'); V6 = @('2606:4700:4700::1111', '2606:4700:4700::1001')
                       Note = 'fast, and does not sell what you look up' },
    [pscustomobject]@{ Id = 'google'; Name = 'Google'; V4 = @('8.8.8.8', '8.8.4.4'); V6 = @('2001:4860:4860::8888', '2001:4860:4860::8844')
                       Note = 'fast and reliable' },
    [pscustomobject]@{ Id = 'quad9'; Name = 'Quad9'; V4 = @('9.9.9.9', '149.112.112.112'); V6 = @('2620:fe::fe', '2620:fe::9')
                       Note = 'also blocks known malware and scam sites' }
)
$script:DnsNames = @('www.microsoft.com', 'www.wikipedia.org', 'store.steampowered.com')

function Split-Servers([string]$Text) { return , @(($Text -split '[ ,;]+') | Where-Object { $_ }) }

# The DNS of the adapter that reaches the internet: what it uses, and whether
# it was set by hand or comes automatically from the router
function Get-DnsInfo($Link) {
    $r = [pscustomobject]@{ IfIndex = $Link.IfIndex; Alias = $Link.Adapter; V4 = @(); V6 = @(); Hand4 = @(); Hand6 = @()
                            Dhcp4 = @(); Id = 'auto'; Label = ''; OneNet = $false; Other = $false; Fixed = $false
                            Guid = [string]$Link.Guid; Own4 = @(); Own6 = @(); Net4 = @(); Net6 = @() }
    if (-not $Link.IfIndex) { return $r }
    try { $r.V4 = @((Get-DnsClientServerAddress -InterfaceIndex $Link.IfIndex -AddressFamily IPv4 -ErrorAction Stop).ServerAddresses) } catch {}
    try { $r.V6 = @((Get-DnsClientServerAddress -InterfaceIndex $Link.IfIndex -AddressFamily IPv6 -ErrorAction Stop).ServerAddresses) } catch {}
    if ($Link.Guid) {
        $k4 = Get-ItemProperty -LiteralPath ('HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\' + $Link.Guid) -ErrorAction SilentlyContinue
        $k6 = Get-ItemProperty -LiteralPath ('HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters\Interfaces\' + $Link.Guid) -ErrorAction SilentlyContinue
        # NameServer is the DNS of the adapter, for every network. ProfileNameServer is the one Windows
        # Settings writes for one network only (this Wi-Fi): it is used when the adapter has none.
        if ($k4) { $r.Own4 = Split-Servers ([string]$k4.NameServer); $r.Net4 = Split-Servers ([string]$k4.ProfileNameServer); $r.Dhcp4 = Split-Servers ([string]$k4.DhcpNameServer); $r.Fixed = ($k4.EnableDHCP -eq 0) }
        if ($k6) { $r.Own6 = Split-Servers ([string]$k6.NameServer); $r.Net6 = Split-Servers ([string]$k6.ProfileNameServer) }
        $r.Hand4 = @($r.Own4); $r.Hand6 = @($r.Own6)
        $free = @($r.Own4).Count -eq 0 -and @($r.Own6).Count -eq 0
        # (or when Windows says that it uses this one)
        $wins = @($r.Net4).Count -gt 0 -and (@($r.V4) -join ',') -eq (@($r.Net4) -join ',') -and (@($r.V4) -join ',') -ne (@($r.Own4) -join ',')
        if ((@($r.Net4).Count + @($r.Net6).Count) -gt 0 -and ($free -or $wins)) { $r.Hand4 = @($r.Net4); $r.Hand6 = @($r.Net6); $r.OneNet = $true }
        # Not from the router and in neither place: an app (a VPN, Cloudflare WARP, an antivirus) or a rule sets it
        elseif ($k4 -and @($r.Own4).Count -eq 0 -and @($r.V4).Count -gt 0 -and @($r.Dhcp4).Count -gt 0 -and (@($r.V4 | Sort-Object) -join ',') -ne (@($r.Dhcp4 | Sort-Object) -join ',')) { $r.Hand4 = @($r.V4); $r.Other = $true }
        # A fixed IP address comes without a DNS from the router, so there the router itself is the automatic one
        if ($r.Fixed -and $Link.Gateway -and @($r.Hand4).Count -eq 1 -and @($r.Hand6).Count -eq 0 -and $r.Hand4[0] -eq $Link.Gateway) { $r.Id = 'auto'; $r.Label = 'Automatic (your router)'; return $r }
    }
    $hand = @($r.Hand4 + $r.Hand6)
    if ($hand.Count -eq 0) {
        $r.Id = 'auto'
        $from = if ($r.V4.Count -gt 0 -and $Link.Gateway -and $r.V4 -contains $Link.Gateway) { 'your router' } elseif ($r.V4.Count -gt 0) { $r.V4 -join ', ' } else { 'your router' }
        $r.Label = 'Automatic (' + $from + ')'
    } else {
        $r.Id = 'hand'
        # A preset only when every address set by hand is one of its own: 1.1.1.1 plus
        # your own second DNS stays "set by hand", so it is saved before a switch
        foreach ($p in $script:DnsList) {
            if ($p.Id -eq 'auto') { continue }
            $own = @($p.V4 + $p.V6)
            if (@($hand | Where-Object { $own -notcontains $_ }).Count -eq 0) { $r.Id = $p.Id }
        }
        if ($r.Id -eq 'hand') { $r.Label = 'Set by hand: ' + ($hand -join ', ') }
        else { $r.Label = (@($script:DnsList | Where-Object { $_.Id -eq $r.Id })[0]).Name + ', set by hand' }
    }
    return $r
}

# A DNS question for one name, as the bytes that go over the network
function Get-DnsQueryBytes([string]$Name, [int]$Id) {
    $b = New-Object System.Collections.Generic.List[byte]
    $b.Add([byte](($Id -shr 8) -band 0xFF)); $b.Add([byte]($Id -band 0xFF))
    $b.AddRange([byte[]](0x01, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00))
    foreach ($part in $Name.Split('.')) { $b.Add([byte]$part.Length); $b.AddRange([Text.Encoding]::ASCII.GetBytes($part)) }
    $b.AddRange([byte[]](0x00, 0x00, 0x01, 0x00, 0x01))
    return , $b.ToArray()
}

# How fast one DNS server answers from this PC: the middle of 3 answers, in ms.
# $null when it does not answer within 1.5 seconds.
function Measure-DnsServer([string]$Server) {
    $ip = $null
    if (-not [Net.IPAddress]::TryParse($Server, [ref]$ip)) { return $null }
    $times = @()
    foreach ($n in $script:DnsNames) {
        $u = $null
        try {
            $u = New-Object Net.Sockets.UdpClient($ip.AddressFamily)
            $u.Client.ReceiveTimeout = 1500
            $id = Get-Random -Minimum 1 -Maximum 65535
            $q = Get-DnsQueryBytes $n $id
            $any = if ($ip.AddressFamily -eq [Net.Sockets.AddressFamily]::InterNetworkV6) { [Net.IPAddress]::IPv6Any } else { [Net.IPAddress]::Any }
            $ep = New-Object Net.IPEndPoint($any, 0)
            $sw = [Diagnostics.Stopwatch]::StartNew()
            [void]$u.Send($q, $q.Length, (New-Object Net.IPEndPoint($ip, 53)))
            $a = $u.Receive([ref]$ep)
            $sw.Stop()
            $ok = $a.Length -ge 4 -and $a[0] -eq $q[0] -and $a[1] -eq $q[1] -and ($a[3] -band 0x0F) -eq 0
            if (-not $ok) { continue }
            $times += $sw.Elapsed.TotalMilliseconds
        } catch { continue } finally { if ($u) { $u.Close() } }
    }
    if ($times.Count -eq 0) { return $null }
    $s = @($times | Sort-Object)
    return [double]$s[[int][math]::Floor(($s.Count - 1) / 2)]
}

# Forgets the addresses Windows remembered. Returns how many there were.
function Clear-DnsCache {
    $n = 0
    try { $n = @(Get-DnsClientCache -ErrorAction Stop).Count } catch {}
    try { Clear-DnsClientCache -ErrorAction Stop }
    catch { [void](& "$env:SystemRoot\System32\ipconfig.exe" /flushdns) }
    return $n
}

# Do names still work through the DNS Windows uses now?
function Test-DnsWorks([bool]$V6Only = $false) {
    $types = if ($V6Only) { @('A', 'AAAA') } else { @('A') }
    foreach ($n in @('www.wikipedia.org', 'www.microsoft.com')) {
        foreach ($ty in $types) {
            try { [void](Resolve-DnsName -Name $n -Type $ty -DnsOnly -QuickTimeout -ErrorAction Stop); return $true } catch {}
        }
    }
    return $false
}

# Sets the DNS of one adapter: Automatic, or a list of servers (IPv4 and IPv6)
function Set-DnsServers([int]$IfIndex, [string[]]$V4, [string[]]$V6) {
    Set-DnsClientServerAddress -InterfaceIndex $IfIndex -ResetServerAddresses -ErrorAction Stop
    if (@($V4).Count -gt 0) { Set-DnsClientServerAddress -InterfaceIndex $IfIndex -ServerAddresses @($V4) -ErrorAction Stop }
    if (@($V6).Count -gt 0) {
        # An adapter with IPv6 turned off may refuse: then only IPv4 is set
        try { Set-DnsClientServerAddress -InterfaceIndex $IfIndex -ServerAddresses @($V6) -ErrorAction Stop } catch {}
    }
}

# Sets the DNS of the network this PC is in now, the one from Windows Settings. Empty lists
# mean Automatic. Set-DnsClientServerAddress does not reach it: Windows has its own function
# for it (SetInterfaceDnsSettings, Windows 10 2004 and newer). Older ones do not have such a DNS.
# This is the one in use. For Wi-Fi, Windows also keeps it with the saved network and can write
# it here again at the next connection: only Windows Settings changes that copy.
function Set-NetworkDns([string]$Guid, [string[]]$V4, [string[]]$V6) {
    if (-not ('RigCare.NetDns' -as [type])) {
        Add-Type -ErrorAction Stop -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
namespace RigCare {
    public static class NetDns {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct Settings {
            public uint Version; public ulong Flags;
            public string Domain; public string NameServer; public string SearchList;
            public uint RegistrationEnabled; public uint RegisterAdapterName; public uint EnableLLMNR; public uint QueryAdapterName;
            public string ProfileNameServer;
        }
        [DllImport("iphlpapi.dll")]
        static extern int SetInterfaceDnsSettings(Guid adapter, ref Settings settings);
        // Returns 0 when Windows took it
        public static int Set(string adapter, bool v6, string servers) {
            Settings s = new Settings();
            s.Version = 1; s.Flags = v6 ? 0x201UL : 0x200UL; s.ProfileNameServer = servers;
            return SetInterfaceDnsSettings(new Guid(adapter), ref s);
        }
    }
}
'@
    }
    $e = [RigCare.NetDns]::Set($Guid, $false, (@($V4) -join ','))
    if ($e -ne 0) { throw ('Windows did not change the DNS of this network ({0})' -f $e) }
    $e = [RigCare.NetDns]::Set($Guid, $true, (@($V6) -join ','))
    if ($e -ne 0 -and @($V6).Count -gt 0) { throw ('Windows did not change the IPv6 DNS of this network ({0})' -f $e) }
}

# Is the IPv4 DNS what was just asked for?
function Test-DnsSet([int]$IfIndex, [string[]]$V4) {
    if (@($V4).Count -eq 0) { return $true }
    $now = @()
    try { $now = @((Get-DnsClientServerAddress -InterfaceIndex $IfIndex -AddressFamily IPv4 -ErrorAction Stop).ServerAddresses) } catch { return $false }
    return ($now -contains @($V4)[0])
}

# Switches to $V4 / $V6, checks that names still work, and puts the old setting back by
# itself if they do not. $ForNet writes it for this network only instead of to the adapter.
# $DropNet also takes away the DNS that was set for this network only (for Automatic).
# Returns ok, reverted or an error.
function Switch-Dns($Info, [string[]]$V4, [string[]]$V6, [bool]$V6Only = $false, [bool]$ForNet = $false, [bool]$DropNet = $false) {
    $hasNet = (@($Info.Net4).Count + @($Info.Net6).Count) -gt 0
    $back = {
        try { Set-DnsServers $Info.IfIndex @($Info.Own4) @($Info.Own6) } catch {}
        if ($hasNet -or $ForNet) { try { Set-NetworkDns $Info.Guid @($Info.Net4) @($Info.Net6) } catch {} }
        [void](Clear-DnsCache)
    }
    # Windows can need a moment before it tells the new one
    $wait = { for ($i = 0; $i -lt 5 -and -not (Test-DnsSet $Info.IfIndex $V4); $i++) { Start-Sleep -Milliseconds 300 } }
    try {
        if ($ForNet) { Set-DnsServers $Info.IfIndex @() @(); Set-NetworkDns $Info.Guid $V4 $V6 }
        else {
            if ($hasNet -and $DropNet) { Set-NetworkDns $Info.Guid @() @() }
            Set-DnsServers $Info.IfIndex $V4 $V6
            if (-not (Test-DnsSet $Info.IfIndex $V4)) { Set-DnsServers $Info.IfIndex $V4 @() }
        }
        & $wait
        # Windows still uses the one of this network: then that one has to go
        if ($hasNet -and -not $DropNet -and -not $ForNet -and -not (Test-DnsSet $Info.IfIndex $V4)) { Set-NetworkDns $Info.Guid @() @(); & $wait }
        if (-not (Test-DnsSet $Info.IfIndex $V4)) { throw 'the new DNS did not stick' }
    }
    catch {
        $why = $_.Exception.GetBaseException().Message
        & $back
        return ('error: ' + $why)
    }
    [void](Clear-DnsCache)
    if (Test-DnsWorks $V6Only) { return 'ok' }
    & $back
    return 'reverted'
}

# What the answers of Set-DnsChoice mean: a title, a sentence, and whether Windows Settings can help
function Get-DnsAnswer([string]$Answer, [string]$Name, [string]$Net = '') {
    switch -Regex ($Answer) {
        '^ok$' { return [pscustomobject]@{ Good = $true; Title = ('The DNS is now {0}' -f $Name); Text = 'Names work, checked just now.'; Settings = $false } }
        '^wifi$' { return [pscustomobject]@{ Good = $true; Title = 'The DNS is now Automatic'; Text = 'Names work, checked just now. Windows also keeps your old DNS with this Wi-Fi network, so it can come back the next time you connect. To remove it for good, open the properties of this network in Windows Settings, press Edit next to "DNS server assignment" and pick Automatic.'; Settings = $true } }
        '^fixed$' { return [pscustomobject]@{ Good = $false; Title = 'This Wi-Fi network has a fixed IP address'; Text = 'Windows gets no DNS by itself then, so Automatic would leave this PC without one. Nothing was changed. In Windows Settings, open the properties of this network, press Edit next to "IP assignment" and pick Automatic. Then try it here again.'; Settings = $true } }
        '^router$' { return [pscustomobject]@{ Good = $true; Title = 'The DNS is now your router'; Text = 'This PC has a fixed IP address, so Windows gets no DNS by itself. RigCare set your router as the DNS, which is the same thing. Names work, checked just now.'; Settings = $false } }
        '^reverted$' { return [pscustomobject]@{ Good = $false; Title = 'Your old DNS is back'; Text = ('Names did not work with {0} on this network, so RigCare put the old one back.' -f $Name); Settings = $false } }
        '^app$' { return [pscustomobject]@{ Good = $false; Title = 'Another program sets the DNS'; Text = 'RigCare switched this PC to Automatic, but something else still puts its own DNS in: a VPN, the Cloudflare WARP app, an antivirus or a rule of a company. Switch the DNS off in that program.'; Settings = $true } }
        '^stays$' { return [pscustomobject]@{ Good = $false; Title = 'Windows kept the DNS of this network'; Text = 'RigCare removed it, but Windows put it back. In Windows Settings, open the properties of your network, press Edit next to "DNS server assignment" and pick Automatic.'; Settings = $true } }
        '^away$' { return [pscustomobject]@{ Good = $false; Title = 'Connect to the other network first'; Text = ('Your old DNS belongs to {0}. Connect to it, then press "Put back" again. Nothing was changed.' -f $(if ($Net) { '"' + $Net + '"' } else { 'another Wi-Fi network' })); Settings = $false } }
        default { return [pscustomobject]@{ Good = $false; Title = 'The DNS was not changed'; Text = ((($Answer -replace '^error: ', '').Trim() + '.') -replace '\.\.$', '.'); Settings = $true } }
    }
}

function Show-DnsHelp {
    Show-Help 'DNS' @('DNS turns a name like store.steampowered.com into the address of the server.') @(
        @('Your ping in games', 'DNS is only used to find a server, not to play on it. Changing it does',
          'not change your ping in a match. It can make sites and launchers start a bit sooner.'),
        @('Automatic', 'The DNS of your router or internet provider: the Windows default. Pick it',
          'if a site, a work or school network, or your router''s parental control stops working.'),
        @('Cloudflare, Google, Quad9', 'Free public DNS servers. Pick the fastest one in the list. Quad9 also',
          'blocks sites known for malware and scams.'),
        @('Flush DNS (F)', 'Forgets the addresses Windows remembered. Fixes a site or game server that',
          'moved and will not load. Downside: none, the next visit looks it up again.'),
        @('Safety', 'After a change it checks that names still work. If not, it puts the old setting',
          'back by itself. Press 1 (Automatic) to undo at any time.'),
        @('Only this connection', 'It changes the adapter you use now (cable or Wi-Fi). If you switch to the',
          'other one, set it there too. A VPN uses its own DNS: change it in the VPN app.'))
}

function Show-Dns {
    $speed = $null
    $msg = @()
    while ($true) {
        $link = Get-NetLink
        $info = Get-DnsInfo $link
        $state = Get-State
        $old = $null
        try { if ($state.DnsBackup) { $old = [string]$state.DnsBackup | ConvertFrom-Json } } catch {}
        if ($old -and ([string]$old.Alias -ne $info.Alias -or $info.Id -eq 'hand')) { $old = $null }
        $canSet = $script:IsAdmin -and $info.IfIndex -and $link.Kind -ne 'other'

        if ($null -eq $speed -and $info.IfIndex) {
            Show-Screen 'DNS' $true
            Say '   Testing how fast each DNS answers from this PC...' DarkGray
            $speed = @{}
            $i = 0
            foreach ($p in $script:DnsList) {
                $i++
                Show-Progress $i $script:DnsList.Count ('Testing ' + $p.Name)
                $srv = if ($p.Id -eq 'auto') { if ($link.V6) { $null } elseif (@($info.Dhcp4).Count) { @($info.Dhcp4)[0] } elseif ($info.Id -eq 'auto') { @($info.V4)[0] } else { $null } }
                       elseif ($link.V6) { $p.V6[0] } else { $p.V4[0] }
                $speed[$p.Id] = if ($srv) { Measure-DnsServer $srv } else { $null }
            }
            Clear-ProgressLine
        }

        Show-Screen 'DNS' $true
        Say '   DNS finds the address of a site or game server. A faster one makes sites'
        Say '   and launchers start a bit sooner. It does not change your ping in a match.' DarkGray
        Say ''
        if (-not $info.IfIndex) {
            Say '   Not connected to a network right now.' Yellow
        } else {
            Show-Set 'Connection' ('{0} ({1})' -f $info.Alias, $link.Name)
            Write-Host '   DNS now ' -ForegroundColor Gray -NoNewline
            Write-Host ('.' * 25 + ' ') -ForegroundColor DarkGray -NoNewline
            $tag = if ($info.Id -eq 'hand') { 'CUSTOM' } else { (@($script:DnsList | Where-Object { $_.Id -eq $info.Id })[0]).Name.ToUpper() }
            Show-Badge $tag $(if ($info.Id -eq 'hand') { 'Yellow' } else { 'Cyan' })
            Write-Host ('  ' + $info.Label) -ForegroundColor White
            Say ''
            Say '   PICK A DNS        SPEED FROM THIS PC (lower is faster)' Cyan
            $fast = $null
            foreach ($p in $script:DnsList) { $v = $speed[$p.Id]; if ($null -ne $v -and ($null -eq $fast -or $v -lt $speed[$fast])) { $fast = $p.Id } }
            $max = 0.0
            foreach ($v in $speed.Values) { if ($null -ne $v -and $v -gt $max) { $max = $v } }
            $n = 0
            foreach ($p in $script:DnsList) {
                $n++
                $now = $p.Id -eq $info.Id
                Write-Host '   [' -ForegroundColor DarkGray -NoNewline
                Write-Host $n -ForegroundColor Cyan -NoNewline
                Write-Host '] ' -ForegroundColor DarkGray -NoNewline
                Write-Host ('{0,-12}' -f $p.Name) -ForegroundColor $(if ($now) { 'Green' } else { 'White' }) -NoNewline
                $v = $speed[$p.Id]
                if ($null -eq $v) {
                    Write-Host ('{0,-17}' -f '') -NoNewline
                    Write-Host ('{0,8}' -f $(if ($p.Id -eq 'auto' -and $link.V6) { 'not tested' } else { 'no answer' })) -ForegroundColor DarkYellow -NoNewline
                } else {
                    $w = [int][math]::Max(1, [math]::Round(16 * $v / [math]::Max(1.0, $max)))
                    Write-Host ($script:BLK * $w) -ForegroundColor $(if ($p.Id -eq $fast) { 'Green' } else { 'DarkCyan' }) -NoNewline
                    Write-Host ($script:SHD * (16 - $w) + ' ') -ForegroundColor DarkGray -NoNewline
                    Write-Host ('{0,5} ms' -f [math]::Round($v)) -ForegroundColor White -NoNewline
                }
                if ($now) { Write-Host '  ' -NoNewline; Show-Badge 'NOW' Green }
                if ($p.Id -eq $fast) { Write-Host '  fastest' -ForegroundColor Green -NoNewline }
                Write-Host ''
                Say ('       ' + $p.Note) DarkGray
            }
            if ($old) { Say-Parts '   [' DarkGray 'O' Cyan '] ' DarkGray 'Your old DNS' White ('  ' + ((@($old.V4) + @($old.V6)) -join ', ')) DarkGray }
            Say ''
            if (-not $script:IsAdmin) { Say '   Changing DNS needs admin: start RigCare with the .bat file.' Yellow }
            elseif ($link.Kind -eq 'other') { Say '   You are on a VPN or mobile connection: change DNS in that app instead.' Yellow }
            Say '   Numbers jump a little between tests: press T to test again.' DarkGray
        }
        foreach ($m in $msg) { Say-Parts '   ' White $m[1] $m[0] }
        $msg = @()
        Say ''
        $keys = @('f', 'n', 'esc', '?')
        $opts = @()
        if ($canSet) { $keys += '1', '2', '3', '4'; $opts += '1-4', 'Use this DNS' }
        if ($canSet -and $old) { $keys += 'o' }
        $opts += 'F', 'Flush DNS'
        if ($info.IfIndex) { $keys += 't'; $opts += 'T', 'Test again' }
        $opts += '?', 'Help', 'N', 'Back'
        Show-Keys @opts
        $k = Read-Choice $keys
        if ($k -eq '?') { Show-DnsHelp; continue }
        if ($k -eq 't') { $speed = $null; continue }
        if ($k -eq 'f') {
            $c = Clear-DnsCache
            $msg += , @('Green', ('DNS cache flushed: Windows forgot {0} remembered addresses.' -f $c))
            continue
        }
        if ($k -eq 'n' -or $k -eq 'esc') { return }

        # Change the DNS
        $id = if ($k -eq 'o') { 'old' } else { $script:DnsList[[int]$k - 1].Id }
        $name = if ($k -eq 'o') { 'your old DNS' } else { $script:DnsList[[int]$k - 1].Name }
        if ($id -eq $info.Id) { $msg += , @('Green', ($name + ' is already in use.')); continue }
        if (-not (Ask-YesNo ('Switch the DNS of {0} to {1}?' -f $info.Alias, $name))) { continue }
        $a = Get-DnsAnswer (Set-DnsChoice $id) $name $(if ($old) { [string]$old.Net } else { '' })
        $msg += , @($(if ($a.Good) { 'Green' } else { 'Yellow' }), ($a.Title + '.'))
        foreach ($l in (Format-Wrap $a.Text)) { $msg += , @('DarkGray', $l) }
    }
}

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

# ------------------------------------------------------------- update check --

$script:RepoApi = 'https://api.github.com/repos/iTempzy/RigCare/releases/tags/v{0}'
$script:RepoPage = 'https://github.com/iTempzy/RigCare/releases/latest'

# Asks GitHub for the newest version number, each time RigCare opens. The page of the
# newest release answers with its address, which ends with the number, so this is a
# tiny question. Nothing about you or your PC is sent. It runs in the
# background, so a slow or missing internet never holds up the menu. Any
# problem (no internet, GitHub down) is ignored: the menu just shows no update line.
$script:UpdJob = $null
function Start-UpdateCheck {
    if ($script:UpdJob) { return }
    $code = {
        param([string]$Url)
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            $req = [Net.HttpWebRequest]::Create($Url)
            $req.UserAgent = 'RigCare-by-Temp'
            $req.Method = 'HEAD'
            $req.AllowAutoRedirect = $false
            $req.Timeout = 8000
            $req.ReadWriteTimeout = 8000
            $resp = $req.GetResponse()
            try { $to = [string]$resp.Headers['Location'] } finally { $resp.Close() }
            $m = [regex]::Match($to, '^https://github\.com/iTempzy/RigCare/releases/tag/v(\d{1,5}(\.\d{1,5}){1,3})$')
            if ($m.Success) { return $m.Groups[1].Value }
        } catch {}
        return ''
    }
    $ps = [PowerShell]::Create()
    [void]$ps.AddScript($code.ToString()).AddArgument($script:RepoPage)
    $script:UpdJob = [pscustomobject]@{ Ps = $ps; Handle = $ps.BeginInvoke() }
}

# Takes the answer once it is there (waits at most $WaitMs) and saves it
function Receive-UpdateCheck([int]$WaitMs = 0) {
    $j = $script:UpdJob
    if (-not $j) { return }
    if (-not $j.Handle.IsCompleted -and $WaitMs -gt 0) { [void]$j.Handle.AsyncWaitHandle.WaitOne($WaitMs) }
    if (-not $j.Handle.IsCompleted) { return }
    $script:UpdJob = $null
    $v = ''
    try { $v = [string](@($j.Ps.EndInvoke($j.Handle)) | Select-Object -Last 1) } catch {}
    try { $j.Ps.Dispose() } catch {}
    # Only a real answer counts as checked
    $script:UpdFailed = ($v -notmatch '^\d+(\.\d+){1,3}$')
    if (-not $script:UpdFailed) {
        $s = Get-State
        $s.LastUpdateCheck = (Get-Date).ToString('s')
        $s.LatestVersion = $v
        Save-State $s
    }
}

function Update-LatestVersion([int]$WaitMs = 9000) {
    Start-UpdateCheck
    Receive-UpdateCheck $WaitMs
}

# '1.3' and '1.3.0' are the same version: fill the missing parts with 0
function ConvertTo-Version4([string]$V) {
    $p = @($V.Split('.') | ForEach-Object { [int]$_ })
    while ($p.Count -lt 4) { $p += 0 }
    return New-Object Version $p[0], $p[1], $p[2], $p[3]
}

# The newer version's number, or '' when this one is the newest
function Get-NewerVersion {
    $v = [string](Get-State).LatestVersion
    if (-not $v) { return '' }
    try { if ((ConvertTo-Version4 $v) -gt (ConvertTo-Version4 $script:Version)) { return $v } } catch {}
    return ''
}

# ------------------------------------------------------------------ [7] tips --

function Show-Tips {
    Show-Screen 'TIPS'
    Say '   WHEN TO RUN WHAT' Cyan
    Show-Row 'Quick Boost' 'once a month: cleanup, shaders and tweaks in one' White Gray 18
    Show-Row 'Game Check' 'when a game stutters, lags or will not start' White Gray 18
    Show-Row 'PC Cleanup' 'once a month, or when a drive is almost full' White Gray 18
    Show-Row 'Shader Cleanup' 'every 3 months, or after a big GPU driver update' White Gray 18
    Show-Row 'Speed Tweaks' 'once, and again after a big Windows update' White Gray 18
    Show-Row 'Startup Apps' 'when your PC starts slowly' White Gray 18
    Show-Row 'Bloatware' 'once, on a new PC or after a big Windows update' White Gray 18
    Show-Row 'Health scan' 'when Windows crashes or acts strange (PC Cleanup > H)' White Gray 18
    Show-Row 'Flush DNS' "when a site or game server won't load (Game Check > 4)" White Gray 18
    Show-Row 'Restart your PC' 'once a week. Use Restart, not Shut down:' White Gray 18
    Say '                       Shut down does not fully reset Windows.' DarkGray
    Say ''
    Say '   BEFORE YOU CLEAN' Cyan
    Say '   Save your work. Open apps keep their caches locked: PC Cleanup can'
    Say '   close them for you (press C there), or close them yourself, also from'
    Say '   the tray next to the clock.'
    Say ''
    Say "   DON'T" Cyan
    Say-Parts '   x  ' Red 'Use "RAM cleaner", "registry cleaner" or "PC booster" apps:' Gray
    Say '      they make PCs slower or less stable.'
    Say-Parts '   x  ' Red 'Clean every day: caches help apps open faster. Monthly is perfect.' Gray
    Say-Parts '   x  ' Red 'Delete things inside the Windows folder by hand.' Gray
    Say-Parts '   x  ' Red 'Copy "FPS boost" registry tweaks from videos: most do nothing,' Gray
    Say '      some break things. The ones in Speed Tweaks are the ones that work.'
    Say ''
    Say '   NEVER TOUCHED BY THIS TOOL' Cyan
    Say '   Your files (Desktop, Documents, Downloads, Pictures, Videos), game'
    Say '   saves, passwords, logins, browser history and bookmarks, Spotify songs.'
    Say ''
    Show-Keys 'U' 'Check for app updates (only lists them)' 'Esc' 'Back'
    if ((Read-Choice @('u', 'n', 'esc', 'enter', ' ')) -eq 'u') { Show-AppUpdates }
}

# Lists app updates with winget (built into Windows 10 and 11). Read-only:
# nothing is downloaded or installed.
function Show-AppUpdates {
    Show-Screen 'APP UPDATES' $true
    $wg = Get-Command winget.exe -ErrorAction SilentlyContinue
    if (-not $wg) {
        Say '   winget is not available for this account. Install "App Installer" from' Yellow
        Say '   the Microsoft Store, or update apps from inside each app.' Yellow
        Wait-Back
        return
    }
    Say '   Asking winget which apps have a newer version (this only lists them)...' DarkGray
    if ($script:U.Other) { Say '   This window runs as the admin account: apps installed only for your own' DarkGray
                           Say '   account may not show here.' DarkGray }
    Say ''
    $code = 0
    try { & $wg.Source upgrade --source winget --disable-interactivity; $code = $LASTEXITCODE } catch { $code = -1 }
    if (@(0, -1978335212, -1978335189) -notcontains $code) {
        Say ''
        Say ('   winget could not check for updates (code 0x{0:X8}). Try again later.' -f $code) Yellow
    }
    Say ''
    Say '   Nothing was installed. To update an app: open it and use its own update' DarkGray
    Say '   button, or type  winget upgrade "App Name"  in a terminal.' DarkGray
    Wait-Back
}

# ------------------------------------------------------------------ menu --

function Show-Status([string]$Label, $Days, [int]$Every, [string]$Key) {
    Write-Host ('   {0,-17}' -f $Label) -ForegroundColor Gray -NoNewline
    if ($null -eq $Days) {
        Write-Host ('{0,-13}' -f 'never run') -ForegroundColor Yellow -NoNewline
        Write-Host ('press ' + $Key + ' to start') -ForegroundColor DarkGray
        return
    }
    if ($Days -ge $Every) {
        Write-Host ('{0,-13}' -f (Get-AgoText $Days)) -ForegroundColor Red -NoNewline
        Write-Host 'time to run it again' -ForegroundColor Red
        return
    }
    Write-Host ('{0,-13}' -f (Get-AgoText $Days)) -ForegroundColor Green -NoNewline
    Write-Host ('next: around ' + (Get-DateText ((Get-Date).AddDays($Every - $Days)))) -ForegroundColor DarkGray
}

function Show-Menu {
    # Kept short (under 30 lines), so it fits a normal window without scrolling
    try { Clear-Host } catch {}
    Show-Logo
    Show-Line
    foreach ($d in Get-Drives) {
        $size = [double]$d.Size; $free = [double]$d.FreeSpace
        $w = 24
        $f = [int][math]::Round($w * ($size - $free) / $size)
        $col = if ($free / $size -lt 0.10) { 'Red' } elseif ($free / $size -lt 0.20) { 'Yellow' } else { 'Green' }
        Write-Host ('   ' + $d.DeviceID + '  ') -ForegroundColor White -NoNewline
        Write-Host ($script:BLK * $f) -ForegroundColor $col -NoNewline
        Write-Host ($script:SHD * ($w - $f)) -ForegroundColor DarkGray -NoNewline
        Write-Host ('  {0} free' -f (Format-Size $free)) -ForegroundColor White -NoNewline
        Write-Host (' of {0}' -f (Format-Size $size)) -ForegroundColor DarkGray
    }
    Show-Line
    $s = Get-State
    Show-Status 'PC Cleanup' (Get-DaysSince $s.LastPc) 30 '1'
    Show-Status 'Shader Cleanup' (Get-DaysSince $s.LastShader) 90 '2'
    Write-Host ('   {0,-17}' -f 'Speed Tweaks') -ForegroundColor Gray -NoNewline
    $td = Get-DaysSince $s.LastTweaks
    if ($null -eq $td) {
        Write-Host ('{0,-13}' -f 'not applied') -ForegroundColor Yellow -NoNewline
        Write-Host 'press 3 for the PC check and tweaks' -ForegroundColor DarkGray
    } else {
        Write-Host ('{0,-13}' -f (Get-AgoText $td)) -ForegroundColor Green -NoNewline
        Write-Host 'applied (revert any time in 3)' -ForegroundColor DarkGray
    }
    if ([double]$s.TotalFreed -gt 0) {
        Write-Host ('   {0,-17}' -f 'Freed so far') -ForegroundColor Gray -NoNewline
        Write-Host (Format-Size ([double]$s.TotalFreed)) -ForegroundColor Cyan
    }
    Show-Line
    Say-Parts '   [' DarkGray 'Q' Cyan ']  ' DarkGray 'Quick Boost       ' Green 'not sure? start here: the safe basics in one go' DarkGray
    Say-Parts '   [' DarkGray '1' Cyan ']  ' DarkGray 'PC Cleanup        ' White 'temp files, caches, leftovers + Windows health scan' DarkGray
    Say-Parts '   [' DarkGray '2' Cyan ']  ' DarkGray 'Shader Cleanup    ' White 'old GPU shader files your games stopped using' DarkGray
    Say-Parts '   [' DarkGray '3' Cyan ']  ' DarkGray 'Speed Tweaks      ' White 'PC check + gaming tweaks (revert any time)' DarkGray
    Say-Parts '   [' DarkGray '4' Cyan ']  ' DarkGray 'Startup Apps      ' White 'choose what starts with Windows' DarkGray
    Say-Parts '   [' DarkGray '5' Cyan ']  ' DarkGray 'Remove Bloatware  ' White 'preinstalled apps you never use' DarkGray
    Say-Parts '   [' DarkGray '6' Cyan ']  ' DarkGray 'Game Check        ' White 'slow apps, internet + DNS, game files' DarkGray
    Say-Parts '   [' DarkGray '7' Cyan ']  ' DarkGray 'Tips              ' White 'what to run and when, app update check' DarkGray
    Say-Parts '   [' DarkGray '0' Cyan ']  ' DarkGray 'Exit' White
    try { Receive-UpdateCheck } catch {}
    $newer = Get-NewerVersion
    if ($newer) {
        Say ''
        Say-Parts '   New: RigCare v' Yellow $newer Yellow ' is out. Press ' White 'U' Cyan ' to open the download page.' White
    }
}

function Start-Main {
    $script:U = Get-TargetUser
    $script:StateFile = Join-Path (Get-DataFolder $script:U.Local) 'state.json'
    try { $Host.UI.RawUI.WindowTitle = 'RigCare - made by Temp' } catch {}
    try { [Console]::CursorVisible = $false } catch {}
    try { Update-LatestVersion 1500 } catch {}
    try {
        while ($true) {
            Show-Menu
            $keys = @('q', '1', '2', '3', '4', '5', '6', '7', '0', 'esc')
            if (Get-NewerVersion) { $keys += 'u' }
            $k = Read-Choice $keys
            if ($k -eq '0' -or $k -eq 'esc') { return }
            try {
                if ($k -eq 'q') { Invoke-QuickBoost }
                elseif ($k -eq 'u') { Open-ForUser $script:RepoPage }
                elseif ($k -eq '1') { Invoke-PcCleanup }
                elseif ($k -eq '2') { Invoke-ShaderCleanup }
                elseif ($k -eq '3') { Invoke-SpeedTweaks }
                elseif ($k -eq '4') { Show-StartupApps }
                elseif ($k -eq '5') { Show-Bloatware }
                elseif ($k -eq '6') { Show-GameCheck }
                elseif ($k -eq '7') { Show-Tips }
            } catch {
                Say ''
                Say ('   Something went wrong: ' + $_.Exception.Message) Red
                Wait-Back
            }
        }
    } finally { try { [Console]::CursorVisible = $true } catch {} }
}

# =============================================================================
#  PART 2: the lists. Tweaks, apps, repairs and Windows features. Plain data:
#  nothing here does anything by itself.
# =============================================================================

# ---- tweaks. Each value: hive, key, name, type, value when ON, Windows' own value
# ($null = the value is not there). Each one was checked against Microsoft's
# documentation or Windows' own files, by two separate checks, in December 2026.
$script:TweakGroups = @('Games and speed', 'Ads and suggestions', 'Privacy', 'Search', 'AI', 'Taskbar and Start', 'File Explorer', 'Look and feel', 'Windows and power')
$script:TweakData = @(
    @{ Id = 'adid'; Name = 'No advertising ID'; Group = 'Ads and suggestions'; Level = 'safe'; Rec = $true; Apply = 'now'; Pol = @('SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo', 'DisabledByGroupPolicy'); Keep = $true
       Why = 'Apps can not follow what you like across apps.'
       Does = 'Stops Windows apps from using your personal ad number to follow what you like across apps.'
       Notice = 'Nothing changes on screen. You may still see ads in apps, but they are not matched to you.'; Down = 'Ads in apps can be less relevant. It does not reduce how many ads you see.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo', 'Enabled', 'DWord', 0, 1)) },
    @{ Id = 'tailored'; Name = 'No personalized offers'; Group = 'Ads and suggestions'; Level = 'safe'; Rec = $true; Apply = 'now'; Keep = $true
       Why = 'Microsoft does not use your diagnostic data to pick offers.'
       Does = 'Stops Microsoft from using your diagnostic data to pick tips, ads and offers for you.'
       Notice = 'Tips and offers that still appear are general, not based on what you do on the PC.'; Down = 'None for most people. Tips can be less relevant.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Privacy', 'TailoredExperiencesWithDiagnosticDataEnabled', 'DWord', 0, 1)) },
    @{ Id = 'silentapps'; Name = 'No apps installed on their own'; Group = 'Ads and suggestions'; Level = 'safe'; Rec = $true; Apply = 'now'
       Why = 'Windows stops adding promoted apps and games.'
       Does = 'Stops Windows from quietly adding promoted apps and games to your Start menu.'
       Notice = 'New promoted apps you did not ask for no longer appear.'; Down = 'None. Apps that are already there stay until you remove them.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager', 'SilentInstalledAppsEnabled', 'DWord', 0, 1)) },
    @{ Id = 'startads'; Name = 'No tips or app ads in Start'; Group = 'Ads and suggestions'; Level = 'safe'; Rec = $true; Apply = 'explorer'; Min = 22621
       Why = 'Start shows only your own files and apps.'
       Does = 'Removes tips, app promotions and suggested apps from the Start menu.'
       Notice = 'The Recommended (or Recent) part of Start shows only your own files and apps.'; Down = 'None for most people.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'Start_IrisRecommendations', 'DWord', 0, $null)) },
    @{ Id = 'startaccount'; Name = 'No account notices in Start'; Group = 'Ads and suggestions'; Level = 'safe'; Rec = $false; Apply = 'explorer'; Min = 22621
       Why = 'No "back up your PC" dot on your picture.'
       Does = 'Removes Microsoft account reminders from your profile picture in Start, such as "back up your PC" or "sign in".'
       Notice = 'No more dot or message on your picture in the Start menu.'; Down = 'You could miss a real account message, for example that your cloud storage is full.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'Start_AccountNotifications', 'DWord', 0, $null)) },
    @{ Id = 'startsites'; Name = 'No websites in the Start menu'; Group = 'Ads and suggestions'; Level = 'safe'; Rec = $true; Apply = 'explorer'; Min = 22621
       Why = 'Start does not show sites from your browsing history.'
       Does = 'Stops Start from showing websites taken from your browsing history.'
       Notice = 'Only apps and files appear in the Recommended part of Start.'; Down = 'None for most people.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'Start_RecoPersonalizedSites', 'DWord', 0, $null)) },
    @{ Id = 'startads10'; Name = 'No app suggestions in Start'; Group = 'Ads and suggestions'; Level = 'safe'; Rec = $true; Apply = 'signout'; Min = 16299; Max = 19045
       Why = 'No suggested Store apps in the Start list.'
       Does = 'Removes the suggested Store apps that Windows 10 puts in the Start menu.'
       Notice = 'No more "Suggested" app in the Start list.'; Down = 'None for most people.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager', 'SystemPaneSuggestionsEnabled', 'DWord', 0, 1)
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager', 'SubscribedContent-338388Enabled', 'DWord', 0, $null)) },
    @{ Id = 'locktips'; Name = 'No tips or ads on the lock screen'; Group = 'Ads and suggestions'; Level = 'safe'; Rec = $true; Apply = 'signout'
       Why = 'Only your picture and the clock.'
       Does = 'Removes the "fun facts, tips and tricks" text from the lock screen.'
       Notice = 'The lock screen shows only your picture, the clock and your own widgets.'; Down = 'If your lock screen is set to Windows Spotlight, its picture facts can still show. Choose Picture instead.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager', 'RotatingLockScreenOverlayEnabled', 'DWord', 0, 1)) },
    @{ Id = 'tips'; Name = 'No Windows tips pop-ups'; Group = 'Ads and suggestions'; Level = 'safe'; Rec = $true; Apply = 'now'
       Why = 'Fewer pop-ups in the corner. App notifications stay.'
       Does = 'Stops the pop-ups with tips and suggestions about using Windows.'
       Notice = 'Fewer pop-ups in the bottom right corner. Normal app notifications still work.'; Down = 'Beginners may miss a helpful tip.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager', 'SoftLandingEnabled', 'DWord', 0, 1)
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager', 'SubscribedContent-338389Enabled', 'DWord', 0, 1)) },
    @{ Id = 'welcome'; Name = 'No welcome page after updates'; Group = 'Ads and suggestions'; Level = 'safe'; Rec = $true; Apply = 'now'; Min = 15063
       Why = 'You go straight to your desktop.'
       Does = 'Stops the ''what''s new and suggested'' page that opens after some updates.'
       Notice = 'After an update you go straight to your desktop.'; Down = 'You will not be shown new Windows features.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager', 'SubscribedContent-310093Enabled', 'DWord', 0, $null)) },
    @{ Id = 'finishsetup'; Name = 'No "finish setting up your PC" screens'; Group = 'Ads and suggestions'; Level = 'safe'; Rec = $true; Apply = 'signout'; Min = 18362
       Why = 'No full-screen offers when you sign in.'
       Does = 'Stops, in most cases, the full-screen page that asks you to finish setting up your PC and offers OneDrive, Microsoft 365 and more.'
       Notice = 'No more setup page with "Remind me in 3 days" when you sign in. It can still come back after a big update.'; Down = 'None. You can still set these things up yourself in Settings.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement', 'ScoobeSystemSettingEnabled', 'DWord', 0, $null)) },
    @{ Id = 'settingsads'; Name = 'No suggestions in Settings'; Group = 'Ads and suggestions'; Level = 'safe'; Rec = $true; Apply = 'now'; Min = 16299
       Why = 'No Microsoft 365 or Game Pass cards.'
       Does = 'Removes suggested content and offers from the Settings app.'
       Notice = 'The Settings home page looks calmer, with fewer cards for Microsoft 365 or Game Pass.'; Down = 'None for most people.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager', 'SubscribedContent-338393Enabled', 'DWord', 0, $null)
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager', 'SubscribedContent-353694Enabled', 'DWord', 0, $null)
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager', 'SubscribedContent-353696Enabled', 'DWord', 0, $null)) },
    @{ Id = 'settingsaccount'; Name = 'No account notices in Settings'; Group = 'Ads and suggestions'; Level = 'safe'; Rec = $false; Apply = 'now'; Min = 22621
       Why = 'No account banners in the Settings app.'
       Does = 'Removes Microsoft account messages from the Settings app.'
       Notice = 'No more banners about your account, backup or storage in Settings.'; Down = 'You could miss a real message about your account or a payment.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\SystemSettings\AccountNotifications', 'EnableAccountNotifications', 'DWord', 0, $null)) },
    @{ Id = 'explorerads'; Name = 'No sync app banners in Explorer'; Group = 'Ads and suggestions'; Level = 'safe'; Rec = $true; Apply = 'explorer'; Min = 14393
       Why = 'No OneDrive offers above your files.'
       Does = 'Stops OneDrive and other sync apps from showing banners in Explorer.'
       Notice = 'No more OneDrive offers above your files.'; Down = 'You also miss real notices from a sync app inside Explorer. Its tray icon still warns you.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'ShowSyncProviderNotifications', 'DWord', 0, $null)) },
    @{ Id = 'diagdata'; Name = 'Send only the required diagnostic data'; Group = 'Privacy'; Level = 'safe'; Rec = $true; Apply = 'restart'; Min = 18362; Pol = @('SOFTWARE\Policies\Microsoft\Windows\DataCollection', 'AllowTelemetry'); Keep = $true
       Why = 'The optional part, such as browsing and app use, stays off.'
       Does = 'Turns off the optional diagnostic data, such as browsing in Edge, app use and larger crash reports. The small required part stays on.'
       Notice = 'In Settings, "Send optional diagnostic data" shows as off.'; Down = 'You cannot join the Windows Insider program while it is off.'
       Reg = @(
           , @('HKLM', 'SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection', 'AllowTelemetry', 'Upto', 1, 1)
           , @('HKLM', 'SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection', 'MaxTelemetryAllowed', 'Upto', 1, 1)) },
    @{ Id = 'feedback'; Name = 'Never ask for feedback'; Group = 'Privacy'; Level = 'safe'; Rec = $true; Apply = 'now'
       Why = 'No more small surveys.'
       Does = 'Stops Windows from asking you to rate it or answer small surveys.'
       Notice = 'No more feedback pop-ups. "Feedback frequency" in Settings shows Never.'; Down = 'None for most people.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Siuf\Rules', 'NumberOfSIUFInPeriod', 'DWord', 0, $null)
           , @('HKCU', 'Software\Microsoft\Siuf\Rules', 'PeriodInNanoSeconds', 'DWord', 0, $null)) },
    @{ Id = 'typing'; Name = 'Do not send typing samples'; Group = 'Privacy'; Level = 'safe'; Rec = $true; Apply = 'now'; Min = 17134; Keep = $true
       Why = 'What you type is not sent to improve suggestions.'
       Does = 'Stops Windows from sending samples of your typing and handwriting to Microsoft.'
       Notice = 'Nothing changes when you type.'; Down = 'None for most people.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Input\TIPC', 'Enabled', 'DWord', 0, $null)) },
    @{ Id = 'apptracking'; Name = 'Do not track which apps you open'; Group = 'Privacy'; Level = 'safe'; Rec = $false; Apply = 'explorer'
       Why = 'Start stops counting your most used apps.'
       Does = 'Stops Windows from counting which apps you open to sort Start and search.'
       Notice = 'The "Most used" apps list in Start goes away.'; Down = 'Search puts your favorite apps on top less often, and the Run box (Windows key + R) stops remembering what you typed.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'Start_TrackProgs', 'DWord', 0, 1)) },
    @{ Id = 'dictionary'; Name = 'No personal typing dictionary'; Group = 'Privacy'; Level = 'safe'; Rec = $false; Apply = 'signout'
       Why = 'Windows does not learn your words and names.'
       Does = 'Stops Windows from learning your words, names and handwriting to build a personal dictionary.'
       Notice = 'Word suggestions no longer learn from what you type.'; Down = 'Suggestions and handwriting get less accurate, mostly on tablets and with the touch keyboard.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\InputPersonalization', 'RestrictImplicitTextCollection', 'DWord', 1, 0)
           , @('HKCU', 'Software\Microsoft\InputPersonalization', 'RestrictImplicitInkCollection', 'DWord', 1, 0)
           , @('HKCU', 'Software\Microsoft\InputPersonalization\TrainedDataStore', 'HarvestContacts', 'DWord', 0, 1)
           , @('HKCU', 'Software\Microsoft\Personalization\Settings', 'AcceptedPrivacyPolicy', 'DWord', 0, 1)) },
    @{ Id = 'speech'; Name = 'No online speech recognition'; Group = 'Privacy'; Level = 'safe'; Rec = $false; Apply = 'now'; Min = 18362; Keep = $true
       Why = 'Your voice is not sent to Microsoft to turn it into text.'
       Does = 'Stops Windows from sending your voice to Microsoft to turn it into text.'
       Notice = 'Voice typing (Windows key + H) may ask you to turn it on again.'; Down = 'Voice typing and apps that use Microsoft''s online speech stop working. Speech tools that work on the PC itself still work.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy', 'HasAccepted', 'DWord', 0, $null)) },
    @{ Id = 'languages'; Name = 'Do not hand out your language list'; Group = 'Privacy'; Level = 'safe'; Rec = $false; Apply = 'now'
       Why = 'Websites can not read which languages you use.'
       Does = 'Stops Windows from giving websites the list of languages you use.'
       Notice = 'Most people see no change. Chrome, Edge and Firefox send their own language list, which you change inside the browser.'; Down = 'Sites may choose the wrong language, which is annoying if you use more than one.'
       Reg = @(
           , @('HKCU', 'Control Panel\International\User Profile', 'HttpAcceptLanguageOptOut', 'DWord', 1, $null)) },
    @{ Id = 'timeline'; Name = 'No activity history (Timeline)'; Group = 'Privacy'; Level = 'care'; Rec = $false; Apply = 'restart'; Min = 16299; Max = 19045
       Why = 'Windows does not keep a list of what you opened.'
       Does = 'Stops Windows from keeping a list of the apps, files and pages you opened.'
       Notice = 'Timeline (Windows key + Tab) stops filling up.'; Down = 'Settings says the page is managed by your organization. Clipboard sync between your devices may stop working.'
       Reg = @(
           , @('HKLM', 'SOFTWARE\Policies\Microsoft\Windows\System', 'EnableActivityFeed', 'DWord', 0, $null)
           , @('HKLM', 'SOFTWARE\Policies\Microsoft\Windows\System', 'PublishUserActivities', 'DWord', 0, $null)
           , @('HKLM', 'SOFTWARE\Policies\Microsoft\Windows\System', 'UploadUserActivities', 'DWord', 0, $null)) },
    @{ Id = 'sharing'; Name = 'Do not share updates with other PCs'; Group = 'Privacy'; Level = 'safe'; Rec = $false; Apply = 'now'; Min = 19041; Need = 'domode'; Pol = @('SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization', 'DODownloadMode')
       Why = 'Your upload stays free while updates download.'
       Does = 'Your PC gets updates only from Microsoft and never sends pieces of them to other PCs.'
       Notice = 'Nothing on screen. Your upload stays free while updates download.'; Down = 'If you have several PCs at home, each one downloads the full update by itself.'
       Reg = @() },
    @{ Id = 'highlights'; Name = 'No search highlights'; Group = 'Search'; Level = 'safe'; Rec = $false; Apply = 'explorer'; Min = 19041; Page = 'ms-settings:search-permissions'
       Why = 'No daily pictures and news in the search box.'
       Does = 'Removes the daily pictures, news and trends from Windows search.'
       Notice = 'The search box has no little drawing, and search opens with your own recent items.'; Down = 'None for most people.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\SearchSettings', 'IsDynamicSearchBoxEnabled', 'DWord', 0, $null)
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Feeds\DSB', 'ShowDynamicContent', 'DWord', 0, $null, 'win10')) },
    @{ Id = 'websearch'; Name = 'No web results in search'; Group = 'Search'; Level = 'safe'; Rec = $false; Apply = 'now'; Min = 26100; Ubr = 9278; Page = 'ms-settings:search-permissions'
       Why = 'Search looks only on your PC.'
       Does = 'Stops Windows search from showing Bing results. Your search looks only on your PC.'
       Notice = 'When you type in Start you see apps, settings and files, not web links.'; Down = 'You need to open your browser to search the web. Microsoft adds this step by step. If Start still shows them after this, your Windows does not have the switch yet.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\SearchSettings', 'IsWebSuggestionsEnabled', 'DWord', 0, $null)) },
    @{ Id = 'storesearch'; Name = 'No Store apps in search'; Group = 'Search'; Level = 'safe'; Rec = $false; Apply = 'now'; Min = 26100; Ubr = 9278; Page = 'ms-settings:search-permissions'
       Why = 'Only apps you already have.'
       Does = 'Stops Windows search from offering Microsoft Store apps you do not have.'
       Notice = 'Search shows only apps that are on your PC.'; Down = 'You need to open the Store to look for new apps. Microsoft adds this step by step. If Start still shows them after this, your Windows does not have the switch yet.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\SearchSettings', 'IsStoreSuggestionsEnabled', 'DWord', 0, $null)) },
    @{ Id = 'websearchold'; Name = 'No web results in search (older way)'; Group = 'Search'; Level = 'care'; Rec = $false; Apply = 'restart'; Min = 19041; Unless = 'websearch'
       Why = 'Search looks only on your PC.'
       Does = 'Stops Bing results when you search in Start.'
       Notice = 'When you type in Start you see apps, settings and files, not web links.'; Down = 'File Explorer also stops remembering and suggesting your old searches.'
       Reg = @(
           , @('HKCU', 'Software\Policies\Microsoft\Windows\Explorer', 'DisableSearchBoxSuggestions', 'DWord', 1, $null)) },
    @{ Id = 'askcopilot'; Name = 'Hide "Ask Copilot" on the taskbar'; Group = 'AI'; Level = 'safe'; Rec = $false; Apply = 'explorer'; Min = 26100
       Why = 'The normal search box comes back.'
       Does = 'Hides the "Ask Copilot" box that some PCs have on the taskbar.'
       Notice = 'The Ask Copilot box disappears and the normal search comes back.'; Down = 'None. You can still open the Copilot app if you have it.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'TaskbarCompanion', 'DWord', 0, $null)) },
    @{ Id = 'recall'; Name = 'Block Recall from saving snapshots'; Group = 'AI'; Level = 'care'; Rec = $false; Apply = 'restart'; Min = 26100
       Why = 'Recall is told not to store pictures of your screen.'
       Does = 'Tells Windows not to save pictures of your screen for Recall. Only Copilot+ PCs have Recall; on other PCs this changes nothing.'
       Notice = 'In Settings, the Recall snapshot switch is off and locked.'; Down = 'If you use Recall now, all your saved snapshots are DELETED and undo does not bring them back. Settings also says it is managed by your organization.'
       Reg = @(
           , @('HKLM', 'SOFTWARE\Policies\Microsoft\Windows\WindowsAI', 'DisableAIDataAnalysis', 'DWord', 1, $null)) },
    @{ Id = 'clicktodo'; Name = 'No Click to Do'; Group = 'AI'; Level = 'safe'; Rec = $false; Apply = 'signout'; Min = 26100
       Why = 'Windows key + click does not open the AI menu.'
       Does = 'Turns off the AI menu that reads what is on your screen when you press Windows key + click.'
       Notice = 'Windows key + click no longer opens the AI menu.'; Down = 'You lose quick actions such as copying text out of a picture on the screen.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\Shell\ClickToDo', 'DisableClickToDo', 'DWord', 1, $null)) },
    @{ Id = 'paintai'; Name = 'No AI pictures in Paint'; Group = 'AI'; Level = 'safe'; Rec = $false; Apply = 'now'; Min = 22621
       Why = 'No Image Creator, Cocreator or generative fill.'
       Does = 'Turns off Image Creator and Cocreator in Paint, and generative fill where Paint supports the setting.'
       Notice = 'The AI picture buttons stop working or disappear. Other AI tools in Paint can stay.'; Down = 'You cannot make pictures with AI in Paint.'
       Reg = @(
           , @('HKLM', 'SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint', 'DisableImageCreator', 'DWord', 1, $null)
           , @('HKLM', 'SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint', 'DisableCocreator', 'DWord', 1, $null)
           , @('HKLM', 'SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint', 'DisableGenerativeFill', 'DWord', 1, $null)) },
    @{ Id = 'notepadai'; Name = 'No AI in Notepad'; Group = 'AI'; Level = 'safe'; Rec = $false; Apply = 'now'; Min = 22621
       Why = 'No Copilot button in Notepad.'
       Does = 'Turns off the AI writing tools in Notepad.'
       Notice = 'The Copilot button in Notepad stops working or disappears.'; Down = 'You cannot rewrite or shorten text with AI in Notepad.'
       Reg = @(
           , @('HKLM', 'SOFTWARE\Policies\WindowsNotepad', 'DisableAIFeatures', 'DWord', 1, $null)) },
    @{ Id = 'endtask'; Name = '"End task" when you right-click the taskbar'; Group = 'Taskbar and Start'; Level = 'safe'; Rec = $true; Apply = 'explorer'; Min = 22631
       Why = 'Close a frozen app without Task Manager.'
       Does = 'Adds "End task" when you right-click an open app on the taskbar.'
       Notice = 'A frozen app can be closed in two clicks, without Task Manager.'; Down = 'It closes the app at once. Unsaved work in that app is lost.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarDeveloperSettings', 'TaskbarEndTask', 'DWord', 1, $null)) },
    @{ Id = 'taskbarleft'; Name = 'Taskbar icons on the left'; Group = 'Taskbar and Start'; Level = 'safe'; Rec = $false; Apply = 'explorer'; Min = 22000
       Why = 'Like Windows 10.'
       Does = 'Moves Start and the taskbar icons to the left, like Windows 10.'
       Notice = 'The Start button sits in the bottom left corner.'; Down = 'None. It is a matter of taste.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'TaskbarAl', 'DWord', 0, 1)) },
    @{ Id = 'taskview'; Name = 'Hide the Task View button'; Group = 'Taskbar and Start'; Level = 'safe'; Rec = $false; Apply = 'explorer'; Pol = @('SOFTWARE\Policies\Microsoft\Windows\Explorer', 'HideTaskViewButton')
       Why = 'Windows key + Tab still works.'
       Does = 'Removes the Task View button from the taskbar.'
       Notice = 'One icon less next to Search.'; Down = 'Use Win+Tab instead. The shortcut still works.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'ShowTaskViewButton', 'DWord', 0, $null)) },
    @{ Id = 'applabels'; Name = 'Show app names on the taskbar'; Group = 'Taskbar and Start'; Level = 'safe'; Rec = $false; Apply = 'explorer'; Min = 22631; Win10 = $true
       Why = 'Every window gets its own button with its name.'
       Does = 'Each window gets its own taskbar button with its name.'
       Notice = 'Wide buttons with text instead of stacked icons.'; Down = 'The taskbar fills up faster when many windows are open.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'TaskbarGlomLevel', 'DWord', 2, $null)
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'MMTaskbarGlomLevel', 'DWord', 2, $null)) },
    @{ Id = 'seconds'; Name = 'Seconds in the taskbar clock'; Group = 'Taskbar and Start'; Level = 'safe'; Rec = $false; Apply = 'explorer'; Min = 22631; Win10 = $true
       Why = 'The clock ticks every second.'
       Does = 'Shows hours, minutes and seconds in the taskbar clock.'
       Notice = 'The clock ticks every second.'; Down = 'Uses a little more power. Windows says so itself, so skip it on a laptop battery.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'ShowSecondsInSystemClock', 'DWord', 1, $null)) },
    @{ Id = 'extensions'; Name = 'Show file name extensions'; Group = 'File Explorer'; Level = 'safe'; Rec = $true; Apply = 'explorer'
       Why = 'You see .pdf, .jpg or .exe, so fakes are easy to spot.'
       Does = 'Shows the ending of every file name, such as .pdf, .jpg or .exe.'
       Notice = 'Files read as photo.jpg instead of photo. A fake "invoice.pdf.exe" is easy to spot.'; Down = 'When you rename a file you can delete the ending by mistake. Windows warns you first.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'HideFileExt', 'DWord', 0, 1)) },
    @{ Id = 'hiddenfiles'; Name = 'Show hidden files and folders'; Group = 'File Explorer'; Level = 'safe'; Rec = $false; Apply = 'explorer'
       Why = 'Shows folders such as AppData.'
       Does = 'Shows files and folders that are marked hidden, such as AppData.'
       Notice = 'Faded icons appear in many folders.'; Down = 'More clutter, and it is easier to delete something an app needs.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'Hidden', 'DWord', 1, 2)) },
    @{ Id = 'thispc'; Name = 'Explorer opens on This PC'; Group = 'File Explorer'; Level = 'safe'; Rec = $false; Apply = 'explorer'
       Why = 'You see your drives first, not Home.'
       Does = 'New Explorer windows open on This PC (your drives) instead of Home or Quick access.'
       Notice = 'Win+E shows your drives.'; Down = 'Recent and pinned files are one click further away.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'LaunchTo', 'DWord', 1, $null)) },
    @{ Id = 'classicmenu'; Name = 'Full right-click menu'; Group = 'File Explorer'; Level = 'safe'; Rec = $false; Apply = 'explorer'; Min = 22000
       Why = 'No more "Show more options".'
       Does = 'Right-click shows the full older menu at once, without "Show more options".'
       Notice = 'The menu is plain and long, with every app''s entries.'; Down = 'You lose the new menu design. Microsoft does not document this, so a Windows update can bring the new menu back.'
       Reg = @(
           , @('HKCU', 'Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32', '(default)', 'String', '', $null)
           , @('HKCU', 'Software\Classes\CLSID\{51668040-5e31-4023-bbe3-149163bd80f1}\InprocServer32', '(default)', 'String', '', $null, 'class')) },
    @{ Id = 'compact'; Name = 'Compact view in Explorer'; Group = 'File Explorer'; Level = 'safe'; Rec = $false; Apply = 'explorer'; Min = 22000
       Why = 'More files fit on the screen.'
       Does = 'Puts less empty space between files and folders.'
       Notice = 'More files fit on the screen.'; Down = 'Harder to hit with a finger on a touch screen.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'UseCompactMode', 'DWord', 1, $null)) },
    @{ Id = 'navfollow'; Name = 'The list on the left follows your folder'; Group = 'File Explorer'; Level = 'safe'; Rec = $false; Apply = 'explorer'
       Why = 'You always see where you are.'
       Does = 'Opens the folder tree on the left to the folder you are in.'
       Notice = 'You always see where you are in the tree.'; Down = 'The left list gets long and can jump while you browse.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'NavPaneExpandToCurrentFolder', 'DWord', 1, $null)) },
    @{ Id = 'hidehome'; Name = 'Hide Home in Explorer'; Group = 'File Explorer'; Level = 'safe'; Rec = $false; Apply = 'explorer'; Min = 22621
       Why = 'A shorter list on the left.'
       Does = 'Removes "Home" from the left side of File Explorer.'
       Notice = 'The list on the left is shorter. In a few older programs Home still shows.'; Down = 'Home can still open as the start page, unless "Explorer opens on This PC" is on too.'
       Reg = @(
           , @('HKCU', 'Software\Classes\CLSID\{f874310e-b6b7-47dc-bc84-b9e6b38f5903}', 'System.IsPinnedToNameSpaceTree', 'DWord', 0, $null)) },
    @{ Id = 'hidegallery'; Name = 'Hide Gallery in Explorer'; Group = 'File Explorer'; Level = 'safe'; Rec = $false; Apply = 'explorer'; Min = 22631
       Why = 'A shorter list on the left. Your pictures stay.'
       Does = 'Removes "Gallery" from the left side of File Explorer.'
       Notice = 'The Gallery line is gone. Your pictures are not touched.'; Down = 'The Gallery photo view is no longer one click away.'
       Reg = @(
           , @('HKCU', 'Software\Classes\CLSID\{e88865ea-0e1c-4e20-9aa6-edcd0212c87c}', 'System.IsPinnedToNameSpaceTree', 'DWord', 0, $null)) },
    @{ Id = 'longpaths'; Name = 'Allow very long file paths'; Group = 'File Explorer'; Level = 'safe'; Rec = $false; Apply = 'restart'; Min = 14393
       Why = 'Fewer "path too long" errors in coding tools and mods.'
       Does = 'Lets programs that support it use paths longer than 260 characters.'
       Notice = 'Fewer "path too long" errors in coding tools, Git and some game mods.'; Down = 'Only programs made for it use this. Explorer itself can still refuse very long paths.'
       Reg = @(
           , @('HKLM', 'SYSTEM\CurrentControlSet\Control\FileSystem', 'LongPathsEnabled', 'DWord', 1, 0)) },
    @{ Id = 'dark'; Name = 'Dark mode for Windows and apps'; Group = 'Look and feel'; Level = 'safe'; Rec = $false; Apply = 'explorer'
       Why = 'Taskbar, Start, Settings and most apps.'
       Does = 'Turns the taskbar, Start, Settings and apps that support it dark.'
       Notice = 'Dark windows and a dark taskbar straight away.'; Down = 'Some older programs stay white. The wallpaper does not change.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize', 'AppsUseLightTheme', 'DWord', 0, 1)
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize', 'SystemUsesLightTheme', 'DWord', 0, 1)) },
    @{ Id = 'snap'; Name = 'No Snap layouts pop-up'; Group = 'Look and feel'; Level = 'safe'; Rec = $false; Apply = 'signout'; Min = 22000
       Why = 'Nothing pops up when you maximize or drag a window.'
       Does = 'Stops the layout boxes over the maximize button and at the top of the screen.'
       Notice = 'Nothing pops up when you go to maximize or drag a window.'; Down = 'Snap itself still works by dragging to an edge or with Win+arrows. Win+Z may still open the layouts.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'EnableSnapAssistFlyout', 'DWord', 0, $null)
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'EnableSnapBar', 'DWord', 0, $null)) },
    @{ Id = 'signinblur'; Name = 'Clear picture on the sign-in screen'; Group = 'Look and feel'; Level = 'safe'; Rec = $false; Apply = 'signout'; Min = 18362
       Why = 'No blur behind the password box.'
       Does = 'Removes the blur from the picture behind the password box.'
       Notice = 'The sign-in picture stays sharp.'; Down = 'Text can be harder to read on a busy picture. This is a Windows policy, so a Settings page may say that some settings are managed by your organization.'
       Reg = @(
           , @('HKLM', 'SOFTWARE\Policies\Microsoft\Windows\System', 'DisableAcrylicBackgroundOnLogon', 'DWord', 1, $null)) },
    @{ Id = 'menus'; Name = 'Faster submenus'; Group = 'Look and feel'; Level = 'safe'; Rec = $false; Apply = 'signout'
       Why = 'Side menus open after 0.1 instead of 0.4 seconds.'
       Does = 'Side menus open after 0.1 second instead of 0.4 second.'
       Notice = 'Older style menus feel snappier. It is not real extra speed.'; Down = 'Side menus can open by accident when the mouse passes over them.'
       Reg = @(
           , @('HKCU', 'Control Panel\Desktop', 'MenuShowDelay', 'String', '100', '400')) },
    @{ Id = 'autoplay'; Name = 'No AutoPlay for USB sticks and discs'; Group = 'Look and feel'; Level = 'safe'; Rec = $false; Apply = 'now'; Pol = @('SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer', 'NoDriveTypeAutoRun')
       Why = 'Nothing starts by itself when you plug something in.'
       Does = 'Windows does nothing by itself when you plug in a USB stick, card or disc.'
       Notice = 'No pop-up. You open the drive yourself in Explorer.'; Down = 'One extra step for people who like the pop-up or automatic photo import.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\AutoplayHandlers', 'DisableAutoplay', 'DWord', 1, 0)) },
    @{ Id = 'edgeback'; Name = 'Edge does not run in the background'; Group = 'Games and speed'; Level = 'care'; Rec = $false; Apply = 'restart'
       Why = 'Frees some memory when Edge is closed.'
       Does = 'Stops Microsoft Edge from starting with Windows and from staying open after you close it.'
       Notice = 'Less memory is used when Edge is closed.'; Down = 'Edge opens a little slower the first time, and its web apps send no notifications while it is closed. Its menu says "Managed by your organization". Without that message: Edge > Settings > System > Startup boost.'
       Reg = @(
           , @('HKLM', 'SOFTWARE\Policies\Microsoft\Edge', 'StartupBoostEnabled', 'DWord', 0, $null)
           , @('HKLM', 'SOFTWARE\Policies\Microsoft\Edge', 'BackgroundModeEnabled', 'DWord', 0, $null)) },
    @{ Id = 'startdelay'; Name = 'Startup apps open sooner'; Group = 'Games and speed'; Level = 'care'; Rec = $false; Apply = 'signout'
       Why = 'Windows does not wait before it starts them.'
       Does = 'Explorer starts your start-up apps right after sign-in instead of waiting until the PC is calm.'
       Notice = 'Apps like Discord or Steam appear earlier after sign-in. Most Store apps do not change.'; Down = 'The desktop can feel slower in the first seconds, most of all on a hard disk or an older PC. It does not make Windows start faster.'
       Reg = @(
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize', 'StartupDelayInMSec', 'DWord', 0, $null)
           , @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize', 'WaitForIdleState', 'DWord', 0, $null)) },
    @{ Id = 'faststartup'; Name = 'Shut down fully (Fast Startup off)'; Group = 'Windows and power'; Level = 'safe'; Rec = $false; Apply = 'now'; Need = 'hiber'; Pol = @('SOFTWARE\Policies\Microsoft\Windows\System', 'HiberbootEnabled')
       Why = 'Fixes some driver, dual-boot and update problems.'
       Does = '"Shut down" becomes a full shut down, and every start is a clean start.'
       Notice = 'Fixes some driver, dual-boot and update problems. Start takes a little longer.'; Down = 'Slower start, clearly so on a hard disk. A big Windows update can switch it back on.'
       Reg = @(
           , @('HKLM', 'SYSTEM\CurrentControlSet\Control\Session Manager\Power', 'HiberbootEnabled', 'DWord', 0, 1)) },
    @{ Id = 'hibernation'; Name = 'No hibernation (frees several GB)'; Group = 'Windows and power'; Level = 'care'; Rec = $false; Apply = 'now'; Need = 'desktop'
       Why = 'Deletes the big hibernation file on drive C.'
       Does = 'Removes the Hibernate option and deletes its large file from drive C.'
       Notice = 'Several GB free at once. The default file is 40% of your memory, so about 6 GB on a 16 GB PC and 13 GB on 32 GB.'; Down = 'No Hibernate and no Fast Startup. If the power fails while the PC sleeps, unsaved work is lost.'
       Reg = @() },
    @{ Id = 'numlock'; Name = 'Num Lock on at start'; Group = 'Windows and power'; Level = 'safe'; Rec = $false; Apply = 'restart'; Need = 'desktop'
       Why = 'Type your PIN on the number pad right away.'
       Does = 'Tries to switch Num Lock on when Windows starts. It does not work on every PC.'
       Notice = 'You can type a PIN on the number pad right away.'; Down = 'None on a keyboard with a number pad.'
       Reg = @(
           , @('HKCU', 'Control Panel\Keyboard', 'InitialKeyboardIndicators', 'Bit2', '2', '2147483648')
           , @('HKUD', 'Control Panel\Keyboard', 'InitialKeyboardIndicators', 'Bit2', '2', '2147483648')) },
    @{ Id = 'verbose'; Name = 'Detailed start and shut down messages'; Group = 'Windows and power'; Level = 'safe'; Rec = $false; Apply = 'restart'
       Why = 'See what Windows is doing while you wait.'
       Does = 'Shows what Windows is doing at start, sign-in, sign-out and shut down.'
       Notice = 'Text such as "Starting services" instead of only "Please wait".'; Down = 'More technical text. It does not make anything faster.'
       Reg = @(
           , @('HKLM', 'SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System', 'VerboseStatus', 'DWord', 1, $null)) },
    @{ Id = 'crashinfo'; Name = 'Details on the blue crash screen'; Group = 'Windows and power'; Level = 'safe'; Rec = $false; Apply = 'restart'; Max = 22631
       Why = 'Useful for someone who repairs your PC.'
       Does = 'Adds the technical numbers to the blue crash screen.'
       Notice = 'Nothing, until Windows crashes. Then extra numbers appear in a corner.'; Down = 'Only useful to someone who repairs PCs. The same numbers are also in the Event Viewer.'
       Reg = @(
           , @('HKLM', 'SYSTEM\CurrentControlSet\Control\CrashControl', 'DisplayParameters', 'DWord', 1, $null)) },
    @{ Id = 'nodrivers'; Name = 'No drivers through Windows Update'; Group = 'Windows and power'; Level = 'care'; Rec = $false; Apply = 'now'; Need = 'pro'
       Why = 'For people who install their own graphics and chipset drivers.'
       Does = 'Stops Windows Update from adding or replacing drivers with its monthly updates.'
       Notice = 'Drivers no longer show up under optional updates.'; Down = 'A new device may not work until you install its driver yourself, and driver security fixes no longer come by themselves. Windows may treat this PC as managed, so some new features can arrive later.'
       Reg = @(
           , @('HKLM', 'SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate', 'ExcludeWUDriversInQualityUpdate', 'DWord', 1, $null)) },
    @{ Id = 'restartnotice'; Name = 'Tell me before an update restart'; Group = 'Windows and power'; Level = 'safe'; Rec = $false; Apply = 'now'; Min = 22000
       Why = 'A restart for updates is not a surprise.'
       Does = 'Switches on the Windows option that shows a message when a restart is needed to finish an update.'
       Notice = 'A notification before Windows restarts for updates.'; Down = 'One more notification after updates.'
       Reg = @(
           , @('HKLM', 'SOFTWARE\Microsoft\WindowsUpdate\UX\Settings', 'RestartNotificationsAllowed2', 'DWord', 1, $null)) })

# ---- apps: id | name | category | what it is | home page | flags
# (t = popular, u = installs without admin rights, b = has a paid version, x = free trial only)
$script:AppCats = @('Browsers', 'Game launchers', 'Gaming tools', 'Chat and calls', 'Music and video', 'Creative', 'Office and documents', 'AI apps', 'Utilities', 'PC check and drivers', 'Security', 'Coding', 'Files games need')
$script:AppText = @'
Google.Chrome|Google Chrome|Browsers|Google's web browser, the most used one|https://www.google.com/chrome/|t
Mozilla.Firefox|Firefox|Browsers|Independent web browser with strong tracking protection|https://www.firefox.com/|t
Brave.Brave|Brave|Browsers|Browser that blocks ads and trackers by default|https://brave.com/|t
Microsoft.Edge|Microsoft Edge|Browsers|Microsoft's web browser, for PCs where it is missing|https://www.microsoft.com/edge|
Opera.Opera|Opera|Browsers|Browser with a sidebar for chats and tools|https://www.opera.com/|
Opera.OperaGX|Opera GX|Browsers|Browser for gamers with CPU and RAM limits|https://www.opera.com/gx|t
Vivaldi.Vivaldi|Vivaldi|Browsers|Browser you can customize, with tab stacks and notes|https://vivaldi.com/|
LibreWolf.LibreWolf|LibreWolf|Browsers|Firefox version with stricter privacy settings|https://librewolf.net/|
Zen-Team.Zen-Browser|Zen Browser|Browsers|Calm Firefox-based browser with vertical tabs|https://zen-browser.app/|
Waterfox.Waterfox|Waterfox|Browsers|Firefox-based browser without telemetry|https://www.waterfox.com/|
Ablaze.Floorp|Floorp|Browsers|Flexible Firefox-based browser made in Japan|https://floorp.app/|
DuckDuckGo.DesktopBrowser|DuckDuckGo|Browsers|Simple private browser from the search engine|https://duckduckgo.com/windows|
TorProject.TorBrowser|Tor Browser|Browsers|Browses through the Tor network to hide who you are|https://www.torproject.org/|
MullvadVPN.MullvadBrowser|Mullvad Browser|Browsers|Tor-style privacy browser, without the Tor network|https://mullvad.net/browser|
eloston.ungoogled-chromium|Ungoogled Chromium|Browsers|Chromium without the links to Google services|https://github.com/ungoogled-software/ungoogled-chromium|
Perplexity.Comet|Comet|Browsers|Browser with the Perplexity AI built in|https://www.perplexity.ai/comet|
Discord.Discord|Discord|Chat and calls|Voice, video and text chat for friends and communities|https://discord.com/|tb
Telegram.TelegramDesktop|Telegram|Chat and calls|Fast cloud messenger with big groups and file sharing|https://desktop.telegram.org/|tb
OpenWhisperSystems.Signal|Signal|Chat and calls|Private encrypted messenger, needs the phone app|https://signal.org/|t
Zoom.Zoom|Zoom|Chat and calls|Video meetings and calls|https://www.zoom.com/|tb
SlackTechnologies.Slack|Slack|Chat and calls|Team chat with channels, for work|https://slack.com/|b
Microsoft.Teams|Microsoft Teams|Chat and calls|Chat, calls and meetings for work, school and home|https://www.microsoft.com/microsoft-teams/|b
Rakuten.Viber|Viber|Chat and calls|Messages and calls, linked to your phone number|https://www.viber.com/|
TeamSpeakSystems.TeamSpeakClient|TeamSpeak 3|Chat and calls|Low-delay voice chat on private servers|https://www.teamspeak.com/|
Mumble.Mumble.Client|Mumble|Chat and calls|Open-source voice chat with very low delay|https://www.mumble.info/|
Element.Element|Element|Chat and calls|Encrypted chat on the open Matrix network|https://element.io/|
Mozilla.Thunderbird|Thunderbird|Chat and calls|Email, calendar and contacts in one app|https://www.thunderbird.net/|t
Proton.ProtonMail|Proton Mail|Chat and calls|Encrypted email app, free accounts get a 14-day trial|https://proton.me/mail|x
Cisco.Webex|Webex|Chat and calls|Meetings, calls and messages from Cisco|https://www.webex.com/|b
Beeper.Beeper|Beeper|Chat and calls|Puts WhatsApp, Telegram and other chats in one inbox|https://www.beeper.com/|b
Ferdium.Ferdium|Ferdium|Chat and calls|Opens many web chat services in one window|https://ferdium.org/|
Pidgin.Pidgin|Pidgin|Chat and calls|One small app for many older chat networks|https://pidgin.im/|
CeruleanStudios.Trillian|Trillian|Chat and calls|Messenger that joins several chat accounts|https://trillian.im/|b
Vencord.Vesktop|Vesktop|Chat and calls|Lighter Discord app with plugins, made by fans|https://vesktop.dev/|
Tencent.WeChat|WeChat|Chat and calls|Messages and calls, used a lot in China|https://www.wechat.com/|
Jitsi.Meet|Jitsi Meet|Chat and calls|Free video meetings without an account|https://jitsi.org/|
Valve.Steam|Steam|Game launchers|The largest PC game store and library|https://store.steampowered.com/about/|t
EpicGames.EpicGamesLauncher|Epic Games Launcher|Game launchers|Epic's store, Fortnite and free games every week. This is the older (Legacy) launcher|https://store.epicgames.com/|t
ElectronicArts.EADesktop|EA app|Game launchers|Launcher and store for EA games|https://www.ea.com/ea-app|t
Ubisoft.Connect|Ubisoft Connect|Game launchers|Launcher and store for Ubisoft games|https://www.ubisoft.com/ubisoft-connect|t
GOG.Galaxy|GOG Galaxy|Game launchers|Store with DRM-free games and one shared library|https://www.gog.com/galaxy|t
RockstarGames.Launcher|Rockstar Games Launcher|Game launchers|Launcher for GTA and Red Dead games|https://www.rockstargames.com/downloads|
Amazon.Games|Amazon Games|Game launchers|Installs the PC games you claim with Amazon Prime|https://gaming.amazon.com/amazon-games-app|
Mojang.MinecraftLauncher|Minecraft Launcher|Game launchers|Official launcher, you need to own the game|https://www.minecraft.net/download|t
PrismLauncher.PrismLauncher|Prism Launcher|Game launchers|Minecraft launcher for many separate modded setups|https://prismlauncher.org/|t
Modrinth.ModrinthApp|Modrinth App|Game launchers|Finds and plays Minecraft mods and modpacks|https://modrinth.com/app|
Moonsworth.LunarClient|Lunar Client|Game launchers|Minecraft client with built-in mods for more FPS|https://www.lunarclient.com/|b
Playnite.Playnite|Playnite|Game launchers|One library for the games from all your launchers|https://playnite.link/|t
HeroicGamesLauncher.HeroicGamesLauncher|Heroic Games Launcher|Game launchers|Light launcher for Epic, GOG and Amazon games|https://heroicgameslauncher.com/|
ItchIo.Itch|itch|Game launchers|Store and launcher for indie games|https://itch.io/app|
Blizzard.BattleNet|Battle.net|Game launchers|Launcher for Call of Duty, Overwatch and Diablo|https://download.battle.net/|t
Wargaming.GameCenter|Wargaming Game Center|Game launchers|Launcher for World of Tanks and World of Warships|https://wargaming.net/wgc|
ppy.osu|osu!|Game launchers|Free rhythm game, the new version (lazer)|https://osu.ppy.sh/|
Guru3D.Afterburner|MSI Afterburner|Gaming tools|Graphics card tuning, fan curves and an FPS overlay|https://www.msi.com/Landing/afterburner/graphics-cards|t
Guru3D.RTSS|RivaTuner Statistics|Gaming tools|FPS limiter and on-screen FPS counter (RTSS)|https://www.guru3d.com/download/rtss-rivatuner-statistics-server-download/|t
CXWorld.CapFrameX|CapFrameX|Gaming tools|Records and compares FPS and frame times|https://www.capframex.com/|
Nvidia.GeForceNow|GeForce NOW|Gaming tools|Plays your games from NVIDIA's cloud servers|https://www.nvidia.com/geforce-now/|b
Parsec.Parsec|Parsec|Gaming tools|Low-delay remote desktop for playing with friends|https://parsec.app/|b
MoonlightGameStreamingProject.Moonlight|Moonlight|Gaming tools|Plays games streamed from your other PC|https://moonlight-stream.org/|
LizardByte.Sunshine|Sunshine|Gaming tools|Streams this PC's games to Moonlight devices|https://github.com/LizardByte/Sunshine|
Valve.SteamLink|Steam Link|Gaming tools|Plays games streamed from another PC with Steam|https://store.steampowered.com/remoteplay|
PlayStation.PSRemotePlay|PS Remote Play|Gaming tools|Plays your PS4 or PS5 games on this PC|https://www.playstation.com/en-us/remote-play/|
FACEITLTD.FACEITClient|FACEIT|Gaming tools|Matchmaking and tournaments for CS2 and more|https://www.faceit.com/|b
FACEITLTD.FACEITAC|FACEIT Anti-Cheat|Gaming tools|Needed for FACEIT matches, runs a system driver|https://www.faceit.com/|
NexusMods.Vortex|Vortex|Gaming tools|Mod manager from Nexus Mods|https://github.com/Nexus-Mods/Vortex|t
ModOrganizer2.modorganizer|Mod Organizer 2|Gaming tools|Mod manager for Skyrim, Fallout and similar games|https://github.com/ModOrganizer2/modorganizer|
ebkr.r2modman|r2modman|Gaming tools|Mod manager for Thunderstore games|https://github.com/ebkr/r2modmanPlus|
SteelSeries.GG|SteelSeries GG|Gaming tools|Settings for SteelSeries mice, keyboards and headsets|https://steelseries.com/gg|
Logitech.GHUB|Logitech G HUB|Gaming tools|Settings for Logitech G gaming gear|https://www.logitechg.com/en-us/software/ghub|t
Corsair.iCUE.5|Corsair iCUE|Gaming tools|Lights, fans and settings for Corsair gear|https://www.corsair.com/icue|
RazerInc.RazerInstaller.Synapse4|Razer Synapse 4|Gaming tools|Settings for Razer mice, keyboards and headsets|https://www.razer.com/synapse-4|
Elgato.StreamDeck|Elgato Stream Deck|Gaming tools|Sets up the buttons of an Elgato Stream Deck|https://www.elgato.com/downloads|
Libretro.RetroArch|RetroArch|Gaming tools|One app for many retro game systems|https://www.retroarch.com/|
PPSSPPTeam.PPSSPP|PPSSPP|Gaming tools|PSP emulator for games you own|https://www.ppsspp.org/|
JeffreyPfau.mGBA|mGBA|Gaming tools|Game Boy and GBA emulator for games you own|https://mgba.io/|
ScummVM.ScummVM|ScummVM|Gaming tools|Runs classic adventure games on modern PCs|https://www.scummvm.org/|
DOSBoxStaging.DOSBoxStaging|DOSBox Staging|Gaming tools|Runs old MS-DOS games on Windows|https://www.dosbox-staging.org/|
Overwolf.CurseForge|CurseForge|Gaming tools|Mods for Minecraft, WoW, Sims and more|https://www.curseforge.com/|t
SideQuestVR.SideQuest|SideQuest|Gaming tools|Extra apps and games for Meta Quest headsets|https://sidequestvr.com/|
OpenRGB.OpenRGB|OpenRGB|Gaming tools|One app for the RGB lights of many brands|https://openrgb.org/|
VideoLAN.VLC|VLC media player|Music and video|Plays almost any video or music file|https://www.videolan.org/vlc/|t
Spotify.Spotify|Spotify|Music and video|Music and podcast streaming|https://www.spotify.com/download/windows/|tub
OBSProject.OBSStudio|OBS Studio|Music and video|Records your screen and streams live|https://obsproject.com/|t
clsid2.mpc-hc|MPC-HC|Music and video|Light and simple classic video player|https://github.com/clsid2/mpc-hc|
mpv.net|mpv.net|Music and video|Video player based on mpv, with a normal menu|https://github.com/mpvnet-player/mpv.net|
CodecGuide.K-LiteCodecPack.Standard|K-Lite Codec Pack|Music and video|Video codecs plus the MPC-HC player|https://codecguide.com/|
CodecGuide.K-LiteCodecPack.Mega|K-Lite Mega Pack|Music and video|The biggest K-Lite pack, with extra codecs and tools|https://codecguide.com/|
PeterPawlowski.foobar2000|foobar2000|Music and video|Light music player you can customize|https://www.foobar2000.org/|
Apple.iTunes|iTunes|Music and video|Apple's music library, also backs up iPhones|https://www.apple.com/itunes/|
Deezer.Deezer|Deezer|Music and video|Music streaming with a free plan|https://www.deezer.com/|b
Audacity.Audacity|Audacity|Music and video|Records and edits sound|https://www.audacityteam.org/|t
HandBrake.HandBrake|HandBrake|Music and video|Converts videos and makes them smaller|https://handbrake.fr/|t
ByteDance.CapCut|CapCut|Music and video|Easy video editor for short clips and captions|https://www.capcut.com/|tb
KDE.Kdenlive|Kdenlive|Music and video|Full open-source video editor|https://kdenlive.org/|
Meltytech.Shotcut|Shotcut|Music and video|Free video editor for many formats|https://shotcut.org/|
OpenShot.OpenShot|OpenShot|Music and video|Simple video editor for beginners|https://www.openshot.org/|
Streamlabs.Streamlabs|Streamlabs Desktop|Music and video|Live streaming app with ready-made alerts and themes|https://streamlabs.com/|b
Plex.Plex|Plex|Music and video|Watches the movies and shows on your Plex server|https://www.plex.tv/media-server-downloads/|b
Plex.PlexMediaServer|Plex Media Server|Music and video|Shares your movies and music with your other devices|https://www.plex.tv/media-server-downloads/|b
Jellyfin.Server|Jellyfin Server|Music and video|Free media server for your own movies and music|https://jellyfin.org/|
XBMCFoundation.Kodi|Kodi|Music and video|Media center for the TV or big screen|https://kodi.tv/|
FlorianHeidenreich.Mp3tag|Mp3tag|Music and video|Edits song titles, covers and other tags|https://www.mp3tag.de/en/|
MusicBrainz.Picard|MusicBrainz Picard|Music and video|Finds song names and fixes tags automatically|https://picard.musicbrainz.org/|
MoritzBunkus.MKVToolNix|MKVToolNix|Music and video|Joins, splits and edits MKV video files|https://mkvtoolnix.download/|
MediaArea.MediaInfo.GUI|MediaInfo|Music and video|Shows the codec and quality of any media file|https://mediaarea.net/MediaInfo|
Nikse.SubtitleEdit|Subtitle Edit|Music and video|Creates, fixes and syncs subtitles|https://github.com/SubtitleEdit/subtitleedit|
Musescore.Musescore|MuseScore Studio|Music and video|Writes and plays sheet music|https://musescore.org/|
Cockos.REAPER|REAPER|Music and video|Music recording studio with a 60-day trial|https://www.reaper.fm/|x
VB-Audio.Voicemeeter.Banana|Voicemeeter Banana|Music and video|Virtual mixer for your mic, games and music|https://vb-audio.com/Voicemeeter/banana.htm|
FxSound.FxSound|FxSound|Music and video|Sound booster and equalizer for the whole PC|https://www.fxsound.com/|
File-New-Project.EarTrumpet|EarTrumpet|Music and video|Volume control for each app, from the taskbar|https://eartrumpet.app/|
AntoineAflalo.SoundSwitch|SoundSwitch|Music and video|Switches speakers or headset with a hotkey|https://soundswitch.aaflalo.me/|
AIMP.AIMP|AIMP|Music and video|Light music player with an equalizer|https://www.aimp.ru/|
Winamp.Winamp|Winamp|Music and video|The classic music player with skins|https://www.winamp.com/|
VentisMedia.MediaMonkey.5|MediaMonkey|Music and video|Sorts and plays very large music collections|https://www.mediamonkey.com/|b
LMMS.LMMS|LMMS|Music and video|Make your own music, beats and melodies|https://lmms.io/|
Mixxx.Mixxx|Mixxx|Music and video|Free DJ software for live mixing|https://mixxx.org/|
Gyan.FFmpeg|FFmpeg|Music and video|Converts any video, used by other programs|https://ffmpeg.org/|
7zip.7zip|7-Zip|Utilities|Opens and makes zip, 7z, rar and other archives|https://www.7-zip.org/|t
M2Team.NanaZip|NanaZip|Utilities|7-Zip with the Windows 11 right-click menu|https://github.com/M2Team/NanaZip|
RARLab.WinRAR|WinRAR|Utilities|Makes and opens RAR and ZIP archives|https://www.win-rar.com/|tx
Microsoft.PowerToys|PowerToys|Utilities|Extra Windows tools made by Microsoft|https://learn.microsoft.com/windows/powertoys/|t
voidtools.Everything|Everything|Utilities|Finds any file by name as you type|https://www.voidtools.com/|t
ShareX.ShareX|ShareX|Utilities|Screenshots, screen recording and quick sharing|https://getsharex.com/|t
Greenshot.Greenshot|Greenshot|Utilities|Simple screenshots with arrows, text and blur|https://getgreenshot.org/|
Rufus.Rufus|Rufus|Utilities|Makes a bootable USB stick from an ISO file|https://rufus.ie/|t
Ventoy.Ventoy|Ventoy|Utilities|One USB stick that can start many ISO files|https://www.ventoy.net/|
Balena.Etcher|balenaEtcher|Utilities|Writes system images to USB sticks and SD cards|https://etcher.balena.io/|
qBittorrent.qBittorrent|qBittorrent|Utilities|Torrent app with no ads|https://www.qbittorrent.org/|t
CodeSector.TeraCopy|TeraCopy|Utilities|Copies big files and checks them after|https://codesector.com/teracopy|b
RevoUninstaller.RevoUninstaller|Revo Uninstaller|Utilities|Removes apps and the files they leave behind|https://www.revouninstaller.com/|b
Klocman.BulkCrapUninstaller|BCUninstaller|Utilities|Removes many apps in one go|https://www.bcuninstaller.com/|
AntibodySoftware.WizTree|WizTree|Utilities|Shows what is filling up your drive|https://diskanalyzer.com/|t
Flow-Launcher.Flow-Launcher|Flow Launcher|Utilities|Start apps and find files from the keyboard|https://www.flowlauncher.com/|
AutoHotkey.AutoHotkey|AutoHotkey|Utilities|Make your own hotkeys and small scripts|https://www.autohotkey.com/|
Ditto.Ditto|Ditto|Utilities|Remembers the things you copied before|https://sabrogden.github.io/Ditto/|
QL-Win.QuickLook|QuickLook|Utilities|Press Space to preview a file|https://github.com/QL-Win/QuickLook|
LocalSend.LocalSend|LocalSend|Utilities|Send files to phones and PCs on the same network|https://localsend.org/|
flux.flux|f.lux|Utilities|Warmer screen colors in the evening|https://justgetflux.com/|
WinDirStat.WinDirStat|WinDirStat|Utilities|Shows what fills your drive, as colored blocks|https://windirstat.net/|
JAMSoftware.TreeSize.Free|TreeSize Free|Utilities|Shows which folders are the biggest|https://www.jam-software.com/treesize_free|b
Giorgiotani.Peazip|PeaZip|Utilities|Opens and makes zip, 7z and more than 200 others|https://peazip.github.io/|
Bandisoft.Bandizip|Bandizip|Utilities|Fast zip app, the free one shows some ads|https://www.bandisoft.com/bandizip/|b
LIGHTNINGUK.ImgBurn|ImgBurn|Utilities|Burns CDs, DVDs and Blu-rays|https://www.imgburn.com/|
AnyDesk.AnyDesk|AnyDesk|Utilities|Help someone on their PC from far away|https://anydesk.com/|b
TeamViewer.TeamViewer|TeamViewer|Utilities|Remote help and control, free for private use|https://www.teamviewer.com/|b
Microsoft.WindowsApp|Windows App|Utilities|Microsoft's remote desktop app|https://learn.microsoft.com/windows-app/overview|
GlavSoft.TightVNC|TightVNC|Utilities|Remote control inside your own network|https://www.tightvnc.com/|
ZeroTier.ZeroTierOne|ZeroTier One|Utilities|Joins PCs far apart into one private network|https://www.zerotier.com/|b
Famatech.AdvancedIPScanner|Advanced IP Scanner|Utilities|Finds every device in your network|https://www.advanced-ip-scanner.com/|
Open-Shell.Open-Shell-Menu|Open-Shell|Utilities|Brings back the classic Start menu|https://open-shell.github.io/Open-Shell-Menu/|
Rainmeter.Rainmeter|Rainmeter|Utilities|Clocks, meters and skins on your desktop|https://www.rainmeter.net/|t
rocksdanister.LivelyWallpaper|Lively Wallpaper|Utilities|Moving wallpapers from videos and websites|https://www.rocksdanister.com/lively/|t
CharlesMilette.TranslucentTB|TranslucentTB|Utilities|Makes the taskbar see-through|https://translucenttb.github.io/|
CrystalRich.LockHunter|LockHunter|Utilities|Shows what blocks a file, so you can delete it|https://lockhunter.com/|
Piriform.Recuva|Recuva|Utilities|Tries to bring back deleted files|https://www.ccleaner.com/recuva|b
Transmission.Transmission|Transmission|Utilities|Small and simple torrent app|https://transmissionbt.com/|
NVAccess.NVDA|NVDA|Utilities|Screen reader for people who are blind|https://www.nvaccess.org/|
CPUID.CPU-Z|CPU-Z|PC check and drivers|Shows CPU, board and RAM details|https://www.cpuid.com/softwares/cpu-z.html|t
TechPowerUp.GPU-Z|GPU-Z|PC check and drivers|Shows graphics card details and sensors|https://www.techpowerup.com/gpuz/|t
REALiX.HWiNFO|HWiNFO|PC check and drivers|All temperatures, speeds and PC part details|https://www.hwinfo.com/|tb
CPUID.HWMonitor|HWMonitor|PC check and drivers|Simple list of temperatures, fans and voltages|https://www.cpuid.com/softwares/hwmonitor.html|b
CrystalDewWorld.CrystalDiskInfo|CrystalDiskInfo|PC check and drivers|Health and temperature of your drives|https://crystalmark.info/en/software/crystaldiskinfo/|t
CrystalDewWorld.CrystalDiskMark|CrystalDiskMark|PC check and drivers|Tests how fast a drive reads and writes|https://crystalmark.info/en/software/crystaldiskmark/|
OCBase.OCCT.Personal|OCCT|PC check and drivers|Stress test for CPU, GPU, RAM and power supply|https://www.ocbase.com/|b
Maxon.CinebenchR23|Cinebench R23|PC check and drivers|CPU speed test with a score to compare|https://www.maxon.net/en/cinebench|
Geeks3D.FurMark.2|FurMark 2|PC check and drivers|Heavy graphics card heat and stability test|https://geeks3d.com/furmark/|
Rem0o.FanControl|FanControl|PC check and drivers|Set your own fan curves|https://getfancontrol.com/|
Resplendence.LatencyMon|LatencyMon|PC check and drivers|Finds drivers that cause sound crackle and stutter|https://www.resplendence.com/latencymon|b
Ookla.Speedtest.Desktop|Speedtest|PC check and drivers|Tests internet speed and ping|https://www.speedtest.net/apps/windows|
Microsoft.Sysinternals.Autoruns|Autoruns|PC check and drivers|Lists everything that starts with Windows|https://learn.microsoft.com/sysinternals/downloads/autoruns|
Microsoft.Sysinternals.ProcessExplorer|Process Explorer|PC check and drivers|A more detailed Task Manager from Microsoft|https://learn.microsoft.com/sysinternals/downloads/process-explorer|
Wagnardsoft.DisplayDriverUninstaller|DDU|PC check and drivers|Fully removes old graphics drivers|https://www.wagnardsoft.com/display-driver-uninstaller-ddu|t
TechPowerUp.NVCleanstall|NVCleanstall|PC check and drivers|Installs NVIDIA drivers without the extra parts|https://www.techpowerup.com/nvcleanstall/|
Intel.IntelDriverAndSupportAssistant|Intel Driver Assistant|PC check and drivers|Finds driver updates for Intel parts|https://www.intel.com/content/www/us/en/support/detect.html|
FinalWire.AIDA64.Extreme|AIDA64 Extreme|PC check and drivers|Every detail of your PC, 30-day trial|https://www.aida64.com/|x
Unigine.HeavenBenchmark|Heaven Benchmark|PC check and drivers|Older graphics card test, good for comparing|https://benchmark.unigine.com/heaven|b
Unigine.SuperpositionBenchmark|Superposition|PC check and drivers|Heavy graphics card test with a score|https://benchmark.unigine.com/superposition|b
NZXT.CAM|NZXT CAM|PC check and drivers|Fans, lights and temperatures for NZXT parts|https://nzxt.com/software/cam|
MSI.MSICenter|MSI Center|PC check and drivers|Settings and updates for MSI PCs and boards|https://www.msi.com/Landing/MSI-Center|
Asus.ArmouryCrate|Armoury Crate|PC check and drivers|Settings and drivers for ASUS and ROG|https://www.asus.com/supportonly/armoury%20crate/helpdesk_download/|
Lenovo.SystemUpdate|Lenovo System Update|PC check and drivers|Drivers and BIOS for Lenovo PCs|https://support.lenovo.com/solutions/ht003029|
Dell.CommandUpdate|Dell Command Update|PC check and drivers|Drivers and BIOS for Dell business PCs|https://www.dell.com/support/kbdoc/en-us/000177325|
MiniTool.PartitionWizard.Free|MiniTool Partition|PC check and drivers|Resizes and moves partitions. Back up first|https://www.partitionwizard.com/free-partition-manager.html|b
Bitwarden.Bitwarden|Bitwarden|Security|Password manager that syncs to all your devices|https://bitwarden.com/|tb
KeePassXCTeam.KeePassXC|KeePassXC|Security|Password manager that stays on your PC|https://keepassxc.org/|t
Malwarebytes.Malwarebytes|Malwarebytes|Security|Scans for and removes malware|https://www.malwarebytes.com/|tb
Malwarebytes.AdwCleaner|AdwCleaner|Security|Quick scan for adware and unwanted toolbars|https://www.malwarebytes.com/adwcleaner|
Proton.ProtonVPN|Proton VPN|Security|VPN with a free plan|https://protonvpn.com/|tb
Proton.ProtonPass|Proton Pass|Security|Password manager with email aliases|https://proton.me/pass|b
ente-io.auth-desktop|Ente Auth|Security|Two-step login codes with backup|https://ente.io/auth/|
WireGuard.WireGuard|WireGuard|Security|Connects to your own or work VPN server|https://www.wireguard.com/|
Tailscale.Tailscale|Tailscale|Security|Private network between your own devices|https://tailscale.com/|b
Cloudflare.Warp|Cloudflare WARP|Security|Encrypted 1.1.1.1 DNS and internet connection|https://one.one.one.one/|b
IDRIX.VeraCrypt|VeraCrypt|Security|Locks files, drives and USB sticks with a password|https://veracrypt.io/|
DominikReichl.KeePass|KeePass 2|Security|The classic password safe, kept on your PC|https://keepass.info/|
AgileBits.1Password|1Password|Security|Password manager for families, 14-day trial|https://1password.com/|x
Cryptomator.Cryptomator|Cryptomator|Security|Encrypts your files before they go to a cloud|https://cryptomator.org/|
OpenVPNTechnologies.OpenVPNConnect|OpenVPN Connect|Security|Connects to a VPN you were given a file for|https://openvpn.net/client/|
GlassWire.GlassWire|GlassWire|Security|Shows which apps use your internet|https://www.glasswire.com/|b
Henry++.simplewall|simplewall|Security|Lets you choose which apps may go online|https://github.com/henrypp/simplewall|
SUPERAntiSpyware.SUPERAntiSpyware|SUPERAntiSpyware|Security|Second scanner for spyware and adware|https://www.superantispyware.com/|b
Bitdefender.Bitdefender|Bitdefender Free|Security|Antivirus that takes over from Defender|https://www.bitdefender.com/solutions/free.html|b
TheDocumentFoundation.LibreOffice|LibreOffice|Office and documents|Free office: documents, sheets and slides|https://www.libreoffice.org/|t
ONLYOFFICE.DesktopEditors|ONLYOFFICE|Office and documents|Office apps that look like Microsoft Office|https://www.onlyoffice.com/|t
Notion.Notion|Notion|Office and documents|Notes, to-do lists and shared pages online|https://www.notion.com/|tb
Obsidian.Obsidian|Obsidian|Office and documents|Notes kept as plain files on your PC|https://obsidian.md/|t
SumatraPDF.SumatraPDF|SumatraPDF|Office and documents|Small, fast PDF and e-book reader|https://www.sumatrapdfreader.org/|t
Adobe.Acrobat.Reader.64-bit|Adobe Acrobat Reader|Office and documents|The standard PDF reader from Adobe|https://www.adobe.com/acrobat/pdf-reader.html|tb
Foxit.FoxitReader|Foxit PDF Reader|Office and documents|PDF reader with notes and form filling|https://www.foxit.com/pdf-reader/|b
geeksoftwareGmbH.PDF24Creator|PDF24 Creator|Office and documents|Merge, split, shrink and convert PDFs|https://www.pdf24.org/|
Google.GoogleDrive|Google Drive|Office and documents|Google cloud files in File Explorer|https://workspace.google.com/products/drive/|tb
Dropbox.Dropbox|Dropbox|Office and documents|Cloud folder that syncs between devices|https://www.dropbox.com/|b
calibre.calibre|calibre|Office and documents|Sort, convert and send e-books to a reader|https://calibre-ebook.com/|
TrackerSoftware.PDF-XChangeEditor|PDF-XChange Editor|Office and documents|Fast PDF reader with notes and text editing|https://www.pdf-xchange.com/|b
AcroSoftware.CutePDFWriter|CutePDF Writer|Office and documents|A printer that saves everything as PDF|https://www.cutepdf.com/|b
Apache.OpenOffice|OpenOffice|Office and documents|Older office suite, LibreOffice is newer|https://www.openoffice.org/|
JGraph.Draw|draw.io|Office and documents|Draw diagrams, plans and flowcharts|https://www.drawio.com/|
MiKTeX.MiKTeX|MiKTeX|Office and documents|LaTeX for papers and formulas|https://miktex.org/|
Evernote.Evernote|Evernote|Office and documents|Notes and web clips on all your devices|https://evernote.com/|b
Joplin.Joplin|Joplin|Office and documents|Open source notes with encrypted sync|https://joplinapp.org/|
Logseq.Logseq|Logseq|Office and documents|Notes that link to each other, kept on your PC|https://logseq.com/|
Doist.Todoist|Todoist|Office and documents|To-do lists and reminders|https://todoist.com/|b
Anki.Anki|Anki|Office and documents|Flash cards that help you remember|https://apps.ankiweb.net/|
DigitalScholar.Zotero|Zotero|Office and documents|Collects sources and writes your citations|https://www.zotero.org/|
GeoGebra.Classic|GeoGebra|Office and documents|Geometry, graphs and math for school|https://www.geogebra.org/|
Grammarly.Grammarly|Grammarly|Office and documents|Checks spelling and grammar while you type|https://www.grammarly.com/|b
Microsoft.OneDrive|OneDrive|Office and documents|Microsoft's cloud storage, 5 GB free|https://www.microsoft.com/microsoft-365/onedrive/|b
Nextcloud.NextcloudDesktop|Nextcloud|Office and documents|Syncs files with your own cloud server|https://nextcloud.com/|
Google.EarthPro|Google Earth Pro|Office and documents|The whole world in 3D|https://www.google.com/earth/about/|
OpenAI.ChatGPT|ChatGPT|AI apps|OpenAI's assistant for questions and writing|https://chatgpt.com/|tb
Anthropic.Claude|Claude|AI apps|Anthropic's assistant for questions and writing|https://claude.ai/|b
Microsoft.Copilot|Microsoft Copilot|AI apps|Microsoft's AI assistant|https://copilot.microsoft.com/|b
ElementLabs.LMStudio|LM Studio|AI apps|Runs AI models on your own PC, offline|https://lmstudio.ai/|
Ollama.Ollama|Ollama|AI apps|Runs AI models on your PC, for other apps too|https://ollama.com/|
BlenderFoundation.Blender|Blender|Creative|3D models, animation and rendering|https://www.blender.org/|t
GIMP.GIMP.3|GIMP|Creative|Photo and picture editor|https://www.gimp.org/|t
KDE.Krita|Krita|Creative|Digital painting and drawing|https://krita.org/|t
dotPDN.PaintDotNet|Paint.NET|Creative|Easy picture editor, a step up from Paint|https://getpaint.net/|t
Inkscape.Inkscape|Inkscape|Creative|Draws logos and other vector art|https://inkscape.org/|
Canva.Affinity|Affinity|Creative|Photo, design and page layout in one app|https://www.affinity.studio/|b
Figma.Figma|Figma|Creative|Design app and web screens as a team|https://www.figma.com/|b
IrfanSkiljan.IrfanView|IrfanView|Creative|Very small and fast picture viewer|https://www.irfanview.com/|t
XnSoft.XnViewMP|XnView MP|Creative|Views, sorts and converts pictures|https://www.xnview.com/|
FastStone.Viewer|FastStone Image Viewer|Creative|Picture viewer with quick edits|https://www.faststone.org/|
nomacs.nomacs|nomacs|Creative|Simple open source picture viewer|https://nomacs.org/|
darktable.darktable|darktable|Creative|Edits RAW photos, a free Lightroom alternative|https://www.darktable.org/|
RawTherapee.RawTherapee|RawTherapee|Creative|Detailed RAW photo editor|https://www.rawtherapee.com/|
Upscayl.Upscayl|Upscayl|Creative|Makes small pictures larger with AI, on your PC|https://upscayl.org/|t
Bambulab.Bambustudio|Bambu Studio|Creative|Prepares 3D prints for Bambu Lab printers|https://bambulab.com/|
Ultimaker.Cura|UltiMaker Cura|Creative|Prepares 3D prints for most printers|https://ultimaker.com/software/ultimaker-cura/|
Prusa3D.PrusaSlicer|PrusaSlicer|Creative|Prepares 3D prints, for Prusa and others|https://www.prusa3d.com/prusaslicer/|
SoftFever.OrcaSlicer|OrcaSlicer|Creative|3D print slicer with many tuning tests|https://www.orcaslicer.com/|
FreeCAD.FreeCAD|FreeCAD|Creative|Design parts and objects in 3D|https://www.freecad.org/|
Microsoft.VisualStudioCode|VS Code|Coding|Code editor with add-ons for every language|https://code.visualstudio.com/|t
Git.Git|Git|Coding|Keeps the history of your code|https://gitforwindows.org/|t
GitHub.GitHubDesktop|GitHub Desktop|Coding|Use Git and GitHub without typing commands|https://github.com/apps/desktop|t
Python.Python.3.15|Python 3.15|Coding|The Python language, newest version|https://www.python.org/|t
OpenJS.NodeJS.LTS|Node.js LTS|Coding|Runs JavaScript apps, long support version|https://nodejs.org/|t
Microsoft.WindowsTerminal|Windows Terminal|Coding|Command windows in tabs, by Microsoft|https://learn.microsoft.com/windows/terminal/|
Microsoft.PowerShell|PowerShell 7|Coding|The newer PowerShell, next to the built-in one|https://learn.microsoft.com/powershell/|
Notepad++.Notepad++|Notepad++|Coding|Fast text and code editor with tabs|https://notepad-plus-plus.org/|t
Docker.DockerDesktop|Docker Desktop|Coding|Runs apps in containers|https://www.docker.com/products/docker-desktop/|b
Microsoft.VisualStudio.Community|Visual Studio Community|Coding|Full tool for C#, C++ and game code, very large|https://visualstudio.microsoft.com/|
EclipseAdoptium.Temurin.25.JDK|Java 25 JDK (Temurin)|Coding|Tools for writing Java programs|https://adoptium.net/|
Postman.Postman|Postman|Coding|Send test requests to web services|https://www.postman.com/|b
Oracle.VirtualBox|VirtualBox|Coding|Run another system in a window|https://www.virtualbox.org/|
Anysphere.Cursor|Cursor|Coding|Code editor with AI built in|https://cursor.com/|b
SublimeHQ.SublimeText.4|Sublime Text 4|Coding|Very fast code editor, free to try|https://www.sublimetext.com/|x
VSCodium.VSCodium|VSCodium|Coding|VS Code without Microsoft's tracking|https://vscodium.com/|
JetBrains.Toolbox|JetBrains Toolbox|Coding|Gets PyCharm, IntelliJ and the others|https://www.jetbrains.com/toolbox-app/|b
Google.AndroidStudio|Android Studio|Coding|Makes Android apps|https://developer.android.com/studio|
Unity.UnityHub|Unity Hub|Coding|Gets Unity, to make your own games|https://unity.com/|b
ArduinoSA.IDE.stable|Arduino IDE|Coding|Programs Arduino boards|https://www.arduino.cc/|
RProject.R|R|Coding|Language for statistics and charts|https://www.r-project.org/|
GoLang.Go|Go|Coding|Google's programming language|https://go.dev/|
Rustlang.Rustup|Rust (rustup)|Coding|Installs the Rust language|https://rustup.rs/|
Microsoft.DotNet.SDK.10|.NET SDK 10|Coding|Tools for writing .NET and C# programs|https://dotnet.microsoft.com/|
EclipseAdoptium.Temurin.21.JDK|Java 21 JDK (Temurin)|Coding|Java tools, the version many projects use|https://adoptium.net/|
EclipseAdoptium.Temurin.17.JDK|Java 17 JDK (Temurin)|Coding|Java tools for older projects|https://adoptium.net/|
Amazon.Corretto.25.JDK|Amazon Corretto 25|Coding|Amazon's free Java JDK|https://aws.amazon.com/corretto/|
OpenJS.NodeJS|Node.js (newest)|Coding|Newest JavaScript features, LTS is steadier|https://nodejs.org/|
WinSCP.WinSCP|WinSCP|Coding|Copies files to servers (SFTP and FTP)|https://winscp.net/|
Iterate.Cyberduck|Cyberduck|Coding|Files on servers and in cloud storage|https://cyberduck.io/|
PuTTY.PuTTY|PuTTY|Coding|Connects to servers with SSH|https://www.chiark.greenend.org.uk/~sgtatham/putty/|
Mobatek.MobaXterm|MobaXterm|Coding|SSH, remote desktop and files in one window|https://mobaxterm.mobatek.net/|b
WinMerge.WinMerge|WinMerge|Coding|Shows what differs between two files or folders|https://winmerge.org/|
DBeaver.DBeaver.Community|DBeaver|Coding|Opens and edits almost any database|https://dbeaver.io/|b
Insomnia.Insomnia|Insomnia|Coding|Tests web APIs|https://insomnia.rest/|b
WiresharkFoundation.Wireshark|Wireshark|Coding|Shows everything that goes over your network|https://www.wireshark.org/|
Microsoft.VCRedist.2015+.x64|Visual C++ 2015+ x64|Files games need|Needed by most new games and apps|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|t
Microsoft.VCRedist.2015+.x86|Visual C++ 2015+ x86|Files games need|Needed by many 32-bit games and apps|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|t
Microsoft.VCRedist.2013.x64|Visual C++ 2013 x64|Files games need|For 64-bit games from around 2013 to 2015|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.VCRedist.2013.x86|Visual C++ 2013 x86|Files games need|For 32-bit games from around 2013 to 2015|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.VCRedist.2012.x64|Visual C++ 2012 x64|Files games need|For 64-bit games from around 2012|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.VCRedist.2012.x86|Visual C++ 2012 x86|Files games need|For 32-bit games from around 2012|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.VCRedist.2010.x64|Visual C++ 2010 x64|Files games need|For 64-bit games from around 2010|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.VCRedist.2010.x86|Visual C++ 2010 x86|Files games need|For 32-bit games from around 2010|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.DotNet.DesktopRuntime.10|.NET Desktop 10|Files games need|Runs apps made with .NET 10|https://dotnet.microsoft.com/|t
Microsoft.DotNet.DesktopRuntime.9|.NET Desktop 9|Files games need|Runs .NET 9 apps, updates ended Nov 2026|https://dotnet.microsoft.com/|
Microsoft.DotNet.DesktopRuntime.8|.NET Desktop 8|Files games need|Runs .NET 8 apps, updates ended Nov 2026|https://dotnet.microsoft.com/|t
Microsoft.DirectX|DirectX old game files|Files games need|DirectX 9, 10 and 11 files for older games|https://www.microsoft.com/en-us/download/details.aspx?id=35|t
Microsoft.XNARedist|XNA Framework 4.0|Files games need|Needed by some older indie games|https://www.microsoft.com/en-us/download/details.aspx?id=20914|
EclipseAdoptium.Temurin.21.JRE|Java 21 (Temurin)|Files games need|Runs Java apps and many Minecraft tools|https://adoptium.net/|
Microsoft.VCRedist.2008.x64|Visual C++ 2008 x64|Files games need|For 64-bit games from around 2008|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.VCRedist.2008.x86|Visual C++ 2008 x86|Files games need|For games from around 2008|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.VCRedist.2005.x64|Visual C++ 2005 x64|Files games need|For 64-bit games from around 2006|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.VCRedist.2005.x86|Visual C++ 2005 x86|Files games need|For games from around 2006|https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist|
Microsoft.DotNet.AspNetCore.10|ASP.NET Core 10|Files games need|For server tools made with .NET 10|https://dotnet.microsoft.com/|
Microsoft.DotNet.AspNetCore.8|ASP.NET Core 8|Files games need|For server tools made with .NET 8|https://dotnet.microsoft.com/|
Microsoft.EdgeWebView2Runtime|Edge WebView2|Files games need|Many apps show their pages with it|https://developer.microsoft.com/microsoft-edge/webview2/|
Microsoft.VSTOR|Office tools runtime (VSTO)|Files games need|For add-ins in Word and Excel|https://learn.microsoft.com/visualstudio/vsto/|
EclipseAdoptium.Temurin.25.JRE|Java 25 (Temurin)|Files games need|Runs the newest Minecraft and Java apps|https://adoptium.net/|
EclipseAdoptium.Temurin.17.JRE|Java 17 (Temurin)|Files games need|For Minecraft 1.18 to 1.20.4|https://adoptium.net/|
EclipseAdoptium.Temurin.8.JRE|Java 8 (Temurin)|Files games need|For Minecraft 1.16 and older, and old Java apps|https://adoptium.net/|
'@

# Sets: one click ticks these apps. You still see the list and choose before anything installs.
$script:AppSets = @(
    @{ Name = 'Everyday'; Text = 'A browser, music, video, files and documents'
       Ids = @('Google.Chrome', 'VideoLAN.VLC', '7zip.7zip', 'Spotify.Spotify', 'SumatraPDF.SumatraPDF', 'voidtools.Everything', 'Telegram.TelegramDesktop') },
    @{ Name = 'Gaming'; Text = 'Launchers, voice chat and the files games need'
       Ids = @('Valve.Steam', 'EpicGames.EpicGamesLauncher', 'Discord.Discord', 'Guru3D.Afterburner', 'Guru3D.RTSS', 'Microsoft.VCRedist.2015+.x64', 'Microsoft.VCRedist.2015+.x86', 'Microsoft.DirectX') },
    @{ Name = 'Creator'; Text = 'Recording, editing and drawing'
       Ids = @('OBSProject.OBSStudio', 'Audacity.Audacity', 'HandBrake.HandBrake', 'KDE.Kdenlive', 'GIMP.GIMP.3', 'BlenderFoundation.Blender', 'ShareX.ShareX') },
    @{ Name = 'Office and school'; Text = 'Documents, notes and PDFs'
       Ids = @('TheDocumentFoundation.LibreOffice', 'Obsidian.Obsidian', 'SumatraPDF.SumatraPDF', 'Zoom.Zoom', '7zip.7zip', 'geeksoftwareGmbH.PDF24Creator') },
    @{ Name = 'Coding'; Text = 'Editor, Git and languages'
       Ids = @('Microsoft.VisualStudioCode', 'Git.Git', 'GitHub.GitHubDesktop', 'OpenJS.NodeJS.LTS', 'Python.Python.3.15', 'Microsoft.WindowsTerminal') },
    @{ Name = 'Check this PC'; Text = 'Temperatures, drive health and part details'
       Ids = @('REALiX.HWiNFO', 'CPUID.CPU-Z', 'TechPowerUp.GPU-Z', 'CrystalDewWorld.CrystalDiskInfo', 'OCBase.OCCT.Personal') })

# The logos of the apps above, in one picture: 14 in a row, 64 x 64 each, in the order of the list.
# It is used only when it is exactly this picture.
$script:IconHash = 'd623ee14efc01cf6af2834f650378274615dc7c44f3153fa0aa627a9af45e8c5'
$script:IconUrl = 'https://github.com/iTempzy/RigCare/releases/download/v{0}/app-icons.png'
# The font of the window: Inter, free for everybody (SIL Open Font License, images/inter-license.txt)
$script:FontHash = 'dc04d6b65f58e20b4a08e51df0e8c91c1f3decc9aaf7c6c92ff6c128531637ec'
$script:FontUrl = 'https://github.com/iTempzy/RigCare/releases/download/v{0}/inter.ttc'

# ---- repairs. Steps and Side are shown before anything starts.
$script:RepairGroups = @('Desktop and Windows', 'Internet and updates', 'Check the hardware')
$script:RepairData = @(
    @{ Id = 'explorer'; Group = 'Desktop and Windows'; Name = 'Restart the taskbar and desktop'
       Why = 'For a frozen or missing taskbar, or icons that do not react.'
       When = 'the taskbar, the desktop or a folder window hangs.'
       Steps = @('Closes and opens Explorer again'); Side = 'Open folder windows close, and a file copy that is running stops.' },
    @{ Id = 'icons'; Group = 'Desktop and Windows'; Name = 'Fix wrong or blank icons'
       Why = 'Windows draws all icons and thumbnails again.'
       When = 'icons are white, blank or show the wrong picture.'
       Steps = @('Removes Windows'' stored pictures of icons and thumbnails', 'Restarts the taskbar and desktop'); Side = 'Open folder windows close, and a file copy that is running stops. Folders with many photos open slower the first time.' },
    @{ Id = 'start'; Group = 'Desktop and Windows'; Name = 'Repair the Start menu and search'
       Why = 'For a Start menu that does not open, or search that finds nothing.'
       When = 'Start or search does not open or stays empty.'
       Steps = @('Restarts Start and search', 'Registers their Windows parts again, only if Windows says they are broken'); Side = '' },
    @{ Id = 'clock'; Group = 'Desktop and Windows'; Name = 'Set the clock right'
       Why = 'A wrong clock breaks websites, sign-ins and some games.'
       When = 'the time is wrong, or sites say their certificate is not valid.'
       Steps = @('Measures how far the clock is off', 'Asks Windows'' time server for the right time'); Side = '' },
    @{ Id = 'printer'; Group = 'Desktop and Windows'; Name = 'Clear a stuck print queue'
       Why = 'For print jobs that never print and can not be deleted.'
       When = 'a print job is stuck.'
       Steps = @('Stops the print service, removes the waiting jobs, and starts it again'); Side = 'All waiting print jobs on this PC are removed. Print them again after.' },
    @{ Id = 'store'; Group = 'Desktop and Windows'; Name = 'Reset the Microsoft Store'
       Why = 'For a Store that does not open or downloads that hang.'
       When = 'the Store does not open or does not download.'
       Steps = @('Empties the Store''s temporary files with Microsoft''s own tool'); Side = 'An empty window opens for a moment. Your apps stay.' },
    @{ Id = 'update'; Group = 'Internet and updates'; Name = 'Fix Windows Update'
       Why = 'For updates that are stuck, loop or always fail.'
       When = 'Windows Update shows an error again and again.'
       Steps = @('Stops the update services', 'Sets the two update cache folders aside (nothing is deleted)', 'Switches the update services on if a tool switched them off, and starts them again')
       Side = 'Updates that were downloaded but not installed download again, and the update history starts empty.' },
    @{ Id = 'network'; Group = 'Internet and updates'; Name = 'Reset the network'
       Why = 'For no internet, when flushing the DNS did not help.'
       When = 'other devices are online but this PC is not, or only some apps connect.'
       Steps = @('Writes down your network settings in a file', 'Resets Winsock and the IP settings to how Windows ships them', 'Flushes the DNS')
       Side = 'Needs a restart. An IP address or DNS set by hand goes back to automatic. A VPN app may need a repair after.' },
    @{ Id = 'winget'; Group = 'Internet and updates'; Name = 'Fix winget (the app installer)'
       Why = 'The Apps page needs winget. It is part of Windows.'
       When = 'apps do not install, or RigCare says winget is missing.'
       Steps = @('Checks winget', 'Switches it on for your account if it is off', 'Loads its app list again, and resets the list to Microsoft''s own sources if it is damaged'); Side = '' },
    @{ Id = 'disk'; Group = 'Check the hardware'; Name = 'Check the drives for errors'
       Why = 'Drive health and file system damage, in a few seconds.'
       When = 'files are damaged, or a game or app often can not read its files.'
       Steps = @('Reads what Windows noted about each drive', 'Reads the health each drive reports about itself', 'Scans a drive only when Windows noted a problem on it'); Side = ''
       Option = 'Full scan of every drive (minutes, on a big hard disk much longer)' },
    @{ Id = 'memory'; Group = 'Check the hardware'; Name = 'Test the memory (RAM)'
       Why = 'For crashes at random times, or after XMP, EXPO or overclocking.'
       When = 'the PC crashes or games close at random times.'
       Steps = @('Opens the memory test of Windows', 'You choose when it restarts and tests'); Side = 'You can not use the PC during the test, about 20 minutes.' },
    @{ Id = 'recovery'; Group = 'Check the hardware'; Name = 'Restart into the recovery screen'
       Why = 'Safe Mode, System Restore and Startup Repair are there.'
       When = 'you need Safe Mode, or Windows only half works.'
       Steps = @('Restarts the PC in 30 seconds, into the blue recovery screen'); Side = 'Save your work first. You can cancel in the 30 seconds. If the drive uses BitLocker or device encryption, have your recovery key ready (account.microsoft.com/devices/recoverykey): Safe Mode asks for it.' },
    @{ Id = 'bios'; Group = 'Check the hardware'; Name = 'Restart into the BIOS'
       Why = 'No need to press Del or F2 at the right moment.'
       When = 'you want to turn on XMP or EXPO, or change another BIOS setting.'
       Steps = @('Restarts the PC in 30 seconds, into the BIOS'); Side = 'Save your work first. If the drive uses BitLocker, have your recovery key ready before you change BIOS settings.' })

# ---- how Windows updates arrive
$script:UpdateChoices = @(
    @{ Id = 'default'; Name = 'Windows default'; Home = $true
       Text = 'Updates come as soon as Microsoft offers them. This also ends a pause and removes update rules other tools have set, so waiting updates start to download.' },
    @{ Id = 'security'; Name = 'Security first'; Home = $false
       Text = 'Monthly security updates come after 5 days, the big yearly Windows version after 120 days, when others have tested it. Windows then treats this PC as managed: some brand-new features come later too.' },
    @{ Id = 'pause7'; Name = 'Pause for 1 week'; Home = $true
       Text = 'No updates for 7 days, for example during a tournament or a trip. They come back by themselves. No security fixes arrive meanwhile.' },
    @{ Id = 'pause35'; Name = 'Pause for 5 weeks'; Home = $true
       Text = 'The longest pause Windows allows. Updates come back by themselves after it. No security fixes arrive meanwhile.' })

# ---- Windows features. Feature = Windows' own names; the first one decides if it shows as on.
$script:FeatureData = @(
    @{ Id = 'sandbox'; Feature = @('Containers-DisposableClientVM'); Virt = $true; Name = 'Windows Sandbox'
       Text = 'A clean, throw-away Windows in a window, to try programs you do not trust. Everything in it is gone when you close it.' },
    @{ Id = 'wsl'; Feature = @('Microsoft-Windows-Subsystem-Linux', 'VirtualMachinePlatform'); Virt = $true; Name = 'Linux on Windows (WSL)'
       Text = 'Runs Linux tools inside Windows, mostly for coding. After the restart, open Terminal and type: wsl --install' },
    @{ Id = 'hyperv'; Feature = @('Microsoft-Hyper-V-All'); Virt = $true; Name = 'Hyper-V'
       Text = 'Microsoft''s own virtual PCs. VMware, VirtualBox and some game anti-cheat can have trouble while it is on.' },
    @{ Id = 'vmp'; Feature = @('VirtualMachinePlatform'); Virt = $true; Name = 'Virtual Machine Platform'
       Text = 'Some Android emulators ask for it, and Linux on Windows needs it.' },
    @{ Id = 'net35'; Feature = @('NetFx3'); Virt = $false; Name = '.NET Framework 3.5'
       Text = 'For older programs and games that ask for .NET 2.0, 3.0 or 3.5.' },
    @{ Id = 'directplay'; Feature = @('DirectPlay'); Virt = $false; Name = 'DirectPlay'
       Text = 'For very old games (about 1996 to 2004) that ask for it. Switch it off again when you do not play them.' })

# ---- classic Windows panels: name, what is opened, what it is for
$script:PanelList = @(
    @('Control Panel', 'control', 'The old control panel'),
    @('Programs and Features', 'cpl:appwiz.cpl', 'Uninstall or change programs'),
    @('Network connections', 'cpl:ncpa.cpl', 'Your network adapters'),
    @('Power options', 'cpl:powercfg.cpl', 'Power plans'),
    @('Sound', 'cpl:mmsys.cpl', 'Speakers, microphones and their settings'),
    @('Mouse', 'cpl:main.cpl', 'Pointer speed and buttons'),
    @('Date and time', 'cpl:timedate.cpl', 'Clock and time zone'),
    @('Region', 'cpl:intl.cpl', 'Date, time and number formats'),
    @('Advanced system settings', 'exe:SystemPropertiesAdvanced.exe', 'Performance, startup and environment variables'),
    @('System Restore', 'exe:rstrui.exe', 'Go back to an earlier restore point'),
    @('Device Manager', 'msc:devmgmt.msc', 'Devices and drivers'),
    @('Disk Management', 'msc:diskmgmt.msc', 'For advanced users: drives and partitions'),
    @('Services', 'msc:services.msc', 'For advanced users: Windows services'),
    @('Task Scheduler', 'msc:taskschd.msc', 'Tasks that start by themselves'),
    @('Event Viewer', 'msc:eventvwr.msc', 'What Windows and apps wrote down'),
    @('Reliability history', 'exe:perfmon.exe /rel', 'A calendar of crashes and installs'),
    @('Resource Monitor', 'exe:resmon.exe', 'What uses the processor, disk and network'),
    @('System information', 'exe:msinfo32.exe', 'All parts of this PC in detail'),
    @('DirectX diagnostics', 'exe:dxdiag.exe', 'Graphics and sound details for game support'),
    @('Indexing options', 'control:/name Microsoft.IndexingOptions', 'What Windows search looks through'),
    @('Taskbar settings', 'uri:ms-settings:taskbar', 'Widgets and the search box: Windows lets only you change these'),
    @('Active hours', 'uri:ms-settings:windowsupdate-activehours', 'When Windows must not restart for updates'),
    @('Storage Sense', 'uri:ms-settings:storagepolicies', 'Let Windows clean up by itself'),
    @('All settings in one list', 'shell:::{ED7BA470-8E54-465E-825C-99712043E01C}', 'About 200 shortcuts in one window'))

# ---- what Microsoft Defender's names for threats mean, in plain words.
# A name is built like this: Type:Platform/Family.Variant!ending
# Microsoft explains it on learn.microsoft.com/defender-xdr/malware-naming, and the types under /criteria.

# type (more than one: with a comma) | bad = remove it, maybe = the user's choice | kind | what it is | what it can do | advice
$script:ThreatTypeText = @'
Trojan|bad|Trojan|A harmful program that pretends to be something useful.|It can steal data, bring more malware or let others into the PC.|remove
TrojanDownloader|bad|Malware downloader|A harmful program that gets other malware from the internet.|It can bring password stealers, ransomware and other malware to the PC.|remove
TrojanDropper|bad|Malware carrier|A harmful program that has other malware packed inside.|It puts that malware on the PC when it is opened.|remove
TrojanSpy,Spyware|bad|Spyware|A harmful program that watches in secret what you do.|It can record the keys you press and the screen, and send that to others.|pass
TrojanClicker|bad|Click trojan|A harmful program that clicks on ads and websites in secret.|It earns money for others, and it can slow down the PC and the internet.|remove
TrojanProxy|bad|Proxy trojan|A harmful program that sends the internet traffic of others through this PC.|Others can hide behind your internet address, so what they do looks like it came from you.|remove
TrojanNotifier|bad|Trojan|A harmful program that tells its maker about this PC.|It can send details about the PC, which helps others to attack it.|remove
PWS,PasswordStealer|bad|Password stealer|A harmful program that is made to steal passwords.|It can copy saved passwords and sign-ins, record the keys you press, and send all of it away.|pass
Backdoor|bad|Backdoor|A harmful program that opens a secret way into the PC.|Others can control the PC from far away, read your files and steal passwords.|pass
Ransom|bad|Ransomware|A harmful program that locks files and asks for money.|It can make photos and documents unreadable, also on connected drives.|ransom
Rogue|bad|Fake security program|A harmful program that pretends to protect the PC.|It shows false warnings to make you pay, and it does not protect anything.|remove
SupportScam|bad|Fake support message|A page or program that says the PC is broken, but it is not true.|It tries to make you call a false support number and pay.|remove
Phish,Phishing|bad|Fake page or mail|A page or file that pretends to come from a real company.|It tries to get your passwords or card details.|phish
Worm|bad|Worm|A harmful program that copies itself to other devices.|It spreads over networks, USB drives or messages, and it can bring more malware.|worm
Virus|bad|Virus|Harmful code that puts itself into other files.|It spreads when these files are opened, and it can damage programs and documents.|virus
Exploit|bad|Attack on a security hole|A file that uses a security hole in Windows or in a program.|It can start other malware without asking you.|exploit
VirTool|bad|Helper for malware|A tool or piece of code that is used to make or hide malware.|It can help other malware to run without being seen.|remove
Constructor|bad|Malware kit|A tool that is used to make malware.|It may not harm this PC by itself, but what it makes does.|remove
DDoS,DoS|bad|Attack program|A harmful program that floods websites with requests.|This PC can take part in attacks on others, and your internet can get slow.|remove
Flooder,EmailFlooder,Nuker|bad|Attack program|A tool that floods or crashes the devices or accounts of others.|It can be used for attacks on others, and your internet can get slow.|remove
Spammer,SpamTool|bad|Spam sender|A harmful program that sends unwanted messages.|It can send spam from this PC or in your name.|remove
Spoofer|bad|Disguise tool|A program that fakes a sender or an address.|It can be used to trick people or other devices.|remove
Dialer|bad|Dialer|A program that calls phone numbers with a modem.|It can run up costs on a phone line. Most PCs today have no phone modem, so it can do little there.|remove
Behavior|bad|Suspicious activity|A program did something that malware often does.|It can be malware at work, or a normal program that does something unusual.|acted
HackTool|maybe|Hacking tool|A tool that gets around locks or protection, such as cracks and some game tools.|It may do only what it says, but malware often hides in tools like this.|own
Tool|maybe|Tool with risks|A tool that can be used for good and for bad.|It may do only what it says, but others can misuse it on this PC.|own
RemoteAccess|maybe|Remote control tool|A program to see and control this PC from another place.|It is useful for help from far away, but it gives full control to the person who set it up.|remote
MonitoringTool|maybe|Monitoring tool|A program that records what is done on this PC.|It can save keys, websites, messages or pictures of the screen for the person who set it up.|remote
Joke|maybe|Joke program|A program that is made to tease people.|It can show false messages or strange effects, but it is not made to do damage.|joke
Tampering|maybe|Protection changer|A tool that can switch off or weaken the protection of the PC.|With less protection, malware gets in more easily.|tamper
Adware,PUAAdvertising|maybe|Ad program|A program that shows ads outside of its own window or on websites.|It can be annoying, slow down the browser and lead to bad websites.|pua
BrowserModifier|maybe|Browser changer|A program that changes the browser without asking you clearly.|It can change the start page or the search, and show more ads.|pua
SettingsModifier|maybe|Settings changer|Something that changes Windows settings, often without asking you clearly.|It can weaken the protection or change how Windows works.|settings
SoftwareBundler,PUABundler|maybe|Installer with extras|An installer that brings other programs along.|You can end up with programs, ads or browser changes that you did not want.|pua
PUADlManager|maybe|Download program|A download program that many people do not want.|It can show offers and bring other programs along.|pua
PUATorrent|maybe|Torrent program|A program that shares files directly between people.|The program itself can be fine, but shared files often have malware in them.|pua
PUAMiner|maybe|Crypto miner|A program that uses the PC to make digital money.|It makes the PC hot and slow and uses a lot of power. The money goes to the person who set it up.|miner
PUAMarketing|maybe|Tracking program|A program that reports what you do for market research.|It can send what you do on the PC to other companies.|pua
Misleading|maybe|Misleading program|A program that makes problems on the PC look bigger than they are.|It tries to make you pay for repairs that you may not need.|pua
Program,UwS,PUA,App|maybe|Unwanted program|A program that many people do not want.|It can show ads, slow down the PC or do things without asking you clearly.|pua
Vulnerable|maybe|Program with security hole|A normal program that has a known security hole.|It is not malware, but malware can use the hole.|update
VulnerableDriver|maybe|Driver with security hole|A driver that has a known security hole.|It is not malware, but malware can use it to take over Windows.|driver
EUS|maybe|Blocked by a rule|A file that a company or school has blocked on its PCs.|The name does not say that the file is harmful, only that a rule blocks it.|rule
?|bad|Unknown kind|Microsoft Defender reports this, but the name does not say what kind it is.|It can be harmful. The page from Microsoft may tell more.|unknown
'@

# Well-known names that need better words than their type: names | level | kind | what | does | advice.
# The names are regex pieces with a comma between them, and each one has to fit the whole name.
# An empty field keeps what the type says.
$script:ThreatFamilyText = @'
EICAR\w*|test|Harmless test file|The standard test file that shows if a virus scanner works.|It does nothing. It is not a virus.|test
Mi(mi)?katz\w*|bad|Password reading tool|A known hacking tool that reads passwords from the memory of Windows.|The person who uses it can get your passwords and move on to other PCs.|pass
Lumma(C2?)?,Red_?Line,Vidar,Steal_?C,Rac+oon,Rhadamanthys,Rise_?Pro,Azorult,Loki_?Bot,Form_?book,Agent_?Tesla,Snake_?Key_?logger,Mass_?Logger,Hawk_?Eye,Crypt_?Bot,[a-z0-9_]*Grabber,[a-z0-9_]*Stealer|bad|Password stealer|Known malware that is made to steal sign-ins.|It copies saved passwords, browser sign-ins, game accounts and crypto wallets, and sends them away.|pass
Quasar,Remcos,Bladabindi,X_?Worm,Nano_?Core,Net_?Wired?(RC)?,Ave_?Maria,War_?zone,Farfli,Zegost,Dark_?Comet,Fynloski,Orcus,Plug_?X,Cobalt_?Strike,Meterpreter,[a-z0-9_]*(?-i:R[aA][tT])|bad|Remote access trojan|Known malware that lets others control the PC.|They can see the screen, use the camera and microphone, read files and steal passwords.|pass
Emotet,Q[ab]k?bot,Trick_?Bot,Dridex,Zbot,Z_?Loader,Ursnif,Dana_?bot,Iced_?ID|bad|Banking trojan|Known malware that is after bank sign-ins.|It can steal bank and email passwords and bring more malware.|pass
Amadey,Smoke_?Loader,Gu_?Loader,Private_?Loader,Hijack_?Loader,Oyster_?Loader,Bumble_?Bee|bad|Malware downloader|Known malware that brings other malware to the PC.|It often brings password stealers, so your sign-ins can be stolen too.|pass
[a-z0-9_]*Miner,XM_?Rig\w*,Coin_?Hive||Crypto miner|A program that uses the PC to make digital money.|It makes the PC hot and slow and uses a lot of power. The money goes to the person who set it up.|miner
[a-z0-9_]*KMS[a-z0-9_]*,[a-z0-9_]*Activator,Wpakill|maybe|Activator (crack)|A tool that makes Windows or Office look paid.|It may do only that, but copies from unknown websites often bring malware along.|own
Key_?gen\w*,Crack,Cracks,Cracker,Crack_?Tool,Patcher|maybe|Crack or key maker|A tool that makes license keys or unlocks paid programs.|It may do only that, but Microsoft often finds malware on PCs that have such a tool.|own
Game_?Hack\w*,Game_?Cheat\w*,Game_?Trainer\w*,Cheat_?Engine|maybe|Game cheat|A tool that changes how a game works, such as a cheat or a trainer.|It may do only that, but malware often hides in such tools, and online games can ban your account.|own
Win_?Ring_?0\w*|maybe|Driver with security hole|A driver with a known security hole that many fan, light and temperature tools use.|It is not malware, but malware can use it to take over Windows.|driver
Hosts_?File_?Hijack|maybe|Changed hosts file|A change in the hosts file, the list in Windows that decides where websites lead.|It can block websites or send you to false ones. Tools that block ads or tracking change it too.|hosts
Defender_?Control,Mp_?Tamper\w*,Defender_?Tamper\w*,Bat_?Tamper\w*||Protection changer|Something that switches off or weakens the protection of Windows.|With less protection, malware gets in more easily.|tamper
Wacatac,Wacapew,Fuery,Fuerboos,Cloxer,Sonbokli,Kepavll,Malgent,Mountsi,Sabsik|||A general name that Microsoft gives to many different files.|The name does not say what exactly this file does. A real threat can steal data or bring more malware.|general
'@

$script:ThreatAdvice = @{
    remove   = 'Remove it. If it came with a download, do not open that download again.'
    pass     = 'Remove it. After removing it, change your passwords, best from another device, and sign out on all devices.'
    phish    = 'Remove it. If you typed a password there, change that password, best from another device.'
    ransom   = 'Do not pay. Disconnect other drives, remove it, and bring your files back from a backup.'
    worm     = 'Remove it. Then scan your USB drives and your other PCs too.'
    virus    = 'Remove it. If a program does not start after that, install it again from the website of its maker.'
    exploit  = 'Remove it. Then install the updates for Windows, the browser and your other programs.'
    acted    = 'Remove it if you do not know the program. If you know it well, this can be a false alarm.'
    own      = 'Security programs often report such tools, and the scanner cannot know if this one is harmless. Keep it only if you know where it came from.'
    general  = 'Remove it, unless it is a tool or mod and you know where it came from. The scanner cannot know if such a tool is harmless.'
    remote   = 'Keep it only if you set it up or agreed to it. If you do not know it, remove it and change your passwords, best from another device.'
    pua      = 'Microsoft calls it unwanted, not malware. Keep it if you chose it yourself and use it. If not, remove it.'
    miner    = 'Remove it, unless you set it up yourself.'
    joke     = 'It is your choice. Remove it if you do not want it.'
    settings = 'Keep it if you or a tool you trust changed this on purpose. If you do not know it, remove it.'
    hosts    = 'Keep it if you or a tool you trust added these lines. Removing it can take away your own lines in this file too.'
    tamper   = 'Remove it, unless you switched the protection off yourself. After that, check in Windows Security that the protection is on.'
    update   = 'Update the program from the website of its maker, or remove it if you do not need it.'
    driver   = 'Update the program it belongs to. If you remove the driver, that program may stop working until it is updated.'
    rule     = 'Ask the people who look after this PC before you change anything.'
    test     = 'It is harmless. You can keep it or remove it.'
    unknown  = 'Remove it, unless you know exactly what it is and where it came from.'
}

# The two lists as tables. The types by name, the families in their order: the first one that fits counts.
$script:ThreatTypes = @{}
foreach ($line in ($script:ThreatTypeText -split "`r?`n")) {
    $f = $line.Split('|'); if ($f.Count -ne 6) { continue }
    foreach ($id in $f[0].Split(',')) { $script:ThreatTypes[$id] = @{ Level = $f[1]; Kind = $f[2]; What = $f[3]; Does = $f[4]; Advice = $f[5] } }
}
$script:ThreatFamilies = @(foreach ($line in ($script:ThreatFamilyText -split "`r?`n")) {
    $f = $line.Split('|'); if ($f.Count -ne 6) { continue }
    @{ Names = '^(?:' + $f[0].Replace(',', '|') + ')$'; Level = $f[1]; Kind = $f[2]; What = $f[3]; Does = $f[4]; Advice = $f[5] }
})

# A name from Microsoft Defender in plain words. Every name gets an answer, also an empty or a strange one.
function Get-ThreatWords([string]$Name) {
    $n = ($Name -replace '[^\x20-\x7E]', '').Trim(); if ($n.Length -gt 200) { $n = $n.Substring(0, 200) }
    $type = [regex]::Match($n, '^[A-Za-z]+').Value
    $family = (($n -split '/')[-1] -split '[.!:@\s]')[0]
    $id = $type
    if (-not $script:ThreatTypes.ContainsKey($id)) { $id = $(if ($type -like 'Trojan*') { 'Trojan' } elseif ($type -like 'PUA*') { 'PUA' } elseif ($type -like '*Tampering') { 'Tampering' } else { '?' }) }
    $w = $script:ThreatTypes[$id].Clone(); $test = $false
    # A crack or a game tool that is reported as a trojan stays a trojan: only the words of a real threat, a
    # miner or a general name go over a bad type. Ransomware keeps its own words, the advice there matters most.
    foreach ($f in $script:ThreatFamilies) {
        if ($family -notmatch $f.Names) { continue }
        $test = $f.Level -eq 'test'
        if (-not $test -and ($id -eq 'Ransom' -or ($f.Level -eq 'maybe' -and $w.Level -eq 'bad' -and $id -ne '?'))) { continue }
        foreach ($k in 'Level', 'Kind', 'What', 'Does', 'Advice') { if ($f[$k]) { $w[$k] = $f[$k] } }
        if ($test) { $w.Level = 'maybe' }
        break
    }
    # What the endings mean, from Microsoft's own pages about single threats: !ml and !cl come from machine
    # learning, !MTB and !rfn from how a file acts, not from a fixed pattern. Others (!dha, !pz, !bit) are not explained.
    $guess = (-not $test -and $n -match '!(ml|cl|MTB|rfn)$')
    $advice = $script:ThreatAdvice[$w.Advice]
    if ($guess) { $advice += ' This is a guess from how the file looks or acts. Such guesses are sometimes wrong, mostly with small unknown tools.' }
    $url = 'https://www.microsoft.com/en-us/wdsi/threats'
    if ($n) { $url += '/malware-encyclopedia-description?Name=' + [uri]::EscapeDataString($n) }
    return [pscustomobject]@{ Kind = $w.Kind; Level = $w.Level; What = $w.What; Does = $w.Does; Advice = $advice; Guess = $guess; Url = $url }
}

# =============================================================================
#  The parts below are used by the RigCare window (the text version above uses
#  the same cleanup, tweak and check code).
# =============================================================================

# A line for the job log. In the window it goes to "Details", in text mode it is printed.
function Write-JobLog([string]$Text) { Say ('   ' + $Text) DarkGray }

# True when Stop was pressed. The current step is always finished first.
function Test-JobStop { return $false }

# ------------------------------------------------------- one switch per tweak --

# Tweaks made only of registry values, one per @{}. Each value in Reg is:
#   hive, key, name, type, value when ON, Windows' own value ($null = not there)
# Need: only on a PC that has it. Pol: a policy that wins over this setting.
# Keep: already on without RigCare, so it is not switched off here. Page: where
# to change it by hand if Windows does not let another program do it.
# Level: 'safe' = switch it freely, 'care' = it asks first and says the downside.
# Apply: now, explorer (Explorer restarts), signout, restart.
# Min / Max: Windows build range (22000 = Windows 11), 0 = no limit.

# -All: also the values that only another Windows version gets (to find what was saved there)
function Get-TweakReg($Def, [switch]$All) {
    foreach ($r in @($Def.Reg)) {
        # A 7th part means: only on Windows 10, or only where Windows has this class (the second right-click menu)
        if ($All) { }
        elseif (@($r).Count -gt 6 -and $r[6] -eq 'win10') { if ([Environment]::OSVersion.Version.Build -ge 22000) { continue } }
        elseif (@($r).Count -gt 6 -and -not (Test-Path -LiteralPath ('HKLM:\' + ($r[1] -replace '\\InprocServer32$', '')))) { continue }
        # HKUD = the sign-in screen, before anyone is signed in
        $root = switch ($r[0]) { 'HKCU' { $script:U.Reg } 'HKUD' { 'Registry::HKEY_USERS\.DEFAULT' } default { 'HKLM:' } }
        $x = [pscustomobject]@{ Path = ($root + '\' + $r[1]); Name = $r[2]; Type = $r[3]; On = $r[4]; Off = $r[5] }
        if ($x.Type -eq 'Bit2') {
            # One bit of a number that is saved as text: the other bits stay as they are
            $n = [int64]0
            if (-not [int64]::TryParse([string](Get-RegValue $x.Path $x.Name), [ref]$n)) { $n = [int64]$r[5] }
            $x.Type = 'String'; $x.On = [string]($n -bor 2); $x.Off = [string]($n -band (-bnot [int64]2))
        }
        if ($x.Type -eq 'Upto') {
            # This number or a lower one is fine: a lower one is left as it is
            $x.Type = 'DWord'
            $n = Get-RegValue $x.Path $x.Name
            if ($null -ne $n -and [int64]$n -ge 0 -and [int64]$n -lt [int64]$x.On) { $x.On = [int]$n }
        }
        $x
    }
}

function Get-TweakDef([string]$Id) {
    foreach ($d in $script:TweakData) { if ($d.Id -eq $Id) { return $d } }
    return $null
}

function Test-TweakFits($Def) {
    $build = [Environment]::OSVersion.Version.Build
    if ([int]$Def.Min -gt 0 -and $build -lt [int]$Def.Min -and -not ($Def.Win10 -and $build -lt 22000)) { return $false }
    if ([int]$Def.Max -gt 0 -and $build -gt [int]$Def.Max) { return $false }
    # Came with a monthly update: Ubr is the number after the dot in 26200.9278
    if ([int]$Def.Ubr -gt 0 -and $build -le 26299 -and [int](Get-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'UBR') -lt [int]$Def.Ubr) { return $false }
    # An older way to do the same as another switch: only when that one is not there
    if ($Def.Unless -and (Test-TweakFits (Get-TweakDef $Def.Unless))) { return $false }
    if ($Def.Need -eq 'desktop' -and $script:IsLaptop) { return $false }
    if ($Def.Need -eq 'hiber' -and -not (Test-Hibernation)) { return $false }
    if ($Def.Need -eq 'pro' -and (Test-HomeEdition)) { return $false }
    if ($Def.Need -eq 'domode' -and -not (Get-Command Set-DODownloadMode -ErrorAction SilentlyContinue)) { return $false }
    return $true
}

# Same value? Numbers are compared as numbers, text as text.
function Test-SameValue($Now, $Want) {
    if ($null -eq $Want) { return ($null -eq $Now) }
    if ($null -eq $Now) { return $false }
    if ($Want -is [int]) { try { return ([int64]$Now -eq [int64]$Want) } catch { return $false } }
    return ([string]$Now -eq [string]$Want)
}

# Is a tweak of the list on right now? Every one of its values has to be right.
function Test-TweakData($Def) {
    if ($Def.Id -eq 'hibernation') { return (-not (Test-Hibernation)) }
    if ($Def.Id -eq 'sharing') { return ([string](Get-DODownloadMode -ErrorAction SilentlyContinue) -eq 'CdnOnly') }
    foreach ($r in @(Get-TweakReg $Def)) {
        $now = Get-RegValue $r.Path $r.Name
        # A value that is not there counts as Windows' default
        if ($null -eq $now -and $null -ne $r.Off) { $now = $r.Off }
        if (-not (Test-SameValue $now $r.On)) { return $false }
    }
    return $true
}

function Test-Hibernation {
    return ((Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled') -eq 1)
}

# Hibernation on again, with the same file size as before
function Restore-Hibernation($e) {
    if (-not $e.On) { & powercfg.exe /hibernate off 2>$null | Out-Null; return (-not (Test-Hibernation)) }
    & powercfg.exe /hibernate on 2>$null | Out-Null
    if ([string]$e.Type -eq '1') { & powercfg.exe /hibernate /size 0 2>$null | Out-Null; & powercfg.exe /hibernate /type reduced 2>$null | Out-Null }
    elseif ([string]$e.Size -match '^\d{2,3}$' -and [int]$e.Size -ge 40 -and [int]$e.Size -le 100) { & powercfg.exe /hibernate /size ([int]$e.Size) 2>$null | Out-Null }
    return (Test-Hibernation)
}

# The classic right-click menu is an empty key that hides the new menu. Undo
# removes that key again, and only if it is exactly one of these. Newer Windows
# 11 builds look for the second one.
$script:ClassicKeys = @('\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}', '\Software\Classes\CLSID\{51668040-5e31-4023-bbe3-149163bd80f1}')

function Set-TweakData($Def) {
    if ($Def.Id -eq 'hibernation') {
        Save-Special 'hiber'
        & powercfg.exe /hibernate off 2>$null | Out-Null
        return
    }
    if ($Def.Id -eq 'sharing') {
        Save-Special 'domode'
        Set-DODownloadMode -DownloadMode CdnOnly -ErrorAction Stop
        return
    }
    foreach ($r in @(Get-TweakReg $Def)) {
        if ($null -eq $r.On) {
            # ON means "this value is not there": save it, then take it away
            if ($null -ne (Get-RegValue $r.Path $r.Name)) { Save-RegValue $r.Path $r.Name; Remove-Reg $r.Path $r.Name }
        } else { Set-Reg $r.Path $r.Name $r.On $r.Type }
    }
}

# Which saved values belong to one tweak (also those saved by older versions)
function Get-TweakKeys([string]$Id) {
    $HK = $script:U.Reg
    $def = Get-TweakDef $Id
    if ($def) {
        if ($Id -eq 'hibernation') { return @('hiber') }
        if ($Id -eq 'sharing') { return @('domode') }
        return @(Get-TweakReg $def -All | ForEach-Object { "reg|$($_.Path)|$($_.Name)" })
    }
    switch ($Id) {
        'updates' { return @(@($script:UpdRules) + @($script:UpdOld) + @($script:UpdServer) | ForEach-Object { "reg|$($script:UpdKey + $_[0])|$($_[1])" }) }
        'power' { return @('power') }
        'pagefile' { return @('pagefile') }
        'telemetry' { return @('svc|DiagTrack') }
        'gamemode' { return @("reg|$HK\Software\Microsoft\GameBar|AutoGameModeEnabled", "reg|$HK\Software\Microsoft\GameBar|AllowAutoGameMode") }
        'recording' { return @("reg|$HK\System\GameConfigStore|GameDVR_Enabled", "reg|$HK\Software\Microsoft\Windows\CurrentVersion\GameDVR|AppCaptureEnabled",
                               "reg|$HK\Software\Microsoft\Windows\CurrentVersion\GameDVR|HistoricalCaptureEnabled") }
        'mouse' { return @(@('MouseSpeed', 'MouseThreshold1', 'MouseThreshold2') | ForEach-Object { "reg|$HK\Control Panel\Mouse|$_" }) }
        'sticky' { return @($script:AccessKeys | ForEach-Object { "reg|$HK\Control Panel\Accessibility\$($_[0])|Flags" }) }
        'hags' { return @('reg|HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers|HwSchMode') }
        'windowed' { return @("reg|$HK\Software\Microsoft\DirectX\UserGpuPreferences|DirectXUserGlobalSettings") }
        'animations' { return @("reg|$HK\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize|EnableTransparency",
                                "reg|$HK\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced|TaskbarAnimations",
                                "reg|$HK\Control Panel\Desktop\WindowMetrics|MinAnimate") }
    }
    return @()
}

# Everything RigCare's tweaks can ever write. Only these are put back from the
# saved file, so an edited file can never make RigCare (which runs as admin)
# write anything else.
function Test-KnownEntry($e) {
    if ($e.Kind -eq 'svc') { return ([string]$e.Name -eq 'DiagTrack' -and @('Automatic', 'Manual', 'Disabled', 'AutomaticDelayedStart') -contains [string]$e.StartType) }
    if ($e.Kind -eq 'power') { return ([string]$e.Guid -match ('^' + $script:GuidRx + '$')) }
    if ($e.Kind -eq 'domode') { return (@('CdnOnly', 'Lan', 'Internet') -contains [string]$e.Mode) }
    if ($e.Kind -ne 'reg') { return ($e.Kind -in 'pagefile', 'hiber') }
    if ($null -eq $script:KnownKeys) {
        $script:KnownKeys = @{}
        $ids = @('gamemode', 'recording', 'mouse', 'sticky', 'hags', 'windowed', 'animations', 'updates') + @($script:TweakData | ForEach-Object { $_.Id })
        foreach ($id in $ids) { foreach ($k in @(Get-TweakKeys $id)) { $script:KnownKeys[(Get-PlainKey $k)] = $true } }
    }
    return $script:KnownKeys.ContainsKey((Get-PlainKey ('reg|' + [string]$e.Path + '|' + [string]$e.Name)))
}

# HKCU:\X, Registry::HKEY_USERS\S-1-5-21...\X: the same setting, so the same plain key
function Get-PlainKey([string]$Key) {
    return ($Key -replace '^reg\|(HKCU:|Registry::HKEY_USERS\\S-1-[\d-]+)\\', 'user|').ToLowerInvariant()
}

# Puts one tweak back: your own old values when RigCare saved them, otherwise
# the values Windows has by default.
function Undo-Tweak([string]$Id) {
    Read-Backup
    foreach ($k in @(Get-TweakKeys $Id)) {
        if (-not $script:Backup.ContainsKey($k)) { continue }
        if (Restore-Entry $script:Backup[$k]) { $script:Backup.Remove($k) }
    }
    $script:Backup.Remove("tweak|$Id")
    [void](Write-Backup)
    if ($Id -eq 'mouse') { Update-MouseNow }
    # It was already on before RigCare: switching it off means Windows' default
    if (Test-Tweak $Id) { Set-TweakDefault $Id }
    return (-not (Test-Tweak $Id))
}

# Windows' own default of a tweak. The value it replaces is saved too, so
# "Put everything back" still knows how this PC was.
function Set-TweakDefault([string]$Id) {
    $HK = $script:U.Reg
    $def = Get-TweakDef $Id
    if ($def) {
        if ($Id -eq 'hibernation') { Save-Special 'hiber'; & powercfg.exe /hibernate on 2>$null | Out-Null; return }
        if ($Id -eq 'sharing') { Save-Special 'domode'; Set-DODownloadMode -DownloadMode Lan -ErrorAction Stop; return }
        foreach ($r in @(Get-TweakReg $def)) {
            if ($null -ne $r.Off) { Set-Reg $r.Path $r.Name $r.Off $r.Type }
            elseif ($null -ne (Get-RegValue $r.Path $r.Name)) { Save-RegValue $r.Path $r.Name; Remove-Reg $r.Path $r.Name }
        }
        return
    }
    switch ($Id) {
        'power' { Save-Special 'power'; [void](Restore-Plan $script:Balanced) }
        'gamemode' { Set-Reg "$HK\Software\Microsoft\GameBar" 'AutoGameModeEnabled' 0 'DWord' }
        'recording' {
            Set-Reg "$HK\System\GameConfigStore" 'GameDVR_Enabled' 1 'DWord'
            Set-Reg "$HK\Software\Microsoft\Windows\CurrentVersion\GameDVR" 'AppCaptureEnabled' 1 'DWord'
        }
        'mouse' {
            foreach ($p in @(@('MouseSpeed', '1'), @('MouseThreshold1', '6'), @('MouseThreshold2', '10'))) { Set-Reg "$HK\Control Panel\Mouse" $p[0] $p[1] 'String' }
            Update-MouseNow
        }
        'sticky' {
            # Only the shortcut comes back. The feature itself stays as you have it.
            foreach ($k in $script:AccessKeys) {
                $p = "$HK\Control Panel\Accessibility\$($k[0])"
                $f = 0
                if (-not [int]::TryParse([string](Get-RegValue $p 'Flags'), [ref]$f)) { $f = [int]$k[1] }
                Set-Reg $p 'Flags' ([string]($f -bor 4)) 'String'
            }
        }
        'telemetry' { Save-Special 'svc|DiagTrack'; Set-Service -Name DiagTrack -StartupType Automatic -ErrorAction Stop; Start-Service -Name DiagTrack -ErrorAction SilentlyContinue }
        'hags' { Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 1 'DWord' }
        'windowed' { Set-DxSetting 'SwapEffectUpgradeEnable' '0' }
        'animations' {
            Set-Reg "$HK\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" 'EnableTransparency' 1 'DWord'
            Set-Reg "$HK\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" 'TaskbarAnimations' 1 'DWord'
            Set-Reg "$HK\Control Panel\Desktop\WindowMetrics" 'MinAnimate' '1' 'String'
        }
    }
}

# What a tweak of the list changes, in plain registry words (for "Exactly what it changes")
function Get-TweakWhere([string]$Id) {
    $def = Get-TweakDef $Id
    if (-not $def) { return (Get-TweakChange $Id) }
    if ($Id -eq 'hibernation') { return 'powercfg /hibernate off' }
    if ($Id -eq 'sharing') { return 'Set-DODownloadMode CdnOnly  (Windows default: Lan)' }
    $l = foreach ($r in @(Get-TweakReg $def)) {
        $p = ($r.Path -replace '^Registry::HKEY_USERS\\S-1-[\d-]+', 'HKCU' -replace '^(HKCU|HKLM):', '$1')
        $off = if ($null -eq $r.Off) { 'not set' } else { $r.Off }
        $on = if ($null -eq $r.On) { 'not set' } elseif ([string]$r.On -eq '') { '(empty)' } else { $r.On }
        '{0}\{1} = {2}  (Windows default: {3})' -f $p, $r.Name, $on, $off
    }
    return (@($l) -join "`n")
}

# All tweaks for this PC, as rows for the window
function Get-TweakRows {
    # Home asked this a moment ago: that answer is used. Later it is asked again, because Windows
    # can have installed the driver of the graphics card since. (Not Get-Date: the clock can be repaired.)
    $pc = if ($script:PcSeen -and $script:PcSeenAge.Elapsed.TotalSeconds -lt 60) { $script:PcSeen } else { Get-PcInfo }
    $script:IsLaptop = $pc.Laptop
    $script:PagefileOff = Test-PagefileOff
    Read-Backup
    $rows = @()
    $gameGroup = 'Games and speed'
    foreach ($t in @(Get-Tweaks $pc)) {
        $h = @($script:TweakHelp[$t.Id]) -join ' '
        $m = [regex]::Match($h, '^Does:\s*(.*?)\s*You notice:\s*(.*?)\s*Downside:\s*(.*)$')
        $group = switch ($t.Id) { 'telemetry' { 'Privacy' } 'animations' { 'Look and feel' } default { $gameGroup } }
        $rows += [pscustomobject]@{ Id = $t.Id; Name = $t.Name; Why = $t.Why; Group = $group; Level = $(if ($t.Id -in 'telemetry', 'power') { 'care' } else { 'safe' })
            Rec = ($t.Selected -and $t.Id -ne 'telemetry'); On = [bool]$t.Done; Mine = (Test-TweakMine $t.Id); Saved = (Test-TweakSaved $t.Id); Apply = $(if ($t.Restart) { 'restart' } else { 'now' })
            Does = $m.Groups[1].Value; Notice = $m.Groups[2].Value; Down = $m.Groups[3].Value; Where = (Get-TweakChange $t.Id); OneWay = ($t.Id -eq 'pagefile') }
    }
    $isHome = Test-HomeEdition
    foreach ($d in $script:TweakData) {
        # One that RigCare switched on stays on the page, also when this Windows has a newer way since
        if (-not (Test-TweakFits $d) -and -not (Test-TweakMine $d.Id)) { continue }
        $down = $d.Down
        if ($isHome -and $d.Id -in 'recall', 'paintai', 'notepadai') {
            $down += ' Microsoft lists this for Windows Pro and higher, so Windows Home may ignore it.'
            if ($d.Id -eq 'recall') { $down += ' Check Settings > Privacy & security > Recall & snapshots.' }
        }
        $rows += [pscustomobject]@{ Id = $d.Id; Name = $d.Name; Why = $d.Why; Group = $d.Group; Level = $d.Level; Rec = [bool]$d.Rec
            On = (Test-TweakData $d); Mine = (Test-TweakMine $d.Id); Saved = (Test-TweakSaved $d.Id); Apply = $d.Apply; Does = $d.Does; Notice = $d.Notice; Down = $down; Where = (Get-TweakWhere $d.Id); OneWay = $false
            Lock = $(if ($d.Pol -and $null -ne (Get-RegValue ('HKLM:\' + $d.Pol[0]) $d.Pol[1])) { 'Set by a policy on this PC' } else { '' }); Keep = [bool]$d.Keep; Page = $d.Page }
    }
    return $rows
}

# Changes that are saved but have no switch on the page (how updates arrive, or
# a switch this Windows does not show any more). "Put everything back" lists them too.
function Get-OtherSaved($Rows) {
    $ids = @($Rows | ForEach-Object { 'tweak|' + $_.Id })
    return @($script:Backup.Values | Where-Object { $_.Kind -eq 'tweak' -and $ids -notcontains $_.Key } | ForEach-Object { [string]$_.Name })
}

# Did RigCare change this one? (then its old values are saved and can go back)
function Test-TweakMine([string]$Id) {
    if ($script:Backup.ContainsKey("tweak|$Id")) { return $true }
    return $false
}

# Is there an old value of this one that can go back? (also when you switched off
# something that was on before RigCare)
function Test-TweakSaved([string]$Id) {
    foreach ($k in @(Get-TweakKeys $Id)) { if ($script:Backup.ContainsKey($k)) { return $true } }
    return $false
}

# Switches one tweak and reads it back. Returns what really happened.
function Set-TweakState([string]$Id, [string]$Name, [bool]$On) {
    $r = [pscustomobject]@{ Id = $Id; Name = $Name; Ok = $false; On = (-not $On); Mine = $false; Saved = $false; Error = ''; Blocked = $false }
    try {
        if ($On) {
            Read-Backup
            Invoke-Tweak ([pscustomobject]@{ Id = $Id; Name = $Name })
            if (Test-Tweak $Id) {
                $s = Get-State; $s.LastTweaks = (Get-Date).ToString('s'); Save-State $s
            } else {
                # It did not take: nothing half-done is left behind
                [void](Undo-Tweak $Id)
                $r.Error = 'Windows did not accept this change, so it was put back.'
            }
        } else {
            if (-not (Undo-Tweak $Id)) { $r.Error = 'Windows did not let RigCare put this back.' }
        }
    } catch {
        $r.Error = $_.Exception.Message
        # Windows guards a few of its settings, so that only its own Settings app can change them
        if ($_.Exception -is [UnauthorizedAccessException] -or $_.Exception -is [Security.SecurityException]) { $r.Blocked = $true; $r.Error = 'Windows blocks this change on this PC. Use the Settings app for it.' }
        if ($On) { try { [void](Undo-Tweak $Id) } catch {} }
    }
    $r.On = [bool](Test-Tweak $Id)
    $r.Ok = ($r.On -eq $On)
    if ($r.Ok) { $r.Error = '' }
    try { Read-Backup } catch {}
    $r.Mine = Test-TweakMine $Id
    $r.Saved = Test-TweakSaved $Id
    return $r
}

# Several tweaks in one go, with a restore point first if asked
function Invoke-TweakSet($Items, [bool]$RestorePoint) {
    $res = [pscustomobject]@{ Done = @(); Failed = @(); Point = ''; Stopped = $false }
    if ($RestorePoint) {
        Show-Progress 0 1 'Making a System Restore point (up to a minute)'
        $res.Point = New-RestorePoint
    }
    $i = 0
    foreach ($t in @($Items)) {
        if (Test-JobStop) { $res.Stopped = $true; break }
        $i++
        Show-Progress $i @($Items).Count ('Switching on: ' + $t.Name)
        $r = Set-TweakState $t.Id $t.Name $true
        if ($r.Ok) { $res.Done += $r; Write-JobLog ('OK      ' + $t.Name) } else { $res.Failed += $r; Write-JobLog ('failed  ' + $t.Name + ': ' + $r.Error) }
    }
    return $res
}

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

# --------------------------------------------------------- startup and bloatware --

# Turns one startup app on or off, the way Task Manager does. Returns if it worked.
function Set-StartupApp($App, [bool]$On) {
    try {
        if (-not (Test-Path -LiteralPath $App.Approved)) { [void](New-Item -Path $App.Approved -Force -ErrorAction Stop) }
        # Same format Task Manager uses: 02 = on, 03 = off + when it was turned off
        $bytes = New-Object byte[] 12
        if ($On) { $bytes[0] = 2 }
        else { $bytes[0] = 3; [Array]::Copy([BitConverter]::GetBytes((Get-Date).ToFileTime()), 0, $bytes, 4, 8) }
        [void](New-ItemProperty -LiteralPath $App.Approved -Name $App.Name -Value $bytes -PropertyType Binary -Force -ErrorAction Stop)
        $App.On = $On; $App.New = $On
        return $true
    } catch { return $false }
}

function Get-StartupList { return @(Get-StartupApps | Sort-Object @{ Expression = { $_.Note -like 'keep*' } }, Display) }

function Get-BloatState {
    $installed = @(Get-UserApps)
    $names = @($installed | ForEach-Object { $_.Name })
    $after = @()
    try {
        # Only shown shorter here. The list itself is cleaned by the next removal: an app that is
        # being removed right now is on the list and still installed.
        $after = @(Read-Removed | Where-Object { $names -notcontains $_.Pkg })
    } catch { Write-JobLog $_.Exception.Message }
    return [pscustomobject]@{ Apps = @(Get-BloatApps $installed); Removed = $after }
}

# ------------------------------------------------------------------ games, DNS --

# Status of the Microsoft files games need, as rows: kind (ok / warn / info), name, text
function Get-GameFileRows {
    $dirs = Get-SysDirs
    $rows = @()
    $kinds = @()
    if ($dirs.X64) { $kinds += , @('64-bit', $dirs.X64, @('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')) }
    $kinds += , @('32-bit', $dirs.X86, @('msvcp140.dll', 'vcruntime140.dll'))
    foreach ($k in $kinds) {
        $s = Get-VcState $k[1] $k[2]
        $n = 'Visual C++ 2015-2026, ' + $k[0]
        if (-not $s.Ok) { $rows += New-FileRow 'warn' $n ('Missing: ' + ($s.Missing -join ', ')) 'Most games and apps need this one.' }
        elseif ($s.Version -and [version]$s.Version -lt [version]'14.40') { $rows += New-FileRow 'warn' $n ('Version {0} is old' -f $s.Version) 'Newer games can need the latest.' }
        else { $rows += New-FileRow 'ok' $n ('Installed' + $(if ($s.Version) { ', version ' + $s.Version } else { '' })) '' }
    }
    foreach ($v in @(@($script:OldVc) + , @('2008') + , @('2005'))) {
        $miss = Get-OldVcMissing $dirs $v[0] @($v | Select-Object -Skip 1)
        if ($miss.Count -eq 0) { $rows += New-FileRow 'ok' ('Visual C++ ' + $v[0]) 'Installed' '' }
        else { $rows += New-FileRow 'info' ('Visual C++ ' + $v[0]) ('Missing: ' + ($miss -join ' and ')) 'Only some older games need it.' }
    }
    $miss = @(Get-DxMissing $dirs)
    $dxMissing = $miss.Count; $dxAll = $script:DxFiles.Count * @($dirs.X64, $dirs.X86 | Where-Object { $_ }).Count
    if ($dxMissing -eq 0) { $rows += New-FileRow 'ok' 'DirectX files for older games' ('Installed, all {0} files' -f $dxAll) '' }
    else {
        $txt = if ($dxMissing -eq $dxAll) { 'Not installed' } else { '{0} of {1} files missing: {2}' -f $dxMissing, $dxAll, ((@($miss | Select-Object -Unique -First 4) -join ', ') + $(if (@($miss | Select-Object -Unique).Count -gt 4) { ' and more' })) }
        $rows += New-FileRow 'info' 'DirectX files for older games' $txt 'Only some older games need them. DirectX 12 is not changed.'
    }
    return [pscustomobject]@{ Rows = $rows; Fix = @(Get-GameFix $dirs) }
}

# The older DirectX files that are not there (a name twice: missing in both system folders)
function Get-DxMissing($Dirs) {
    foreach ($d in @($Dirs.X64, $Dirs.X86)) {
        if (-not $d) { continue }
        foreach ($f in $script:DxFiles) { if (-not (Test-Path -LiteralPath (Join-Path $d $f))) { $f } }
    }
}

# What the button on the Games page installs: the missing Visual C++ versions, and
# Microsoft's own DirectX package when one of its files is missing
function Get-GameFix($Dirs) {
    Get-VcFixList $Dirs
    if (@(Get-DxMissing $Dirs).Count -gt 0) { [pscustomobject]@{ Id = 'Microsoft.DirectX'; Name = 'DirectX files for older games' } }
}

function New-FileRow([string]$Kind, [string]$Name, [string]$Text, [string]$Hint) {
    [pscustomobject]@{ Kind = $Kind; Name = $Name; Text = $Text; Hint = $Hint }
}

# Installs the missing packages from Microsoft, then looks at the files again
function Invoke-VcFix($List) {
    $res = @(Invoke-AppJob 'install' @($List | ForEach-Object { [pscustomobject]@{ Id = $_.Id; Name = $_.Name; NoAdmin = $false } }))
    $left = @(Get-GameFix (Get-SysDirs))
    foreach ($r in $res) {
        $r.Ok = (@($left | Where-Object { $_.Id -eq $r.Id }).Count -eq 0)
        if (-not $r.Ok -and $r.Code -eq -1978335189) { $r.Text = 'Windows says it is installed, but files of it are gone. Open Settings > Apps, find it in the list, choose Modify, then Repair.' }
    }
    return [pscustomobject]@{ Results = $res; State = (Get-GameFileRows) }
}

# The GPU guide as rows for the window: kind (line, set, note), name, text.
# The guide's own text is used: these small functions catch what it would print.
function Get-GpuGuideRows([string]$Tier, [bool]$Mine) {
    $rows = New-Object System.Collections.Generic.List[object]
    function Say([string]$Text = '', [string]$Color = 'Gray') { if ($Text.Trim()) { $rows.Add([pscustomobject]@{ Kind = 'line'; Name = ''; Text = $Text.Trim() }) } }
    function Say-Parts { }
    function Say-Note([string]$Text) { $rows.Add([pscustomobject]@{ Kind = 'note'; Name = ''; Text = $Text.Trim() }) }
    function Show-Set([string]$Name, [string]$Value) { $rows.Add([pscustomobject]@{ Kind = 'set'; Name = $Name; Text = $Value }) }
    Write-GpuTier $Tier $Mine
    # Lines that were cut to fit the text window are one sentence again
    $out = New-Object System.Collections.Generic.List[object]
    foreach ($r in $rows) {
        $last = if ($out.Count -gt 0) { $out[$out.Count - 1] } else { $null }
        if ($last -and $r.Kind -eq $last.Kind -and $r.Kind -ne 'set' -and ($r.Kind -eq 'note' -or $last.Text -notmatch '[.:]$')) { $last.Text += ' ' + $r.Text } else { $out.Add($r) }
    }
    return $out.ToArray()
}

# The DNS page: what is used now, how fast each one answers, and your old one if saved
function Get-DnsState([bool]$Measure) {
    $link = Get-NetLink
    $info = Get-DnsInfo $link
    $old = $null
    try { $b = (Get-State).DnsBackup; if ($b) { $old = [string]$b | ConvertFrom-Json } } catch {}
    if ($old -and ([string]$old.Alias -ne $info.Alias -or $info.Id -eq 'hand')) { $old = $null }
    $speed = @{}
    if ($Measure -and $info.IfIndex) {
        $i = 0
        foreach ($p in $script:DnsList) {
            $i++
            Show-Progress $i $script:DnsList.Count ('Testing ' + $p.Name)
            $srv = if ($p.Id -eq 'auto') { if ($link.V6) { $null } elseif (@($info.Dhcp4).Count) { @($info.Dhcp4)[0] } elseif ($info.Id -eq 'auto') { @($info.V4)[0] } else { $null } }
                   elseif ($link.V6) { $p.V6[0] } else { $p.V4[0] }
            $speed[$p.Id] = if ($srv) { Measure-DnsServer $srv } else { $null }
        }
    }
    return [pscustomobject]@{ Link = $link; Info = $info; Old = $old; Speed = $speed; CanSet = [bool]($script:IsAdmin -and $info.IfIndex -and $link.Kind -ne 'other') }
}

# The name Windows gives the network this adapter is in (for Wi-Fi: its name)
function Get-NetworkName([int]$IfIndex) {
    try { return [string]@(Get-NetConnectionProfile -InterfaceIndex $IfIndex -ErrorAction Stop)[0].Name } catch { return '' }
}

# Is this PC now in the network the saved DNS belongs to?
function Test-OldNetwork($St) {
    $old = $St.Old; $now = $St.Info
    # Saved by RigCare 2.2 or older, without a name: then it is this one when Windows still has that DNS here
    if (-not $old.PSObject.Properties['Net']) { return (@($now.Net4).Count -gt 0 -and (@($now.Net4) -join ',') -eq (@($old.V4) -join ',')) }
    $was = [string]$old.Net; $is = Get-NetworkName $now.IfIndex
    # (no name could be read when it was saved: names are tested after the switch anyway)
    if (-not $was -or $was -eq $is) { return $true }
    # Windows can give a network a new number ("Home 2"): with the same router it is the same one
    if (-not $old.Gw -or [string]$old.Gw -ne [string]$St.Link.Gateway) { return $false }
    return (-not $is -or ($was -replace ' \d+$', '') -eq ($is -replace ' \d+$', ''))
}

# Keeps a DNS you set yourself (not one of the list), so it can go back: the one of the adapter, and
# the one of this network. What another program sets is not yours, and that program puts it back by
# itself. Returns $false when it could not be saved.
function Save-OwnDns($St) {
    $now = $St.Info
    $list = @($script:DnsList | ForEach-Object { @($_.V4) + @($_.V6) })
    $net = @(@($now.Net4) + @($now.Net6) | Where-Object { $_ -and $list -notcontains $_ }).Count -gt 0
    # (your router, typed in for a Wi-Fi with a fixed IP address, counts as Automatic but does not come back by itself)
    $own = -not $now.Other -and -not $now.OneNet -and ($now.Id -eq 'hand' -or ($now.Fixed -and $St.Link.Kind -eq 'wifi' -and $now.Id -eq 'auto' -and @($now.Own4).Count -gt 0))
    if (-not $own -and -not $net) { return $true }
    $b = [ordered]@{ Alias = $now.Alias; V4 = @(); V6 = @(); OneNet = $false; Net = ''; Gw = [string]$St.Link.Gateway; N4 = @(); N6 = @() }
    if ($own) { $b.V4 = @($now.Own4); $b.V6 = @($now.Own6) }
    elseif ($St.Old -and -not $St.Old.OneNet) { $b.V4 = @($St.Old.V4 | Where-Object { $_ }); $b.V6 = @($St.Old.V6 | Where-Object { $_ }) }
    else { $b.V4 = @($now.Net4); $b.V6 = @($now.Net6); $b.OneNet = $true }
    if ($net) { $b.Net = Get-NetworkName $now.IfIndex; if (-not $b.OneNet) { $b.N4 = @($now.Net4); $b.N6 = @($now.Net6) } }
    $s = Get-State
    $s.DnsBackup = ConvertTo-Json -Compress -InputObject ([pscustomobject]$b)
    $mine = [string]$s.DnsBackup
    Save-State $s
    return ([string](Get-State).DnsBackup -ceq $mine)
}

# Switches the DNS ('auto', 'cloudflare', 'google', 'quad9' or 'old'). Get-DnsAnswer says what the answers mean.
function Set-DnsChoice([string]$Id) {
    $st = Get-DnsState $false
    if (-not $st.CanSet) { return 'error: this connection cannot be changed here' }
    $now = $st.Info; $forNet = $false; $router = $false; $wifi = $st.Link.Kind -eq 'wifi'; $n4 = @(); $n6 = @()
    if ($Id -eq 'old') {
        if (-not $st.Old) { return 'error: no old DNS is saved' }
        $v4 = @($st.Old.V4 | Where-Object { $_ }); $v6 = @($st.Old.V6 | Where-Object { $_ })
        $n4 = @($st.Old.N4 | Where-Object { $_ }); $n6 = @($st.Old.N6 | Where-Object { $_ })
        foreach ($a in $v4 + $v6 + $n4 + $n6) { $ip = $null; if (-not [Net.IPAddress]::TryParse([string]$a, [ref]$ip)) { return 'error: the saved DNS is damaged' } }
        # It was set for one network only, so it goes back to that one and to no other
        $here = Test-OldNetwork $st
        if ($st.Old.OneNet) { $forNet = $true; if (-not $here) { return 'away' } }
        if (-not $here) { $n4 = @(); $n6 = @() }
    } else {
        $p = @($script:DnsList | Where-Object { $_.Id -eq $Id })[0]
        if (-not $p) { return 'error: unknown DNS' }
        $v4 = @($p.V4); $v6 = @($p.V6)
        # With a fixed IP address nothing comes from the router by itself: then the router is the DNS.
        # Not on Wi-Fi: there the fixed address is for one network, and the DNS of the adapter for all.
        if ($Id -eq 'auto' -and $now.Fixed) {
            if ($wifi) { return 'fixed' }
            if ($st.Link.Gateway) { $v4 = @($st.Link.Gateway); $router = $true }
        }
        if (-not (Save-OwnDns $st)) { return 'error: your old DNS could not be saved, so nothing was changed' }
    }
    $r = Switch-Dns $now $v4 $v6 ([bool]$st.Link.V6) $forNet ($Id -eq 'auto')
    if ($r -ne 'ok') { return $r }
    if ($Id -eq 'old') {
        if ($n4.Count + $n6.Count -gt 0) { try { Set-NetworkDns $now.Guid $n4 $n6 } catch {} }
        $s = Get-State; $s.DnsBackup = ''; Save-State $s; return 'ok'
    }
    if ($Id -ne 'auto') { return 'ok' }
    if ($router) { return 'router' }
    # Is it really Automatic now? Windows can still tell the old one for a moment.
    for ($i = 0; $i -lt 6; $i++) {
        $is = Get-DnsInfo $st.Link
        if ($is.Id -eq 'auto') { return $(if ($wifi -and (@($now.Net4).Count + @($now.Net6).Count) -gt 0) { 'wifi' } else { 'ok' }) }
        Start-Sleep -Milliseconds 500
    }
    if ($is.Other) { return 'app' }
    return 'stays'
}

# --------------------------------------------------------------- Windows health --

# Did Windows note damage in the copy it repairs itself from? This takes seconds
function Test-StoreDamage {
    try { return ([string](Repair-WindowsImage -Online -CheckHealth -ErrorAction Stop).ImageHealthState -ne 'Healthy') } catch { return $false }
}

function Get-CbsLog { return "$env:SystemRoot\Logs\CBS\CBS.log" }

# SFC prints its result in the language of Windows, but writes it into its log in English.
# $From: how long the log was before SFC started.
function Get-SfcLogVerdict([long]$From) {
    try {
        $f = New-Object IO.FileStream (Get-CbsLog), 'Open', 'Read', 'ReadWrite,Delete'
        try {
            # Shorter than before: Windows began a new log in the middle, so a part is missing
            $whole = ($f.Length -ge $From); $end = $false; $fixed = $false
            if ($whole) { [void]$f.Seek($From, 'Begin') }
            $s = New-Object IO.StreamReader $f
            while ($null -ne ($l = $s.ReadLine())) {
                $i = $l.IndexOf('[SR]'); if ($i -lt 0) { continue }
                $w = $l.Substring($i + 4).Trim()
                if ($w -like 'Cannot repair*') { return 'notfixed' }
                if ($w -match '^Repair' -and $w -notmatch '^Repairing 0 ') { $fixed = $true }
                if ($w -like 'Verify complete*') { $end = $true }
            }
        } finally { $f.Dispose() }
        if ($fixed) { return 'repaired' }
        if ($end -and $whole) { return 'clean' }
    } catch {}
    return 'unknown'
}

function Invoke-SfcRun([string]$Label) {
    $from = 0; try { $from = (New-Object IO.FileInfo (Get-CbsLog)).Length } catch {}
    $run = Invoke-ToolRun "$env:SystemRoot\System32\sfc.exe" '/scannow' $Label
    $v = Get-SfcVerdict $run
    if ($v -eq 'unknown' -and -not (Test-JobStop)) { $v = Get-SfcLogVerdict $from }
    return [pscustomobject]@{ Run = $run; Verdict = $v }
}

# SFC checks every Windows file. The long DISM step repairs the copy SFC takes good files
# from: it runs first when Windows noted damage there (or for a full scan), and after SFC
# when SFC could not repair something. Then SFC gets a second try.
function Invoke-HealthWork([bool]$Full = $false) {
    if (Test-RepairPending) { return [pscustomobject]@{ Pending = $true } }
    $off = [pscustomobject]@{ Pending = $false; Stopped = $true }
    $fix = { param($label) Invoke-ToolRun "$env:SystemRoot\System32\dism.exe" '/Online /Cleanup-Image /RestoreHealth' $label }
    $dism = $null; $dv = 'skip'
    Show-Progress 0 1 'Asking Windows if it noted any damage'
    if ($Full -or (Test-StoreDamage)) {
        $dism = & $fix 'Step 1 of 2: DISM'
        if (Test-JobStop) { return $off }
        $dv = Get-DismVerdict $dism
    }
    $sfc = Invoke-SfcRun $(if ($dism) { 'Step 2 of 2: SFC' } else { 'Checking every Windows file' })
    if (Test-JobStop) { return $off }
    if (-not $dism -and $sfc.Verdict -in 'notfixed', 'fail') {
        Write-JobLog 'Some files could not be repaired. DISM gets good copies from Windows Update, then SFC tries again.'
        $dism = & $fix 'Damaged files found, getting good copies: DISM'
        if (Test-JobStop) { return $off }
        $dv = Get-DismVerdict $dism
        $sfc = Invoke-SfcRun 'Repairing the damaged files: SFC'
        if (Test-JobStop) { return $off }
    }
    $sv = $sfc.Verdict
    $s = Get-State; $s.LastHealth = (Get-Date).ToString('s'); Save-State $s
    $sum = Get-HealthSummary $(if ($dv -eq 'skip') { 'ok' } else { $dv }) $sv $dism
    if ($dv -eq 'skip' -and $sv -eq 'clean') { $sum.Tips = @($sum.Tips) + 'If only Windows updates keep failing, run it again with "Full scan".' }
    return [pscustomobject]@{ Pending = $false; Stopped = $false; Dism = $dv; Sfc = $sv; Summary = $sum; Words = (@(Get-ToolLastWords $sfc.Run.Text) -join ' ')
                              Need = ($sv -in 'repaired', 'pending', 'notfixed' -or (Test-RepairPending)) }
}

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

# ------------------------------------------------------------------- repairs --

# Each repair returns: Ok, Text, Rows (Kind, Name, Text), Restart (a restart
# finishes it), Count ('restart' or 'bios': Windows restarts in 30 seconds) and
# Open (a Settings page that helps).
function New-RepairResult { return [pscustomobject]@{ Ok = $false; Text = ''; Rows = @(); Restart = $false; Count = ''; Open = '' } }
function New-RepairRow([string]$Kind, [string]$Name, [string]$Text = '') { return [pscustomobject]@{ Kind = $Kind; Name = $Name; Text = $Text } }

function Invoke-Repair([string]$Id, [bool]$Full = $false) {
    switch ($Id) {
        'explorer' { return (Repair-Explorer) }
        'icons' { return (Repair-Icons) }
        'start' { return (Repair-StartMenu) }
        'clock' { return (Repair-Clock) }
        'printer' { return (Repair-Printer) }
        'store' { return (Repair-Store) }
        'winget' { return (Repair-Winget) }
        'update' { return (Repair-WindowsUpdate) }
        'network' { return (Repair-Network) }
        'disk' { return (Repair-Disk $Full) }
        'memory' { return (Repair-Memory) }
        'recovery' { return (Repair-Recovery) }
        'bios' { return (Repair-Bios) }
    }
    throw 'unknown repair'
}

# Windows waits for a restart before it can change its own files again
function Test-RestartNeeded {
    return ((Test-RepairPending) -or (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'))
}

# Stops services with a time limit, and says which other ones went down with
# them, so all of them can be started again. Nothing is ever killed for this.
function Stop-ServiceSet([string[]]$Names) {
    $r = [pscustomobject]@{ Ok = $true; Start = @(); Failed = '' }
    foreach ($n in $Names) {
        $s = Get-Service -Name $n -ErrorAction SilentlyContinue
        if (-not $s) { continue }
        foreach ($d in @($s.DependentServices)) { if ([string]$d.Status -eq 'Running') { $r.Start += $d.Name } }
        if ([string]$s.Status -eq 'Stopped') { continue }
        Write-JobLog ('Stopping ' + $n)
        try { $s.Stop() } catch {}
        try { $s.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(30)) } catch {}
        $s.Refresh()
        if ([string]$s.Status -ne 'Stopped') { $r.Ok = $false; $r.Failed = $n; break }
    }
    return $r
}

function Start-ServiceSet([string[]]$Names) {
    foreach ($n in $Names) {
        # Still busy stopping: it cannot start again before that is done
        $s = Get-Service -Name $n -ErrorAction SilentlyContinue
        if ($s -and [string]$s.Status -eq 'StopPending') { try { $s.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(60)) } catch {} }
        try { Start-Service -Name $n -ErrorAction Stop } catch { Write-JobLog ($n + ' starts when Windows needs it') }
    }
}

# ---- Explorer. It only closes in this desktop, and it is never left closed.
function Restart-Explorer([scriptblock]$Between = $null) {
    if ($script:U.Other) { throw 'RigCare runs with another account here. Sign out and in again instead.' }
    $find = { @(Get-Process -Name explorer -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $script:U.Session }) }
    $old = @(& $find | ForEach-Object { $_.Id })
    try {
        foreach ($p in @(& $find)) { try { Stop-Process -Id $p.Id -Force -ErrorAction Stop } catch {} }
        Start-Sleep -Milliseconds 300
        if ($Between) { & $Between }
    } finally {
        # Windows usually brings it back by itself. If not, it is started here
        # (Explorer gives up admin rights by itself when it starts as the desktop).
        $until = (Get-Date).AddSeconds(4)
        while ((Get-Date) -lt $until -and @(& $find | Where-Object { $old -notcontains $_.Id }).Count -eq 0) { Start-Sleep -Milliseconds 250 }
        if (@(& $find | Where-Object { $old -notcontains $_.Id }).Count -eq 0) { Start-Process -FilePath (Join-Path $env:SystemRoot 'explorer.exe') }
    }
    $until = (Get-Date).AddSeconds(10)
    while ((Get-Date) -lt $until) { if (@(& $find | Where-Object { $old -notcontains $_.Id }).Count -gt 0) { return $true }; Start-Sleep -Milliseconds 300 }
    return $false
}

function Repair-Explorer {
    $r = New-RepairResult
    $r.Ok = Restart-Explorer
    $r.Text = if ($r.Ok) { 'The desktop and the taskbar started again.' } else { 'The taskbar did not come back yet. Press Ctrl+Shift+Esc, click "Run new task", type explorer and press Enter.' }
    return $r
}

function Repair-Icons {
    $r = New-RepairResult
    Show-Progress 1 3 'Refreshing the icons'
    try { & "$env:SystemRoot\System32\ie4uinit.exe" -show 2>$null | Out-Null } catch {}
    if ($script:U.Other) { $r.Ok = $true; $r.Text = 'The icons were refreshed. RigCare runs with another account here, so the saved pictures of icons were left alone. Sign in to that account to do the rest.'; return $r }
    Show-Progress 2 3 'Building them again'
    $dir = Join-Path $script:U.Local 'Microsoft\Windows\Explorer'
    $script:IconsLeft = 0
    $back = Restart-Explorer {
        # Only Windows' stored pictures of icons and thumbnails
        $files = @(Get-ChildItem -LiteralPath $dir -Filter 'iconcache_*.db' -Force -ErrorAction SilentlyContinue) +
                 @(Get-ChildItem -LiteralPath $dir -Filter 'thumbcache_*.db' -Force -ErrorAction SilentlyContinue) +
                 @(Get-Item -LiteralPath (Join-Path $script:U.Local 'IconCache.db') -Force -ErrorAction SilentlyContinue)
        foreach ($f in $files) { if ($f) { try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop } catch { $script:IconsLeft++ } } }
    }
    Show-Progress 3 3 'Done'
    $r.Ok = $back
    $r.Text = if (-not $back) { 'The taskbar did not come back yet. Press Ctrl+Shift+Esc, click "Run new task", type explorer and press Enter.' }
              elseif ($script:IconsLeft -gt 0) { 'Most icons are drawn again now. A few files were in use: sign out and in again if an icon is still wrong.' }
              else { 'Windows draws all icons and thumbnails again. Folders with many photos open slower the first time.' }
    return $r
}

# ---- Start menu and search: restarts them, and registers them again only when Windows says they are broken
function Repair-StartMenu {
    $r = New-RepairResult
    Show-Progress 1 3 'Restarting Start and search'
    foreach ($p in @(Get-Process -Name StartMenuExperienceHost, SearchHost, SearchApp -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $script:U.Session })) { try { Stop-Process -Id $p.Id -Force -ErrorAction Stop } catch {} }
    if ($script:U.Other) { $r.Ok = $true; $r.Text = 'Start and search were restarted. Try them now.'; return $r }
    Show-Progress 2 3 'Checking them'
    $fixed = 0; $bad = 0
    foreach ($p in @(@('Microsoft.Windows.StartMenuExperienceHost', 'Start menu'), @('MicrosoftWindows.Client.CBS', 'Search and taskbar parts'), @('MicrosoftWindows.Client.Core', 'Desktop parts'))) {
        $man = @(Get-ChildItem -Path "$env:SystemRoot\SystemApps\$($p[0])_*\AppxManifest.xml" -ErrorAction SilentlyContinue)[0]
        if (-not $man) { continue }
        $pk = @(Get-AppxPackage -Name $p[0] -ErrorAction SilentlyContinue)[0]
        if ($pk -and [string]$pk.Status -eq 'Ok') { $r.Rows += New-RepairRow 'ok' $p[1] 'Healthy'; continue }
        try { Add-AppxPackage -Register $man.FullName -DisableDevelopmentMode -ErrorAction Stop; $fixed++; $r.Rows += New-RepairRow 'ok' $p[1] 'Was broken, and is registered again' }
        catch { $bad++; $r.Rows += New-RepairRow 'bad' $p[1] 'Windows could not register it' }
    }
    $r.Ok = ($bad -eq 0)
    $r.Text = if ($bad) { 'Install all Windows updates, restart, and try once more.' } elseif ($fixed) { 'Sign out and in again to finish.' } else { 'They were restarted. If search still finds nothing, open "Indexing options" on the Windows page and choose Advanced > Rebuild.' }
    return $r
}

# ---- clock
function Get-ClockOffset {
    try {
        $t = (& "$env:SystemRoot\System32\w32tm.exe" /stripchart /computer:time.windows.com /samples:1 /dataonly 2>$null) -join "`n"
        $m = [regex]::Match($t, ',\s*([+-]?\d+[.,]\d+)s')
        if ($m.Success) { return [double]::Parse($m.Groups[1].Value.Replace(',', '.'), [Globalization.CultureInfo]::InvariantCulture) }
    } catch {}
    return $null
}

function Repair-Clock {
    $r = New-RepairResult
    $type = [string](Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Services\W32Time\Parameters' 'Type')
    if ($type -eq 'NoSync') { $r.Text = 'Setting the time by itself is switched off on this PC. Switch on "Set time automatically" in Settings.'; $r.Open = 'ms-settings:dateandtime'; return $r }
    $svc = Get-Service -Name W32Time -ErrorAction SilentlyContinue
    if (-not $svc -or [string]$svc.StartType -eq 'Disabled') { $r.Text = 'The Windows Time service is switched off on this PC, so Windows cannot set the clock.'; $r.Open = 'ms-settings:dateandtime'; return $r }
    Show-Progress 1 3 'Measuring the clock'
    $before = Get-ClockOffset
    if ([string]$svc.Status -ne 'Running') { try { Start-Service -Name W32Time -ErrorAction Stop } catch {} }
    Show-Progress 2 3 'Setting the clock'
    # Right after its service starts, the first try can come too early
    $code = 0; $after = $null
    foreach ($try in 1..3) {
        & "$env:SystemRoot\System32\w32tm.exe" /resync /rediscover 2>$null | Out-Null
        $code = $LASTEXITCODE
        Start-Sleep -Seconds 3
        $after = Get-ClockOffset
        if (($null -ne $after -and [math]::Abs($after) -lt 2) -or (Test-JobStop)) { break }
        if ($try -lt 3) { Start-Sleep -Seconds 4 }
    }
    Show-Progress 3 3 'Done'
    if ($null -ne $before) { $r.Rows += New-RepairRow 'info' 'Before' ('{0:N2} seconds off' -f [math]::Abs($before)) }
    if ($null -ne $after) { $r.Rows += New-RepairRow $(if ([math]::Abs($after) -lt 2) { 'ok' } else { 'warn' }) 'Now' ('{0:N2} seconds off' -f [math]::Abs($after)) }
    $r.Ok = ($null -ne $after -and [math]::Abs($after) -lt 2)
    if (-not $r.Ok -and (Test-JobStop)) { $r.Text = 'It was stopped. Run it again to finish.'; return $r }
    if ($r.Ok) {
        [TimeZoneInfo]::ClearCachedData()
        $r.Text = 'The clock is right for the time zone "{0}". If the hour is still wrong, change the time zone in Settings.' -f [TimeZoneInfo]::Local.DisplayName
        $r.Open = 'ms-settings:dateandtime'
    }
    elseif ($null -eq $after) { $r.Text = 'The time server did not answer. Check the internet and try again.' }
    else { $r.Text = 'The clock is still off. Set the date and the time zone by hand first. If it is wrong after every shut down, the small battery on the motherboard may be empty.' + $(if ($code -ne 0) { ' (w32tm code ' + $code + ')' } else { '' }); $r.Open = 'ms-settings:dateandtime' }
    return $r
}

# ---- printer queue
function Repair-Printer {
    $r = New-RepairResult
    $svc = Get-Service -Name Spooler -ErrorAction SilentlyContinue
    if (-not $svc -or [string]$svc.StartType -eq 'Disabled') { $r.Text = 'Printing is switched off on this PC (the Print Spooler service is disabled), so there is no queue to clear.'; return $r }
    $dir = $null
    foreach ($k in 'HKLM:\SYSTEM\CurrentControlSet\Control\Print\Printers', 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Print\Printers') { if (-not $dir) { $dir = [string](Get-RegValue $k 'DefaultSpoolDirectory') } }
    if (-not $dir -or -not (Test-Path -LiteralPath $dir)) { $dir = "$env:SystemRoot\System32\spool\PRINTERS" }
    $n = 0; $left = 0
    $stop = Stop-ServiceSet @('Spooler')
    try {
        if (-not $stop.Ok) { $r.Text = 'The print service is still stopping, so the queue was not touched. Restart the PC, then try again. Printing can be off until then.'; $r.Restart = $true; return $r }
        # Only waiting print jobs, nothing else in that folder
        foreach ($f in @(Get-ChildItem -LiteralPath $dir -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.spl', '.shd' })) {
            try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; if ($f.Extension -eq '.spl') { $n++ } } catch { $left++ }
        }
    } finally { Start-ServiceSet (@('Spooler') + @($stop.Start)) }
    $r.Ok = ($left -eq 0 -and [string](Get-Service -Name Spooler).Status -eq 'Running')
    $r.Text = if ($n -eq 0) { 'No print jobs were stuck. The print service was restarted.' } else { '{0} waiting print job(s) removed. Print them again.' -f $n }
    if (-not $r.Ok) { $r.Text = 'The queue is not fully empty. Restart the PC and the printer, then try again.' }
    return $r
}

# ---- Microsoft Store
function Repair-Store {
    $r = New-RepairResult
    if ($script:U.Other) { $r.Text = 'RigCare runs with another account here, so it would reset the wrong Store. Sign in to that account and run it there.'; return $r }
    if (@(Get-AppxPackage -Name Microsoft.WindowsStore -ErrorAction SilentlyContinue).Count -eq 0) { $r.Text = 'The Microsoft Store is not on this PC.'; return $r }
    Show-Progress 1 2 'Resetting the Store (an empty window opens for a moment)'
    $p = Start-Process -FilePath "$env:SystemRoot\System32\wsreset.exe" -PassThru
    $until = (Get-Date).AddMinutes(2)
    while ((Get-Date) -lt $until -and -not $p.HasExited) { Start-Sleep -Milliseconds 400; if (Test-JobStop) { break } }
    $r.Ok = $true
    $r.Text = if ($p.HasExited) { 'The Store cache is empty. Your installed apps are still there.' } else { 'Windows is still working on it. The Store opens by itself when it is done.' }
    return $r
}

# ---- winget
function Test-WingetRuns {
    $x = Invoke-Winget @('--version') $true
    return ($x.Code -is [int] -and $x.Code -eq 0 -and (@($x.Lines) -join '') -match 'v?\d+\.\d+')
}

function Repair-Winget {
    $r = New-RepairResult
    Show-Progress 1 3 'Checking winget'
    if (-not (Test-WingetRuns)) {
        Show-Progress 2 3 'Switching winget on'
        try { Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe -ErrorAction Stop } catch { Write-JobLog $_.Exception.Message }
        $env:Path = $env:Path + ';' + (Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps')
        Start-Sleep -Seconds 2
        if (-not (Test-WingetRuns)) {
            $r.Text = 'winget is not on this PC, or it is too old. Get "App Installer" from the Microsoft Store (it is free and made by Microsoft), then open RigCare again.'
            $r.Open = 'ms-windows-store://pdp/?ProductId=9NBLGGH4NNS1'
            return $r
        }
        $r.Rows += New-RepairRow 'ok' 'winget' 'Switched on for your account'
    } else { $r.Rows += New-RepairRow 'ok' 'winget' 'Works' }
    Show-Progress 3 3 'Updating its app list'
    $update = @('source', 'update', '--name', 'winget', '--disable-interactivity')
    # winget says "done" for the update even without internet, so one app is looked up as the real test
    $ask = @('show', '--id', '7zip.7zip', '--exact', '--source', 'winget', '--accept-source-agreements', '--disable-interactivity')
    $s = Invoke-Winget $update
    if ($s.Code -ne 'stopped') { $s = Invoke-Winget $ask $true }
    $own = @()
    if ($s.Code -is [int] -and $s.Code -ne 0) {
        # A reset also removes sources you added yourself, so with those it stays your choice.
        # (Never "reset --name": in many winget versions that removes the source for good.)
        $x = Invoke-Winget @('source', 'export', '--disable-interactivity') $true
        $own = @($x.Lines | ForEach-Object { try { [string]($_ | ConvertFrom-Json).Name } catch {} } | Where-Object { $_ -and $_ -notin 'winget', 'msstore', 'winget-font' })
        if ($own.Count -eq 0 -and -not (Test-JobStop)) {
            $s = Invoke-Winget @('source', 'reset', '--force', '--disable-interactivity')
            if ($s.Code -ne 'stopped') { $s = Invoke-Winget $update }
            if ($s.Code -ne 'stopped') { $s = Invoke-Winget $ask $true }
        }
    }
    if ($s.Code -eq 'stopped' -or (Test-JobStop)) { $r.Text = 'It was stopped. Run it again to finish.'; return $r }
    $r.Ok = ($s.Code -eq 0)
    $r.Rows += New-RepairRow $(if ($r.Ok) { 'ok' } else { 'bad' }) 'App list' $(if ($r.Ok) { 'Up to date' } else { Get-WingetText $s.Code })
    $r.Text = if ($r.Ok) { 'You can install apps now.' }
              elseif ($own.Count -gt 0) { 'winget runs, but its app list did not load. Check the internet and try again. You have your own winget sources ({0}), so RigCare did not reset the list. To do that yourself, right-click Start, choose Terminal (Admin) or PowerShell (Admin), and type: winget source reset --force' -f ($own -join ', ') }
              else { 'winget runs, but its app list did not load. Check the internet and try again.' }
    return $r
}

# ---- Windows Update: its two cache folders are set aside, not deleted
function Repair-WindowsUpdate {
    $r = New-RepairResult
    if (-not [Environment]::Is64BitProcess -and [Environment]::Is64BitOperatingSystem) { throw 'this needs the 64-bit PowerShell' }
    # On a damaged PC the "restart needed" mark can stay for good: right after a restart it no longer counts
    $fresh = $false
    try { $fresh = ((Get-Date) - (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).LastBootUpTime).TotalMinutes -lt 30 } catch {}
    if ((Test-RestartNeeded) -and -not $fresh) { $r.Text = 'Windows still has an update to finish. Restart the PC first. If updates are still stuck then, run this again within 30 minutes.'; $r.Restart = $true; return $r }
    if (@(Get-Process -Name TiWorker -ErrorAction SilentlyContinue).Count -gt 0) { $r.Text = 'Windows is installing something right now. Wait a few minutes and try again. Nothing was changed.'; return $r }
    # A service another tool switched off would keep updates broken
    foreach ($s in @(@('wuauserv', 'Manual'), @('bits', 'Manual'), @('UsoSvc', 'Automatic'), @('cryptsvc', 'Automatic'))) {
        $x = Get-Service -Name $s[0] -ErrorAction SilentlyContinue
        if ($x -and [string]$x.StartType -eq 'Disabled') {
            try { Set-Service -Name $s[0] -StartupType $s[1] -ErrorAction Stop; $r.Rows += New-RepairRow 'ok' ('The service ' + $s[0] + ' was switched off') 'It is on again' }
            catch { $r.Rows += New-RepairRow 'bad' ('The service ' + $s[0] + ' is switched off') 'Windows did not let RigCare switch it on' }
        }
    }
    $stamp = (Get-Date).ToString('yyyyMMdd-HHmmss')
    $moved = @(); $err = ''
    Show-Progress 1 3 'Stopping Windows Update'
    $stop = Stop-ServiceSet @('UsoSvc', 'bits', 'wuauserv', 'cryptsvc')
    try {
        if (-not $stop.Ok) { $err = 'The service ' + $stop.Failed + ' did not stop, so nothing was changed. Restart the PC and run this first.'; $r.Restart = $true }
        else {
            Show-Progress 2 3 'Setting the old update files aside'
            foreach ($d in "$env:SystemRoot\SoftwareDistribution", "$env:SystemRoot\System32\catroot2") {
                if (-not (Test-Path -LiteralPath $d)) { continue }
                $ok = $false
                foreach ($try in 1..3) {
                    try { [IO.Directory]::Move($d, $d + '.rigcare-' + $stamp); $ok = $true; break }
                    catch { Start-Sleep -Seconds 2; [void](Stop-ServiceSet @('wuauserv', 'cryptsvc')) }
                }
                if ($ok) { $moved += $d; Write-JobLog ('Set aside: ' + $d) } else { $err = 'A file in ' + (Split-Path -Leaf $d) + ' is in use. Restart the PC and run this first.'; $r.Restart = $true; break }
            }
        }
    } finally { Start-ServiceSet (@('cryptsvc', 'bits', 'wuauserv', 'UsoSvc') + @($stop.Start)) }
    Show-Progress 3 3 'Done'
    foreach ($m in $moved) { $r.Rows += New-RepairRow 'ok' ((Split-Path -Leaf $m) + ' starts fresh') 'The old one is kept next to it. The Clean page can remove it after 10 days.' }
    foreach ($b in @(Get-UpdateBlocks)) { $r.Rows += New-RepairRow 'warn' ('A rule on this PC limits updates: ' + $b.Name) 'The Windows page can remove it: choose "Windows default".' }
    # Another tool can lock a service, or switch it off again right away
    $still = @('wuauserv', 'bits', 'UsoSvc', 'cryptsvc' | Where-Object { [string](Get-Service -Name $_ -ErrorAction SilentlyContinue).StartType -eq 'Disabled' })
    foreach ($n in $still) { foreach ($x in @($r.Rows | Where-Object { $_.Kind -eq 'ok' -and $_.Name -eq "The service $n was switched off" })) { $x.Kind = 'bad'; $x.Text = 'RigCare switched it on, but something switched it off again' } }
    if (-not $err -and $still.Count -gt 0) { $err = 'Still switched off: {0}, so updates can not work yet. Another tool keeps it off: switch updates on again in that tool, then run this once more.' -f ($still -join ', ') }
    $r.Ok = (-not $err)
    $r.Text = if ($err) { $err } else { 'Now open Windows Update and click "Check for updates". The update history starts empty; your installed updates stay.' }
    if ($r.Ok) { $r.Open = 'ms-settings:windowsupdate' }
    return $r
}

# ---- network
# What was set by hand on the connections: the reset clears it, so it is noted down first
function Get-HandNetwork {
    $out = @()
    foreach ($a in @(Get-NetAdapter -ErrorAction SilentlyContinue)) {
        $k = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\' + $a.InterfaceGuid
        if ((Get-RegValue $k 'EnableDHCP') -eq 0) {
            $ip = @(Get-RegValue $k 'IPAddress' | Where-Object { $_ -and $_ -ne '0.0.0.0' }) -join ', '
            if ($ip) { $out += [pscustomobject]@{ Name = $a.Name; What = 'address'; Value = ('{0}, mask {1}, gateway {2}' -f $ip, (@(Get-RegValue $k 'SubnetMask') -join ', '), (@(Get-RegValue $k 'DefaultGateway') -join ', ')) } }
        }
        foreach ($f in 'Tcpip', 'Tcpip6') {
            $dns = [string](Get-RegValue ("HKLM:\SYSTEM\CurrentControlSet\Services\$f\Parameters\Interfaces\" + $a.InterfaceGuid) 'NameServer')
            if ($dns) { $out += [pscustomobject]@{ Name = $a.Name; What = 'DNS'; Value = $dns } }
            elseif ($f -eq 'Tcpip') {
                # Set for one Wi-Fi network only: in use, but not what the router gave
                $use = @(try { (Get-DnsClientServerAddress -InterfaceIndex $a.ifIndex -AddressFamily IPv4 -ErrorAction Stop).ServerAddresses } catch {})
                $got = Split-Servers ([string](Get-RegValue $k 'DhcpNameServer'))
                if ($use.Count -gt 0 -and $got.Count -gt 0 -and (@($use | Sort-Object) -join ',') -ne (@($got | Sort-Object) -join ',')) { $out += [pscustomobject]@{ Name = $a.Name; What = 'DNS'; Value = ($use -join ', ') } }
            }
        }
    }
    return $out
}

function Repair-Network {
    $r = New-RepairResult
    $hand = @(Get-HandNetwork)
    $sys = "$env:SystemRoot\System32"
    # The full settings as text, for someone who has to set them again
    $file = Join-Path (Split-Path -Parent $script:StateFile) ('network-before-{0}.txt' -f (Get-Date).ToString('yyyyMMdd-HHmmss'))
    try {
        $t = @('Network settings before the RigCare network reset, ' + (Get-Date).ToString('g'), '')
        foreach ($h in $hand) { $t += '{0}: {1} set by hand = {2}' -f $h.Name, $h.What, $h.Value }
        $t += ''; $t += @(& "$sys\ipconfig.exe" /all 2>$null)
        [void][IO.Directory]::CreateDirectory((Split-Path -Parent $file))
        [IO.File]::WriteAllLines($file, [string[]]$t)
    } catch { $r.Text = 'The old settings could not be saved, so nothing was changed.'; return $r }
    Show-Progress 1 3 'Resetting the network parts of Windows'
    & "$sys\netsh.exe" winsock reset 2>$null | Out-Null; $c1 = $LASTEXITCODE
    Show-Progress 2 3 'Resetting the IP settings'
    & "$sys\netsh.exe" int ip reset 2>$null | Out-Null; $c2 = $LASTEXITCODE
    & "$sys\ipconfig.exe" /flushdns 2>$null | Out-Null
    Show-Progress 3 3 'Done'
    $r.Rows += New-RepairRow $(if ($c1 -eq 0) { 'ok' } else { 'bad' }) 'Winsock' $(if ($c1 -eq 0) { 'Reset' } else { 'Windows did not accept it' })
    $r.Rows += New-RepairRow $(if ($c2 -eq 0) { 'ok' } else { 'info' }) 'IP settings' $(if ($c2 -eq 0) { 'Reset' } else { 'Reset, and Windows skipped one protected item. That is common and fine.' })
    foreach ($h in $hand) { $r.Rows += New-RepairRow 'warn' ('{0} had its {1} set by hand' -f $h.Name, $h.What) ($h.Value + '. Set it again after the restart if you still need it.') }
    $r.Ok = ($c1 -eq 0); $r.Restart = $true
    $r.Text = 'Restart the PC to finish. Your old settings are written in ' + $file
    return $r
}

# ---- drives

# What Windows itself has noted about a drive. It watches every drive while it is used and
# writes down when a scan or a repair is needed.
function Get-VolumeState($Volume) {
    $n = @(); try { $n = @($Volume.CimInstanceProperties['OperationalStatus'].Value) } catch {}
    if ($n -contains 53263 -or $n -contains 53262) { return 'repair' }
    if ($n -contains 53261) { return 'scan' }
    return ''
}

# All the notes that can be read in seconds: damage found in the last 30 days, drives Windows
# wants to repair at the next start, and the health each drive reports about itself
function Get-DriveNotes {
    $r = [pscustomobject]@{ Scan = @(); Dirty = @(); Rows = @(); Bad = $false }
    $from = (Get-Date).AddDays(-30)
    foreach ($p in 'Ntfs', 'Microsoft-Windows-Ntfs') {
        try {
            foreach ($e in @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = $p; Id = 55; StartTime = $from } -MaxEvents 50 -ErrorAction Stop)) {
                foreach ($x in @($e.Properties)) { if ([string]$x.Value -match '^([A-Za-z]):') { $r.Scan += $Matches[1].ToUpper(); break } }
            }
        } catch {}
    }
    try { foreach ($v in @(Get-CimInstance Win32_Volume -Filter 'DriveType=3' -ErrorAction Stop)) { if ($v.DirtyBitSet -and $v.DriveLetter) { $r.Dirty += ([string]$v.DriveLetter).Substring(0, 1) } } } catch {}
    foreach ($d in @(Get-PhysicalDisk -ErrorAction SilentlyContinue | Sort-Object { [string]$_.DeviceId })) {
        $h = [string]$d.HealthStatus; $c = $null
        try { $c = $d | Get-StorageReliabilityCounter -ErrorAction Stop } catch {}
        # Only NVMe drives have one rule for this number, older ones count it in their own ways
        $wear = if ($c -and $null -ne $c.Wear -and [string]$d.BusType -eq 'NVMe') { [int]$c.Wear } else { 0 }
        $t = @(); if ($wear -gt 0) { $t += "$wear% of its life used" }; if ($c -and [int]$c.Temperature -gt 0) { $t += "$([int]$c.Temperature) C" }
        $t = if ($t.Count) { ' (' + ($t -join ', ') + ')' } else { '' }
        $n = ([string]$d.FriendlyName).Trim()
        if ($h -eq 'Healthy' -and $wear -ge 80) { $r.Rows += New-RepairRow 'warn' $n ('Works, but it is near the end of its life' + $t + '. Back up your files and plan a new one.') }
        elseif ($h -eq 'Healthy') { $r.Rows += New-RepairRow 'ok' $n ('Healthy' + $t) }
        elseif ($h -in 'Warning', 'Unhealthy') { $r.Bad = $true; $r.Rows += New-RepairRow 'bad' $n 'It reports a problem. Back up your files from it now.' }
        else { $r.Rows += New-RepairRow 'info' $n 'It does not report its health' }
    }
    # 7: a place that cannot be read. 52: the drive says it will fail
    try {
        $e = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'disk'; Id = 7, 52; StartTime = $from } -MaxEvents 200 -ErrorAction Stop)
        if ($e.Count) {
            $r.Bad = $true; $m = [regex]::Match([string]@($e[0].Properties)[0].Value, 'Harddisk(\d+)')
            $r.Rows += New-RepairRow 'bad' 'Bad places on a drive' ('Windows noted them {0} times in the last 30 days, the last time on {1}{2}. Back up your files from it now.' -f $e.Count, (Get-DateText $e[0].TimeCreated), $(if ($m.Success) { ' (Disk ' + $m.Groups[1].Value + ' in Disk Management)' } else { '' }))
        }
    } catch {}
    return $r
}

# Reads the whole file system of a drive while Windows keeps running. /perf makes chkdsk
# use what the PC has, which is a lot faster. What it found is read from the drive's own
# state after it, because its text is in the language of Windows.
function Invoke-DriveScan([string]$Letter, [string]$Label) {
    $run = Invoke-ToolRun "$env:SystemRoot\System32\chkdsk.exe" ('{0}: /scan /perf' -f $Letter) $Label
    if (Test-JobStop) { return [pscustomobject]@{ State = 'stopped'; Text = '' } }
    $s = ''; try { $s = Get-VolumeState @(Get-Volume -DriveLetter $Letter -ErrorAction Stop)[0] } catch {}
    $words = @(Get-ToolLastWords ([string]$run.Text)) -join ' '
    $state = if ($s -eq 'repair') { 'repair' } elseif ($null -eq $run.Code) { 'odd' } elseif ([int]$run.Code -eq 0) { 'ok' } elseif ([int]$run.Code -in 1, 2 -and -not $s) { 'fixed' } else { 'odd' }
    return [pscustomobject]@{ State = $state; Text = $(if ($words) { 'Windows says: ' + $words } else { 'Windows could not check it now (answer {0})' -f $run.Code }) }
}

# Without $Full only what Windows noted is read, and only a drive with a note is scanned
function Repair-Disk([bool]$Full = $false) {
    $r = New-RepairResult
    $vols = @(Get-Volume -ErrorAction Stop | Where-Object { $_.DriveLetter -and [string]$_.DriveType -eq 'Fixed' -and [string]$_.FileSystem -eq 'NTFS' } | Sort-Object DriveLetter)
    if ($vols.Count -eq 0) { $r.Text = 'No drive on this PC can be checked this way.'; return $r }
    Show-Progress 0 1 'Asking Windows what it noted about your drives'
    $note = Get-DriveNotes
    $scan = @($vols | Where-Object { $Full -or $note.Scan -contains [string]$_.DriveLetter -or (Get-VolumeState $_) -eq 'scan' } | ForEach-Object { [string]$_.DriveLetter })
    $i = 0; $need = @(); $odd = 0
    foreach ($v in $vols) {
        if (Test-JobStop) { $r.Text = 'Stopped. '; break }
        $l = [string]$v.DriveLetter; $n = 'Drive {0}:' -f $l
        if ($note.Dirty -contains $l -or (-not $Full -and (Get-VolumeState $v) -eq 'repair')) { $need += $l; $r.Rows += New-RepairRow 'warn' $n 'It has errors Windows can repair'; continue }
        if ($scan -notcontains $l) { $r.Rows += New-RepairRow 'ok' $n 'Windows noted no errors'; continue }
        $i++
        $x = Invoke-DriveScan $l $(if ($scan.Count -gt 1) { 'Scanning drive {0}: ({1} of {2})' -f $l, $i, $scan.Count } else { 'Scanning drive {0}:' -f $l })
        switch ($x.State) {
            'ok' { $r.Rows += New-RepairRow 'ok' $n 'Scanned, no errors' }
            'fixed' { $r.Rows += New-RepairRow 'ok' $n 'Scanned, small errors were found and fixed' }
            'repair' { $need += $l; $r.Rows += New-RepairRow 'warn' $n 'It has errors Windows can repair' }
            'stopped' { $r.Rows += New-RepairRow 'info' $n 'Not scanned to the end' }
            default { $odd++; $r.Rows += New-RepairRow 'warn' $n $x.Text }
        }
    }
    foreach ($v in @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and [string]$_.DriveType -in 'Fixed', 'Removable' -and ([string]$_.FileSystem -ne 'NTFS' -or [string]$_.DriveType -eq 'Removable') -and ($_.Size -gt 0 -or [string]$_.DriveType -eq 'Fixed') } | Sort-Object DriveLetter)) {
        $r.Rows += New-RepairRow 'info' ('Drive {0}:' -f $v.DriveLetter) ('Not checked ({0})' -f $(if ([string]$v.FileSystem -eq 'NTFS') { 'USB stick or memory card' } elseif ([string]$v.FileSystem) { [string]$v.FileSystem } else { 'locked or not known' }))
    }
    $r.Rows += $note.Rows
    Show-Progress 1 1 'Done'
    $r.Ok = ($need.Count -eq 0 -and -not $note.Bad)
    if ($need.Count -gt 0) { $r.Text += 'Back up your important files first. Then open This PC, right-click the drive, choose Properties > Tools > Check, and let Windows repair it.' }
    elseif ($note.Bad) { $r.Text += 'A drive reports a problem of its own. That cannot be repaired: copy your files to another drive and replace it.' }
    elseif ($odd -gt 0) { $r.Text += 'Try again after a restart for the drives that could not be checked.' }
    elseif (-not $r.Text) { $r.Text = $(if ($Full) { 'The file system of the scanned drives is fine.' } else { 'Windows watches your drives all the time and has nothing to report. Files still damaged? Run it again with "Full scan".' }) }
    return $r
}

# ---- memory test, recovery, BIOS
function Get-MemoryResult {
    try {
        $e = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-MemoryDiagnostics-Results'; Id = 1101, 1201, 1102, 1202, 1103, 1104 } -MaxEvents 1 -ErrorAction Stop)[0]
        $k = if ($e.Id -in 1101, 1201) { 'ok' } elseif ($e.Id -in 1102, 1202) { 'bad' } else { 'info' }
        $t = if ($k -eq 'ok') { 'No errors found' } elseif ($k -eq 'bad') { 'The RAM has errors. Turn off XMP / EXPO in the BIOS and test again. If it still fails, a RAM stick is bad.' } else { 'The test was not finished' }
        return (New-RepairRow $k ('Last test, ' + (Get-DateText $e.TimeCreated)) $t)
    } catch { return $null }
}

function Repair-Memory {
    $r = New-RepairResult
    $last = Get-MemoryResult
    if ($last) { $r.Rows += $last }
    try { Start-Process -FilePath "$env:SystemRoot\System32\mdsched.exe" -ErrorAction Stop; $r.Ok = $true } catch { $r.Text = 'Windows could not open the memory test.'; return $r }
    $r.Text = 'The Windows memory test is open. Save your work, then choose "Restart now". The test takes about 20 minutes. Open this again afterwards to see the result.'
    return $r
}

function Repair-Recovery {
    $r = New-RepairResult
    if ((Invoke-Shutdown @('/r', '/o', '/t', '30', '/c', 'RigCare: restarting into the recovery screen. Save your work.')) -eq 0) { $r.Ok = $true; $r.Count = 'restart'; $r.Text = 'The blue recovery screen opens after the restart. Choose Continue there to start Windows as usual.' }
    else { $r.Text = 'Windows did not start it. Open Settings > System > Recovery and choose "Restart now" next to Advanced startup.'; $r.Open = 'ms-settings:recovery' }
    return $r
}

function Repair-Bios {
    $r = New-RepairResult
    $a = @('/r', '/fw', '/t', '30', '/c', 'RigCare: restarting into the BIOS. Save your work.')
    $code = Invoke-Shutdown $a
    # On some PCs the first try only prepares it, and the second one works
    if ($code -ne 0) { $code = Invoke-Shutdown $a }
    if ($code -eq 0) { $r.Ok = $true; $r.Count = 'bios'; $r.Text = 'The BIOS opens after the restart. Leave it without saving to change nothing.' }
    else { $r.Text = 'This PC cannot open the BIOS from Windows. Restart and press Del or F2 again and again while it starts.' }
    return $r
}

# ------------------------------------------------------- how updates arrive --

$script:UpdKey = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$script:UpdUx = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
# The rules RigCare can set, and old ones of other tweak tools that block updates
$script:UpdRules = @(@('', 'DeferFeatureUpdates', 1), @('', 'DeferFeatureUpdatesPeriodInDays', 120), @('', 'DeferQualityUpdates', 1), @('', 'DeferQualityUpdatesPeriodInDays', 5))
$script:UpdOld = @(@('\AU', 'NoAutoUpdate'), @('\AU', 'AUOptions'), @('\AU', 'NoAutoRebootWithLoggedOnUsers'), @('', 'DisableWindowsUpdateAccess'), @('', 'SetDisableUXWUAccess'),
                   @('', 'DoNotConnectToWindowsUpdateInternetLocations'), @('', 'TargetReleaseVersion'), @('', 'TargetReleaseVersionInfo'), @('', 'ProductVersion'))
# An update server of a company. Tools that block updates write one that does not exist.
$script:UpdServer = @(@('', 'WUServer'), @('', 'WUStatusServer'), @('\AU', 'UseWUServer'))
$script:UpdPause = @(@('PauseFeatureUpdatesStartTime', 's'), @('PauseQualityUpdatesStartTime', 's'), @('PauseUpdatesStartTime', 's'),
                     @('PauseFeatureUpdatesEndTime', 'e'), @('PauseQualityUpdatesEndTime', 'e'), @('PauseUpdatesExpiryTime', 'e'))

function Test-HomeEdition { return ([string](Get-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'EditionID') -like 'Core*') }

# '' = no update server, 'real' = one of a company, 'dummy' = an address that goes nowhere, or none at all
function Get-UpdateServer {
    $s = [string](Get-RegValue $script:UpdKey 'WUServer')
    if ((Get-RegValue ($script:UpdKey + '\AU') 'UseWUServer') -ne 1) { return '' }
    # Switched on without an address: updates fail then
    if (-not $s.Trim()) { return 'dummy' }
    if ($s.Trim() -match '^https?://\[?([^/\]]+?)\]?(:\d+)?(/|$)' -and $Matches[1] -notmatch '^(localhost\.?|0|127\.[\d.]+|0\.0\.0\.0|::1?|(.+\.)?(never|donot)updatewindows\d*\.com|.+\.(invalid|example|localhost))$') { return 'real' }
    return 'dummy'
}

# Rules found on this PC that hold updates back
function Get-UpdateBlocks {
    if ((Get-UpdateServer) -eq 'dummy') { [pscustomobject]@{ Name = 'WUServer'; Value = [string](Get-RegValue $script:UpdKey 'WUServer') } }
    foreach ($x in $script:UpdOld) { $v = Get-RegValue ($script:UpdKey + $x[0]) $x[1]; if ($null -ne $v -and [string]$v -ne '0' -and [string]$v -ne '') { [pscustomobject]@{ Name = $x[1]; Value = [string]$v } } }
}

# How updates arrive now: default, security, pause, managed or other
function Get-UpdateState {
    $r = [pscustomobject]@{ Id = 'default'; Until = $null; Far = $false; Home = (Test-HomeEdition); Found = @(); Pending = (Test-RestartNeeded) }
    $domain = $false
    try { $domain = [bool](Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).PartOfDomain } catch {}
    if ($domain -or (Get-UpdateServer) -eq 'real') { $r.Id = 'managed'; return $r }
    # Another tool switched the whole service off: no rule or pause matters then
    if ([string](Get-Service -Name wuauserv -ErrorAction SilentlyContinue).StartType -eq 'Disabled') { $r.Id = 'off'; return $r }
    $same = 0
    foreach ($x in $script:UpdRules) { $v = Get-RegValue ($script:UpdKey + $x[0]) $x[1]; if ($null -ne $v) { $r.Found += ($x[1] + ' = ' + $v); if ([string]$v -eq [string]$x[2]) { $same++ } } }
    if ($same -eq $script:UpdRules.Count) { $r.Id = 'security' } elseif ($r.Found.Count -gt 0) { $r.Id = 'other' }
    foreach ($b in @(Get-UpdateBlocks)) { $r.Found += ($b.Name + ' = ' + $b.Value); $r.Id = 'other' }
    $d = [datetime]::MinValue
    $e = [string](Get-RegValue $script:UpdUx 'PauseUpdatesExpiryTime')
    if ($e -and [datetime]::TryParse($e, [Globalization.CultureInfo]::InvariantCulture, ([Globalization.DateTimeStyles]::AssumeUniversal), [ref]$d) -and $d -gt (Get-Date)) {
        $r.Id = 'pause'; $r.Until = $d; $r.Far = ($d -gt (Get-Date).AddDays(36))
    }
    return $r
}

function Clear-UpdatePause {
    foreach ($x in $script:UpdPause) { if ($null -ne (Get-RegValue $script:UpdUx $x[0])) { Remove-ItemProperty -LiteralPath $script:UpdUx -Name $x[0] -ErrorAction Stop } }
}

# Sets how updates arrive: default, security, pause7 or pause35. Returns '' or what went wrong.
function Set-UpdateChoice([string]$Id) {
    $st = Get-UpdateState
    if ($st.Id -eq 'managed') { return 'The updates of this PC are managed by your work or school.' }
    if ($st.Id -eq 'off') { return 'The Windows Update service is switched off on this PC. Run Repair > Fix Windows Update first.' }
    if ($Id -like 'pause*') {
        if ($st.Pending) { return 'An update is waiting for a restart. Restart first, then pause.' }
        $days = if ($Id -eq 'pause35') { 35 } else { 7 }
        $ci = [Globalization.CultureInfo]::InvariantCulture; $f = "yyyy-MM-dd'T'HH:mm:ss'Z'"
        $now = (Get-Date).ToUniversalTime()
        $val = @{ s = $now.ToString($f, $ci); e = $now.AddDays($days).ToString($f, $ci) }
        foreach ($x in $script:UpdPause) { Write-Reg $script:UpdUx $x[0] $val[$x[1]] 'String' }
        if ((Get-UpdateState).Id -ne 'pause') { return 'Windows did not accept the pause. Use Settings > Windows Update instead.' }
        return ''
    }
    Read-Backup
    Save-Original 'tweak|updates' ([pscustomobject]@{ Key = 'tweak|updates'; Kind = 'tweak'; Name = 'How Windows updates arrive' })
    foreach ($x in @($script:UpdOld) + @(if ((Get-UpdateServer) -eq 'dummy') { $script:UpdServer })) { $k = $script:UpdKey + $x[0]; if ($null -ne (Get-RegValue $k $x[1])) { Save-RegValue $k $x[1]; Remove-Reg $k $x[1] } }
    if ($Id -eq 'security') {
        if ($st.Home) { return 'Windows Home does not have these rules.' }
        foreach ($x in $script:UpdRules) { Set-Reg ($script:UpdKey + $x[0]) $x[1] $x[2] 'DWord' }
    } else {
        foreach ($x in $script:UpdRules) { $k = $script:UpdKey + $x[0]; if ($null -ne (Get-RegValue $k $x[1])) { Save-RegValue $k $x[1]; Remove-Reg $k $x[1] } }
    }
    Clear-UpdatePause
    # Back to how it was before RigCare? Then nothing has to be put back later
    $saved = @(Get-TweakKeys 'updates' | Where-Object { $script:Backup.ContainsKey($_) })
    $same = @($saved | Where-Object { $b = $script:Backup[$_]; $v = Get-RegValue $b.Path $b.Name; if ($b.Existed) { [string]$v -eq [string]$b.Value } else { $null -eq $v } })
    if ($same.Count -eq $saved.Count) { foreach ($k in $saved + 'tweak|updates') { $script:Backup.Remove($k) }; [void](Write-Backup) }
    $now = (Get-UpdateState).Id
    if ($now -ne $Id) { return 'Windows did not accept this change.' }
    return ''
}

# ------------------------------------------------------- Windows features --

function Get-FeatureRows {
    $state = @{}
    foreach ($f in @(Get-CimInstance Win32_OptionalFeature -OperationTimeoutSec 90 -ErrorAction Stop)) { $state[[string]$f.Name] = [int]$f.InstallState }
    $virt = $true
    try { $virt = [bool]((Get-CimInstance Win32_ComputerSystem).HypervisorPresent -or @(Get-CimInstance Win32_Processor | Where-Object { $_.VirtualizationFirmwareEnabled }).Count -gt 0) } catch {}
    foreach ($d in $script:FeatureData) {
        if (-not $state.ContainsKey($d.Feature[0]) -or $state[$d.Feature[0]] -eq 3) { continue }    # not part of this Windows
        $on = ($state[$d.Feature[0]] -eq 1)
        $ok = ($on -or $virt -or -not $d.Virt)
        [pscustomobject]@{ Id = $d.Id; Name = $d.Name; Text = $d.Text; On = $on; Known = $ok; Why = $(if ($ok) { '' } else { 'Needs virtualization: switch it on in the BIOS (SVM or VT-x)' }) }
    }
}

function Set-Feature([string]$Id, [bool]$On) {
    $r = [pscustomobject]@{ Ok = $false; Restart = $false; Text = '' }
    $d = @($script:FeatureData | Where-Object { $_.Id -eq $Id })[0]
    if (-not $d) { throw 'unknown feature' }
    if (Test-RestartNeeded) { $r.Text = 'Windows is waiting for a restart. Restart first, then try again.'; return $r }
    $ProgressPreference = 'SilentlyContinue'
    try {
        foreach ($f in $(if ($On) { $d.Feature } else { @($d.Feature[0]) })) {
            $x = if ($On) { Enable-WindowsOptionalFeature -Online -FeatureName $f -All -NoRestart -ErrorAction Stop -WarningAction SilentlyContinue }
                 else { Disable-WindowsOptionalFeature -Online -FeatureName $f -NoRestart -ErrorAction Stop -WarningAction SilentlyContinue }
            if ($x.RestartNeeded) { $r.Restart = $true }
        }
        $r.Ok = $true
    } catch { $r.Text = $_.Exception.Message }
    return $r
}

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

# ------------------------------------------------------------- hiding places --

# Where malware hides and how it switches the protection off. These are RigCare's own rules:
# the engine of Defender looks at files, this looks at the places that start them. Few false
# alarms matter more than many rules, so a program with a valid signature is left alone nearly
# everywhere. bad = almost surely harmful, maybe = some normal programs do it too, info = good to know.

# Only the functions of this first part read or change Windows, so a test can swap them.

# Not with Get-Item: for a key with thousands of others beside it, that takes half a second each time
function Open-HideKey([string]$Path) {
    $m = [regex]::Match($Path, '^(HKLM:|HKCU:|Registry::HKEY_USERS)\\(.+)$', 'IgnoreCase')
    if (-not $m.Success) { return $null }
    $root = switch ($m.Groups[1].Value) { 'HKLM:' { [Microsoft.Win32.Registry]::LocalMachine } 'HKCU:' { [Microsoft.Win32.Registry]::CurrentUser } default { [Microsoft.Win32.Registry]::Users } }
    try { return $root.OpenSubKey($m.Groups[2].Value) } catch { return $null }
}

function Read-HideKey([string]$Path) {
    $k = Open-HideKey $Path
    if (-not $k) { return }
    try {
        foreach ($n in $k.GetValueNames()) {
            [pscustomobject]@{ Name = $(if ($n) { $n } else { '(default)' }); Value = $k.GetValue($n, $null, 'DoNotExpandEnvironmentNames'); Type = [string]$k.GetValueKind($n) }
        }
    } finally { $k.Close() }
}

function Read-HideSubs([string]$Path) {
    $k = Open-HideKey $Path
    if ($k) { try { $k.GetSubKeyNames() } finally { $k.Close() } }
}

function Write-HideValue([string]$Path, [string]$Name, $Value, [string]$Type) {
    if ($Type -eq 'Binary') { $Value = [byte[]]@($Value) } elseif ($Type -eq 'MultiString') { $Value = [string[]]@($Value) }
    if ($Name -ne '(default)') { Write-Reg $Path $Name $Value $Type; return }
    if (-not (Test-Path -LiteralPath $Path)) { [void](New-Item -Path $Path -Force -ErrorAction Stop) }
    $k = (Get-Item -LiteralPath $Path -ErrorAction Stop).OpenSubKey('', $true)
    try { $k.SetValue('', $Value, $Type) } finally { $k.Close() }
}

function Remove-HideValue([string]$Path, [string]$Name) { Remove-Reg $Path $Name }

# Is there such a file on a drive of this PC? A folder in the network can take very long to
# answer, so it is not asked.
function Test-HideFile([string]$Path) {
    if ($Path -notmatch '^[A-Za-z]:\\') { return $false }
    $d = $Path.Substring(0, 2)
    if (-not $script:HideDrives.ContainsKey($d)) { $script:HideDrives[$d] = ((New-Object IO.DriveInfo $d).DriveType -notin 'Network', 'NoRootDirectory') }
    return ($script:HideDrives[$d] -and [IO.File]::Exists($Path))
}

function Test-HideSigned([string]$Path) {
    try {
        # A file that is only in the cloud would be downloaded for this
        if ([int][IO.File]::GetAttributes($Path) -band 0x401000) { return $false }
        return ((Get-AuthenticodeSignature -LiteralPath $Path -ErrorAction Stop).Status -eq 'Valid')
    } catch { return $false }
}

# The files of a folder. $Sub: also those one folder deeper.
function Read-HideFolder([string]$Dir, [string]$Filter = '*', [string]$Sub = '') {
    if ($Dir -notmatch '^[A-Za-z]:\\') { return }
    try { $d = New-Object IO.DirectoryInfo $Dir; if (-not $d.Exists) { return }; $d.GetFiles($Filter) | ForEach-Object { $_.FullName } } catch { return }
    if (-not $Sub) { return }
    try { $kids = $d.GetDirectories() } catch { return }
    foreach ($k in $kids) {
        if ($k.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
        if ($Sub -eq 'all') { Read-HideFolder $k.FullName $Filter 'all' } else { try { $k.GetFiles($Filter) | ForEach-Object { $_.FullName } } catch {} }
    }
}

# The usual way makes ? out of letters that are not in the letters of this Windows. This one does not.
function Get-HideShellLink([string]$Path) { $i = $Path.LastIndexOf('\'); return (New-Object -ComObject Shell.Application).NameSpace($Path.Substring(0, $i)).ParseName($Path.Substring($i + 1)).GetLink }

function Read-HideLink([string]$Path) {
    if (-not $script:HideShell) { $script:HideShell = New-Object -ComObject WScript.Shell }
    $l = $script:HideShell.CreateShortcut($Path)
    try {
        $r = [pscustomobject]@{ Target = [string]$l.TargetPath; Line = [string]$l.Arguments }
        if (-not $r.Target -or ($r.Target + $r.Line).Contains('?')) { try { $g = Get-HideShellLink $Path; if ($g -and $g.Path) { $r.Target = [string]$g.Path; $r.Line = [string]$g.Arguments } } catch {} }
        return $r
    } finally { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($l) }
}

function Write-HideLink([string]$Path, [string]$Line) {
    $all = $Path + (Read-HideLink $Path).Target + $Line; $own = [Text.Encoding]::Default
    if ($own.GetString($own.GetBytes($all)) -cne $all) {
        $g = Get-HideShellLink $Path; if (-not $g) { throw 'The shortcut cannot be read.' }
        $g.Arguments = $Line; $g.Save(); return
    }
    if (-not $script:HideShell) { $script:HideShell = New-Object -ComObject WScript.Shell }
    $l = $script:HideShell.CreateShortcut($Path)
    try { $l.Arguments = $Line; $l.Save() } finally { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($l) }
}

function Move-HideFile([string]$From, [string]$To) { [IO.File]::Move($From, $To) }

function Read-HideTasks {
    foreach ($t in @(Get-ScheduledTask -ErrorAction Stop)) {
        if ([string]$t.State -eq 'Disabled') { continue }
        foreach ($a in @($t.Actions)) { if ($a.Execute) { [pscustomobject]@{ Path = [string]$t.TaskPath; Name = [string]$t.TaskName; Run = [string]$a.Execute; Line = [string]$a.Arguments } } }
    }
}

function Test-HideTaskOn([string]$Path, [string]$Name) { return ([string](Get-ScheduledTask -TaskPath $Path -TaskName $Name -ErrorAction Stop).State -ne 'Disabled') }

function Set-HideTask([string]$Path, [string]$Name, [bool]$On) {
    if ($On) { [void](Enable-ScheduledTask -TaskPath $Path -TaskName $Name -ErrorAction Stop) } else { [void](Disable-ScheduledTask -TaskPath $Path -TaskName $Name -ErrorAction Stop) }
}

# Services and drivers that are not switched off, read from the registry: faster, and it also shows the drivers
function Read-HideServices {
    $root = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SYSTEM\CurrentControlSet\Services')
    try {
        foreach ($n in $root.GetSubKeyNames()) {
            $k = $null; $p = $null
            try {
                $k = $root.OpenSubKey($n)
                $run = [string]$k.GetValue('ImagePath')
                if (-not $run -or [int]$k.GetValue('Start', 4) -ge 4) { continue }
                $dll = ''
                if ($run -match 'svchost') { try { $p = $k.OpenSubKey('Parameters'); if ($p) { $dll = [string]$p.GetValue('ServiceDll') } } catch {} }
                [pscustomobject]@{ Name = $n; Title = [string]$k.GetValue('DisplayName'); Run = $run; Dll = $dll }
            } catch {} finally { if ($p) { $p.Close() }; if ($k) { $k.Close() } }
        }
    } finally { $root.Close() }
}

function Read-HideService([string]$Name) {
    $s = Get-CimInstance Win32_BaseService -Filter ("Name='{0}'" -f $Name.Replace('\', '\\').Replace("'", "\'")) -ErrorAction Stop
    if (-not $s) { return $null }
    return [pscustomobject]@{ Start = [string]$s.StartMode; On = ($s.State -eq 'Running'); Driver = ([string]$s.ServiceType -match 'Driver'); Cim = $s }
}

function Set-HideService([string]$Name, [string]$Start, [bool]$On) {
    $s = Read-HideService $Name
    if (-not $s) { throw 'The service is not there any more.' }
    $mode = switch ($Start) { 'Auto' { 'Automatic' } default { $Start } }
    $r = Invoke-CimMethod -InputObject $s.Cim -MethodName ChangeStartMode -Arguments @{ StartMode = $mode } -OperationTimeoutSec 20 -ErrorAction Stop
    if ([int]$r.ReturnValue -ne 0) { throw ('Windows did not change the service (code {0}).' -f $r.ReturnValue) }
    # A driver stays until the next restart: taking it away from a running Windows is not safe
    if ($s.Driver -or $On -eq $s.On) { return }
    try { [void](Invoke-CimMethod -InputObject $s.Cim -MethodName $(if ($On) { 'StartService' } else { 'StopService' }) -OperationTimeoutSec 20 -ErrorAction Stop) } catch {}
}

function Read-HideProcesses {
    Get-CimInstance Win32_Process -Property Name, ExecutablePath -ErrorAction Stop | ForEach-Object { [string]$_.ExecutablePath } | Where-Object { $_ } | Sort-Object -Unique
}

# Orders that Windows itself starts when something happens (WMI). Nearly no PC at home has one.
function Read-HideEvents {
    $a = @{ Namespace = 'root/subscription'; ErrorAction = 'Stop' }
    foreach ($x in @(Get-CimInstance @a -ClassName CommandLineEventConsumer)) { [pscustomobject]@{ Class = 'CommandLineEventConsumer'; Name = [string]$x.Name; Run = [string]$x.ExecutablePath; Text = [string]$x.CommandLineTemplate } }
    foreach ($x in @(Get-CimInstance @a -ClassName ActiveScriptEventConsumer)) { [pscustomobject]@{ Class = 'ActiveScriptEventConsumer'; Name = [string]$x.Name; Run = [string]$x.ScriptFileName; Text = [string]$x.ScriptText } }
}

function Remove-HideEvent([string]$Class, [string]$Name) {
    $a = @{ Namespace = 'root/subscription'; ErrorAction = 'Stop' }
    $all = @(Get-CimInstance @a -ClassName __FilterToConsumerBinding)
    $mine = @($all | Where-Object { $_.Consumer.Name -eq $Name -and $_.Consumer.CimSystemProperties.ClassName -eq $Class })
    # What it waits for goes too, but only when nothing else uses it
    $wait = @($mine | ForEach-Object { [string]$_.Filter.Name })
    $used = @($all | Where-Object { $mine -notcontains $_ } | ForEach-Object { [string]$_.Filter.Name })
    foreach ($b in $mine) { Remove-CimInstance -InputObject $b -ErrorAction Stop }
    foreach ($c in @(Get-CimInstance @a -ClassName $Class | Where-Object { $_.Name -eq $Name })) { Remove-CimInstance -InputObject $c -ErrorAction Stop }
    foreach ($f in @(Get-CimInstance @a -ClassName __EventFilter | Where-Object { $wait -contains $_.Name -and $used -notcontains $_.Name })) { Remove-CimInstance -InputObject $f -ErrorAction Stop }
}

# Who protects this PC. Other: another antivirus or firewall is active ($null: Windows does not tell).
function Read-HideShield {
    if ($script:HideShield) { return $script:HideShield }
    $r = [pscustomobject]@{ Other = $null; Wall = $false; Live = $null }
    $on = { param($c) @(Get-CimInstance -Namespace 'root/SecurityCenter2' -ClassName $c -ErrorAction Stop | Where-Object { $_.displayName -notmatch '^(Windows|Microsoft) Defender' -and (([int]$_.productState -shr 12) -band 0xF) -eq 1 }).Count -gt 0 }
    try { $r.Other = & $on 'AntiVirusProduct' } catch {}
    try { $r.Wall = & $on 'FirewallProduct' } catch {}
    try { $r.Live = [bool](Get-MpComputerStatus -ErrorAction Stop).RealTimeProtectionEnabled } catch { $r.Live = $false }
    $script:HideShield = $r
    return $r
}

# Without admin rights Windows gives a sentence here instead of the list
function Read-HideExclusions {
    $p = Get-MpPreference -ErrorAction Stop
    foreach ($k in 'Path', 'Extension', 'Process', 'IpAddress') {
        foreach ($v in @($p.('Exclusion' + $k))) { if ($v -and $v -notmatch '^N/A') { [pscustomobject]@{ Kind = $k; Value = [string]$v } } }
    }
}

function Remove-HideExclusion([string]$Kind, [string]$Value) {
    $a = @{ ErrorAction = 'Stop' }; $a['Exclusion' + $Kind] = $Value
    Remove-MpPreference @a
}

# The networks this PC is in now for which the firewall of Windows is off
function Read-HideWall {
    if ([string](Get-Service -Name MpsSvc -ErrorAction Stop).Status -ne 'Running') { return 'all networks' }
    $now = @(Get-NetConnectionProfile -ErrorAction Stop | ForEach-Object { if ([string]$_.NetworkCategory -like 'Domain*') { 'Domain' } else { [string]$_.NetworkCategory } } | Select-Object -Unique)
    if (-not $now.Count) { return }
    Get-NetFirewallProfile -PolicyStore ActiveStore -ErrorAction Stop | Where-Object { $now -contains $_.Name -and [string]$_.Enabled -eq 'False' } | ForEach-Object { [string]$_.Name }
}

function Get-HideHostsPath {
    $d = [string](Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' 'DataBasePath')
    if (-not $d) { $d = '%SystemRoot%\System32\drivers\etc' }
    return (Join-Path ([Environment]::ExpandEnvironmentVariables($d)) 'hosts')
}

# Letter for letter as the bytes are (28591), so every other line stays exactly as it was
function Read-HideHosts { return [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes((Get-HideHostsPath))) }

function Write-HideHosts([string]$Text) {
    $f = Get-HideHostsPath
    $was = [IO.File]::GetAttributes($f)
    if ($was -band [IO.FileAttributes]::ReadOnly) { [IO.File]::SetAttributes($f, [IO.FileAttributes]::Normal) }
    try { [IO.File]::WriteAllBytes($f, [Text.Encoding]::GetEncoding(28591).GetBytes($Text)) } finally { if ($was -band [IO.FileAttributes]::ReadOnly) { [IO.File]::SetAttributes($f, $was) } }
}

# Which of these accounts can be used and are admins
function Read-HideAdmins([string[]]$Names) {
    $admins = @()
    try { $admins = @(Get-LocalGroupMember -SID 'S-1-5-32-544' -ErrorAction Stop | ForEach-Object { [string]$_.SID }) }
    catch { $admins = @(([ADSI]('WinNT://./' + (New-Object Security.Principal.SecurityIdentifier 'S-1-5-32-544').Translate([Security.Principal.NTAccount]).Value.Split('\')[-1])).Invoke('Members') | ForEach-Object { (New-Object Security.Principal.SecurityIdentifier ([byte[]]([ADSI]$_).InvokeGet('objectSid')), 0).Value }) }
    foreach ($n in $Names) { $u = Get-LocalUser -Name $n -ErrorAction SilentlyContinue; if ($u -and $u.Enabled -and $admins -contains $u.SID.Value) { $n } }
}

# A PC of a company or school: there, rules made by its admins are normal
function Test-HideCompany {
    try { if ((Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).PartOfDomain) { return $true } } catch {}
    return (@(Read-HideSubs 'HKLM:\SYSTEM\CurrentControlSet\Control\CloudDomainJoin\JoinInfo').Count -gt 0)
}

# ------------------------------------------------------------ small helpers --

# Programs of Windows that run what other files or orders tell them
$script:HideTools = '^(powershell|powershell_ise|pwsh|mshta|wscript|cscript|rundll32|regsvr32|cmd|conhost|forfiles)$'
$script:HideScripts = 'ps1|psm1|vbs|vbe|js|jse|wsf|wsh|hta|bat|cmd|sct'
# Names of Windows files that only belong in the Windows folder
$script:HideNames = @('svchost', 'csrss', 'lsass', 'winlogon', 'services', 'explorer', 'dwm', 'conhost', 'dllhost', 'taskhostw', 'taskhost', 'runtimebroker', 'spoolsv', 'smss', 'wininit', 'sihost', 'fontdrvhost', 'ctfmon', 'userinit', 'logonui', 'rundll32', 'regsvr32')

function Start-Hide {
    $script:HideDrives = @{}; $script:HideShell = $null; $script:HideShield = $null
    $u = $script:U; $win = $env:SystemRoot.TrimEnd('\')
    $sf = $u.Reg + '\Software\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders'
    $load = [string](Read-HideValue $sf '{374DE290-123F-4565-9164-39C4925E467B}').Value; if (-not $load) { $load = Join-Path $u.Profile 'Downloads' }
    $docs = [string](Read-HideValue $sf 'Personal').Value; if (-not $docs) { $docs = Join-Path $u.Profile 'Documents' }
    $public = if ($env:PUBLIC) { $env:PUBLIC } else { Join-Path $env:SystemDrive 'Users\Public' }
    $script:HideAt = [pscustomobject]@{
        Win = $win; Downloads = $load; Documents = $docs; Public = $public
        Programs = @($env:ProgramFiles, ${env:ProgramFiles(x86)} | Where-Object { $_ })
        # A program that starts by itself from here is unusual
        Drop = @($u.Temp, (Join-Path $u.Local 'Temp'), $load, $public, "$win\Temp", "$env:SystemDrive\PerfLogs")
        # In these, only what lies there directly: programs make themselves a folder
        Root = @($u.Local, $u.Roaming, (Join-Path $u.Profile 'AppData\LocalLow'), $env:ProgramData)
        Startup = @("$($u.Roaming)\Microsoft\Windows\Start Menu\Programs\Startup", "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\StartUp")
    }
}

function Read-HideValue([string]$Path, [string]$Name) {
    foreach ($v in @(Read-HideKey $Path)) { if ($v.Name -eq $Name) { return $v } }
    return $null
}

# The same place in the same words, whoever looks: it is also part of the key
function Get-HidePlace([string]$Path) {
    if ($Path.StartsWith($script:U.Reg + '\', 'OrdinalIgnoreCase')) { return ('HKEY_CURRENT_USER' + $Path.Substring($script:U.Reg.Length)) }
    return ($Path -replace '^HKLM:', 'HKEY_LOCAL_MACHINE')
}

function Test-HideIn([string]$Path, $Dirs) {
    foreach ($d in $Dirs) { if ($d -and $Path.StartsWith($d.TrimEnd('\') + '\', 'OrdinalIgnoreCase')) { return $true } }
    return $false
}

# Places where any program can put a file and few programs live
function Test-HideDrop([string]$Path) {
    if ($Path -match '^[A-Za-z]:\\\$Recycle\.Bin\\' -or (Test-HideIn $Path $script:HideAt.Drop)) { return $true }
    $i = $Path.LastIndexOf('\')
    return ($i -gt 0 -and $script:HideAt.Root -contains $Path.Substring(0, $i))
}

function Test-HideLoose([string]$Path) { return ((Test-HideDrop $Path) -or (Test-HideIn $Path (@((Join-Path $script:U.Profile 'AppData')) + $script:HideAt.Root))) }

# The full path of a program, from all the ways Windows writes it
function Get-HideFull([string]$Path) {
    $p = $Path.Trim().Trim('"').Replace('/', '\') -replace '^\\\?\?\\|^\\\\\?\\', ''
    $p = $p -replace '^\\?SystemRoot\\', ($script:HideAt.Win + '\') -replace '^(system32|syswow64)\\', ($script:HideAt.Win + '\$1\')
    if ($p -and -not $p.Contains('\')) {
        foreach ($d in 'System32', '', 'System32\WindowsPowerShell\v1.0', 'SysWOW64') {
            foreach ($e in '', '.exe') { $f = (Join-Path $script:HideAt.Win $d).TrimEnd('\') + '\' + $p + $e; if (Test-HideFile $f) { return $f } }
        }
        return $p
    }
    if ($p -match '~|\\\.') { try { $p = [IO.Path]::GetFullPath($p) } catch {} }
    return $p
}

function Expand-HideText([string]$Text) {
    $u = $script:U
    foreach ($x in @(@('%LOCALAPPDATA%', $u.Local), @('%APPDATA%', $u.Roaming), @('%USERPROFILE%', $u.Profile), @('%TEMP%', $u.Temp), @('%TMP%', $u.Temp))) {
        if ($Text.IndexOf($x[0], [StringComparison]::OrdinalIgnoreCase) -ge 0) { $Text = [regex]::Replace($Text, [regex]::Escape($x[0]), ([string]$x[1]).Replace('$', '$$'), 'IgnoreCase') }
    }
    return [Environment]::ExpandEnvironmentVariables($Text)
}

# Takes a command apart: the program, its name without .exe, and what it is told to do
function Split-HideCommand([string]$Text) {
    $t = (Expand-HideText $Text).Trim(); $exe = $t; $line = ''
    $m = [regex]::Match($t, '^"([^"]+)"(.*)$', 'Singleline')
    if (-not $m.Success) { $m = [regex]::Match($t, '^([^\s\\/:"]+)(\s.*|)$', 'Singleline') }
    if (-not $m.Success) { $m = [regex]::Match($t, '^(\S+\\(?:powershell|pwsh|cmd|mshta|wscript|cscript|rundll32|regsvr32|conhost))(\s.*|)$', 'Singleline, IgnoreCase') }
    if (-not $m.Success) { $m = [regex]::Match($t, ('^(.+?\.(?:exe|com|scr|pif|sys|dll|{0}))(?=[\s,"]|$)(.*)$' -f $script:HideScripts), 'Singleline, IgnoreCase') }
    if ($m.Success) { $exe = $m.Groups[1].Value; $line = $m.Groups[2].Value.Trim() }
    $exe = Get-HideFull $exe
    return [pscustomobject]@{ Exe = $exe; Base = (($exe -replace '^.*\\', '') -replace '\.(exe|com)$', '').ToLowerInvariant(); Line = $line }
}

# What a tool of Windows is told to do: bad, maybe or nothing. The words are put together from
# pieces, so that this file does not look like the thing it looks for.
function Test-HideOrder([string]$Base, [string]$Line) {
    $t = $Line -replace '[\^`]', ''
    if ($Base -match '^(mshta|rundll32|regsvr32)$') {
        if ($t -match ('(?i)(java|vb)' + 'script:') -or ($Base -ne 'rundll32' -and $t -match '(?i)https?:/')) { return 'bad' }
        # With these three files it only opens a website
        return $(if ($t -match '(?i)https?:/' -and $t -notmatch '(?i)\b(url|ieframe|shell32)(\.dll)?["\s,]') { 'maybe' } else { '' })
    }
    $quiet = $t -match '(?i)([-/]w(i[a-z]*)?\s+["'']?(h(id[a-z]*)?|1)\b|--headless\b)'
    $coded = $t -match ('(?i)(\s|^)[-/]e(c|n[a-z]*)?\s+["'']?[a-z0-9+/=]{60,}|From' + 'Base64')
    $net = $t -match ('(?i)(\bDown' + 'load(String|File|Data)|\b(iwr|irm|curl|wget)\b|Invoke-(Web|Rest)|Bits' + 'Transfer|\bbits' + 'admin|\burl' + 'cache|Net\.WebClient|\bXML' + 'HTTP)')
    $kept = $t -match '(?i)(HK(CU|LM):|Registry::|\bgp\b|Get-ItemProperty|\breg(\.exe)?\s+query)'
    $go = $t -match ('(?i)(\bi' + 'ex\b|Invoke-Ex' + 'pression|Invoke-Item|(^|[\s;|&("''{])(saps|start|start-process)\s|script' + 'block|Assembly\]|(^|[\s;|({])&&?\s*["'']?[$%a-z(])')
    if ($coded) { return $(if ($quiet) { 'bad' } else { 'maybe' }) }
    # Only asking a website for something (a changing home address, the weather) is normal. Running what comes back is not.
    if ($net -and $go) { return $(if ($quiet) { 'bad' } else { 'maybe' }) }
    if ($kept -and $quiet -and $t -match ('(?i)(\bi' + 'ex\b|Invoke-Ex' + 'pression)')) { return 'bad' }
    return ''
}

# Files that a command line names, with one of these endings
function Get-HideNamed([string]$Line, [string]$Ends) {
    foreach ($m in [regex]::Matches($Line, ('"([A-Za-z]:\\[^"]+\.(?:{0}))"|([A-Za-z]:\\[^"|<>*?:]+?\.(?:{0}))(?=[\s,;''")]|$)' -f $Ends), 'IgnoreCase')) { Get-HideFull ($m.Groups[1].Value + $m.Groups[2].Value) }
}

# A program with the name of a Windows file in a folder where Windows does not have it
function Test-HideFake([string]$Path) {
    $i = $Path.LastIndexOf('\')
    if ($i -lt 3 -or $script:HideNames -notcontains ($Path.Substring($i + 1) -replace '\.exe$', '')) { return $false }
    if (-not (Test-HideIn $Path @($script:HideAt.Win))) { return ($Path -notmatch '^[A-Za-z]:\\(Windows\.old|\$WINDOWS)') }
    $in = $Path.Substring($script:HideAt.Win.Length + 1)
    if (-not $in.Contains('\')) { return ($in -ne 'explorer.exe') }
    return ($in -match '^(Temp|Fonts|Debug|Help|Media|Tasks|Tracing|Web|Cursors|Logs|Prefetch)\\')
}

# The same rules for everything that starts by itself. $null: nothing wrong with it.
function Get-HideVerdict([string]$Command) {
    $c = Split-HideCommand $Command
    $new = { param($l, $n, $d, $f) [pscustomobject]@{ Level = $l; Name = $n; Does = $d; File = $f } }
    if ((Test-HideFake $c.Exe) -and (Test-HideFile $c.Exe)) {
        $n = [IO.Path]::GetFileName($c.Exe)
        $d = 'Malware takes the name of a Windows file so that nobody wonders about it in Task Manager. The real one is only in the Windows folder.'
        if (Test-HideSigned $c.Exe) { return (& $new 'maybe' ('A copy of ' + $n + ' starts by itself') ($d + ' This copy has a valid signature, so it can also be part of a normal program.') $c.Exe) }
        return (& $new 'bad' ($n + ' is not the real one') $d $c.Exe)
    }
    $tool = $c.Base -match $script:HideTools
    $isScript = $c.Exe -match ('\.({0})$' -f $script:HideScripts)
    if ($tool -or $isScript) {
        $how = if ($tool) { Test-HideOrder $c.Base $c.Line } else { '' }
        $ends = $script:HideScripts + $(if ($c.Base -match '^(rundll32|regsvr32)$') { '|dll|ocx|cpl|dat|tmp' } else { '' })
        $file = ''
        # Tidying up after itself (del, rmdir) is not starting something
        if ($c.Line -notmatch '(?i)(^|[\s&"])(del|erase|rd|rmdir)\s') {
            foreach ($f in @($(if ($isScript) { $c.Exe }) + @(Get-HideNamed $c.Line $ends) | Where-Object { $_ })) { if ((Test-HideLoose $f) -and (Test-HideFile $f)) { $file = $f; break } }
            if (-not $file -and $tool) { foreach ($f in @(Get-HideNamed $c.Line 'exe|scr|com|pif')) { if ((Test-HideDrop $f) -and (Test-HideFile $f)) { $file = $f; break } } }
        }
        if ($how -eq 'bad') { return (& $new 'bad' 'A hidden command starts by itself' 'It gives a tool of Windows hidden or downloaded orders. Malware does this to come back after every start of the PC. Normal programs almost never do it.' $file) }
        if ($how) { return (& $new 'maybe' 'A command with hidden orders starts by itself' 'It gives a tool of Windows orders that are coded or come from the internet. Malware often does this. Some tools for companies and scripts made by hand do it too.' $file) }
        if ($file -and -not (Test-HideSigned $file)) { return (& $new 'maybe' ('The script ' + [IO.Path]::GetFileName($file) + ' starts by itself') 'A script can do everything on this PC that you can do, and malware often puts one in this folder. Some tools and scripts made by hand are there too.' $file) }
        return $null
    }
    if (((Test-HideDrop $c.Exe) -or ($c.Exe -match '\.(exe|com|scr|pif|jar)$' -and (Test-HideIn $c.Exe $script:HideAt.Startup))) -and (Test-HideFile $c.Exe) -and -not (Test-HideSigned $c.Exe)) {
        return (& $new 'maybe' ('The unknown program ' + [IO.Path]::GetFileName($c.Exe) + ' starts by itself') 'It has no valid signature that says who made it, and it is in a folder where malware often puts itself. Some small free tools do this too.' $c.Exe)
    }
    return $null
}

function Get-HideShort([string]$Text, [int]$Max = 160) { $t = ($Text -replace '\s+', ' ').Trim(); if ($t.Length -gt $Max) { return ($t.Substring(0, $Max) + '...') }; return $t }

function New-Hide([string]$Key, [string]$Level, [string]$Name, [string]$What, [string]$Does, [string]$Where, [string]$File = '', [string]$FixText = '', [string]$FixSay = '', $Fix = $null) {
    [pscustomobject]@{ Key = $Key; Level = $Level; Name = $Name; What = $What; Does = $Does; Where = $Where; File = $File; FixText = $FixText; FixSay = $FixSay; Fix = $Fix }
}

# One change of the registry. Old: what was found, so that a value that changed since is left alone.
function New-HideSet([string]$Path, [string]$Name, $Old, [bool]$Gone, $Value = '', [string]$Type = 'String') {
    [pscustomobject]@{ Path = $Path; Name = $Name; Old = [string]$Old; Gone = $Gone; Value = $Value; Type = $Type }
}

function New-HideReg($Sets) { [pscustomobject]@{ Kind = 'reg'; Sets = @($Sets) } }

# --------------------------------------------------------------- the checks --

function Find-HideDefender {
    $s = Read-HideShield
    $pol = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender'; $off = 'Dis' + 'able'
    if ($s.Other -eq $false) {
        $sets = @(foreach ($x in @(@($pol, 'AntiSpyware'), @($pol, 'AntiVirus'), @("$pol\Real-Time Protection", 'RealtimeMonitoring'), @("$pol\Real-Time Protection", 'BehaviorMonitoring'), @("$pol\Real-Time Protection", 'OnAccessProtection'), @("$pol\Real-Time Protection", 'IOAVProtection'))) {
            $v = Read-HideValue $x[0] ($off + $x[1])
            if ($v -and [string]$v.Value -eq '1') { New-HideSet $x[0] ($off + $x[1]) $v.Value $true }
        })
        if ($sets.Count) {
            $names = (@($sets | ForEach-Object { $_.Name }) -join ', ')
            New-Hide ('defender|policy|' + $names) $(if ($s.Live) { 'info' } else { 'maybe' }) 'A rule switches the virus protection off' `
                $(if ($s.Live) { 'There is a rule that switches parts of Microsoft Defender off. Its live protection still runs.' } else { 'Microsoft Defender does not protect this PC live, and a rule keeps it that way.' }) `
                'Malware does this so that nothing stops it. Some tweak tools do it too, on purpose.' ((Get-HidePlace $pol) + ': ' + $names) '' 'Remove' `
                'RigCare deletes this rule. The protection comes back by itself or after a restart. You can undo it.' (New-HideReg $sets)
        } elseif (-not $s.Live) {
            New-Hide 'defender|off' 'maybe' 'The live virus protection is off' 'Microsoft Defender does not check files while you use them, and no other antivirus is active.' `
                'Malware switches it off so that nothing stops it. If you did it yourself, switch it on again when you are done.' 'Windows Security > Virus & threat protection > Manage settings'
        }
    }
    $wide = @($env:SystemDrive, $script:HideAt.Win, "$($script:HideAt.Win)\System32", $script:HideAt.Public, (Split-Path -Parent $script:U.Profile), $script:U.Profile, (Join-Path $script:U.Profile 'AppData'), $script:U.Temp, "$($script:HideAt.Win)\Temp") + $script:HideAt.Root
    $list = @()
    # With another antivirus Defender does not run and has no answer
    try { $list = @(Read-HideExclusions) } catch { if ($s.Other -eq $false) { throw } }
    foreach ($e in $list) {
        $v = $e.Value; $level = 'info'
        $p = ((Expand-HideText $v) -replace '[\\*]+$', '') -replace '(?i)^([A-Z]:\\Users)\\\*(?=\\|$)', $script:U.Profile.Replace('$', '$$')
        if ($e.Kind -eq 'Path') {
            if ($wide -contains $p -or $p -eq '' -or $p -match '(?i)\\(powershell|pwsh|cmd|mshta|wscript|cscript|rundll32|regsvr32)\.exe$') { $level = 'bad' }
            elseif ($p -match '^[A-Za-z]:$' -or $script:HideAt.Programs -contains $p) { $level = 'maybe' }
        } elseif ($e.Kind -eq 'Extension') { if ($v.TrimStart('*', '.') -match '^(exe|dll|scr|com|sys|msi|ps1|bat|cmd|vbs|hta)?$') { $level = 'bad' } }
        elseif ($e.Kind -eq 'Process') { if (($p -replace '^.*\\', '') -match '^(powershell|pwsh|cmd|mshta|wscript|cscript|rundll32|regsvr32|explorer|svchost)(\.exe)?$|^(\.exe)?$') { $level = 'bad' } }
        $kind = switch ($e.Kind) { 'Path' { 'this place' } 'Extension' { 'all files with this ending' } 'Process' { 'everything this program opens' } default { 'this internet address' } }
        New-Hide ('exclusion|{0}|{1}' -f $e.Kind, $v) $level $(if ($level -eq 'info') { 'Defender leaves something out: ' + (Get-HideShort $v 60) } else { 'Defender does not look at ' + (Get-HideShort $v 60) }) `
            ('Microsoft Defender is told to leave out {0}: {1}' -f $kind, $v) `
            $(if ($level -eq 'info') { 'Some people set this up for games or work folders. Malware does it too, so that its files are not found.' } else { 'This is so wide that malware can work there without being seen. Malware sets this up right after it gets in.' }) `
            'Windows Security > Virus & threat protection > Exclusions' '' 'Remove' 'Defender looks there again. If you need it, you can add it again in Windows Security.' ([pscustomobject]@{ Kind = 'exclusion'; What = $e.Kind; Value = $v })
    }
}

function Find-HideWall {
    if ((Read-HideValue 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' 'EnableLUA').Value -eq 0) {
        New-Hide 'uac|off' 'maybe' 'Windows does not ask before admin changes' 'The question "Do you want to allow this app to make changes" is switched off completely.' `
            'Every program you start gets full power over this PC without asking. Malware switches it off, and some old guides tell people to do it.' 'Search in the Start menu for: Change User Account Control settings'
    }
    if ((Read-HideShield).Wall) { return }
    $off = @(Read-HideWall)
    if ($off.Count) {
        New-Hide ('firewall|' + ($off -join ',')) 'maybe' 'The firewall is off' ('The Windows firewall is off for the network this PC is in now ({0}), and no other firewall is active.' -f ($off -join ', ')) `
            'Other devices in the same network can reach this PC more easily. Malware switches it off, and some people do it when a game does not connect.' 'Windows Security > Firewall & network protection'
    }
}

function Test-HidePublicIp([string]$Text) {
    $ip = $null
    if (-not [Net.IPAddress]::TryParse($Text, [ref]$ip)) { return $false }
    if ($ip.IsIPv4MappedToIPv6) { $ip = $ip.MapToIPv4() }
    $b = $ip.GetAddressBytes()
    if ($b.Length -eq 16) { return (($b[0] -band 0xE0) -eq 0x20) }
    return -not ($b[0] -in 0, 10, 127 -or $b[0] -ge 224 -or ($b[0] -eq 169 -and $b[1] -eq 254) -or ($b[0] -eq 172 -and $b[1] -ge 16 -and $b[1] -le 31) -or ($b[0] -eq 192 -and $b[1] -eq 168) -or ($b[0] -eq 100 -and $b[1] -ge 64 -and $b[1] -le 127))
}

# Some editors put these three bytes at the start of a file. They are not part of the first line.
$script:HideBom = [string][char]0xEF + [char]0xBB + [char]0xBF

# Long lists that block ads and telemetry are normal: only these names are looked at
function Find-HideHosts {
    $text = Read-HideHosts
    if ($text.StartsWith($script:HideBom, 'Ordinal')) { $text = $text.Substring(3) }
    $big = 'google|gmail|youtube|facebook|instagram|paypal|amazon|ebay|netflix|microsoft|live|outlook|hotmail|office|apple|icloud|yahoo|steampowered|steamcommunity|discord|discordapp|epicgames|roblox|twitch|battle|riotgames|whatsapp|coinbase|binance|twitter'
    $guard = 'malwarebytes|kaspersky|avast|avg|avira|bitdefender|eset|mcafee|norton|symantec|sophos|virustotal|drweb|f-secure|trendmicro|emsisoft|hitmanpro'
    $isBig = '^((www|mail|accounts?|login|signin|store|m|checkout)\.)?({0})\.(com|net|tv|[a-z]{{2}}|com?\.[a-z]{{2}})$|^login\.microsoftonline\.com$' -f $big
    $isGuard = '^((www|updates?|downloads?|definitions?|liveupdate)\.)*({0})\.(com|net|org|[a-z]{{2}})$|(^|\.)windowsupdate\.(com|microsoft\.com)$|^([a-z0-9]+\.)*(update|delivery\.mp|definitionupdates)\.microsoft\.com$' -f $guard
    $sent = @(); $cut = @(); $names = @(); $shut = @(); $end = -1
    # Finds the names first and then the line around each: some of these files have 100000 lines
    foreach ($m in [regex]::Matches($text, ('\b(?:{0}|{1}|windowsupdate|microsoftonline)\.' -f $big, $guard), 'IgnoreCase, CultureInvariant')) {
        if ($m.Index -lt $end) { continue }
        $from = $text.LastIndexOfAny([char[]]"`r`n", $m.Index) + 1
        $end = $text.IndexOfAny([char[]]"`r`n", $m.Index); if ($end -lt 0) { $end = $text.Length }
        $line = $text.Substring($from, $end - $from)
        $w = @(($line -replace '#.*$', '').Trim() -split '\s+')
        if ($w.Count -lt 2) { continue }
        # Two addresses of Google itself: they switch the safe search on for children
        if ($w[0] -in '216.239.38.119', '216.239.38.120') { continue }
        $public = Test-HidePublicIp $w[0]
        $b = @($w[1..($w.Count - 1)] | Where-Object { $_ -match $isBig }); $g = @($w[1..($w.Count - 1)] | Where-Object { $_ -match $isGuard })
        if ($public -and $b.Count) { $sent += $line; $names += @($b | ForEach-Object { $_ + ' to ' + $w[0] }) }
        elseif ($g.Count) { $cut += $line; $shut += $g }
    }
    $list = { param($x) $x = @($x | Select-Object -Unique); (@($x | Select-Object -First 3) -join ', ') + $(if ($x.Count -gt 3) { ' and {0} more' -f ($x.Count - 3) } else { '' }) }
    $say = 'RigCare puts a # before {0} of the hosts file, so Windows does not read {1} any more. Every other line stays, and you can undo it.'
    $lines = { param($n) if ($n -eq 1) { $say -f 'this line', 'it' } else { $say -f ('these {0} lines' -f $n), 'them' } }
    if ($sent.Count) {
        New-Hide ('hosts|sent|' + ($sent -join ';')) 'bad' 'Well-known websites are sent to another address' ('A file of Windows (hosts) sends {0}.' -f (& $list $names)) `
            'You type the right address and land on another server, which can show a copy of the page and take your password. Malware does this. A few people do it by hand to reach a blocked website.' `
            (Get-HideHostsPath) '' 'Remove' (& $lines $sent.Count) ([pscustomobject]@{ Kind = 'hosts'; Lines = $sent })
    }
    if ($cut.Count) {
        New-Hide ('hosts|cut|' + ($cut -join ';')) 'maybe' 'Update or antivirus websites are blocked' ('A file of Windows (hosts) blocks {0}.' -f (& $list $shut)) `
            'Then Windows or your antivirus does not get its updates. Malware does this to stay unseen. Some tweak tools do it on purpose to stop Windows Update.' `
            (Get-HideHostsPath) '' 'Remove' (& $lines $cut.Count) ([pscustomobject]@{ Kind = 'hosts'; Lines = $cut })
    }
}

function Find-HideProxy {
    $k = $script:U.Reg + '\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
    $on = Read-HideValue $k 'ProxyEnable'; $to = Read-HideValue $k 'ProxyServer'; $auto = Read-HideValue $k 'AutoConfigURL'
    $level = if (Test-HideCompany) { 'info' } else { 'maybe' }
    $does = 'The one who runs it can see and change where you go. Malware uses this to show ads or read along. VPNs, ad blockers and companies use it too.'
    if ($on -and [string]$on.Value -eq '1' -and [string]$to.Value) {
        New-Hide ('proxy|' + $to.Value) $level 'Your internet goes through a proxy' ('Browsers and apps send everything through {0}.' -f (Get-HideShort $to.Value)) $does 'Settings > Network & internet > Proxy' '' 'Switch off' `
            'RigCare switches the proxy off. Its address stays saved, and you can undo it.' (New-HideReg (New-HideSet $k 'ProxyEnable' $on.Value $false 0 'DWord'))
    }
    if ($auto -and [string]$auto.Value) {
        New-Hide ('proxyscript|' + $auto.Value) $level 'A script decides how you go on the internet' ('Browsers and apps ask {0} which way to take.' -f (Get-HideShort $auto.Value)) $does 'Settings > Network & internet > Proxy' '' 'Switch off' `
            'RigCare takes the address of this script away. You can undo it.' (New-HideReg (New-HideSet $k 'AutoConfigURL' $auto.Value $true))
    }
}

function Find-HideStart {
    $cv = 'SOFTWARE\Microsoft\Windows\CurrentVersion'; $u = $script:U.Reg
    $keys = @("HKLM:\$cv\Run", "HKLM:\$cv\RunOnce", "HKLM:\$cv\Policies\Explorer\Run", "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run", "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\RunOnce",
              "$u\$cv\Run", "$u\$cv\RunOnce", "$u\$cv\Policies\Explorer\Run", "$u\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Windows")
    # Switched off in Task Manager or on the page Startup apps
    $off = { param($r, $sub, $n) $a = Read-HideValue "$r\$cv\Explorer\StartupApproved\$sub" $n; $a -and $a.Value -is [byte[]] -and $a.Value.Length -and ($a.Value[0] -band 1) }
    foreach ($k in $keys) {
        foreach ($v in @(Read-HideKey $k)) {
            if ($k -like '*NT\CurrentVersion\Windows' -and $v.Name -notin 'Load', 'Run') { continue }
            $run = [string]$v.Value
            if (-not $run) { continue }
            $h = Get-HideVerdict $run
            if (-not $h) { continue }
            if ($h.Level -ne 'bad' -and $k -like '*\CurrentVersion\Run' -and (& $off $(if ($k -like 'HKLM:*') { 'HKLM:' } else { $u }) $(if ($k -like '*\WOW6432Node\*') { 'Run32' } else { 'Run' }) $v.Name)) { continue }
            $at = Get-HidePlace $k
            New-Hide ('run|{0}|{1}|{2}' -f $at, $v.Name, $run) $h.Level $h.Name ('It starts with Windows under the name "{0}": {1}' -f $v.Name, (Get-HideShort $run)) $h.Does ($at + ', ' + $v.Name) $h.File 'Remove' `
                ('RigCare takes "{0}" off the list of programs that start with Windows. You can undo it.' -f $v.Name) (New-HideReg (New-HideSet $k $v.Name $v.Value $true))
        }
    }
    foreach ($d in $script:HideAt.Startup) {
        foreach ($f in @(Read-HideFolder $d)) {
            $n = [IO.Path]::GetFileName($f); $run = '"' + $f + '"'
            if ($n -eq 'desktop.ini') { continue }
            if ($n -like '*.lnk') { $l = Read-HideLink $f; if (-not $l.Target) { continue }; $run = ('"{0}" {1}' -f $l.Target, $l.Line).Trim() }
            $h = Get-HideVerdict $run
            if (-not $h) { continue }
            if ($h.Level -ne 'bad' -and (& $off $(if (Test-HideIn $f @($script:U.Roaming)) { $u } else { 'HKLM:' }) 'StartupFolder' $n)) { continue }
            # A small .bat made by hand in this folder is common
            if ($h.Level -eq 'maybe' -and $n -match '\.(bat|cmd|ps1)$') { $h.Level = 'info' }
            New-Hide ('startup|{0}|{1}' -f $f, $run) $h.Level $h.Name ('It is in the Startup folder as "{0}"{1}' -f $n, $(if ($n -like '*.lnk') { ' and starts: ' + (Get-HideShort $run) } else { ', so it starts with Windows.' })) $h.Does $f `
                $(if ($h.File -eq $f) { '' } else { $h.File }) 'Remove' ('RigCare moves "{0}" out of the Startup folder into its own safe folder. You can undo it.' -f $n) ([pscustomobject]@{ Kind = 'file'; From = $f })
        }
    }
}

function Find-HideTasks {
    foreach ($t in @(Read-HideTasks)) {
        $run = ('"{0}" {1}' -f $t.Run.Trim('"'), $t.Line).Trim()
        $h = Get-HideVerdict $run
        if (-not $h) { continue }
        New-Hide ('task|{0}{1}|{2}' -f $t.Path, $t.Name, $run) $h.Level $h.Name ('Windows starts it by itself through the scheduled task "{0}": {1}' -f $t.Name, (Get-HideShort $run)) $h.Does ('Task Scheduler, ' + $t.Path + $t.Name) $h.File 'Switch off' `
            ('RigCare switches the scheduled task "{0}" off. It is not deleted, and you can undo it.' -f $t.Name) ([pscustomobject]@{ Kind = 'task'; Path = $t.Path; Name = $t.Name })
    }
}

# Programs to control a PC from far away: service or file name, and what people call it
$script:HideRemote = [ordered]@{ 'anydesk' = 'AnyDesk'; 'teamviewer' = 'TeamViewer'; 'screenconnect|connectwisecontrol' = 'ScreenConnect'; 'rustdesk' = 'RustDesk'; '^atera' = 'Atera'; 'splashtop|^SRService' = 'Splashtop'
    'ultraviewer' = 'UltraViewer'; 'logmein(?!.*hamachi)' = 'LogMeIn'; 'gotoassist|gotoresolve' = 'GoTo Resolve'; 'supremo' = 'Supremo'; 'netsupport|^client32' = 'NetSupport'; '^dwag' = 'DWService'; 'mesh ?agent' = 'MeshCentral'
    '^action1' = 'Action1'; '^rutserv|rmanservice' = 'Remote Utilities'; 'remoting_host|chromoting' = 'Chrome Remote Desktop'; 'tvnserver|winvnc|uvnc|vncserver' = 'VNC'; 'aeroadmin' = 'AeroAdmin'; 'remotepc' = 'RemotePC'; 'ninjarmm' = 'NinjaOne'; 'syncro' = 'Syncro' }

function Find-HideServices {
    $seen = @{}
    # Most of them are plain Windows files: those are passed over quickly
    $plain = '(?i)^"?(\\SystemRoot|%SystemRoot%|system32|{0})\\?[^"]*?\.(sys|exe)("|\s|$)' -f [regex]::Escape($script:HideAt.Win)
    foreach ($s in @(Read-HideServices)) {
        $h = $null; $run = $s.Run
        if ($run -notmatch $plain -or $run -match '(?i)\\(Temp|Fonts|Debug|Tasks)\\|(powershell|pwsh|cmd|mshta|wscript|cscript|rundll32|regsvr32|conhost)(\.exe)?["\s]') { $h = Get-HideVerdict $run }
        if (-not $h -and $s.Dll -and -not (Test-HideIn (Expand-HideText $s.Dll) @($script:HideAt.Win))) { $h = Get-HideVerdict ('"' + $s.Dll + '"'); if ($h) { $run = $s.Dll } }
        $title = if ($s.Title -and -not $s.Title.StartsWith('@')) { $s.Title } else { $s.Name }
        if ($h) {
            New-Hide ('service|{0}|{1}' -f $s.Name, $run) $h.Level $h.Name ('It runs in the background as the service "{0}": {1}' -f $title, (Get-HideShort $run)) $h.Does ('Services, ' + $s.Name) $h.File 'Switch off' `
                ('RigCare switches "{0}" off, so it does not start any more. If it is a driver or cannot be stopped now, it runs until you restart the PC. It is not deleted, and you can undo it.' -f $title) ([pscustomobject]@{ Kind = 'service'; Name = $s.Name })
            continue
        }
        if ($run -match $plain) { continue }
        $exe = (Split-HideCommand $run).Exe; $leaf = $exe -replace '^.*\\', ''
        foreach ($p in $script:HideRemote.Keys) {
            if (($s.Name -notmatch $p -and $leaf -notmatch $p) -or $seen[$p]) { continue }
            $seen[$p] = 1; $n = $script:HideRemote[$p]
            New-Hide ('remote|{0}|{1}' -f $n, $exe) 'info' ($n + ' can control this PC from far away') ('{0} runs in the background all the time.' -f $n) `
                'This is fine when you or your company set it up. If somebody on the phone asked you to install it, uninstall it now: with it, that person can use your PC and see your bank pages.' $exe $exe
            break
        }
    }
}

function Find-HideProcesses {
    foreach ($p in @(Read-HideProcesses)) {
        $f = Get-HideFull $p
        if (-not (Test-HideFake $f) -or -not (Test-HideFile $f) -or (Test-HideSigned $f)) { continue }
        $n = [IO.Path]::GetFileName($f)
        New-Hide ('process|' + $f) 'bad' ($n + ' runs now and is not the real one') ('A program with the name of a Windows file runs from another folder: {0}' -f $f) `
            'Malware takes the name of a Windows file so that nobody wonders about it in Task Manager. The real one is only in the Windows folder.' $f $f
    }
}

function Find-HideEvents {
    foreach ($e in @(Read-HideEvents)) {
        # An example that old Windows versions brought along
        if ($e.Name -eq 'BVTConsumer' -and $e.Text -match 'KernCap\.vbs') { continue }
        $level = 'maybe'; $file = ''
        if ($e.Class -like 'Command*') {
            $run = if ($e.Text) { $e.Text } else { '"' + $e.Run + '"' }
            $c = Split-HideCommand $run; $h = Get-HideVerdict $run
            if ($h) { $file = $h.File; if ($h.Level -eq 'bad') { $level = 'bad' } }
            elseif ($c.Base -notmatch $script:HideTools -and (Test-HideIn $c.Exe (@($script:HideAt.Win) + $script:HideAt.Programs))) { continue }
        } else { $run = $e.Run + ' ' + $e.Text; if ((Test-HideOrder 'powershell' ('-w 1 ' + $e.Text)) -eq 'bad') { $level = 'bad' } }
        New-Hide ('event|{0}|{1}|{2}' -f $e.Class, $e.Name, $run) $level 'A hidden order waits inside Windows' ('Windows runs this by itself when something happens, under the name "{0}": {1}' -f $e.Name, (Get-HideShort $run)) `
            'This place is hard to find, so malware uses it to come back. A few tools of PC makers and companies use it too.' ('WMI, root\subscription, ' + $e.Class + ', ' + $e.Name) $file 'Remove' `
            'RigCare deletes this order and what it waits for. This cannot be undone.' ([pscustomobject]@{ Kind = 'event'; Class = $e.Class; Name = $e.Name; Run = $run })
    }
}

function Find-HideDebugger {
    $nt = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $door = 'sethc', 'utilman', 'osk', 'magnify', 'narrator', 'displayswitch', 'atbroker'
    $guard = 'MsMpEng|MpCmdRun|NisSrv|SecurityHealth\w*|smartscreen|mbam\w*|avast\w*|avg\w*|avp\w*|bdagent|vsserv|egui|ekrn|mcshield|norton\w*|ns|hitmanpro\w*|autoruns\w*|taskmgr'
    foreach ($s in @(Read-HideSubs "$nt\Image File Execution Options")) {
        $n = $s -replace '\.exe$', ''; $isDoor = $door -contains $n
        if (-not $isDoor -and $n -notmatch ('^({0})$' -f $guard)) { continue }
        $k = "$nt\Image File Execution Options\$s"; $v = Read-HideValue $k 'Debugger'
        if (-not $v -or -not [string]$v.Value) { continue }
        $c = Split-HideCommand ([string]$v.Value)
        # Process Explorer and programs like it put themselves in the place of Task Manager
        if ($n -eq 'taskmgr' -and ($c.Base -match '^(procexp|processhacker|systeminformer|taskexplorer)' -or ((Test-HideIn $c.Exe $script:HideAt.Programs) -and (Test-HideFile $c.Exe) -and (Test-HideSigned $c.Exe)))) { continue }
        $file = if ((Test-HideIn $c.Exe @($script:HideAt.Win)) -or -not (Test-HideFile $c.Exe)) { '' } else { $c.Exe }
        New-Hide ('debugger|{0}|{1}' -f $s, $v.Value) 'bad' $(if ($isDoor) { 'The sign-in screen has a back door' } else { $s + ' cannot start' }) ('When Windows wants to start {0}, this starts instead: {1}' -f $s, (Get-HideShort $v.Value)) `
            $(if ($isDoor) { 'This tool can be opened on the sign-in screen, so somebody at this PC or far away gets in without your password.' } else { 'Malware does this so that the program that could find it does not open. Some tools that remove Defender do it too.' }) `
            ((Get-HidePlace $k) + ', Debugger') $file 'Remove' ('RigCare deletes this setting, so {0} starts normally again. You can undo it.' -f $s) (New-HideReg (New-HideSet $k 'Debugger' $v.Value $true))
    }
    foreach ($s in @(Read-HideSubs "$nt\SilentProcessExit")) {
        $k = "$nt\SilentProcessExit\$s"; $v = Read-HideValue $k 'MonitorProcess'
        if (-not $v -or -not [string]$v.Value) { continue }
        $c = Split-HideCommand ([string]$v.Value)
        if (Test-HideIn $c.Exe (@($script:HideAt.Win) + $script:HideAt.Programs)) { continue }
        New-Hide ('exit|{0}|{1}' -f $s, $v.Value) 'maybe' ('A program starts each time {0} closes' -f $s) ('When {0} closes, Windows starts: {1}' -f $s, (Get-HideShort $v.Value)) 'Malware uses this rare setting to come back. Programmers use it to look for errors.' `
            ((Get-HidePlace $k) + ', MonitorProcess') $(if (Test-HideFile $c.Exe) { $c.Exe } else { '' }) 'Remove' 'RigCare deletes this setting. You can undo it.' (New-HideReg (New-HideSet $k 'MonitorProcess' $v.Value $true))
    }
}

function Find-HideSignIn {
    $nt = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion'; $sys = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'; $u = $script:U.Reg; $win = $script:HideAt.Win
    foreach ($x in @(@("HKLM:\$nt\Winlogon", 'Shell', 'explorer.exe'), @("HKLM:\$nt\Winlogon", 'Userinit', "$win\system32\userinit.exe,"), @("$u\$nt\Winlogon", 'Shell', ''), @("$u\$nt\Winlogon", 'Userinit', ''), @("HKLM:\$sys", 'Shell', ''), @("$u\$sys", 'Shell', ''))) {
        $v = Read-HideValue $x[0] $x[1]
        if (-not $v -or -not ([string]$v.Value).Trim(' ', ',')) { continue }
        $good = if ($x[1] -eq 'Shell') { @('explorer.exe', 'explorer', "$win\explorer.exe") } else { @('userinit.exe', 'userinit', "$win\system32\userinit.exe", "$win\system32\userinit") }
        $more = @((Expand-HideText ([string]$v.Value)) -split ',' | ForEach-Object { $_.Trim().Trim('"') } | Where-Object { $_ -and $good -notcontains $_ })
        if (-not $more.Count) { continue }
        # Some people start a game launcher or another desktop instead: those are in Program Files and signed
        $exe = @($more | ForEach-Object { (Split-HideCommand $_).Exe })
        $known = @($exe | Where-Object { -not ((Test-HideIn $_ $script:HideAt.Programs) -and (Test-HideFile $_) -and (Test-HideSigned $_)) }).Count -eq 0
        $file = @($exe | Where-Object { -not (Test-HideIn $_ @($win)) -and (Test-HideFile $_) })[0]
        $set = if ($x[2]) { New-HideSet $x[0] $x[1] $v.Value $false $x[2] $v.Type } else { New-HideSet $x[0] $x[1] $v.Value $true }
        New-Hide ('signin|{0}|{1}|{2}' -f (Get-HidePlace $x[0]), $x[1], $v.Value) $(if ($known) { 'maybe' } else { 'bad' }) 'Something else starts when you sign in' ('Windows should only open the desktop here, but it starts: {0}' -f (Get-HideShort $v.Value)) `
            'Malware adds itself here because it then starts before everything else, also in safe mode. Only a few people set up another program here on purpose.' ((Get-HidePlace $x[0]) + ', ' + $x[1]) ([string]$file) 'Remove' `
            'RigCare puts back what Windows normally has here. You can undo it.' (New-HideReg $set)
    }
    foreach ($k in "HKLM:\$nt\Windows", 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows NT\CurrentVersion\Windows') {
        $on = Read-HideValue $k 'LoadAppInit_DLLs'; $v = Read-HideValue $k 'AppInit_DLLs'
        if (-not $on -or [string]$on.Value -ne '1' -or -not ([string]$v.Value).Trim()) { continue }
        # Old graphics drivers do this with signed files
        $dll = @(([string]$v.Value).Trim() -split $(if ($v.Value -match '["~]|\\Program') { '[,;]' } else { '[\s,;]+' }) | ForEach-Object { Get-HideFull (Expand-HideText $_) } | Where-Object { (Test-HideFile $_) -and -not (Test-HideSigned $_) })
        if (-not $dll.Count) { continue }
        New-Hide ('appinit|{0}|{1}' -f (Get-HidePlace $k), $v.Value) 'maybe' 'A file is loaded into every program' ('Windows loads this into every program with a window: {0}' -f (Get-HideShort $v.Value)) 'Malware uses this old setting to read along everywhere. A few old drivers and tools use it too.' `
            ((Get-HidePlace $k) + ', AppInit_DLLs') $dll[0] 'Switch off' 'RigCare switches this old setting off. The list stays, and you can undo it.' (New-HideReg (New-HideSet $k 'LoadAppInit_DLLs' $on.Value $false 0 'DWord'))
    }
    $k = "HKLM:\$nt\Winlogon\SpecialAccounts\UserList"
    $names = @(Read-HideKey $k | Where-Object { [string]$_.Value -eq '0' } | ForEach-Object { $_.Name })
    if ($names.Count) {
        foreach ($n in @(Read-HideAdmins $names)) {
            New-Hide ('account|' + $n) 'maybe' ('A hidden admin account: ' + $n) ('The account "{0}" can change everything on this PC, but the sign-in screen does not show it.' -f $n) `
                'Malware and callers with bad plans make such an account to come back later. Some programs and companies make one too.' ((Get-HidePlace $k) + ', ' + $n)
        }
    }
}

# What Windows does when a program is opened
function Find-HideOpen {
    $u = $script:U.Reg + '\Software\Classes'; $good = '"%1" %*'
    $does = 'Then another program always runs first, whatever you open. Malware does this so that it cannot be avoided.'
    foreach ($c in 'exefile', 'comfile', 'batfile', 'cmdfile') {
        foreach ($r in 'HKLM:\SOFTWARE\Classes', $u) {
            $k = "$r\$c\shell\open\command"; $v = Read-HideValue $k '(default)'
            if (-not $v -or (([string]$v.Value).Trim() -replace '\s+', ' ') -in '', $good, '%1 %*') { continue }
            if ($c -in 'batfile', 'cmdfile') { $s = Split-HideCommand ([string]$v.Value); if ($s.Base -in 'cmd', 'wt' -and $s.Line -match '%1' -and -not (Test-HideOrder 'cmd' $s.Line)) { continue } }
            $f = (Split-HideCommand ([string]$v.Value)).Exe
            New-Hide ('open|{0}|{1}' -f (Get-HidePlace $k), $v.Value) 'bad' 'Another program runs first when you open something' ('Every time you open a .{0} file, Windows starts: {1}' -f $c.Substring(0, 3), (Get-HideShort $v.Value)) $does (Get-HidePlace $k) `
                $(if ((Test-HideFile $f) -and -not (Test-HideIn $f @($script:HideAt.Win))) { $f } else { '' }) 'Remove' 'RigCare puts back what Windows normally has here. You can undo it.' (New-HideReg (New-HideSet $k '(default)' $v.Value $false $good 'String'))
        }
    }
    foreach ($r in 'HKLM:\SOFTWARE\Classes', $u) {
        $v = Read-HideValue "$r\.exe" '(default)'
        if ($v -and [string]$v.Value -and $v.Value -ne 'exefile') {
            New-Hide ('open|{0}|{1}' -f (Get-HidePlace "$r\.exe"), $v.Value) 'bad' 'Windows opens programs in a wrong way' ('Files that end in .exe do not belong to Windows here, but to "{0}".' -f (Get-HideShort $v.Value)) $does (Get-HidePlace "$r\.exe") '' 'Remove' `
                'RigCare puts back what Windows normally has here. You can undo it.' (New-HideReg (New-HideSet "$r\.exe" '(default)' $v.Value $false 'exefile' 'String'))
        }
    }
    # Two parts of Windows that start with admin rights: normally the user has no settings of his own for them
    foreach ($c in 'ms-settings', 'mscfile') {
        $k = "$u\$c\shell\open\command"; $v = Read-HideValue $k '(default)'
        if (-not $v -or -not [string]$v.Value) { continue }
        $sets = @(New-HideSet $k '(default)' $v.Value $true); $e = Read-HideValue $k 'DelegateExecute'
        if ($e) { $sets += New-HideSet $k 'DelegateExecute' $e.Value $true }
        $f = (Split-HideCommand ([string]$v.Value)).Exe
        New-Hide ('open|{0}|{1}' -f (Get-HidePlace $k), $v.Value) 'bad' 'A trick to get admin rights without asking' ('A part of Windows that runs as admin starts this instead: {0}' -f (Get-HideShort $v.Value)) 'Malware does this to get full power over the PC without the question from Windows. Normal programs do not do it.' `
            (Get-HidePlace $k) $(if ((Test-HideFile $f) -and -not (Test-HideIn $f @($script:HideAt.Win))) { $f } else { '' }) 'Remove' 'RigCare deletes this setting, so Windows uses its own again. You can undo it.' (New-HideReg $sets)
    }
}

function Find-HidePolicies {
    $level = $null
    foreach ($b in @(@('Chrome', 'Google\Chrome'), @('Edge', 'Microsoft\Edge'), @('Brave', 'BraveSoftware\Brave'))) {
        foreach ($r in 'HKLM:\SOFTWARE\Policies', ($script:U.Reg + '\Software\Policies')) {
            $k = $r + '\' + $b[1]
            foreach ($v in @(Read-HideKey "$k\ExtensionInstallForcelist")) {
                if (-not [string]$v.Value) { continue }
                if (-not $level) { $level = if (Test-HideCompany) { 'info' } else { 'maybe' } }
                $id = ([string]$v.Value -split ';')[0]
                New-Hide ('extension|{0}|{1}' -f (Get-HidePlace $k), $v.Value) $level ('{0} is forced to use an extension' -f $b[0]) ('A rule installs the extension {0} in {1}, and you cannot remove it there.' -f $id, $b[0]) `
                    'Bad extensions do this to stay, and can read every page you open. Some antivirus programs, companies and schools do it too.' ((Get-HidePlace "$k\ExtensionInstallForcelist") + ', ' + $v.Name) '' 'Remove' `
                    ('RigCare deletes this rule. {0} takes the extension away after it is opened again. You can undo it.' -f $b[0]) (New-HideReg (New-HideSet "$k\ExtensionInstallForcelist" $v.Name $v.Value $true))
            }
            $page = @(foreach ($n in 'HomepageLocation', 'NewTabPageLocation', 'DefaultSearchProviderSearchURL') { $v = Read-HideValue $k $n; if ($v -and [string]$v.Value -match '^\s*(https?:|www\.)') { [pscustomobject]@{ Key = $k; Name = $n; Value = $v.Value } } }) +
                    @(Read-HideKey "$k\RestoreOnStartupURLs" | Where-Object { [string]$_.Value -match '^\s*(https?:|www\.)' } | ForEach-Object { [pscustomobject]@{ Key = "$k\RestoreOnStartupURLs"; Name = $_.Name; Value = $_.Value } })
            if (-not $page.Count) { continue }
            $urls = @($page | ForEach-Object { [string]$_.Value } | Select-Object -Unique) -join ', '
            New-Hide ('page|{0}|{1}' -f (Get-HidePlace $k), $urls) 'info' ('A rule sets the start page or search of {0}' -f $b[0]) ('{0} has to use {1}, and you cannot change it there.' -f $b[0], (Get-HideShort $urls)) `
                'Adware does this to earn money with your searches. Companies and schools do it too.' (Get-HidePlace $k) '' 'Remove' ('RigCare deletes this rule, so you can choose again in {0}. You can undo it.' -f $b[0]) `
                (New-HideReg @($page | ForEach-Object { New-HideSet $_.Key $_.Name $_.Value $true }))
        }
    }
}

# Only shortcuts with the name of the browser itself: one that is called like a website is meant to open it
function Find-HideShortcuts {
    $u = $script:U; $menu = 'Microsoft\Windows\Start Menu'; $quick = Join-Path $u.Roaming 'Microsoft\Internet Explorer\Quick Launch'
    $all = @(Read-HideFolder $u.Desktop '*.lnk') + @(Read-HideFolder (Join-Path $script:HideAt.Public 'Desktop') '*.lnk') + @(Read-HideFolder $quick '*.lnk') + @(Read-HideFolder "$quick\User Pinned\TaskBar" '*.lnk') +
           @(Read-HideFolder (Join-Path $u.Roaming $menu) '*.lnk' 'all') + @(Read-HideFolder (Join-Path $env:ProgramData $menu) '*.lnk' 'all')
    foreach ($f in $all) {
        if ([IO.Path]::GetFileNameWithoutExtension($f) -notmatch '^(.+ - )?(google chrome|chrome|chromium|microsoft edge|edge|brave|brave browser|mozilla firefox|firefox|opera|opera gx|opera browser|opera gx browser|vivaldi|internet explorer)( \(\d+\))?$') { continue }
        $l = Read-HideLink $f
        if ($l.Target -notmatch '\\(chrome|msedge|brave|firefox|opera|launcher|vivaldi|iexplore)\.exe$' -or $l.Line -match '(?i)--app(-id)?=') { continue }
        $parts = @([regex]::Matches($l.Line, '(?:[^\s"]|"[^"]*")+') | ForEach-Object { $_.Value })
        $site = @($parts | Where-Object { $_.Trim('"') -match '^(https?://|www\.)\S+$|^[a-z0-9][a-z0-9-]*(\.[a-z0-9-]+)*\.[a-z]{2,}(/\S*)?$' })
        if (-not $site.Count) { continue }
        $n = [IO.Path]::GetFileName($f); $line = @($parts | Where-Object { $site -notcontains $_ }) -join ' '
        New-Hide ('shortcut|{0}|{1}' -f $f, $l.Line) 'maybe' 'A browser shortcut opens a website by itself' ('The shortcut "{0}" always opens {1}.' -f ($n -replace '\.lnk$', ''), (Get-HideShort ($site -join ' '))) `
            'Adware adds its page to the shortcut, so it comes back however often you change your start page. Some people add a page there by hand.' $f '' 'Remove' 'RigCare takes only this website out of the shortcut. You can undo it.' `
            ([pscustomobject]@{ Kind = 'link'; Path = $f; Old = $l.Line; New = $line })
    }
}

# Names that make a program look like a picture, a document or a video
function Find-HideDoubles {
    $turn = [string][char]0x202E; $n = 0
    $a = '\.(pdf|docx?|xlsx?|pptx?|rtf|txt|jpe?g|png|gif|bmp|webp|mp4|mkv|avi|mov|wmv|mp3|wav)[\s_]*\.'
    foreach ($d in @($script:HideAt.Downloads, $script:U.Desktop, $script:HideAt.Documents | Select-Object -Unique)) {
        foreach ($f in @(Read-HideFolder $d '*' 'one')) {
            $name = $f.Substring($f.LastIndexOf('\') + 1); $flip = $name.Contains($turn)
            if (-not $flip -and $name -notmatch $a) { continue }
            if ($name -notmatch '\.(exe|scr|com|pif|bat|cmd|js|jse|vbs|vbe|wsf|hta|cpl|msi|lnk)$') { continue }
            if (-not $flip -and $name -notmatch ($a + '(exe|scr|com|pif|bat|cmd|js|jse|vbs|vbe|wsf|hta|cpl|msi|lnk)$')) { continue }
            # Code of websites has names like viewer.pdf.js, and Windows itself makes report.pdf.lnk
            if ($name -match '\.js$' -and -not $flip -and [IO.Path]::GetDirectoryName($f) -ne $d.TrimEnd('\')) { continue }
            if ($name -like '*.lnk') { $c = Split-HideCommand ('"' + (Read-HideLink $f).Target + '"'); if ($c.Base -notmatch $script:HideTools) { continue } }
            elseif (-not $flip -and (Test-HideSigned $f)) { continue }
            $show = $name.Replace($turn, ''); $end = $name.Substring($name.LastIndexOf('.'))
            # These small text files can also be somebody's own work
            $level = if (-not $flip -and $end -in '.bat', '.cmd', '.js') { 'maybe' } else { 'bad' }
            New-Hide ('name|' + $f) $level ('A program that looks like a normal file: ' + (Get-HideShort $show 60)) ('The name of this file makes it look like a picture, document or video, but it ends in {0}, so opening it runs a program.' -f $end) `
                'This is a trick to make people open malware. Do not open it.' $f $f
            if ((++$n) -ge 40) { return }
        }
    }
}

# Looks everywhere and gives back what it found. Changes nothing. A check that fails does not stop the others.
function Get-HidingPlaces([scriptblock]$Tell) {
    $checks = @(@('Looking at the virus protection', 'Find-HideDefender'), @('Looking at the firewall', 'Find-HideWall'), @('Looking for websites that are sent elsewhere', 'Find-HideHosts'), @('Looking at the way to the internet', 'Find-HideProxy'),
                @('Looking at what starts with Windows', 'Find-HideStart'), @('Looking at the scheduled tasks', 'Find-HideTasks'), @('Looking at services and drivers', 'Find-HideServices'), @('Looking at what runs now', 'Find-HideProcesses'),
                @('Looking for hidden orders', 'Find-HideEvents'), @('Looking for blocked programs', 'Find-HideDebugger'), @('Looking at the sign-in', 'Find-HideSignIn'), @('Looking at how programs are opened', 'Find-HideOpen'),
                @('Looking at the rules of your browsers', 'Find-HidePolicies'), @('Looking at the browser shortcuts', 'Find-HideShortcuts'), @('Looking for misleading file names', 'Find-HideDoubles'))
    $seen = New-Object System.Collections.Generic.HashSet[string]
    Start-Hide
    try {
        foreach ($c in $checks) {
            if (Test-JobStop) { break }
            if ($Tell) { try { $null = & $Tell $c[0] } catch {} }
            # One after the other, so what was found stays when the rest of a check fails
            try { & $c[1] | ForEach-Object { if ($_ -and $_.Key -and $seen.Add($_.Key)) { $_ } } }
            catch { if ($script:Sum) { $script:Sum.Failed += ($c[0] -replace '^Looking (at|for) ', '') } }
        }
    } finally { Stop-Hide }
}

function Stop-Hide { if ($script:HideShell) { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($script:HideShell); $script:HideShell = $null } }

# ------------------------------------------------------- one change and back --

# Only these places in the registry are changed or put back, whatever a saved list says
function Test-HideRegPlace([string]$Path) {
    $root = @('HKLM:', $script:U.Reg | Where-Object { $Path.StartsWith($_ + '\', 'OrdinalIgnoreCase') })[0]
    if (-not $root) { return $false }
    return ($Path.Substring($root.Length + 1) -match ('^SOFTWARE\\((WOW6432Node\\)?Microsoft\\(Windows\\CurrentVersion\\(Run|RunOnce|Internet Settings|Policies\\(System|Explorer\\Run))|Windows NT\\CurrentVersion\\(Windows|Winlogon|(Image File Execution Options|SilentProcessExit)\\[^\\]+))' +
        '|Policies\\(Microsoft\\Windows Defender(\\Real-Time Protection)?|(Google\\Chrome|Microsoft\\Edge|BraveSoftware\\Brave)(\\(ExtensionInstallForcelist|RestoreOnStartupURLs))?)|Classes\\(\.exe|(exefile|comfile|batfile|cmdfile|ms-settings|mscfile)\\shell\\open\\command))$'))
}

# Makes the changes one after the other and reads each one back. If one does not work, the ones
# before it are put back. Gives back what is needed to undo all of them.
function Set-HideReg($Sets) {
    $back = @()
    $one = {
        param($s)
        if ($s.Gone) { Remove-HideValue $s.Path $s.Name } else { Write-HideValue $s.Path $s.Name $s.Value $s.Type }
        $v = Read-HideValue $s.Path $s.Name
        if ($(if ($s.Gone) { $null -ne $v } else { -not $v -or [string]$v.Value -cne [string]$s.Value })) { throw 'Windows did not keep the change. Something on this PC may put it back.' }
    }
    try {
        foreach ($s in @($Sets)) {
            if (-not (Test-HideRegPlace $s.Path)) { throw 'This is not a place that RigCare changes.' }
            $v = Read-HideValue $s.Path $s.Name
            if (-not $v -and $s.Gone) { continue }
            if ([string]$v.Value -cne [string]$s.Old) { throw 'It changed since it was found. Scan again.' }
            $now = if ($s.Gone) { '' } else { [string]$s.Value }
            $back = @($(if ($v) { New-HideSet $s.Path $s.Name $now $false $v.Value $v.Type } else { New-HideSet $s.Path $s.Name $now $true })) + $back
            & $one $s
        }
    } catch { $e = $_; foreach ($b in $back) { try { & $one $b } catch {} }; throw $e }
    return $back
}

# Puts a # before these lines of the hosts file, or takes it away again
function Set-HideHosts([string[]]$Lines, [bool]$Mark) {
    $want = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($l in $Lines) { [void]$want.Add($(if ($Mark) { $l } else { '# ' + $l })) }
    $n = 0
    $text = Read-HideHosts; $first = ''
    if ($text.StartsWith($script:HideBom, 'Ordinal')) { $first = $script:HideBom; $text = $text.Substring(3) }
    $parts = [regex]::Split($text, '(\r\n|\n|\r)')
    for ($i = 0; $i -lt $parts.Length; $i += 2) { if ($want.Contains($parts[$i])) { $parts[$i] = if ($Mark) { '# ' + $parts[$i] } else { $parts[$i].Substring(2) }; $n++ } }
    if (-not $n) { throw 'The lines are not there any more. Scan again.' }
    $text = $first + [string]::Concat($parts)
    Write-HideHosts $text
    if ((Read-HideHosts) -cne $text) { throw 'Windows did not keep the change. Something on this PC may put it back.' }
}

function Get-HideWhy($Record) {
    $e = $Record.Exception
    while ($e.InnerException) { $e = $e.InnerException }
    if ($e -is [UnauthorizedAccessException] -or $e -is [Security.SecurityException] -or ([string]$e.HResult) -in '-2147024891', '-2147217405') { return 'Windows did not allow it.' }
    if ($Record.FullyQualifiedErrorId -eq $Record.Exception.Message) { return $Record.Exception.Message }    # one of the sentences from here
    return ('Windows could not do it: ' + ([string]$e.Message).Trim())
}

# Does exactly the one change of a finding, looks if it worked, and says how to put it back
function Repair-HidingPlace($Fix) {
    Start-Hide
    try {
        $undo = $null
        switch ([string]$Fix.Kind) {
            'reg' {
                $b = @(Set-HideReg $Fix.Sets)
                if ($b.Count) { $undo = New-HideReg $b; $undo | Add-Member NoteProperty Sid ([string]$script:U.Sid) }
            }
            'exclusion' {
                Remove-HideExclusion $Fix.What $Fix.Value
                if (@(Read-HideExclusions | Where-Object { $_.Kind -eq $Fix.What -and $_.Value -eq $Fix.Value }).Count) { throw 'A rule on this PC keeps it, so Windows did not take it away.' }
            }
            'hosts' { Set-HideHosts @($Fix.Lines) $true; $undo = [pscustomobject]@{ Kind = 'hosts'; Lines = @($Fix.Lines) } }
            'file' {
                $from = [string]$Fix.From
                if ($script:HideAt.Startup -notcontains [IO.Path]::GetDirectoryName($from)) { throw 'This is not a place that RigCare changes.' }
                if (-not (Test-HideFile $from)) { throw 'It is not there any more.' }
                if (-not (Test-PlainPath $from)) { throw 'The folder is a link to another place, so RigCare leaves it alone.' }
                $to = Join-Path (Get-SafeFolder 'startup') ([guid]::NewGuid().ToString('N').Substring(0, 8) + ' ' + [IO.Path]::GetFileName($from))
                Move-HideFile $from $to
                if ((Test-HideFile $from) -or -not (Test-HideFile $to)) { throw 'Windows did not move it.' }
                $undo = [pscustomobject]@{ Kind = 'file'; From = $to; To = $from }
            }
            'task' {
                if (Test-HideTaskOn $Fix.Path $Fix.Name) {
                    Set-HideTask $Fix.Path $Fix.Name $false
                    if (Test-HideTaskOn $Fix.Path $Fix.Name) { throw 'Windows did not switch the task off.' }
                    $undo = [pscustomobject]@{ Kind = 'task'; Path = [string]$Fix.Path; Name = [string]$Fix.Name }
                }
            }
            'service' {
                $s = Read-HideService $Fix.Name
                if (-not $s) { throw 'The service is not there any more.' }
                Set-HideService $Fix.Name 'Disabled' $false
                if ([string](Read-HideService $Fix.Name).Start -ne 'Disabled') { throw 'Windows did not switch the service off.' }
                $undo = [pscustomobject]@{ Kind = 'service'; Name = [string]$Fix.Name; Start = [string]$s.Start; On = [bool]$s.On }
            }
            'event' {
                Remove-HideEvent $Fix.Class $Fix.Name
                if (@(Read-HideEvents | Where-Object { $_.Class -eq $Fix.Class -and $_.Name -eq $Fix.Name }).Count) { throw 'Windows did not delete it.' }
            }
            'link' {
                if ((Read-HideLink $Fix.Path).Line -cne [string]$Fix.Old) { throw 'It changed since it was found. Scan again.' }
                Write-HideLink $Fix.Path $Fix.New
                if ((Read-HideLink $Fix.Path).Line -cne [string]$Fix.New) { throw 'Windows did not change the shortcut.' }
                $undo = [pscustomobject]@{ Kind = 'link'; Path = [string]$Fix.Path; Old = [string]$Fix.New; New = [string]$Fix.Old }
            }
            default { throw 'RigCare does not know this change.' }
        }
        return [pscustomobject]@{ Ok = $true; Why = ''; Undo = $undo }
    } catch { return [pscustomobject]@{ Ok = $false; Why = (Get-HideWhy $_); Undo = $null } }
    finally { Stop-Hide }
}

function Undo-HidingPlace($Undo) {
    Start-Hide
    try {
        switch ([string]$Undo.Kind) {
            'reg' {
                # A setting of a person goes back to the same person, not to whoever is here now
                foreach ($s in @($Undo.Sets)) {
                    $m = [regex]::Match([string]$s.Path, '^(HKCU:|Registry::HKEY_USERS\\S-1-[\d-]+)(?=\\)')
                    if (-not $m.Success) { continue }
                    if ([string]$Undo.Sid -ne [string]$script:U.Sid) { return $false }
                    $s.Path = $script:U.Reg + ([string]$s.Path).Substring($m.Length)
                }
                [void](Set-HideReg $Undo.Sets)
            }
            'hosts' { Set-HideHosts @($Undo.Lines) $false }
            'file' {
                # Only from the safe folder back into a Startup folder, and never over another file
                if (-not (Test-HideIn ([string]$Undo.From) @((Join-Path $script:SafeRoot 'startup'))) -or $script:HideAt.Startup -notcontains [IO.Path]::GetDirectoryName([string]$Undo.To) -or (Test-HideFile $Undo.To) -or -not (Test-PlainPath ([string]$Undo.To))) { return $false }
                Move-HideFile $Undo.From $Undo.To
                return [bool](Test-HideFile $Undo.To)
            }
            'task' { Set-HideTask $Undo.Path $Undo.Name $true; return [bool](Test-HideTaskOn $Undo.Path $Undo.Name) }
            'service' { Set-HideService $Undo.Name $Undo.Start ([bool]$Undo.On); return ([string](Read-HideService $Undo.Name).Start -eq [string]$Undo.Start) }
            'link' {
                if ((Read-HideLink $Undo.Path).Line -cne [string]$Undo.Old) { return $false }
                Write-HideLink $Undo.Path $Undo.New
                return ((Read-HideLink $Undo.Path).Line -ceq [string]$Undo.New)
            }
            default { return $false }
        }
        return $true
    } catch { return $false }
    finally { Stop-Hide }
}

# ---- a background worker of the window only needs the parts above
if ($global:RigCareJob) { return }

# =============================================================================
#  part 4   the window
# =============================================================================

# The look: black, white and gray, and lists instead of boxes. The page's color is only on the
# icon of the open page, on switches and marks, and on its main button. The text is never
# fully black on white or white on black: that is hard on the eyes.
$script:Themes = @{
    light = @{ Bg = '#FBFBFC'; Side = '#F2F2F4'; Panel = '#FFFFFF'; Raised = '#EDEDF0'; Hover = '#E7E7EB'; Line = '#E3E3E7'; Edge = '#C6C6CD'; Text = '#232327'; Muted = '#5E5E67'
               OnCyan = '#FFFFFF'; Magenta = '#C9237B'; Green = '#1B7A3D'; GreenSoft = '#E6F3EA'; Amber = '#8A5A00'; AmberSoft = '#F8EFDB'; Red = '#B3261E'; RedSoft = '#F9E7E5'; Shade = '#66101014' }
    dark  = @{ Bg = '#18181B'; Side = '#121214'; Panel = '#212125'; Raised = '#2A2A2F'; Hover = '#303036'; Line = '#2D2D32'; Edge = '#4C4C55'; Text = '#E2E2E7'; Muted = '#A5A5AF'
               OnCyan = '#141417'; Magenta = '#FE9AC2'; Green = '#7CCB92'; GreenSoft = '#1D3525'; Amber = '#E5B968'; AmberSoft = '#3A301C'; Red = '#F0A098'; RedSoft = '#40272A'; Shade = '#A6000000' }
}

# The color of each page: Tile (its icon in the sidebar) is the same in both themes, then
# for buttons and links: the color, the color under the mouse, and a soft background
$script:PageColors = @{
    home    = @{ Tile = '#217BF4'; light = @('#0062D5', '#0253B0', '#E3EEFE'); dark = @('#96C0FE', '#B6D3FE', '#1D3559') }
    apps    = @{ Tile = '#9657E8'; light = @('#8444D3', '#7030BC', '#EFE9FE'); dark = @('#C9ACFF', '#D9C6FF', '#3B2C55') }
    tweaks  = @{ Tile = '#D05A00'; light = @('#B04A00', '#963E00', '#FEE8DD'); dark = @('#F6A982', '#FEC1A4', '#4E2B19') }
    clean   = @{ Tile = '#059486'; light = @('#03766A', '#006357', '#DEF2EE'); dark = @('#86CEC2', '#A5DED5', '#193C37') }
    scan    = @{ Tile = '#6A8A00'; light = @('#536C00', '#425700', '#EDF3D6'); dark = @('#BACD7C', '#CDDD9A', '#303919') }
    startup = @{ Tile = '#229944'; light = @('#017A2E', '#036525', '#E1F3E2'); dark = @('#91D09A', '#AEE0B4', '#203D25') }
    bloat   = @{ Tile = '#DE3C37'; light = @('#C62525', '#AE0A14', '#FFE9E6'); dark = @('#FFA196', '#FEBFB7', '#542521') }
    games   = @{ Tile = '#D83486'; light = @('#C01C74', '#A80063', '#FEE7F0'); dark = @('#FE9AC2', '#FFBAD4', '#522337') }
    net     = @{ Tile = '#058EAF'; light = @('#00728D', '#035E75', '#DDF1F8'); dark = @('#81CAE3', '#A2DBF0', '#173B46') }
    repair  = @{ Tile = '#6F6DE8'; light = @('#5B57D2', '#4A44BA', '#E9EBFF'); dark = @('#B1B7FE', '#C7CDFF', '#2F3155') }
    windows = @{ Tile = '#0587CE'; light = @('#026DA8', '#005B8C', '#DEEFFE'); dark = @('#88C5F5', '#A7D7FF', '#1B384E') }
    about   = @{ Tile = '#6B7A90'; light = @('#5B687B', '#4A5669', '#E8ECF2'); dark = @('#B5BECC', '#CAD2DD', '#32363C') }
}

$script:Xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        xmlns:shell="clr-namespace:System.Windows.Shell;assembly=PresentationFramework" xmlns:sys="clr-namespace:System;assembly=mscorlib"
        Title="RigCare" Width="1180" Height="780" MinWidth="940" MinHeight="600" WindowStartupLocation="CenterScreen"
        Background="{DynamicResource cBg}" Foreground="{DynamicResource cText}" FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13"
        UseLayoutRounding="True" SnapsToDevicePixels="True" TextOptions.TextFormattingMode="Ideal">
  <shell:WindowChrome.WindowChrome>
    <shell:WindowChrome CaptionHeight="40" ResizeBorderThickness="6" GlassFrameThickness="0,0,0,1" CornerRadius="0" UseAeroCaptionButtons="False"/>
  </shell:WindowChrome.WindowChrome>
  <Window.Resources>
    <FontFamily x:Key="Icons">Segoe Fluent Icons, Segoe MDL2 Assets</FontFamily>
    <!-- RigCare's own line icons, on a grid of 24 x 24 -->
    <Geometry x:Key="iHome">M4,10.8 L10.9,4.6 A1.7,1.7 0 0 1 13.1,4.6 L20,10.8 M6,9.4 V18.2 A2,2 0 0 0 8,20.2 H16 A2,2 0 0 0 18,18.2 V9.4 M12,20 V15.6</Geometry>
    <Geometry x:Key="iApps">M5.8,4 H8.6 A1.8,1.8 0 0 1 10.4,5.8 V8.6 A1.8,1.8 0 0 1 8.6,10.4 H5.8 A1.8,1.8 0 0 1 4,8.6 V5.8 A1.8,1.8 0 0 1 5.8,4 Z M5.8,13.6 H8.6 A1.8,1.8 0 0 1 10.4,15.4 V18.2 A1.8,1.8 0 0 1 8.6,20.0 H5.8 A1.8,1.8 0 0 1 4,18.2 V15.4 A1.8,1.8 0 0 1 5.8,13.6 Z M15.4,13.6 H18.2 A1.8,1.8 0 0 1 20.0,15.4 V18.2 A1.8,1.8 0 0 1 18.2,20.0 H15.4 A1.8,1.8 0 0 1 13.6,18.2 V15.4 A1.8,1.8 0 0 1 15.4,13.6 Z M16.8,4 V10.4 M13.6,7.2 H20</Geometry>
    <Geometry x:Key="iTweaks">M4,8 H7.3 M12.7,8 H20 M7.3,8 A2.7,2.7 0 1 1 12.7,8 A2.7,2.7 0 1 1 7.3,8 Z M4,16 H11.3 M16.7,16 H20 M11.3,16 A2.7,2.7 0 1 1 16.7,16 A2.7,2.7 0 1 1 11.3,16 Z</Geometry>
    <Geometry x:Key="iClean">M19.8,4.2 L13.4,10.6 M9.9,9.2 L14.8,14.1 C14.6,17.2 12,19.7 8.4,20.2 L3.8,15.6 C4.3,12 6.8,9.4 9.9,9.2 Z M6.7,18.3 L9.2,15.6</Geometry>
    <Geometry x:Key="iScan">M12,3.6 L18.9,6.1 V11.5 C18.9,15.9 16.1,18.9 12,20.5 C7.9,18.9 5.1,15.9 5.1,11.5 V6.1 Z M8.9,11.9 L11.1,14.1 L15.2,9.9</Geometry>
    <Geometry x:Key="iStartup">M12,3.6 V11.4 M7.4,6.2 A8.1,8.1 0 1 0 16.6,6.2</Geometry>
    <Geometry x:Key="iBloat">M4.4,7 H19.6 M9.2,7 V5.6 A1.6,1.6 0 0 1 10.8,4 H13.2 A1.6,1.6 0 0 1 14.8,5.6 V7 M6.4,7 L7.1,18.3 A2,2 0 0 0 9.1,20.2 H14.9 A2,2 0 0 0 16.9,18.3 L17.6,7 M10.2,11 V16 M13.8,11 V16</Geometry>
    <Geometry x:Key="iGames">M8,6.8 H16 A5.4,5.4 0 0 1 21.3,11.2 L22,15.2 A2.5,2.5 0 0 1 17.6,17.2 L16,15.2 H8 L6.4,17.2 A2.5,2.5 0 0 1 2,15.2 L2.7,11.2 A5.4,5.4 0 0 1 8,6.8 Z M8.2,9.6 V12.4 M6.8,11 H9.6 M15.4,11.8 H15.5 M17.4,10.2 H17.5</Geometry>
    <Geometry x:Key="iNet">M3.5999999999999996,12 A8.4,8.4 0 1 1 20.4,12 A8.4,8.4 0 1 1 3.5999999999999996,12 Z M3.6,12 H20.4 M12,3.6 C14.4,6 15.5,8.9 15.5,12 C15.5,15.1 14.4,18 12,20.4 C9.6,18 8.5,15.1 8.5,12 C8.5,8.9 9.6,6 12,3.6 Z</Geometry>
    <Geometry x:Key="iRepair">M20,7 L16.9,10.1 L13.9,7.1 L17,4 A5.2,5.2 0 0 0 10.6,10.7 L4.3,17 A1.9,1.9 0 0 0 7,19.7 L13.3,13.4 A5.2,5.2 0 0 0 20,7 Z</Geometry>
    <Geometry x:Key="iWindows">M5.4,4.4 H18.599999999999998 A2,2 0 0 1 20.599999999999998,6.4 V14.200000000000003 A2,2 0 0 1 18.599999999999998,16.200000000000003 H5.4 A2,2 0 0 1 3.4,14.200000000000003 V6.4 A2,2 0 0 1 5.4,4.4 Z M12,16.4 V19.8 M8.6,20 H15.4</Geometry>
    <Geometry x:Key="iAbout">M3.5999999999999996,12 A8.4,8.4 0 1 1 20.4,12 A8.4,8.4 0 1 1 3.5999999999999996,12 Z M12,11.2 V16 M12,8 H12.05</Geometry>
    <Geometry x:Key="iShader">M12,4 L20,8.4 L12,12.8 L4,8.4 Z M4,12.4 L12,16.8 L20,12.4 M4,16.2 L12,20.6 L20,16.2</Geometry>
    <Geometry x:Key="iUpdate">M12,4 V14.8 M7.6,10.6 L12,15 L16.4,10.6 M4.6,19.8 H19.4</Geometry>
    <Geometry x:Key="iHealth">M2.8,12.4 H7.2 L9.8,6 L14,18 L16.4,12.4 H21.2</Geometry>
    <Geometry x:Key="iRestart">M19.8,12.2 A7.8,7.8 0 1 1 17.2,6.4 M17.6,3 V6.8 H13.8</Geometry>
    <Geometry x:Key="iDrive">M5.4,7 H18.6 A2.2,2.2 0 0 1 20.8,9.2 V14.8 A2.2,2.2 0 0 1 18.6,17 H5.4 A2.2,2.2 0 0 1 3.2,14.8 V9.2 A2.2,2.2 0 0 1 5.4,7 Z M6.8,12 H11.4 M16.8,12 H16.85</Geometry>
    <Geometry x:Key="iSun">M8.3,12 A3.7,3.7 0 1 1 15.7,12 A3.7,3.7 0 1 1 8.3,12 Z M12,3.4 V4.8 M12,19.2 V20.6 M3.4,12 H4.8 M19.2,12 H20.6 M5.9,5.9 L6.9,6.9 M17.1,17.1 L18.1,18.1 M18.1,5.9 L17.1,6.9 M6.9,17.1 L5.9,18.1</Geometry>
    <Geometry x:Key="iMoon">M20,14.4 A8.2,8.2 0 1 1 9.6,4 A6.6,6.6 0 0 0 20,14.4 Z</Geometry>
    <Style x:Key="Shape" TargetType="Path"><Setter Property="Width" Value="24"/><Setter Property="Height" Value="24"/><Setter Property="Stroke" Value="{DynamicResource cText}"/><Setter Property="StrokeThickness" Value="1.9"/>
      <Setter Property="StrokeStartLineCap" Value="Round"/><Setter Property="StrokeEndLineCap" Value="Round"/><Setter Property="StrokeLineJoin" Value="Round"/></Style>
    <!-- how many cards fit next to each other: set when the window changes its size -->
    <sys:Int32 x:Key="nCols">2</sys:Int32>
    <sys:Int32 x:Key="nApps">2</sys:Int32>

    <Style x:Key="Focus"><Setter Property="Control.Template"><Setter.Value><ControlTemplate>
      <Rectangle Margin="-3" RadiusX="10" RadiusY="10" Stroke="{DynamicResource cText}" StrokeThickness="2"/></ControlTemplate></Setter.Value></Setter></Style>

    <Style TargetType="TextBlock"><Setter Property="TextWrapping" Value="Wrap"/></Style>
    <Style x:Key="H1" TargetType="TextBlock"><Setter Property="FontSize" Value="25"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="TextWrapping" Value="Wrap"/></Style>
    <Style x:Key="H2" TargetType="TextBlock"><Setter Property="FontSize" Value="16"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="LineHeight" Value="23"/>
      <Setter Property="TextWrapping" Value="Wrap"/></Style>
    <Style x:Key="Muted" TargetType="TextBlock"><Setter Property="Foreground" Value="{DynamicResource cMuted}"/><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="FontSize" Value="13"/><Setter Property="LineHeight" Value="19"/></Style>
    <Style x:Key="Lead" TargetType="TextBlock"><Setter Property="Foreground" Value="{DynamicResource cMuted}"/><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="MaxWidth" Value="640"/>
      <Setter Property="HorizontalAlignment" Value="Left"/><Setter Property="Margin" Value="0,4,0,0"/><Setter Property="LineHeight" Value="21"/></Style>
    <Style x:Key="Icon" TargetType="TextBlock"><Setter Property="FontFamily" Value="{StaticResource Icons}"/><Setter Property="FontSize" Value="16"/><Setter Property="VerticalAlignment" Value="Center"/></Style>

    <Style TargetType="ToolTip"><Setter Property="Background" Value="{DynamicResource cPanel}"/><Setter Property="Foreground" Value="{DynamicResource cText}"/><Setter Property="BorderBrush" Value="{DynamicResource cEdge}"/>
      <Setter Property="MaxWidth" Value="360"/><Setter Property="Padding" Value="10,6"/>
      <Setter Property="ContentTemplate"><Setter.Value><DataTemplate><TextBlock Text="{Binding}" TextWrapping="Wrap"/></DataTemplate></Setter.Value></Setter></Style>

    <!-- buttons -->
    <Style x:Key="BtnBase" TargetType="Button">
      <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Padding" Value="15,8"/>
      <Setter Property="Foreground" Value="{DynamicResource cText}"/><Setter Property="Background" Value="{DynamicResource cPanel}"/><Setter Property="BorderBrush" Value="{DynamicResource cEdge}"/>
      <Setter Property="BorderThickness" Value="1"/><Setter Property="VerticalAlignment" Value="Center"/><Setter Property="FontSize" Value="13"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" CornerRadius="6" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" Padding="{TemplateBinding Padding}">
          <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.75"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.45"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="Button" BasedOn="{StaticResource BtnBase}"><Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cHover}"/></Trigger></Style.Triggers></Style>
    <Style x:Key="PrimaryPlain" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="Background" Value="{DynamicResource cCyan}"/><Setter Property="BorderThickness" Value="0"/><Setter Property="Foreground" Value="{DynamicResource cOnCyan}"/><Setter Property="FontWeight" Value="Medium"/><Setter Property="Padding" Value="17,10"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cCyanHot}"/></Trigger>
        <Trigger Property="IsEnabled" Value="False"><Setter Property="Background" Value="{DynamicResource cEdge}"/><Setter Property="Foreground" Value="{DynamicResource cText}"/></Trigger></Style.Triggers></Style>
    <!-- the button of one line: quiet until the mouse is on it -->
    <Style x:Key="Soft" TargetType="Button" BasedOn="{StaticResource BtnBase}"><Setter Property="Padding" Value="13,7"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="BorderBrush" Value="{DynamicResource cCyan}"/><Setter Property="Foreground" Value="{DynamicResource cCyan}"/></Trigger></Style.Triggers></Style>
    <Style x:Key="Quiet" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="Background" Value="Transparent"/><Setter Property="BorderBrush" Value="Transparent"/><Setter Property="Foreground" Value="{DynamicResource cCyan}"/><Setter Property="Padding" Value="9,7"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cHover}"/></Trigger></Style.Triggers></Style>
    <Style x:Key="Link" TargetType="Button" BasedOn="{StaticResource Quiet}"><Setter Property="Foreground" Value="{DynamicResource cMuted}"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Foreground" Value="{DynamicResource cCyan}"/></Trigger></Style.Triggers></Style>
    <Style x:Key="Danger" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="BorderBrush" Value="{DynamicResource cRed}"/><Setter Property="Foreground" Value="{DynamicResource cRed}"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cHover}"/></Trigger></Style.Triggers></Style>
    <Style x:Key="Cap" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="Width" Value="46"/><Setter Property="Height" Value="32"/><Setter Property="Padding" Value="0"/><Setter Property="Background" Value="Transparent"/><Setter Property="BorderThickness" Value="0"/>
      <Setter Property="FontFamily" Value="{StaticResource Icons}"/><Setter Property="FontSize" Value="10"/><Setter Property="VerticalAlignment" Value="Top"/><Setter Property="Cursor" Value="Arrow"/><Setter Property="IsTabStop" Value="False"/>
      <Setter Property="shell:WindowChrome.IsHitTestVisibleInChrome" Value="True"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cHover}"/></Trigger></Style.Triggers></Style>

    <!-- sidebar: simple line icons (in DataContext). Only the open page shows its color. -->
    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Foreground" Value="{DynamicResource cText}"/><Setter Property="GroupName" Value="nav"/><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="10,1"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" CornerRadius="6" Background="Transparent" Padding="10,8"><DockPanel>
          <Viewbox Width="20" Height="20" Margin="0,0,12,0"><Path x:Name="i" Style="{StaticResource Shape}" Data="{TemplateBinding DataContext}"/></Viewbox>
          <ContentPresenter VerticalAlignment="Center"/></DockPanel></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource cRaised}"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource cHover}"/><Setter TargetName="i" Property="Stroke" Value="{Binding Background, RelativeSource={RelativeSource TemplatedParent}}"/><Setter Property="FontWeight" Value="Medium"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>

    <!-- the two halves of the light and dark switch -->
    <Style x:Key="Half" TargetType="RadioButton">
      <Setter Property="GroupName" Value="theme"/><Setter Property="Foreground" Value="{DynamicResource cMuted}"/><Setter Property="FontSize" Value="13"/><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" CornerRadius="5" Background="Transparent" BorderThickness="1" BorderBrush="Transparent" Padding="0,5"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center">
          <Viewbox Width="16" Height="16" Margin="0,0,7,0"><Path Style="{StaticResource Shape}" Stroke="{TemplateBinding Foreground}" Data="{TemplateBinding DataContext}"/></Viewbox><ContentPresenter VerticalAlignment="Center"/></StackPanel></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter Property="Foreground" Value="{DynamicResource cText}"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource cPanel}"/><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource cLine}"/><Setter Property="Foreground" Value="{DynamicResource cText}"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>

    <!-- filter tabs: words, with a line under the one that is open -->
    <Style x:Key="Chip" TargetType="RadioButton">
      <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,20,6"/><Setter Property="Foreground" Value="{DynamicResource cMuted}"/><Setter Property="FontSize" Value="13"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" Background="Transparent" BorderThickness="0,0,0,2" BorderBrush="Transparent" Padding="0,4,0,5"><ContentPresenter/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter Property="Foreground" Value="{DynamicResource cText}"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource cCyan}"/><Setter Property="Foreground" Value="{DynamicResource cText}"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>

    <!-- tick box -->
    <Style TargetType="CheckBox">
      <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="VerticalAlignment" Value="Center"/><Setter Property="Foreground" Value="{DynamicResource cText}"/><Setter Property="BorderBrush" Value="{DynamicResource cMuted}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox"><DockPanel Background="Transparent">
        <Border x:Name="b" Width="22" Height="22" CornerRadius="6" BorderThickness="1.5" BorderBrush="{TemplateBinding BorderBrush}" Background="{DynamicResource cPanel}" VerticalAlignment="Center">
          <TextBlock x:Name="k" Text="&#xE73E;" FontFamily="{StaticResource Icons}" FontSize="13" Foreground="{DynamicResource cOnCyan}" HorizontalAlignment="Center" VerticalAlignment="Center" RenderTransformOrigin="0.5,0.5" Visibility="Hidden"/></Border>
        <ContentPresenter Margin="10,0,0,0" VerticalAlignment="Center"/></DockPanel>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource cCyan}"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource cCyan}"/><Setter TargetName="b" Property="BorderThickness" Value="0"/><Setter TargetName="k" Property="Visibility" Value="Visible"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>

    <!-- on / off switch -->
    <Style x:Key="Switch" TargetType="CheckBox">
      <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="VerticalAlignment" Value="Center"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
        <Border x:Name="b" Width="46" Height="26" CornerRadius="13" BorderThickness="1.5" BorderBrush="{DynamicResource cMuted}" Background="Transparent">
          <Ellipse x:Name="k" Width="14" Height="14" Fill="{DynamicResource cMuted}" HorizontalAlignment="Left" Margin="5,0"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource cText}"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource cCyan}"/><Setter TargetName="b" Property="BorderThickness" Value="0"/>
            <Setter TargetName="k" Property="Fill" Value="{DynamicResource cOnCyan}"/><Setter TargetName="k" Property="HorizontalAlignment" Value="Right"/><Setter TargetName="k" Property="Margin" Value="6,0"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>

    <!-- search box -->
    <Style TargetType="TextBox">
      <Setter Property="Background" Value="{DynamicResource cPanel}"/><Setter Property="Foreground" Value="{DynamicResource cText}"/><Setter Property="CaretBrush" Value="{DynamicResource cText}"/><Setter Property="FontSize" Value="13"/>
      <Setter Property="BorderBrush" Value="{DynamicResource cEdge}"/><Setter Property="Padding" Value="34,0,10,0"/><Setter Property="Height" Value="36"/><Setter Property="VerticalContentAlignment" Value="Center"/><Setter Property="SelectionBrush" Value="{DynamicResource cCyan}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox">
        <Border x:Name="b" CornerRadius="6" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1"><Grid>
          <TextBlock Style="{StaticResource Icon}" Text="&#xE721;" FontSize="15" Foreground="{DynamicResource cMuted}" Margin="12,1,0,0" HorizontalAlignment="Left" IsHitTestVisible="False"/>
          <TextBlock Text="{TemplateBinding Uid}" Foreground="{DynamicResource cMuted}" Margin="37,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False" x:Name="h" Visibility="Collapsed" TextWrapping="NoWrap"/>
          <ScrollViewer x:Name="PART_ContentHost" VerticalAlignment="{TemplateBinding VerticalContentAlignment}"/></Grid></Border>
        <ControlTemplate.Triggers><Trigger Property="Text" Value=""><Setter TargetName="h" Property="Visibility" Value="Visible"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource cCyan}"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter></Style>

    <Style TargetType="ProgressBar"><Setter Property="Height" Value="5"/><Setter Property="Foreground" Value="{DynamicResource cCyan}"/><Setter Property="Background" Value="{DynamicResource cRaised}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ProgressBar"><Border CornerRadius="2.5" Background="{TemplateBinding Background}" ClipToBounds="True"><Grid x:Name="PART_Track">
        <Border x:Name="PART_Indicator" CornerRadius="2.5" HorizontalAlignment="Left" Background="{TemplateBinding Foreground}"/></Grid></Border></ControlTemplate></Setter.Value></Setter></Style>

    <!-- slim scroll bar -->
    <Style x:Key="Thumb" TargetType="Thumb"><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Thumb"><Grid Background="Transparent"><Border x:Name="t" CornerRadius="2" Margin="4,0" Background="{DynamicResource cEdge}"/></Grid>
      <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="t" Property="Background" Value="{DynamicResource cMuted}"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
    <Style x:Key="PageBtn" TargetType="RepeatButton"><Setter Property="Focusable" Value="False"/><Setter Property="IsTabStop" Value="False"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RepeatButton"><Border Background="Transparent"/></ControlTemplate></Setter.Value></Setter></Style>
    <Style TargetType="ScrollBar"><Setter Property="Width" Value="12"/><Setter Property="Background" Value="Transparent"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar">
      <Grid Background="Transparent"><Track x:Name="PART_Track" IsDirectionReversed="True">
        <Track.DecreaseRepeatButton><RepeatButton Style="{StaticResource PageBtn}" Command="ScrollBar.PageUpCommand"/></Track.DecreaseRepeatButton>
        <Track.IncreaseRepeatButton><RepeatButton Style="{StaticResource PageBtn}" Command="ScrollBar.PageDownCommand"/></Track.IncreaseRepeatButton>
        <Track.Thumb><Thumb Style="{StaticResource Thumb}"/></Track.Thumb></Track></Grid></ControlTemplate></Setter.Value></Setter></Style>

    <Style x:Key="Page" TargetType="ScrollViewer"><Setter Property="VerticalScrollBarVisibility" Value="Auto"/><Setter Property="HorizontalScrollBarVisibility" Value="Disabled"/><Setter Property="Focusable" Value="False"/><Setter Property="PanningMode" Value="VerticalOnly"/></Style>
    <!-- a long list that scrolls by itself: only the lines on the screen (and a few more) are drawn -->
    <Style x:Key="Long" TargetType="ItemsControl"><Setter Property="Focusable" Value="False"/><Setter Property="Tag" Value="long"/>
      <Setter Property="VirtualizingPanel.IsVirtualizing" Value="True"/><Setter Property="VirtualizingPanel.VirtualizationMode" Value="Recycling"/><Setter Property="VirtualizingPanel.ScrollUnit" Value="Pixel"/>
      <Setter Property="ItemsPanel"><Setter.Value><ItemsPanelTemplate><VirtualizingStackPanel/></ItemsPanelTemplate></Setter.Value></Setter>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ItemsControl"><ScrollViewer x:Name="Scroll" Style="{StaticResource Page}" CanContentScroll="True"><ItemsPresenter/></ScrollViewer></ControlTemplate></Setter.Value></Setter></Style>
    <!-- a box: only for what lies over the page -->
    <Style x:Key="Panel" TargetType="Border"><Setter Property="Background" Value="{DynamicResource cPanel}"/><Setter Property="CornerRadius" Value="10"/><Setter Property="BorderThickness" Value="1"/><Setter Property="BorderBrush" Value="{DynamicResource cLine}"/></Style>
    <!-- a list lies on the page itself: a line above it, and thin lines between its rows -->
    <Style x:Key="List" TargetType="Border"><Setter Property="BorderThickness" Value="0,1,0,0"/><Setter Property="BorderBrush" Value="{DynamicResource cLine}"/></Style>
    <Style x:Key="Row" TargetType="Border"><Setter Property="Padding" Value="2,12"/><Setter Property="BorderBrush" Value="{DynamicResource cLine}"/><Setter Property="BorderThickness" Value="0,0,0,1"/><Setter Property="Background" Value="Transparent"/>
      <Style.Triggers><DataTrigger Binding="{Binding [Last]}" Value="True"><Setter Property="BorderThickness" Value="0"/></DataTrigger></Style.Triggers></Style>

    <!-- the small word next to a name: Installed, Recommended, In use -->
    <Style x:Key="Badge" TargetType="TextBlock"><Setter Property="FontSize" Value="13"/><Setter Property="Foreground" Value="{DynamicResource cMuted}"/><Setter Property="TextWrapping" Value="Wrap"/>
      <Style.Triggers><DataTrigger Binding="{Binding [BadgeKind]}" Value="good"><Setter Property="Foreground" Value="{DynamicResource cGreen}"/></DataTrigger>
        <DataTrigger Binding="{Binding [BadgeKind]}" Value="warn"><Setter Property="Foreground" Value="{DynamicResource cAmber}"/></DataTrigger>
        <DataTrigger Binding="{Binding [BadgeKind]}" Value="bad"><Setter Property="Foreground" Value="{DynamicResource cRed}"/></DataTrigger></Style.Triggers></Style>
    <Style x:Key="BadgeBox" TargetType="Border"><Setter Property="VerticalAlignment" Value="Center"/><Setter Property="Padding" Value="0,0,0,3"/>
      <Style.Triggers>
        <DataTrigger Binding="{Binding [Badge]}" Value=""><Setter Property="Visibility" Value="Collapsed"/></DataTrigger></Style.Triggers></Style>

    <!-- the picture of a line: a logo, an icon, or a letter -->
    <DataTemplate x:Key="Pic"><Grid MinWidth="30">
      <TextBlock x:Name="g" Style="{StaticResource Icon}" FontSize="20" Text="{Binding [Glyph]}" HorizontalAlignment="Center" Margin="0,4"/>
      <Border x:Name="l" Width="32" Height="32" CornerRadius="7" Background="{DynamicResource cRaised}"><TextBlock Text="{Binding [Letter]}" FontSize="15" FontWeight="Medium" Foreground="{DynamicResource cMuted}" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
      <Image x:Name="p" Source="{Binding [Icon]}" Width="32" Height="32" RenderOptions.BitmapScalingMode="HighQuality"/></Grid>
      <DataTemplate.Triggers><DataTrigger Binding="{Binding [Glyph]}" Value=""><Setter TargetName="g" Property="Visibility" Value="Collapsed"/></DataTrigger><DataTrigger Binding="{Binding [Letter]}" Value=""><Setter TargetName="l" Property="Visibility" Value="Collapsed"/></DataTrigger>
        <DataTrigger Binding="{Binding [LetterVis]}" Value="Collapsed"><Setter TargetName="l" Property="Visibility" Value="Collapsed"/><Setter TargetName="g" Property="Visibility" Value="Collapsed"/></DataTrigger>
        <DataTrigger Binding="{Binding [Icon]}" Value="{x:Null}"><Setter TargetName="p" Property="Visibility" Value="Collapsed"/></DataTrigger></DataTemplate.Triggers></DataTemplate>

    <!-- mark in front of a check: ok, warn, bad, info -->
    <Style x:Key="MarkBox" TargetType="Border"><Setter Property="Width" Value="22"/><Setter Property="Height" Value="22"/><Setter Property="VerticalAlignment" Value="Top"/></Style>
    <Style x:Key="Mark" TargetType="TextBlock" BasedOn="{StaticResource Icon}"><Setter Property="Text" Value="&#xE946;"/><Setter Property="FontSize" Value="16"/><Setter Property="Foreground" Value="{DynamicResource cMuted}"/><Setter Property="HorizontalAlignment" Value="Center"/>
      <Style.Triggers>
        <DataTrigger Binding="{Binding [Kind]}" Value="ok"><Setter Property="Text" Value="&#xE73E;"/><Setter Property="Foreground" Value="{DynamicResource cGreen}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Kind]}" Value="warn"><Setter Property="Text" Value="&#xE7BA;"/><Setter Property="Foreground" Value="{DynamicResource cAmber}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Kind]}" Value="bad"><Setter Property="Text" Value="&#xE711;"/><Setter Property="Foreground" Value="{DynamicResource cRed}"/></DataTrigger></Style.Triggers></Style>
    <DataTemplate x:Key="CheckRow"><Border Style="{StaticResource Row}" Padding="2,12"><DockPanel>
      <Border Style="{StaticResource MarkBox}" Margin="0,-2,12,-2"><TextBlock Style="{StaticResource Mark}"/></Border>
      <Button DockPanel.Dock="Right" Style="{StaticResource Soft}" Tag="{Binding [Cmd]}" Content="{Binding [CmdText]}" Visibility="{Binding [CmdVis]}" Margin="12,-2,0,-2" AutomationProperties.HelpText="{Binding [Name]}"/>
      <StackPanel VerticalAlignment="Center"><TextBlock Text="{Binding [Name]}" LineHeight="20" TextWrapping="Wrap"/><TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}"/></StackPanel></DockPanel></Border></DataTemplate>

    <!-- one of the files games need -->
    <DataTemplate x:Key="FileRow"><Border Padding="2,10,14,10"><DockPanel>
      <Border Style="{StaticResource MarkBox}" Margin="0,-1,12,0"><TextBlock Style="{StaticResource Mark}"/></Border>
      <StackPanel VerticalAlignment="Center"><TextBlock Text="{Binding [Name]}" FontWeight="Medium" LineHeight="20" TextWrapping="Wrap"/><TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}"/>
        <Button Style="{StaticResource Soft}" Tag="{Binding [Cmd]}" Content="{Binding [CmdText]}" Visibility="{Binding [CmdVis]}" HorizontalAlignment="Left" Margin="0,8,0,2" AutomationProperties.HelpText="{Binding [Name]}"/></StackPanel></DockPanel></Border></DataTemplate>

    <!-- home: the service list of this PC. One line per job: what, how often, how it stands. -->
    <DataTemplate x:Key="ServiceBox"><Border Style="{StaticResource Row}" Padding="2,8"><Grid>
      <Grid.ColumnDefinitions><ColumnDefinition Width="34"/><ColumnDefinition Width="150"/><ColumnDefinition Width="4.4*"/><ColumnDefinition Width="4*"/><ColumnDefinition Width="140"/></Grid.ColumnDefinitions>
      <Viewbox Width="20" Height="20" HorizontalAlignment="Left"><Path Style="{StaticResource Shape}" Data="{Binding [Shape]}"/></Viewbox>
      <TextBlock Grid.Column="1" Text="{Binding [Name]}" FontWeight="Medium" LineHeight="20" VerticalAlignment="Center" Margin="0,0,10,0"/>
      <TextBlock Grid.Column="2" Style="{StaticResource Muted}" Text="{Binding [When]}" VerticalAlignment="Center" Margin="0,1,14,0"/>
      <DockPanel Grid.Column="3" VerticalAlignment="Center"><TextBlock x:Name="mark" Style="{StaticResource Icon}" Text="&#xE73E;" FontSize="14" Foreground="{DynamicResource cGreen}" Margin="0,2,9,0" VerticalAlignment="Top"/>
        <WrapPanel><TextBlock x:Name="say" Text="{Binding [Say]}" LineHeight="19" TextWrapping="Wrap" Margin="0,0,8,0"/><TextBlock x:Name="say2" Style="{StaticResource Muted}" Text="{Binding [Say2]}"/></WrapPanel></DockPanel>
      <Button x:Name="go" Grid.Column="4" Tag="{Binding [Cmd]}" Content="{Binding [CmdText]}" Style="{StaticResource Soft}" Padding="6,7" Margin="6,0,0,0" AutomationProperties.HelpText="{Binding [Name]}"/></Grid></Border>
      <DataTemplate.Triggers>
        <DataTrigger Binding="{Binding [State]}" Value="due"><Setter TargetName="mark" Property="Text" Value="&#xE823;"/><Setter TargetName="mark" Property="Foreground" Value="{DynamicResource cAmber}"/><Setter TargetName="say" Property="Foreground" Value="{DynamicResource cAmber}"/><Setter TargetName="say" Property="FontWeight" Value="Medium"/></DataTrigger>
        <MultiDataTrigger><MultiDataTrigger.Conditions><Condition Binding="{Binding [State]}" Value="due"/><Condition Binding="{Binding [Later]}" Value="False"/></MultiDataTrigger.Conditions><Setter TargetName="go" Property="BorderBrush" Value="{DynamicResource cCyan}"/><Setter TargetName="go" Property="Foreground" Value="{DynamicResource cCyan}"/></MultiDataTrigger>
        <DataTrigger Binding="{Binding [State]}" Value="wait"><Setter TargetName="mark" Property="Text" Value="&#xE712;"/><Setter TargetName="mark" Property="Foreground" Value="{DynamicResource cMuted}"/><Setter TargetName="say" Property="Foreground" Value="{DynamicResource cMuted}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Later]}" Value="True"><Setter TargetName="mark" Property="Text" Value="&#xE946;"/><Setter TargetName="mark" Property="Foreground" Value="{DynamicResource cMuted}"/><Setter TargetName="say" Property="Foreground" Value="{DynamicResource cText}"/><Setter TargetName="say" Property="FontWeight" Value="Normal"/></DataTrigger>
      </DataTemplate.Triggers></DataTemplate>

    <DataTemplate x:Key="DriveRow"><Border Style="{StaticResource Row}" Padding="2,14,18,15"><DockPanel>
      <Viewbox Width="20" Height="20" Margin="0,1,14,0" VerticalAlignment="Top"><Path Style="{StaticResource Shape}" Data="{StaticResource iDrive}"/></Viewbox>
      <StackPanel><TextBlock Text="{Binding [Name]}" FontWeight="Medium" LineHeight="20" TextWrapping="Wrap"/><TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}"/>
      <ProgressBar Value="{Binding [Pct], Mode=OneWay}" Maximum="100" Margin="0,8,0,0" x:Name="p"/></StackPanel></DockPanel></Border>
      <DataTemplate.Triggers><DataTrigger Binding="{Binding [Kind]}" Value="warn"><Setter TargetName="p" Property="Foreground" Value="{DynamicResource cAmber}"/></DataTrigger></DataTemplate.Triggers></DataTemplate>

    <!-- apps: a click anywhere on one ticks it (Tag "card"). A ticked one gets the color of the page. -->
    <Style x:Key="AppCard" TargetType="Border"><Setter Property="Background" Value="Transparent"/><Setter Property="CornerRadius" Value="8"/><Setter Property="Tag" Value="card"/><Setter Property="Cursor" Value="Hand"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cRaised}"/></Trigger>
        <DataTrigger Binding="{Binding [Sel]}" Value="True"><Setter Property="Background" Value="{DynamicResource cHover}"/></DataTrigger></Style.Triggers></Style>
    <DataTemplate x:Key="AppRow"><Border x:Name="card" Style="{StaticResource AppCard}" Margin="0,0,8,4" Padding="10,10,10,6"><Grid>
      <Grid.ColumnDefinitions><ColumnDefinition Width="50"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
      <Grid Grid.RowSpan="3" Width="38" Height="38" HorizontalAlignment="Left" VerticalAlignment="Top" Margin="0,2,0,0"><Border CornerRadius="8" Background="{DynamicResource cRaised}" Visibility="{Binding [LetterVis]}"><TextBlock Text="{Binding [Letter]}" FontSize="16" FontWeight="Medium" Foreground="{DynamicResource cMuted}" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <Image Source="{Binding [Icon]}" RenderOptions.BitmapScalingMode="HighQuality"/></Grid>
      <WrapPanel Grid.Column="1"><TextBlock Text="{Binding [Name]}" FontWeight="Medium" LineHeight="20" TextWrapping="Wrap" Margin="0,0,8,0"/><Border Style="{StaticResource BadgeBox}"><TextBlock Style="{StaticResource Badge}" FontSize="12" Text="{Binding [Badge]}"/></Border></WrapPanel>
      <CheckBox x:Name="box" Grid.Column="2" IsChecked="{Binding [Sel], Mode=TwoWay}" Tag="app:pick" Margin="8,0,-10,0" VerticalAlignment="Top" AutomationProperties.Name="{Binding [Name]}"/>
      <TextBlock Grid.Row="1" Grid.Column="1" Grid.ColumnSpan="2" Style="{StaticResource Muted}" FontSize="13" Text="{Binding [Text]}" Margin="0,1,-4,0"/>
      <WrapPanel Grid.Row="2" Grid.Column="1" Grid.ColumnSpan="2" Margin="0,2,0,0">
        <Button Style="{StaticResource Link}" Tag="{Binding [Cmd]}" Content="{Binding [CmdText]}" Visibility="{Binding [CmdVis]}" Margin="-8,0,4,0" FontSize="13" Padding="8,4,8,5" AutomationProperties.HelpText="{Binding [Name]}"/>
        <Button x:Name="web" Style="{StaticResource Link}" Tag="app:web" Content="Website" Visibility="{Binding [WebVis]}" FontSize="13" Padding="8,4,8,5" ToolTip="{Binding [Url]}" AutomationProperties.HelpText="{Binding [Name]}"/>
        <Button Style="{StaticResource Link}" Tag="app:remove" Content="Uninstall" Visibility="{Binding [RemoveVis]}" FontSize="13" Padding="8,4,8,5" AutomationProperties.HelpText="{Binding [Name]}"/></WrapPanel></Grid></Border>
      <DataTemplate.Triggers><DataTrigger Binding="{Binding [CmdVis]}" Value="Collapsed"><Setter TargetName="web" Property="Margin" Value="-8,0,0,0"/></DataTrigger>
        <Trigger SourceName="card" Property="IsMouseOver" Value="True"><Setter TargetName="box" Property="BorderBrush" Value="{DynamicResource cCyan}"/></Trigger></DataTemplate.Triggers></DataTemplate>

    <!-- a row with a switch and details -->
    <DataTemplate x:Key="SwitchRow"><Border Style="{StaticResource Row}"><StackPanel><DockPanel>
      <ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource Pic}" Visibility="{Binding [PicVis]}" Margin="0,0,14,0" VerticalAlignment="Center"/>
      <CheckBox DockPanel.Dock="Right" Style="{StaticResource Switch}" IsChecked="{Binding [On], Mode=TwoWay}" IsEnabled="{Binding [Can]}" Tag="{Binding [Cmd]}" Margin="14,0,0,0" AutomationProperties.Name="{Binding [Name]}"/>
      <Button DockPanel.Dock="Right" Style="{StaticResource Link}" Tag="row:more" Content="{Binding [MoreText]}" Visibility="{Binding [MoreBtn]}" Margin="10,-3,0,-3" AutomationProperties.HelpText="{Binding [Name]}"/>
      <StackPanel VerticalAlignment="Center"><WrapPanel><TextBlock Text="{Binding [Name]}" FontWeight="Medium" LineHeight="20" TextWrapping="Wrap" Margin="0,0,10,0"/><Border Style="{StaticResource BadgeBox}"><TextBlock Style="{StaticResource Badge}" Text="{Binding [Badge]}"/></Border></WrapPanel>
        <TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}"/></StackPanel></DockPanel>
      <Border x:Name="more" Visibility="{Binding [MoreVis]}" Margin="0,12,0,4" Padding="16,13" CornerRadius="6" Background="{DynamicResource cSide}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="112"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
        <TextBlock Style="{StaticResource Muted}" Text="What it does"/><TextBlock Grid.Column="1" Text="{Binding [Does]}" FontSize="13" MaxWidth="620" HorizontalAlignment="Left" TextWrapping="Wrap"/>
        <TextBlock Grid.Row="1" Style="{StaticResource Muted}" Text="You notice" Margin="0,8,0,0"/><TextBlock Grid.Row="1" Grid.Column="1" Text="{Binding [Notice]}" FontSize="13" Margin="0,8,0,0" MaxWidth="620" HorizontalAlignment="Left" TextWrapping="Wrap"/>
        <TextBlock Grid.Row="2" Style="{StaticResource Muted}" Text="Downside" Margin="0,8,0,0"/><TextBlock Grid.Row="2" Grid.Column="1" Text="{Binding [Down]}" FontSize="13" Margin="0,8,0,0" MaxWidth="620" HorizontalAlignment="Left" TextWrapping="Wrap"/>
        <TextBlock Grid.Row="3" Style="{StaticResource Muted}" Text="It changes" Margin="0,8,0,0"/><TextBlock Grid.Row="3" Grid.Column="1" Text="{Binding [Where]}" Margin="0,9,0,0" FontSize="13" Foreground="{DynamicResource cMuted}" TextWrapping="Wrap"/></Grid></Border>
      </StackPanel></Border></DataTemplate>

    <!-- a row with a tick box and a size. A click anywhere on it ticks it (Tag "card"). -->
    <DataTemplate x:Key="PickRow"><Border x:Name="card" Style="{StaticResource Row}" Tag="card" Cursor="Hand" Padding="2,10"><DockPanel>
      <CheckBox x:Name="box" IsChecked="{Binding [Sel], Mode=TwoWay}" IsEnabled="{Binding [Can]}" Tag="{Binding [Cmd]}" Margin="0,0,6,0" AutomationProperties.Name="{Binding [Name]}"/>
      <ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource Pic}" Visibility="{Binding [PicVis]}" Margin="0,0,14,0" VerticalAlignment="Center"/>
      <Button DockPanel.Dock="Right" Style="{StaticResource Soft}" Tag="{Binding [Cmd2]}" Content="{Binding [Cmd2Text]}" Visibility="{Binding [Cmd2Vis]}" Margin="14,-4,0,-4" AutomationProperties.HelpText="{Binding [Name]}"/>
      <TextBlock DockPanel.Dock="Right" Text="{Binding [Size]}" FontWeight="Medium" VerticalAlignment="Center" Margin="14,0,0,0" TextWrapping="NoWrap"/>
      <StackPanel VerticalAlignment="Center"><WrapPanel><TextBlock Text="{Binding [Name]}" FontWeight="Medium" LineHeight="20" TextWrapping="Wrap" Margin="0,0,10,0"/><Border Style="{StaticResource BadgeBox}"><TextBlock Style="{StaticResource Badge}" Text="{Binding [Badge]}"/></Border></WrapPanel>
        <TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}"/></StackPanel></DockPanel></Border>
      <DataTemplate.Triggers><Trigger SourceName="card" Property="IsMouseOver" Value="True"><Setter TargetName="box" Property="BorderBrush" Value="{DynamicResource cCyan}"/></Trigger>
        <DataTrigger Binding="{Binding [Can]}" Value="False"><Setter TargetName="card" Property="Cursor" Value="Arrow"/></DataTrigger></DataTemplate.Triggers></DataTemplate>

    <!-- a row with a button -->
    <DataTemplate x:Key="ActRow"><Border Style="{StaticResource Row}"><DockPanel>
      <ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource Pic}" Visibility="{Binding [PicVis]}" Margin="0,0,14,0" VerticalAlignment="Center"/>
      <Button DockPanel.Dock="Right" Style="{StaticResource Soft}" Tag="{Binding [Cmd]}" Content="{Binding [CmdText]}" IsEnabled="{Binding [Can]}" Visibility="{Binding [CmdVis]}" Margin="16,0,0,0" MinWidth="86" AutomationProperties.HelpText="{Binding [Name]}"/>
      <Button DockPanel.Dock="Right" Style="{StaticResource Link}" Tag="{Binding [Cmd2]}" Content="{Binding [Cmd2Text]}" Visibility="{Binding [Cmd2Vis]}" Margin="16,0,-8,0" AutomationProperties.HelpText="{Binding [Name]}"/>
      <StackPanel VerticalAlignment="Center"><WrapPanel><TextBlock Text="{Binding [Name]}" FontWeight="Medium" LineHeight="20" TextWrapping="Wrap" Margin="0,0,10,0"/><Border Style="{StaticResource BadgeBox}"><TextBlock Style="{StaticResource Badge}" Text="{Binding [Badge]}"/></Border></WrapPanel>
        <TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}" MaxWidth="660" HorizontalAlignment="Left"/></StackPanel></DockPanel></Border></DataTemplate>

    <!-- something the virus scan found: what it is, and Keep or Remove -->
    <DataTemplate x:Key="FindRow"><Border Style="{StaticResource Row}"><StackPanel><DockPanel>
      <Border Style="{StaticResource MarkBox}" Margin="0,-1,12,0"><TextBlock Style="{StaticResource Mark}"/></Border>
      <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Top" Margin="14,-3,0,-3">
        <Button Style="{StaticResource Link}" Tag="row:more" Content="{Binding [MoreText]}" AutomationProperties.HelpText="{Binding [Name]}"/>
        <Button Style="{StaticResource Soft}" Tag="scan:keep" Content="Keep" IsEnabled="{Binding [Can]}" Margin="6,0,0,0" MinWidth="70" AutomationProperties.HelpText="{Binding [Name]}"/>
        <Button Style="{StaticResource Soft}" Tag="scan:remove" Content="{Binding [CmdText]}" IsEnabled="{Binding [Can]}" Visibility="{Binding [CmdVis]}" Margin="6,0,0,0" MinWidth="86" AutomationProperties.HelpText="{Binding [Name]}"/></StackPanel>
      <StackPanel><WrapPanel><TextBlock Text="{Binding [Name]}" FontWeight="Medium" LineHeight="20" TextWrapping="Wrap" Margin="0,0,10,0"/><Border Style="{StaticResource BadgeBox}"><TextBlock Style="{StaticResource Badge}" Text="{Binding [Badge]}"/></Border></WrapPanel>
        <TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}" MaxWidth="660" HorizontalAlignment="Left"/></StackPanel></DockPanel>
      <Border x:Name="more" Visibility="{Binding [MoreVis]}" Margin="34,12,0,4" Padding="16,13" CornerRadius="6" Background="{DynamicResource cSide}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="112"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
        <TextBlock Style="{StaticResource Muted}" Text="What it can do"/><TextBlock Grid.Column="1" Text="{Binding [Does]}" FontSize="13" MaxWidth="620" HorizontalAlignment="Left" TextWrapping="Wrap"/>
        <TextBlock Grid.Row="1" Style="{StaticResource Muted}" Text="What to do" Margin="0,8,0,0"/><TextBlock Grid.Row="1" Grid.Column="1" Text="{Binding [Advice]}" FontSize="13" Margin="0,8,0,0" MaxWidth="620" HorizontalAlignment="Left" TextWrapping="Wrap"/>
        <TextBlock Grid.Row="2" Style="{StaticResource Muted}" Text="Where" Margin="0,8,0,0"/><TextBlock Grid.Row="2" Grid.Column="1" Text="{Binding [Where]}" FontSize="13" Margin="0,8,0,0" TextWrapping="Wrap"/>
        <TextBlock Grid.Row="3" Style="{StaticResource Muted}" Text="{Binding [SeenAs]}" Margin="0,8,0,0"/><TextBlock Grid.Row="3" Grid.Column="1" Text="{Binding [SeenText]}" Margin="0,8,0,0" FontSize="13" Foreground="{DynamicResource cMuted}" TextWrapping="Wrap"/>
        <WrapPanel Grid.Row="4" Grid.Column="1" Margin="-9,8,0,-4"><Button Style="{StaticResource Link}" Tag="scan:folder" Content="Open its folder" Visibility="{Binding [FolderVis]}" Padding="9,4" AutomationProperties.HelpText="{Binding [Name]}"/><Button Style="{StaticResource Link}" Tag="scan:about" Content="{Binding [AboutText]}" Visibility="{Binding [AboutVis]}" Padding="9,4" AutomationProperties.HelpText="{Binding [Name]}"/></WrapPanel></Grid></Border>
      </StackPanel></Border></DataTemplate>

    <!-- one place on the way to Europe, and how long the trip takes -->
    <DataTemplate x:Key="PlaceRow"><Grid Margin="2,7"><Grid.ColumnDefinitions><ColumnDefinition Width="150"/><ColumnDefinition Width="*"/><ColumnDefinition Width="90"/></Grid.ColumnDefinitions>
      <TextBlock x:Name="n" Text="{Binding [Name]}" VerticalAlignment="Center"/><ProgressBar x:Name="p" Grid.Column="1" Value="{Binding [Pct], Mode=OneWay}" Maximum="100" Background="Transparent" VerticalAlignment="Center"/>
      <TextBlock x:Name="s" Grid.Column="2" Text="{Binding [Size]}" HorizontalAlignment="Right" VerticalAlignment="Center"/></Grid>
      <DataTemplate.Triggers><DataTrigger Binding="{Binding [Main]}" Value="False"><Setter TargetName="p" Property="Foreground" Value="{DynamicResource cEdge}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Main]}" Value="True"><Setter TargetName="n" Property="FontWeight" Value="Medium"/><Setter TargetName="s" Property="FontWeight" Value="Medium"/></DataTrigger></DataTemplate.Triggers></DataTemplate>

    <!-- what uses the PC right now -->
    <DataTemplate x:Key="SlowRow"><Border Style="{StaticResource Row}" Padding="2,9"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="90"/><ColumnDefinition Width="100"/><ColumnDefinition Width="110"/><ColumnDefinition Width="96"/></Grid.ColumnDefinitions>
      <TextBlock Text="{Binding [Name]}" ToolTip="{Binding [Name]}" VerticalAlignment="Center" FontWeight="Medium" TextWrapping="NoWrap" TextTrimming="CharacterEllipsis"/>
      <TextBlock Grid.Column="1" Text="{Binding [Cpu]}" HorizontalAlignment="Right" VerticalAlignment="Center"/>
      <TextBlock Grid.Column="2" Text="{Binding [Ram]}" HorizontalAlignment="Right" VerticalAlignment="Center"/>
      <TextBlock Grid.Column="3" Text="{Binding [Gpu]}" HorizontalAlignment="Right" VerticalAlignment="Center"/>
      <Button Grid.Column="4" Style="{StaticResource Soft}" Content="Close" Tag="slow:close" Visibility="{Binding [CmdVis]}" HorizontalAlignment="Right" Padding="13,5" AutomationProperties.HelpText="{Binding [Name]}"/></Grid></Border></DataTemplate>

    <DataTemplate x:Key="GuideRow"><StackPanel>
      <Border x:Name="set" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Padding="2,9" Margin="0,4,0,0" Visibility="Collapsed"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="280"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <TextBlock Text="{Binding [Name]}" TextWrapping="Wrap" Margin="0,0,12,0"/><TextBlock Grid.Column="1" Text="{Binding [Text]}" FontWeight="Medium" TextWrapping="Wrap"/></Grid></Border>
      <TextBlock x:Name="line" Text="{Binding [Text]}" LineHeight="20" TextWrapping="Wrap" Margin="2,16,18,6" FontWeight="Medium" Visibility="Collapsed"/>
      <TextBlock x:Name="note" Style="{StaticResource Muted}" Text="{Binding [Text]}" Margin="2,-5,18,9" Visibility="Collapsed" MaxWidth="680" HorizontalAlignment="Left"/></StackPanel>
      <DataTemplate.Triggers><DataTrigger Binding="{Binding [Kind]}" Value="set"><Setter TargetName="set" Property="Visibility" Value="Visible"/></DataTrigger>
        <DataTrigger Binding="{Binding [Kind]}" Value="line"><Setter TargetName="line" Property="Visibility" Value="Visible"/></DataTrigger>
        <DataTrigger Binding="{Binding [Kind]}" Value="note"><Setter TargetName="note" Property="Visibility" Value="Visible"/></DataTrigger></DataTemplate.Triggers></DataTemplate>

    <!-- groups: a heading, then its rows. A long group comes in pieces: only the first has the line
         above it (Edge), only the last the space after it (Gap). -->
    <DataTemplate x:Key="GroupHead"><DockPanel Margin="0,0,0,10"><Button DockPanel.Dock="Right" Style="{StaticResource Link}" Tag="pick:all" Content="{Binding [AllText]}" Visibility="{Binding [AllVis]}" VerticalAlignment="Bottom" Padding="9,3" Margin="14,-6,0,-6" AutomationProperties.HelpText="{Binding [Name]}"/>
      <StackPanel><TextBlock Style="{StaticResource H2}" Text="{Binding [Name]}"/><TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}"/></StackPanel></DockPanel></DataTemplate>
    <DataTemplate x:Key="GroupSwitch"><StackPanel Margin="{Binding [Gap]}"><ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource GroupHead}" Visibility="{Binding [NameVis]}"/>
      <Border Style="{StaticResource List}" BorderThickness="{Binding [Edge]}"><ItemsControl Focusable="False" ItemsSource="{Binding [Rows]}" ItemTemplate="{StaticResource SwitchRow}"/></Border></StackPanel></DataTemplate>
    <DataTemplate x:Key="GroupPick"><StackPanel Margin="{Binding [Gap]}"><ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource GroupHead}" Visibility="{Binding [NameVis]}"/>
      <Border Style="{StaticResource List}" BorderThickness="{Binding [Edge]}"><ItemsControl Focusable="False" ItemsSource="{Binding [Rows]}" ItemTemplate="{StaticResource PickRow}"/></Border></StackPanel></DataTemplate>
    <DataTemplate x:Key="GroupAct"><StackPanel Margin="{Binding [Gap]}"><ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource GroupHead}" Visibility="{Binding [NameVis]}"/>
      <Border Style="{StaticResource List}" BorderThickness="{Binding [Edge]}"><ItemsControl Focusable="False" ItemsSource="{Binding [Rows]}" ItemTemplate="{StaticResource ActRow}"/></Border></StackPanel></DataTemplate>
    <DataTemplate x:Key="GroupFind"><StackPanel Margin="{Binding [Gap]}"><ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource GroupHead}" Visibility="{Binding [NameVis]}"/>
      <Border Style="{StaticResource List}" BorderThickness="{Binding [Edge]}"><ItemsControl Focusable="False" ItemsSource="{Binding [Rows]}" ItemTemplate="{StaticResource FindRow}"/></Border></StackPanel></DataTemplate>
    <!-- one line of app cards, the first one of a group with its heading -->
    <DataTemplate x:Key="GroupApp"><StackPanel Margin="{Binding [Gap]}"><ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource GroupHead}" Visibility="{Binding [NameVis]}" Margin="10,0,12,0"/>
      <ItemsControl Focusable="False" ItemsSource="{Binding [Rows]}" ItemTemplate="{StaticResource AppRow}"><ItemsControl.ItemsPanel><ItemsPanelTemplate><UniformGrid Rows="1" Columns="{DynamicResource nApps}"/></ItemsPanelTemplate></ItemsControl.ItemsPanel></ItemsControl></StackPanel></DataTemplate>
  </Window.Resources>

  <Grid x:Name="Root"><Grid.ColumnDefinitions><ColumnDefinition Width="224"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
    <!-- sidebar -->
    <Border Background="{DynamicResource cSide}"><DockPanel>
      <Canvas x:Name="Logo" DockPanel.Dock="Top" Width="164" Height="20" Margin="20,24,0,4" HorizontalAlignment="Left"/>
      <TextBlock DockPanel.Dock="Top" Style="{StaticResource Muted}" Text="made by Temp" Margin="20,4,0,12" FontSize="13"/>
      <StackPanel DockPanel.Dock="Bottom" Margin="0,4,0,12">
        <Border x:Name="UpdateBox" Visibility="Collapsed" Margin="12,0,12,6" Padding="12,7,8,7" CornerRadius="6" Background="{DynamicResource cPanel}"><DockPanel>
          <Button x:Name="UpdateBtn" DockPanel.Dock="Right" Style="{StaticResource Soft}" Tag="about:update" Content="Update" Padding="10,6" Margin="8,0,0,0"/><TextBlock x:Name="UpdateText" FontSize="13" VerticalAlignment="Center"/></DockPanel></Border>
        <Border Margin="10,0,10,8" Padding="3" CornerRadius="7" Background="{DynamicResource cHover}"><UniformGrid Rows="1">
          <RadioButton x:Name="ThemeLight" Style="{StaticResource Half}" DataContext="{StaticResource iSun}" Tag="theme:light" Content="Light" IsChecked="True" AutomationProperties.Name="Light mode"/>
          <RadioButton x:Name="ThemeDark" Style="{StaticResource Half}" DataContext="{StaticResource iMoon}" Tag="theme:dark" Content="Dark" AutomationProperties.Name="Dark mode"/></UniformGrid></Border>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pAbout}" DataContext="{StaticResource iAbout}" Tag="go:about" Content="About and settings"/></StackPanel>
      <ScrollViewer Style="{StaticResource Page}"><StackPanel>
        <RadioButton x:Name="NavHome" Style="{StaticResource Nav}" Background="{DynamicResource pHome}" DataContext="{StaticResource iHome}" Tag="go:home" Content="Home" IsChecked="True"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pApps}" DataContext="{StaticResource iApps}" Tag="go:apps" Content="Apps"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pTweaks}" DataContext="{StaticResource iTweaks}" Tag="go:tweaks" Content="Tweaks"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pClean}" DataContext="{StaticResource iClean}" Tag="go:clean" Content="Clean up"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pScan}" DataContext="{StaticResource iScan}" Tag="go:scan" Content="Virus scan"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pStartup}" DataContext="{StaticResource iStartup}" Tag="go:startup" Content="Startup apps"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pBloat}" DataContext="{StaticResource iBloat}" Tag="go:bloat" Content="Bloatware"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pGames}" DataContext="{StaticResource iGames}" Tag="go:games" Content="Games"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pNet}" DataContext="{StaticResource iNet}" Tag="go:net" Content="Internet"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pRepair}" DataContext="{StaticResource iRepair}" Tag="go:repair" Content="Repair"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pWindows}" DataContext="{StaticResource iWindows}" Tag="go:windows" Content="Windows"/>
      </StackPanel></ScrollViewer></DockPanel></Border>

    <Grid Grid.Column="1"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
      <StackPanel Grid.RowSpan="3" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top" Panel.ZIndex="5">
        <Button Style="{StaticResource Cap}" Tag="win:min" Content="&#xE921;" AutomationProperties.Name="Minimize"/>
        <Button x:Name="MaxBtn" Style="{StaticResource Cap}" Tag="win:max" Content="&#xE922;" AutomationProperties.Name="Maximize"/>
        <Button Style="{StaticResource Cap}" Tag="win:close" Content="&#xE8BB;" AutomationProperties.Name="Close"/></StackPanel>
      <Border x:Name="LookBar" Visibility="Collapsed" Background="{DynamicResource cAmberSoft}" Padding="34,9,150,9"><DockPanel>
        <Button DockPanel.Dock="Right" Tag="app:elevate" Content="Restart as admin" shell:WindowChrome.IsHitTestVisibleInChrome="True"/>
        <TextBlock Text="Look-only mode: RigCare was not given admin rights, so it can check things but not change them." VerticalAlignment="Center" FontSize="13" Margin="0,0,14,0"/></DockPanel></Border>

      <Grid x:Name="Pages" Grid.Row="1" Margin="38,42,26,0">
        <!-- home -->
        <DockPanel x:Name="P_home">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,20">
            <Button x:Name="QuickBtn" DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="quick:plan" Content="Quick Boost" Padding="22,12" Margin="16,0,0,0" VerticalAlignment="Center" ToolTip="Cleans up, clears old shaders and switches on the recommended tweaks. It shows the list first."/>
            <StackPanel VerticalAlignment="Center"><TextBlock x:Name="HomeTitle" Style="{StaticResource H1}" Text="Checking this PC"/><TextBlock x:Name="HomeSay" Style="{StaticResource Lead}" Foreground="{DynamicResource cText}"/><TextBlock x:Name="HomePc" Style="{StaticResource Lead}" FontSize="13" Text="Looking at this PC"/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,24">
            <Border Style="{StaticResource List}"><ItemsControl x:Name="HomeBoxes" Focusable="False" ItemTemplate="{StaticResource ServiceBox}"/></Border>
            <Grid Margin="0,30,0,0"><Grid.ColumnDefinitions><ColumnDefinition Width="3*"/><ColumnDefinition Width="44"/><ColumnDefinition Width="2*"/></Grid.ColumnDefinitions>
              <StackPanel><DockPanel Margin="0,0,0,10"><Button DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="home:report" Content="Save as a report" Margin="0,-8,0,-6"/><TextBlock Style="{StaticResource H2}" Text="PC check"/></DockPanel>
                <Border Style="{StaticResource List}"><Grid><TextBlock x:Name="CheckWait" Style="{StaticResource Muted}" Text="Checking RAM, screen, drivers and drives" Margin="2,15"/><ItemsControl x:Name="HomeChecks" Focusable="False" ItemTemplate="{StaticResource CheckRow}"/></Grid></Border></StackPanel>
              <StackPanel Grid.Column="2"><TextBlock Style="{StaticResource H2}" Text="Drives" Margin="0,0,0,10"/>
                <Border Style="{StaticResource List}"><ItemsControl x:Name="HomeDrives" Focusable="False" ItemTemplate="{StaticResource DriveRow}"/></Border>
                <TextBlock x:Name="HomeFreed" Style="{StaticResource Muted}" Margin="2,12,0,0"/></StackPanel></Grid>
          </StackPanel></ScrollViewer></DockPanel>

        <!-- apps -->
        <DockPanel x:Name="P_apps" Visibility="Collapsed">
          <StackPanel DockPanel.Dock="Top" Margin="0,0,12,10"><DockPanel>
              <StackPanel DockPanel.Dock="Right" Width="224" Margin="18,2,0,0"><TextBox x:Name="AppSearch" Uid="Search apps" AutomationProperties.Name="Search apps"/><WrapPanel x:Name="AppLists" HorizontalAlignment="Right" Margin="0,4,0,-4"/></StackPanel>
              <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Apps"/><TextBlock Style="{StaticResource Lead}" Text="Tick what you want and install it in one go. Every app comes from its own maker through winget."/></StackPanel></DockPanel>
            <WrapPanel x:Name="AppCats" Margin="0,16,-6,0"/></StackPanel>
          <Border DockPanel.Dock="Bottom" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Padding="0,12" Margin="0,0,12,0"><DockPanel>
            <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" Margin="10,0,0,0"><Button Style="{StaticResource Quiet}" Tag="apps:none" Content="Clear" x:Name="AppsClear"/>
              <Button x:Name="AppsGo" Style="{StaticResource PrimaryPlain}" Tag="apps:install" Content="Install" IsEnabled="False" Margin="8,0,0,0"/></StackPanel>
            <WrapPanel x:Name="AppSets" VerticalAlignment="Center"><TextBlock Style="{StaticResource Muted}" Text="Start from a set:" VerticalAlignment="Center" Margin="0,0,4,0"/></WrapPanel></DockPanel></Border>
          <DockPanel DockPanel.Dock="Top" Margin="0,2,12,0"><Button x:Name="AppAll" DockPanel.Dock="Right" Tag="apps:all" VerticalAlignment="Top" Margin="14,0,0,12" Padding="13,6" Visibility="Collapsed"/>
            <TextBlock x:Name="AppNote" Style="{StaticResource Muted}" VerticalAlignment="Center" Margin="0,0,0,12" Visibility="Collapsed"/></DockPanel>
          <ItemsControl x:Name="AppGroups" Style="{StaticResource Long}" Margin="-10,0,0,0" ItemTemplate="{StaticResource GroupApp}"/></DockPanel>

        <!-- tweaks -->
        <DockPanel x:Name="P_tweaks" Visibility="Collapsed">
          <StackPanel DockPanel.Dock="Top" Margin="0,0,12,12"><DockPanel>
              <TextBox x:Name="TweakSearch" DockPanel.Dock="Right" Width="224" VerticalAlignment="Top" Margin="18,2,0,0" Uid="Search tweaks" AutomationProperties.Name="Search tweaks"/>
              <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Tweaks"/><TextBlock Style="{StaticResource Lead}" Text="The switches show how this PC is set now. Switching off puts your old setting back."/></StackPanel></DockPanel>
            <DockPanel Margin="0,16,0,0"><StackPanel DockPanel.Dock="Right" Orientation="Horizontal"><Button x:Name="TweakUndo" Style="{StaticResource Quiet}" Tag="tweak:undoall" Content="Put everything back"/>
                <Button x:Name="TweakRec" Style="{StaticResource PrimaryPlain}" Tag="tweak:rec" Content="Switch on the recommended ones" Margin="8,0,0,0"/></StackPanel><WrapPanel x:Name="TweakCats" VerticalAlignment="Center" Margin="0,6,0,0"/></DockPanel></StackPanel>
          <TextBlock x:Name="TweakNote" DockPanel.Dock="Top" Style="{StaticResource Muted}" Text="Reading this PC's settings" Margin="0,4,12,14"/><ItemsControl x:Name="TweakGroups" Style="{StaticResource Long}" ItemTemplate="{StaticResource GroupSwitch}"/></DockPanel>

        <!-- clean -->
        <DockPanel x:Name="P_clean" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18">
            <Button DockPanel.Dock="Right" Tag="clean:scan" Content="Scan again" VerticalAlignment="Center" Margin="18,10,0,0"/>
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Clean up"/><TextBlock Style="{StaticResource Lead}" Text="Temp files and caches. Your files, passwords, logins, history and game saves are never listed."/></StackPanel></DockPanel>
          <Border DockPanel.Dock="Bottom" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Padding="0,12" Margin="0,0,12,0"><DockPanel><Button x:Name="CleanGo" DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="clean:go" Content="Clean" IsEnabled="False"/><Button x:Name="CleanLast" DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="clean:last" Content="What the last cleanup deleted" Visibility="Collapsed" Margin="0,0,8,0"/>
            <TextBlock x:Name="CleanSum" Style="{StaticResource Muted}" VerticalAlignment="Center"/></DockPanel></Border>
          <TextBlock x:Name="CleanNote" DockPanel.Dock="Top" Style="{StaticResource Muted}" Margin="0,0,12,14"/><ItemsControl x:Name="CleanGroups" Style="{StaticResource Long}" ItemTemplate="{StaticResource GroupPick}"/></DockPanel>

        <!-- virus scan -->
        <DockPanel x:Name="P_scan" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18"><Button DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="open:windowsdefender://threat" Content="Open Windows Security" VerticalAlignment="Center" Margin="18,10,0,0"/>
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Virus scan"/><TextBlock Style="{StaticResource Lead}" Text="Microsoft's virus engine looks at the files, and RigCare at the places where viruses hide. Nothing goes before you say so."/></StackPanel></DockPanel>
          <ScrollViewer x:Name="ScanScroll" Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16">
            <Border Style="{StaticResource List}" Margin="0,0,0,24"><ItemsControl x:Name="ScanShield" Focusable="False" ItemTemplate="{StaticResource CheckRow}"/></Border>
            <StackPanel x:Name="ScanRun" Visibility="Collapsed" Margin="0,0,0,30">
              <DockPanel><Button x:Name="ScanStop" DockPanel.Dock="Right" Tag="scan:stop" Content="Stop" Margin="20,0,0,0" VerticalAlignment="Center"/>
                <StackPanel><DockPanel><TextBlock x:Name="ScanPct" DockPanel.Dock="Right" Style="{StaticResource H2}"/><TextBlock x:Name="ScanHead" Style="{StaticResource H2}"/></DockPanel>
                  <ProgressBar x:Name="ScanBar" Maximum="100" Margin="0,8,0,8"/>
                  <TextBlock x:Name="ScanNow" Style="{StaticResource Muted}" TextWrapping="NoWrap" TextTrimming="CharacterEllipsis"/><TextBlock x:Name="ScanTime" Style="{StaticResource Muted}"/></StackPanel></DockPanel></StackPanel>
            <StackPanel x:Name="ScanEnd" Visibility="Collapsed" Margin="0,0,0,26">
              <DockPanel><Button x:Name="ScanAll" DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="scan:all" Content="Remove all dangerous ones" Visibility="Collapsed" Margin="20,0,0,0" VerticalAlignment="Center"/>
                <StackPanel><TextBlock x:Name="ScanTitle" Style="{StaticResource H2}"/><TextBlock x:Name="ScanSum" Style="{StaticResource Muted}"/></StackPanel></DockPanel></StackPanel>
            <ItemsControl x:Name="ScanFinds" Focusable="False" ItemTemplate="{StaticResource GroupFind}"/>
            <StackPanel x:Name="ScanPick">
              <WrapPanel x:Name="ScanTabs" Margin="0,0,0,8"/>
              <TextBlock x:Name="ScanSay" Style="{StaticResource Muted}" MaxWidth="680" HorizontalAlignment="Left" Margin="0,0,0,10"/>
              <Border x:Name="ScanPartsBox" Style="{StaticResource List}" Margin="0,4,0,0" Visibility="Collapsed"><ItemsControl x:Name="ScanParts" Focusable="False" ItemTemplate="{StaticResource PickRow}"/></Border>
              <WrapPanel x:Name="ScanAdd" Margin="0,10,0,0" Visibility="Collapsed"><Button Style="{StaticResource Soft}" Tag="scan:folderadd" Content="Add a folder"/><Button Style="{StaticResource Soft}" Tag="scan:fileadd" Content="Add a file" Margin="6,0,0,0"/></WrapPanel>
              <DockPanel Margin="0,14,0,30"><Button x:Name="ScanGo" DockPanel.Dock="Left" Style="{StaticResource PrimaryPlain}" Tag="scan:go" Content="Start the quick scan"/>
                <CheckBox x:Name="ScanEasy" Content="Go easy on the PC. Slower, but it leaves power for a game." Margin="20,0,0,0" VerticalAlignment="Center"/></DockPanel></StackPanel>
            <ItemsControl x:Name="ScanLists" Focusable="False" ItemTemplate="{StaticResource GroupAct}"/>
            <DockPanel Margin="0,0,0,6"><Button DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="scan:offline" Content="Scan before Windows starts" VerticalAlignment="Center" Margin="18,0,0,0"/>
              <TextBlock Style="{StaticResource Muted}" VerticalAlignment="Center" Text="No scanner finds everything. For a virus that comes back or cannot be removed, there is a scan that runs before Windows starts."/></DockPanel>
          </StackPanel></ScrollViewer></DockPanel>

        <!-- startup -->
        <DockPanel x:Name="P_startup" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18">
            <Button DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="open:ms-settings:startupapps" Content="Open in Windows Settings" VerticalAlignment="Center" Margin="18,10,0,0"/>
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Startup apps"/><TextBlock Style="{StaticResource Lead}" Text="Fewer apps here, a faster start. One you switch off stays installed."/></StackPanel></DockPanel>
          <TextBlock x:Name="StartNote" DockPanel.Dock="Top" Style="{StaticResource Muted}" Text="Reading the list" Margin="0,0,12,14"/><ItemsControl x:Name="StartGroups" Style="{StaticResource Long}" ItemTemplate="{StaticResource GroupSwitch}"/></DockPanel>

        <!-- bloatware -->
        <DockPanel x:Name="P_bloat" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18">
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Bloatware"/><TextBlock Style="{StaticResource Lead}" Text="Apps that came with the PC. They go for your account only, and most can be put back below."/></StackPanel></DockPanel>
          <Border DockPanel.Dock="Bottom" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Padding="0,12" Margin="0,0,12,0"><DockPanel><Button x:Name="BloatGo" DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="bloat:remove" Content="Remove" IsEnabled="False" Margin="14,0,0,0"/>
            <TextBlock Style="{StaticResource Muted}" VerticalAlignment="Center" Text="The Store, Xbox apps, Photos, Calculator and other apps Windows or games need are never listed."/></DockPanel></Border>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16"><TextBlock x:Name="BloatNote" Style="{StaticResource Muted}" Text="Looking for preinstalled apps" Margin="0,0,0,14"/><ItemsControl x:Name="BloatGroups" Focusable="False" ItemTemplate="{StaticResource GroupPick}"/><ItemsControl x:Name="BloatBack" Focusable="False" ItemTemplate="{StaticResource GroupAct}"/></StackPanel></ScrollViewer></DockPanel>

        <!-- games -->
        <DockPanel x:Name="P_games" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18">
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Games"/><TextBlock Style="{StaticResource Lead}" Text="For when a game stutters, will not start, or could look and run better."/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16">
            <Border><StackPanel>
              <DockPanel Margin="0,0,0,14"><Button x:Name="SlowBtn" DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="slow:scan" Content="Measure" Margin="18,0,0,0"/><StackPanel VerticalAlignment="Center"><TextBlock Style="{StaticResource H2}" Text="What is slowing this PC down right now"/><TextBlock x:Name="SlowNote" Style="{StaticResource Muted}" Text="Measures every app for two seconds. Do it while the game is running."/></StackPanel></DockPanel>
              <Border x:Name="SlowPanel" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Visibility="Collapsed"><StackPanel>
                <Border Style="{StaticResource Row}" Padding="2,8"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="90"/><ColumnDefinition Width="100"/><ColumnDefinition Width="110"/><ColumnDefinition Width="96"/></Grid.ColumnDefinitions>
                  <TextBlock Style="{StaticResource Muted}" Text="App"/><TextBlock Grid.Column="1" Style="{StaticResource Muted}" Text="CPU" HorizontalAlignment="Right"/><TextBlock Grid.Column="2" Style="{StaticResource Muted}" Text="RAM" HorizontalAlignment="Right"/><TextBlock Grid.Column="3" Style="{StaticResource Muted}" Text="Graphics card" HorizontalAlignment="Right"/></Grid></Border>
                <ItemsControl x:Name="SlowRows" Focusable="False" ItemTemplate="{StaticResource SlowRow}"/></StackPanel></Border></StackPanel></Border>
            <DockPanel Margin="0,26,0,12"><Button DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="files:scan" Content="Check again" VerticalAlignment="Center"/><Button x:Name="FilesFix" DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="files:fix" Content="Install what is missing" Visibility="Collapsed" Margin="0,0,6,0"/><StackPanel><TextBlock Style="{StaticResource H2}" Text="Files that games need"/><TextBlock x:Name="FilesNote" Style="{StaticResource Muted}" Text="Checking Visual C++ and DirectX"/></StackPanel></DockPanel>
            <Border Style="{StaticResource List}" Padding="0,4,0,0"><ItemsControl x:Name="FilesRows" Focusable="False" ItemTemplate="{StaticResource FileRow}"><ItemsControl.ItemsPanel><ItemsPanelTemplate><UniformGrid Columns="{DynamicResource nCols}"/></ItemsPanelTemplate></ItemsControl.ItemsPanel></ItemsControl></Border>
            <DockPanel Margin="0,26,0,0"><Button x:Name="GuideOpen" DockPanel.Dock="Right" Tag="guide:open" Content="Open the driver app" Visibility="Collapsed"/><StackPanel><TextBlock Style="{StaticResource H2}" Text="Graphics card guide"/><TextBlock Style="{StaticResource Muted}" Text="What to pick in your card's own app. Nothing is changed from here."/></StackPanel></DockPanel>
            <WrapPanel x:Name="GuideTabs" Margin="0,12,0,6"/>
            <Border Style="{StaticResource List}" Padding="0,0,0,6"><ItemsControl x:Name="GuideRows" Focusable="False" ItemTemplate="{StaticResource GuideRow}"/></Border>
          </StackPanel></ScrollViewer></DockPanel>

        <!-- internet -->
        <DockPanel x:Name="P_net" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,22">
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Internet"/><TextBlock Style="{StaticResource Lead}" Text="See where lag comes from, and pick your DNS."/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,20">
            <DockPanel Margin="0,0,0,12"><Button x:Name="NetBtn" DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="net:test" Content="Test my ping" Margin="18,0,0,0"/>
              <StackPanel VerticalAlignment="Center"><TextBlock Style="{StaticResource H2}" Text="Ping to Europe"/><TextBlock x:Name="NetNote" Style="{StaticResource Muted}" Text="Measures the way to servers in five European cities, the same ones for everyone. Takes about 7 seconds."/></StackPanel></DockPanel>
            <Border x:Name="NetPanel" Style="{StaticResource List}" Visibility="Collapsed"><StackPanel>
              <ItemsControl x:Name="NetPlaces" Focusable="False" ItemTemplate="{StaticResource PlaceRow}" Margin="0,8,0,6"/>
              <TextBlock x:Name="NetFacts" Style="{StaticResource Muted}" Margin="2,0,0,12"/>
              <Border Style="{StaticResource List}"><ItemsControl x:Name="NetRows" Focusable="False" ItemTemplate="{StaticResource CheckRow}"/></Border></StackPanel></Border>
            <DockPanel Margin="0,30,0,12"><StackPanel DockPanel.Dock="Right" Orientation="Horizontal"><Button Style="{StaticResource Quiet}" Tag="dns:flush" Content="Flush DNS" ToolTip="Forgets the addresses Windows remembered. Fixes a site that moved and will not load."/><Button Tag="dns:speed" Content="Test the speed of each" Margin="6,0,0,0"/></StackPanel>
              <StackPanel><TextBlock Style="{StaticResource H2}" Text="DNS"/><TextBlock x:Name="DnsNote" Style="{StaticResource Muted}" Text="Reading your DNS"/></StackPanel></DockPanel>
            <Border Style="{StaticResource List}"><ItemsControl x:Name="DnsRows" Focusable="False" ItemTemplate="{StaticResource ActRow}"/></Border>
            <TextBlock Style="{StaticResource Muted}" Margin="2,12,0,0" MaxWidth="680" HorizontalAlignment="Left" Text="A faster DNS opens websites and launchers a bit sooner. It does not change your ping in a game."/>
          </StackPanel></ScrollViewer></DockPanel>

        <!-- repair -->
        <DockPanel x:Name="P_repair" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18">
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Repair"/><TextBlock Style="{StaticResource Lead}" Text="Fixes for common Windows problems. Each one says what it does before it starts."/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16">
            <Border Margin="0,0,0,30"><DockPanel><Button DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="health:ask" Content="Start the scan" Margin="20,0,0,0"/>
              <StackPanel><TextBlock Style="{StaticResource H2}" Text="Windows health scan"/><TextBlock Style="{StaticResource Muted}" MaxWidth="600" HorizontalAlignment="Left" Margin="0,2,0,0" Text="Checks every Windows file with Windows' own tool (sfc /scannow) and replaces damaged ones. DISM only runs when it is needed. Takes 5 to 15 minutes, and you can keep using the PC."/>
                <TextBlock x:Name="HealthLast" Style="{StaticResource Muted}" Margin="0,6,0,0"/></StackPanel></DockPanel></Border>
            <ItemsControl x:Name="RepairGroups" Focusable="False" ItemTemplate="{StaticResource GroupAct}"/></StackPanel></ScrollViewer></DockPanel>

        <!-- windows -->
        <DockPanel x:Name="P_windows" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18">
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Windows"/><TextBlock Style="{StaticResource Lead}" Text="Updates, extra features and the classic settings windows."/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16"><ItemsControl x:Name="UpdGroups" Focusable="False" ItemTemplate="{StaticResource GroupAct}"/><ItemsControl x:Name="FeatGroups" Focusable="False" ItemTemplate="{StaticResource GroupSwitch}"/>
            <TextBlock Style="{StaticResource H2}" Text="Classic settings windows"/><WrapPanel x:Name="PanelBtns" Margin="0,12,-8,0"/></StackPanel></ScrollViewer></DockPanel>

        <!-- about -->
        <DockPanel x:Name="P_about" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18">
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="About and settings"/><TextBlock x:Name="AboutVer" Style="{StaticResource Lead}"/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16"><ItemsControl x:Name="AboutGroups" Focusable="False" ItemTemplate="{StaticResource GroupAct}"/></StackPanel></ScrollViewer></DockPanel>
      </Grid>

      <!-- the job that is running -->
      <Border x:Name="JobBar" Grid.Row="2" Visibility="Collapsed" Background="{DynamicResource cPanel}" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Padding="38,13,38,15"><StackPanel>
        <DockPanel><StackPanel DockPanel.Dock="Right" Orientation="Horizontal"><Button x:Name="JobList" Style="{StaticResource Quiet}" Tag="job:list" Content="Open as a text file" Visibility="Collapsed"/><Button x:Name="JobMore" Style="{StaticResource Quiet}" Tag="job:more" Content="Show details"/><Button x:Name="JobStop" Tag="job:stop" Content="Stop" Margin="6,0,0,0"/></StackPanel>
          <StackPanel VerticalAlignment="Center" Margin="0,0,20,0"><DockPanel><TextBlock x:Name="JobPct" DockPanel.Dock="Right" FontWeight="SemiBold"/><TextBlock x:Name="JobText" FontWeight="SemiBold" TextWrapping="NoWrap" TextTrimming="CharacterEllipsis"/></DockPanel><ProgressBar x:Name="JobProg" Maximum="100" Margin="0,8,0,0"/></StackPanel></DockPanel>
        <ListBox x:Name="JobLog" Visibility="Collapsed" Height="150" Margin="0,12,0,0" SelectionMode="Extended" FontFamily="Cascadia Mono, Consolas" FontSize="13" Foreground="{DynamicResource cText}" Background="{DynamicResource cBg}" BorderBrush="{DynamicResource cLine}" AutomationProperties.Name="Details" ScrollViewer.HorizontalScrollBarVisibility="Disabled" VirtualizingPanel.IsVirtualizing="True" VirtualizingPanel.VirtualizationMode="Recycling" VirtualizingPanel.ScrollUnit="Item">
          <ListBox.Template><ControlTemplate TargetType="ListBox"><Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="10"><ScrollViewer x:Name="Scroll" Focusable="False" CanContentScroll="True" Padding="10,8"><ItemsPresenter/></ScrollViewer></Border></ControlTemplate></ListBox.Template>
          <ListBox.ItemTemplate><DataTemplate><TextBlock Text="{Binding Mode=OneTime}" TextWrapping="Wrap" LineHeight="19"/></DataTemplate></ListBox.ItemTemplate>
          <ListBox.ItemContainerStyle><Style TargetType="ListBoxItem"><Setter Property="FocusVisualStyle" Value="{x:Null}"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem"><Border x:Name="B" Background="Transparent" Padding="4,0"><ContentPresenter/></Border><ControlTemplate.Triggers><Trigger Property="IsSelected" Value="True"><Setter TargetName="B" Property="Background" Value="{DynamicResource cHover}"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style></ListBox.ItemContainerStyle></ListBox></StackPanel></Border>

      <!-- short message -->
      <Border x:Name="Toast" Grid.Row="1" Visibility="Collapsed" HorizontalAlignment="Center" VerticalAlignment="Bottom" Margin="36,0,36,100" Cursor="Hand" ToolTip="Click to hide" Padding="18,12" CornerRadius="8" Background="{DynamicResource cText}" MaxWidth="640"><TextBlock x:Name="ToastText" Foreground="{DynamicResource cBg}"/></Border>
    </Grid>

    <!-- question -->
    <Grid x:Name="Ask" Grid.ColumnSpan="2" Visibility="Collapsed" Background="{DynamicResource cShade}" Panel.ZIndex="20" FocusManager.IsFocusScope="True" KeyboardNavigation.TabNavigation="Cycle" KeyboardNavigation.DirectionalNavigation="Contained" KeyboardNavigation.ControlTabNavigation="Cycle">
      <Border x:Name="AskBox" Focusable="True" KeyboardNavigation.IsTabStop="False" FocusVisualStyle="{x:Null}" Style="{StaticResource Panel}" CornerRadius="12" MaxWidth="620" MinWidth="440" MaxHeight="620" HorizontalAlignment="Center" VerticalAlignment="Center" Padding="30,26" Margin="30,50"><DockPanel>
        <TextBlock x:Name="AskTitle" DockPanel.Dock="Top" Style="{StaticResource H1}" FontSize="20"/>
        <StackPanel DockPanel.Dock="Bottom" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,22,0,0"><Button x:Name="AskNo" Tag="ask:no" Content="Cancel" Padding="18,10"/><Button x:Name="AskAlt" Tag="ask:alt" Margin="8,0,0,0" Padding="18,10" Visibility="Collapsed"/><Button x:Name="AskYes" Style="{StaticResource PrimaryPlain}" Tag="ask:yes" Margin="8,0,0,0"/></StackPanel>
        <CheckBox x:Name="AskOpt" DockPanel.Dock="Bottom" Margin="0,16,0,0" Visibility="Collapsed"/>
        <ScrollViewer x:Name="AskScroll" Style="{StaticResource Page}" Focusable="True" Margin="0,8,-14,0"><StackPanel Margin="0,0,14,0"><TextBlock x:Name="AskText" LineHeight="22" Foreground="{DynamicResource cMuted}"/>
          <Border x:Name="AskPanel" Margin="0,16,0,0" Style="{StaticResource List}" Visibility="Collapsed"><ItemsControl x:Name="AskRows" Focusable="False" ItemTemplate="{StaticResource CheckRow}"/></Border></StackPanel></ScrollViewer></DockPanel></Border>
      <Button Style="{StaticResource Cap}" Tag="win:close" Content="&#xE8BB;" HorizontalAlignment="Right" VerticalAlignment="Top" AutomationProperties.Name="Close"/></Grid>
  </Grid>
</Window>
'@

# ------------------------------------------------------------ background work --

# The window never waits: every job runs in the background, in a "lane" that
# has its own copy of this file's functions. Jobs that change something share
# one lane (main), so two changes never run at the same time.
# What the functions print goes to the job bar and its details.
$script:WorkerCode = @'
function Show-Progress([int]$Done, [int]$Total, [string]$Label) {
    $global:RigCareJob.Pct = [math]::Min(100, [int](100 * $Done / [math]::Max(1, $Total)))
    if ($Label) { $global:RigCareJob.Label = $Label }
}
function Clear-ProgressLine { }
function Write-JobLog([string]$Text) { if ($Text) { $global:RigCareJob.Log.Enqueue($Text) } }
function Say([string]$Text = '', [string]$Color = 'Gray') { Write-JobLog $Text.Trim() }
function Say-Parts { $t = ''; for ($i = 0; $i -lt $args.Count; $i += 2) { $t += [string]$args[$i] }; Write-JobLog $t.Trim() }
function Write-Host { }
function Test-JobStop([string]$When) { return ($global:RigCareJob.Stop -ge $(if ($When -eq 'now') { 2 } else { 1 })) }
'@

$script:LaneCode = @'
param($Job, $Text, $Worker, $Shared)
$global:RigCareJob = $Job
try {
    if (-not $global:RigCareReady) {
        . ([ScriptBlock]::Create($Text))
        . ([ScriptBlock]::Create($Worker))
        $global:RigCareReady = $true
    }
    if ($Shared.U) { $script:U = $Shared.U; $script:StateFile = $Shared.StateFile }
    if ($Shared.Con) { $script:Con = $Shared.Con }
    $Job.Result = & ([ScriptBlock]::Create($Job.Code)) $Job.Data
} catch { $Job.Error = $_.Exception.Message }
'@

# Con: the hidden console this window runs in, winget shows its progress there
$script:Shared = [hashtable]::Synchronized(@{ U = $null; StateFile = ''; Con = $(if ($Host.Name -eq 'ConsoleHost') { $Host.UI.RawUI } else { $null }) })
$script:Lanes = [ordered]@{ first = $null; main = $null; look = $null; apps = $null; icons = $null; scan = $null }
$script:Waiting = New-Object System.Collections.Generic.List[object]

function New-LaneRunspace {
    $iss = [Management.Automation.Runspaces.InitialSessionState]::CreateDefault2()
    $iss.ExecutionPolicy = 'Bypass'
    $rs = [RunspaceFactory]::CreateRunspace($iss)
    $rs.ApartmentState = 'STA'; $rs.ThreadOptions = 'ReuseThread'
    $rs.Open()
    return $rs
}

# Starts a job. $Code runs in the background and gets $Data as its argument;
# $Done runs in the window with the result. Lanes: main (changes things, shown
# in the job bar), look (only reads), apps (asks winget), icons (gets the app logos),
# scan (the virus scan, which can take hours).
function Start-Work([string]$Name, [string]$Code, $Data, [scriptblock]$Done, [string]$Lane = 'main', [scriptblock]$Failed = $null, $Tag = $null) {
    $job = [hashtable]::Synchronized(@{ Name = $Name; Code = $Code; Data = $Data; Pct = -1; Label = $Name; Stop = 0; Result = $null; Error = ''
                                        Log = (New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]') })
    $w = [pscustomobject]@{ Job = $job; Lane = $Lane; Done = $Done; Failed = $Failed; Tag = $Tag; Ps = $null; Handle = $null; Since = $null; Told = $false; Page = $script:PageNow; Lines = (New-Object 'System.Collections.ObjectModel.ObservableCollection[string]') }
    $script:Waiting.Add($w)
    Step-Work
    return $w
}

function Test-Working([string]$Lane = 'main') {
    if ($script:Lanes[$Lane] -and $script:Lanes[$Lane].Work) { return $true }
    return (@($script:Waiting | Where-Object { $_.Lane -eq $Lane }).Count -gt 0)
}

# Called 10 times a second: takes finished jobs, starts waiting ones, draws the job bar
function Step-Work {
    foreach ($name in @($script:Lanes.Keys)) {
        $lane = $script:Lanes[$name]
        if ($lane -and $lane.Work) {
            $w = $lane.Work
            $line = $null
            while ($w.Job.Log.TryDequeue([ref]$line)) { $w.Lines.Add($line) }
            if (-not $w.Handle.IsCompleted) { continue }
            $lane.Work = $null
            try { [void]$w.Ps.EndInvoke($w.Handle) } catch { $w.Job.Error = $_.Exception.Message }
            try { $w.Ps.Dispose() } catch {}
            if ($name -eq 'main') { $script:LastLog = $w.Lines }
            try {
                if ($w.Job.Error) {
                    if ($w.Failed) { & $w.Failed $w.Job.Error $w.Tag }
                    elseif ($name -eq 'main') { Show-Ask -Title ($w.Job.Name + ' did not finish') -Text (Get-Sentence $w.Job.Error) }
                    else {
                        Show-Toast ('That did not work: ' + $w.Job.Error)
                        # The page this reading was for reads again on the next visit, wherever someone was when it started
                        $page = @{ 'Measuring what can go' = 'clean'; 'Looking for bloatware' = 'bloat'; 'Checking game files' = 'games'; 'Reading the DNS' = 'net'; 'Reading Windows settings' = 'windows' }[$w.Job.Name]
                        if (-not $page) { $page = $w.Page }
                        if ($page -and $page -ne 'tweaks') { $script:Seen[$page] = $false }
                    }
                }
                elseif ($w.Done) { & $w.Done $w.Job.Result $w.Tag }
            } catch { Show-Toast ('Something went wrong: ' + $_.Exception.Message) }
        }
        # Until it is known whose PC this is, only that first question runs
        if (-not $script:Shared.U -and $name -ne 'first') { continue }
        # Nothing new starts while Windows is counting down to a restart
        if ($name -eq 'main' -and $script:RestartSoon) { continue }
        $next = $null
        foreach ($x in $script:Waiting) { if ($x.Lane -eq $name) { $next = $x; break } }
        # What was just done above can have started the next one already
        if (-not $next -or ($script:Lanes[$name] -and $script:Lanes[$name].Work)) { continue }
        [void]$script:Waiting.Remove($next)
        if (-not $script:Lanes[$name]) { $script:Lanes[$name] = [pscustomobject]@{ Rs = (New-LaneRunspace); Work = $null } }
        $ps = [PowerShell]::Create()
        $ps.Runspace = $script:Lanes[$name].Rs
        [void]$ps.AddScript($script:LaneCode).AddArgument($next.Job).AddArgument($script:OwnText).AddArgument($script:WorkerCode).AddArgument($script:Shared)
        $next.Ps = $ps
        $script:Lanes[$name].Work = $next
        $next.Since = Get-Date
        $next.Handle = $ps.BeginInvoke()
    }
    Update-JobBar
    # Reading usually takes seconds. When a part of Windows does not answer, say it once.
    foreach ($name in 'first', 'look') {
        $x = if ($script:Lanes[$name]) { $script:Lanes[$name].Work } else { $null }
        if ($x -and -not $x.Told -and ((Get-Date) - $x.Since).TotalSeconds -gt 60) {
            $x.Told = $true
            Show-Toast ('"{0}" takes longer than usual on this PC. It goes on by itself. If nothing happens for some minutes, restart the PC and open RigCare again.' -f $x.Job.Name) 30
        }
    }
}

# The change that is running now, or the next one that waits
function Get-WorkName {
    if ($script:Lanes.main -and $script:Lanes.main.Work) { return [string]$script:Lanes.main.Work.Job.Name }
    $x = @($script:Waiting | Where-Object { $_.Lane -eq 'main' })[0]
    return $(if ($x) { [string]$x.Job.Name } else { '' })
}

# The details of a job. New lines come in at the bottom, unless someone scrolled up to read.
function Set-JobLog($Lines, [switch]$Top) {
    $new = -not [object]::ReferenceEquals($UI.JobLog.ItemsSource, $Lines)
    if ($new) { $UI.JobLog.ItemsSource = $Lines; $script:LogEnd = $true }
    [void]$UI.JobLog.ApplyTemplate()
    $s = $UI.JobLog.Template.FindName('Scroll', $UI.JobLog)
    if (-not $s) { return }
    if ($Top) { $script:LogEnd = $false; $s.ScrollToTop(); return }
    # Its size before the new lines were measured (it counts in lines): was the end in view?
    if (-not $new) { $script:LogEnd = ($s.VerticalOffset -ge $s.ScrollableHeight - 2) }
    if ($script:LogEnd) { $s.ScrollToEnd() }
}

# The list of what the last cleanup deleted, from its result
function Show-CleanList {
    if (-not $script:CleanLog) { return }
    $UI.JobBar.Visibility = 'Visible'; $UI.JobLog.Visibility = 'Visible'; $UI.JobMore.Content = 'Hide details'
    $UI.JobList.Visibility = Get-Vis $script:CleanList
    # Something else is running already: its own details stay
    if ($script:Lanes.main -and $script:Lanes.main.Work) { return }
    $UI.JobText.Text = 'What the last cleanup deleted'; $UI.JobPct.Text = ''; Set-Bar $UI.JobProg 100; $UI.JobProg.Visibility = 'Collapsed'
    $UI.JobStop.Content = 'Close'; $UI.JobStop.IsEnabled = $true
    $UI.JobLog.Height = [math]::Max(150, [math]::Min(340, [int]($UI.Root.ActualHeight * 0.4)))
    Set-JobLog $script:CleanLog -Top
    [void]$UI.JobLog.Focus()
}

function Copy-JobLog {
    $l = @($UI.JobLog.SelectedItems | ForEach-Object { ([string]$_).Trim() })
    if ($l.Count -eq 0) { return }
    try { [Windows.Clipboard]::SetText($l -join "`r`n"); Show-Toast $(if ($l.Count -eq 1) { '1 line copied.' } else { '{0} lines copied.' -f $l.Count }) 3 } catch { Show-Toast 'Another program is using the clipboard. Try again.' }
}

function Update-JobBar {
    $main = if ($script:Lanes.main) { $script:Lanes.main.Work } else { $null }
    if (-not $main) {
        if ($UI.JobBar.Visibility -ne 'Collapsed' -and $UI.JobLog.Visibility -ne 'Visible') { $UI.JobBar.Visibility = 'Collapsed' }
        if ($script:BarFor) {
            $script:BarFor = $null
            $UI.JobText.Text = 'Done'; $UI.JobPct.Text = ''; Set-Bar $UI.JobProg 100; $UI.JobStop.Content = 'Close'; $UI.JobStop.IsEnabled = $true
            Set-JobLog $script:LastLog
        }
        return
    }
    if ($script:BarFor -ne $main) {
        $script:BarFor = $main; $script:BarSince = Get-Date; $script:BarLen = -1; $UI.JobProg.Visibility = 'Visible'
        $UI.JobStop.Content = 'Stop'; $UI.JobStop.IsEnabled = $true
        $UI.JobList.Visibility = 'Collapsed'; $UI.JobLog.Height = 150
    }
    # Very short jobs (one switch) do not flash the bar
    if ($UI.JobBar.Visibility -ne 'Visible' -and ((Get-Date) - $script:BarSince).TotalMilliseconds -gt 350) { $UI.JobBar.Visibility = 'Visible'; Start-Move $UI.JobBar 180 -Y 16 -Fade 0 }
    $more = @($script:Waiting | Where-Object { $_.Lane -eq 'main' }).Count
    $t = [string]$main.Job.Label
    if ($main.Job.Stop -eq 1) { $t = 'Stopping after this step: ' + $t } elseif ($main.Job.Stop -ge 2) { $t = 'Stopping' }
    if ($more -gt 0) { $t += '   (' + $more + ' waiting)' }
    if ($UI.JobText.Text -ne $t) { $UI.JobText.Text = $t }
    $p = [int]$main.Job.Pct
    $t = if ($p -ge 0) { "$p%" } else { '' }
    if ($UI.JobPct.Text -ne $t) { $UI.JobPct.Text = $t }
    Set-Bar $UI.JobProg ([math]::Max(0, $p))
    if ($UI.JobLog.Visibility -eq 'Visible' -and $main.Lines.Count -ne $script:BarLen) {
        $script:BarLen = $main.Lines.Count
        Set-JobLog $main.Lines
    }
}

# -------------------------------------------------------------- small helpers --

# One line of a list: a table of values that tells the window when one of them
# changes, so the line on the screen changes too
$script:RowClass = @'
class RigRow : System.Collections.Hashtable, System.ComponentModel.INotifyPropertyChanged {
    hidden [System.ComponentModel.PropertyChangedEventHandler] $Seen
    RigRow([System.Collections.IDictionary]$All) : base($All, [System.Collections.IEqualityComparer][StringComparer]::OrdinalIgnoreCase) { }
    [void] add_PropertyChanged([System.ComponentModel.PropertyChangedEventHandler]$h) { $this.Seen = [Delegate]::Combine($this.Seen, $h) }
    [void] remove_PropertyChanged([System.ComponentModel.PropertyChangedEventHandler]$h) { $this.Seen = [Delegate]::Remove($this.Seen, $h) }
    [void] set_Item([object]$k, [object]$v) {
        ([System.Collections.Hashtable]$this).set_Item($k, $v)
        if ($this.Seen) { $this.Seen.Invoke($this, [System.ComponentModel.PropertyChangedEventArgs]::new('Item[]')) }
    }
    # Several values in one go: the screen is told only once
    [void] Put([System.Collections.IDictionary]$All) {
        foreach ($k in $All.Keys) { ([System.Collections.Hashtable]$this).set_Item($k, $All[$k]) }
        if ($this.Seen) { $this.Seen.Invoke($this, [System.ComponentModel.PropertyChangedEventArgs]::new('Item[]')) }
    }
}
[RigRow]
'@
$script:RowType = $null

# What every line has. Its picture is a logo (Icon), or an icon (Glyph), or a letter.
$script:RowStart = @{ Name = ''; Text = ''; Badge = ''; BadgeKind = ''; Cmd = ''; CmdText = ''; Cmd2 = ''; Cmd2Text = ''; Kind = ''; Size = ''
                      Can = $true; Last = $false; On = $false; Sel = $false; Glyph = ''; Letter = ''; Icon = $null; LetterVis = 'Visible' }

function New-UiRow([hashtable]$Values) {
    if (-not $script:RowType) { $script:RowType = & ([ScriptBlock]::Create($script:RowClass)) }
    # Everything goes into a plain table first: that is many times faster than one value after the other
    $r = $script:RowStart.Clone()
    foreach ($k in $Values.Keys) { $r[$k] = $Values[$k] }
    $r['PicVis'] = if ($r['Glyph'] -or $r['Letter'] -or $r['Icon']) { 'Visible' } else { 'Collapsed' }
    foreach ($k in 'Cmd', 'Cmd2') { $r[$k + 'Vis'] = if ($r[$k + 'Text']) { 'Visible' } else { 'Collapsed' } }
    $r['TextVis'] = if ($r['Text']) { 'Visible' } else { 'Collapsed' }
    return $script:RowType::new($r)
}

# The list a window control shows: the plain rows, and the last one knows it is the last
function Get-RowArray($Rows) {
    $list = New-Object System.Collections.Generic.List[object]
    foreach ($r in @($Rows)) { if ($null -ne $r) { $list.Add($r.PSObject.BaseObject) } }
    for ($i = 0; $i -lt $list.Count; $i++) { if ($list[$i] -is $script:RowType) { $z = ($i -eq $list.Count - 1); if ($list[$i]['Last'] -ne $z) { $list[$i]['Last'] = $z } } }
    return , $list.ToArray()
}

# Search: every word that was typed is in one of the texts
function Test-Match([string[]]$Texts, [string]$Words) {
    foreach ($word in $Words.Split([char[]]' ', [StringSplitOptions]::RemoveEmptyEntries)) {
        $hit = $false
        foreach ($t in $Texts) { if ($t -and $t.IndexOf($word, [StringComparison]::OrdinalIgnoreCase) -ge 0) { $hit = $true; break } }
        if (-not $hit) { return $false }
    }
    return $true
}

function Get-Vis($Show) { if ($Show) { return 'Visible' } else { return 'Collapsed' } }

function New-UiGroup([string]$Name, $Rows, [string]$Text = '') {
    $l = Get-RowArray $Rows
    return (New-UiRow @{ Name = $Name; Text = $Text; NameVis = (Get-Vis $Name); Rows = $l; All = $l; Glyph = (Get-Glyph 'group' $Name); AllText = ''; AllVis = 'Collapsed'; Edge = '0,1,0,0'; Gap = '0,0,0,30' })
}

# The icons of the lists: the first line that fits the name decides. All of them are in
# the icon font of Windows 11 and in the one of Windows 10.
$script:Glyphs = @{
    group = @(@('^Games and speed|^Game launchers', 0xE7FC), @('^Ads', 0xE789), @('^Privacy', 0xE72E), @('^Search', 0xE721), @('^AI( apps)?$', 0xE99A), @('^Taskbar', 0xE90E), @('^File Explorer', 0xEC50), @('^Look and feel|^Creative|^Colors', 0xE790), @('^Animations', 0xE714), @('^Windows and power', 0xE945),
              @('^Browsers$', 0xE774), @('^Browsers, ', 0xE71D), @('^Gaming tools', 0xEC4A), @('^Chat', 0xE8F2), @('^Music', 0xE8D6), @('^Office', 0xE8A5), @('^Utilities', 0xEC7A), @('^PC check', 0xE9D9), @('^Security|safe$|^Better left', 0xEA18), @('^Coding', 0xE943), @('^Files games', 0xE7B8),
              @('^Desktop and Windows|^Windows$', 0xE7F4), @('^Internet', 0xE774), @('^Check the hardware', 0xE950), @('^Windows updates', 0xE895), @('^Extra Windows', 0xEA86), @('^Your choice', 0xE9D5), @('^Most people', 0xE74D), @('^Removed', 0xE7A7), @('^This app', 0xE946), @('^Tips', 0xE82F))
    clean = @(@('^Temp files', 0xE8B7), @('^Installer temp|update files|installer files|^Roblox', 0xE896), @('^Windows Update|^Delivery|^Old update|^Deep', 0xE895), @('^Crash', 0xEBE8), @('shader', 0xF211), @('^Recycle', 0xE74D), @('replays', 0xE714), @('Discord', 0xE8F2), @('Steam|Epic|Minecraft|Medal|Overwolf', 0xE7FC), @('VS Code', 0xE943), @('cache', 0xE774), @('.', 0xE8B7))
    bloat = @(@('News', 0xE8A1), @('Weather', 0xE706), @('^Tips', 0xE82F), @('Solitaire|Candy|Bubble|March|Royal|Hidden|Farm|Slots', 0xE7FC), @('People|Family|Facebook|Instagram|Twitter|LinkedIn', 0xE716), @('Feedback', 0xED15), @('^Maps', 0xE707), @('Movies|Clipchamp|Netflix|Disney|Prime|Hulu|TikTok', 0xE8B2), @('Office', 0xE8A5), @('Automate', 0xE8EE), @('Cortana|Copilot', 0xE99A), @('Dev Home', 0xE943),
              @('Mail|Outlook', 0xE715), @('Skype', 0xE717), @('Teams|Messaging', 0xE8F2), @('Paint|Picsart', 0xE790), @('3D|Reality', 0xF158), @('Mobile|Phone', 0xE8EA), @('Bing', 0xE721), @('Help|Assist', 0xE9CE), @('To Do', 0xE9D5), @('Duolingo', 0xE7BE), @('Pay$', 0xE8EC))
    id    = @(@('^explorer$', 0xE90E), @('^icons$', 0xE8B9), @('^start$', 0xE721), @('^clock$', 0xE823), @('^printer$', 0xE749), @('^store$', 0xE719), @('^update$', 0xE895), @('^network$', 0xE839), @('^winget$', 0xE896), @('^disk$', 0xEDA2), @('^memory$', 0xE964), @('^recovery$', 0xE777), @('^bios$', 0xE950),
              @('^default$', 0xE895), @('^security$|^quad9$', 0xEA18), @('^pause7$', 0xE769), @('^pause35$', 0xE787), @('^sandbox$', 0xF158), @('^wsl$', 0xE756), @('^hyperv$', 0xE977), @('^vmp$', 0xE8EA), @('^net35$', 0xE943), @('^directplay$', 0xE7FC),
              @('^auto$', 0xE968), @('^cloudflare$', 0xE753), @('^google$', 0xE774), @('^old$', 0xE81C), @('^light$', 0xE706), @('^dark$', 0xE708), @('^windows$', 0xE770))
    panel = @(@('^Control Panel', 0xE9F5), @('^Programs', 0xE71D), @('^Network', 0xE839), @('^Power', 0xE945), @('^Sound', 0xE767), @('^Mouse', 0xE962), @('^Date', 0xE823), @('^Region', 0xE774), @('^Advanced', 0xE9E9), @('^System Restore', 0xE777), @('^Device', 0xF211), @('^Disk', 0xEDA2), @('^Services', 0xE835), @('^Task Sch', 0xE787), @('^Event', 0xE8A5), @('^Reliability', 0xE95E),
              @('^Resource', 0xE9D9), @('^System info', 0xE946), @('^DirectX', 0xE7FC), @('^Indexing', 0xE721), @('^Taskbar', 0xE90E), @('^Active', 0xE823), @('^Storage', 0xEDA2), @('^All', 0xE8FD))
}
function Get-Glyph([string]$Kind, [string]$Name) {
    if ($Name) { foreach ($x in $script:Glyphs[$Kind]) { if ($Name -match $x[0]) { return [string][char]$x[1] } } }
    return ''
}

function Set-Rows($Control, $Rows, [switch]$Top) {
    $l = Get-RowArray $Rows
    if ($Control.Tag -eq 'long') { $l = Get-Pieces $l }
    if ($Top) { Reset-Long $Control }
    # Not from an "if" in one go: a list with one line would come out as that line
    $Control.ItemsSource = $l
}

# To the top first and only then other lines: a long list that gets them while it stands
# further down can stay somewhere in the middle
function Reset-Long($Control) {
    [void]$Control.ApplyTemplate()
    $s = $Control.Template.FindName('Scroll', $Control)
    if ($s -and $s.VerticalOffset -ne 0) { $s.ScrollToTop(); $Control.UpdateLayout() }
}

# The same lines in the same order as on the screen?
function Test-SameRows($A, $B) {
    if ($null -eq $A -or $null -eq $B -or $A.Count -ne $B.Count) { return $false }
    for ($i = 0; $i -lt $A.Count; $i++) { if (-not [object]::ReferenceEquals($A[$i], $B[$i])) { return $false } }
    return $true
}

# A long list is drawn piece by piece, only what is on the screen. So its groups are cut into
# pieces of four lines, which together look like one list.
function Get-Pieces($Groups) {
    $out = New-Object System.Collections.Generic.List[object]
    foreach ($g in $Groups) {
        $all = $g['All']; $n = $all.Count
        for ($i = 0; $i -lt $n; $i += 4) {
            $end = [math]::Min($i + 4, $n); $first = ($i -eq 0); $last = ($end -eq $n)
            $x = if ($first) { $g } else { @{ NameVis = 'Collapsed' } }
            $x['Rows'] = [object[]]$all[$i..($end - 1)]
            $x['Edge'] = '0,{0},0,0' -f [int]$first
            $x['Gap'] = '0,0,12,{0}' -f $(if ($last) { 30 } else { 0 })
            $out.Add($x.PSObject.BaseObject)
        }
    }
    return , $out.ToArray()
}

# ------------------------------------------------------------- select all --

# The lines that can be ticked right now: not an app that is open, being installed, or up to date
function Get-CanPick($Rows) {
    foreach ($r in $Rows) { if ($r['Can'] -and -not $r['Busy'] -and (-not $r['Have'] -or $r['New'])) { $r } }
}

# What the button says: tick them all, or untick them all when they all are
function Get-AllText($Rows) {
    $can = @(Get-CanPick $Rows)
    if ($can.Count -lt 2) { return '' }
    foreach ($r in $can) { if (-not $r['Sel']) { return 'Select all' } }
    return 'Unselect all'
}

function Set-AllPicks($Rows) {
    $can = @(Get-CanPick $Rows); $on = $false
    foreach ($r in $can) { if (-not $r['Sel']) { $on = $true; break } }
    foreach ($r in $can) { if ([bool]$r['Sel'] -ne $on) { $r['Sel'] = $on } }
}

# The buttons in the headings of the groups
function Update-AllText($Heads) {
    foreach ($h in $Heads) {
        $t = Get-AllText $h['All']
        if ($h['AllText'] -ne $t) { $h.Put(@{ AllText = $t; AllVis = (Get-Vis $t) }) }
    }
}

# ------------------------------------------------------- a click on a card --

# The card or line something is on, but not when it is a button of its own
function Get-Card($Source) {
    for ($e = $Source; $e -and $e -ne $UI.Pages; ) {
        if ($e -is [Windows.Controls.Primitives.ButtonBase]) { return $null }
        if ($e -is [Windows.Controls.Border] -and $e.Tag -eq 'card') { return $e }
        $e = if ($e -is [Windows.Media.Visual]) { [Windows.Media.VisualTreeHelper]::GetParent($e) } else { [Windows.LogicalTreeHelper]::GetParent($e) }
    }
    return $null
}

# The page or long list that something is on, when it is longer than what fits on the screen
function Get-Scroller($Source) {
    for ($e = $Source; $e; ) {
        if ($e -is [Windows.Controls.ScrollViewer]) { if ($e.PanningMode -eq 'VerticalOnly' -and $e.ScrollableHeight -gt 0) { return $e }; return $null }
        $e = if ($e -is [Windows.Media.Visual]) { [Windows.Media.VisualTreeHelper]::GetParent($e) } else { [Windows.LogicalTreeHelper]::GetParent($e) }
    }
    return $null
}

# A named part of the card or line that something is on
function Get-RowPart($On, [string]$Name) {
    $p = $On.TemplatedParent
    if ($p -is [Windows.Controls.ContentPresenter] -and $p.ContentTemplate) { return $p.ContentTemplate.FindName($Name, $p) }
    return $null
}

# The same as a click on its tick box
function Invoke-Card($Card) {
    $row = $Card.DataContext; $box = Get-RowPart $Card 'box'
    if (-not $row -or -not $box -or -not $box.IsEnabled -or $row['Busy']) { return }
    $row['Sel'] = -not $row['Sel']
    Invoke-Command2 ([string]$box.Tag) $row
    Show-Tick $box
}

# --------------------------------------------------------- small movements --

# They only show what changed: a page that opens, a box that was ticked. 2: all of them.
# 1: only soft fades, because Windows has its animations off. 0: none.
$script:Motion = ''
$script:Ease = $null

function Get-Motion {
    # Without the help of a graphics card (a virtual machine, a remote desktop) they would only be slow
    if ($script:Motion -eq 'off' -or ([Windows.Media.RenderCapability]::Tier -shr 16) -lt 1) { return 0 }
    if ($script:Motion -eq 'on' -or [Windows.SystemParameters]::ClientAreaAnimation) { return 2 }
    return 1
}

# Something comes from a little further away (X, Y, Size) or out of nothing (Fade) to where it is already
function Start-Move($On, [int]$Ms, [double]$X = 0, [double]$Y = 0, [double]$Size = 1, [double]$Fade = 1) {
    try {
        $m = Get-Motion
        if (-not $On -or $m -eq 0) { return }
        $go = {
            param($What, $Prop, [double]$From, [double]$To)
            $a = New-Object Windows.Media.Animation.DoubleAnimation $From, $To, ([Windows.Duration][TimeSpan]::FromMilliseconds($Ms))
            # Nothing of it stays when it is over
            $a.FillBehavior = 'Stop'; $a.EasingFunction = $script:Ease
            $What.BeginAnimation($Prop, $a)
        }
        if ($Fade -ne 1) { & $go $On ([Windows.UIElement]::OpacityProperty) $Fade 1 }
        if ($m -lt 2) { return }
        if ($X -or $Y) {
            $t = New-Object Windows.Media.TranslateTransform; $On.RenderTransform = $t
            if ($X) { & $go $t ([Windows.Media.TranslateTransform]::XProperty) $X 0 }
            if ($Y) { & $go $t ([Windows.Media.TranslateTransform]::YProperty) $Y 0 }
        } elseif ($Size -ne 1) {
            $t = New-Object Windows.Media.ScaleTransform; $On.RenderTransform = $t
            & $go $t ([Windows.Media.ScaleTransform]::ScaleXProperty) $Size 1
            & $go $t ([Windows.Media.ScaleTransform]::ScaleYProperty) $Size 1
        }
    } catch {}
}

# A switch slides, a tick pops in
function Show-Tick($Box) {
    $k = $Box.Template.FindName('k', $Box)
    if ($k -is [Windows.Shapes.Ellipse]) { Start-Move $k 170 -X $(if ($Box.IsChecked) { -19 } else { 19 }) }
    elseif ($k -and $Box.IsChecked) { Start-Move $k 170 -Size 0.4 -Fade 0.2 }
}

# The bar moves to its new place instead of jumping there. Backwards (a new job) it jumps.
function Set-Bar($Bar, [double]$To) {
    $from = [double]$Bar.Value
    if ($script:BarTo -eq $To) { return }
    $script:BarTo = $To
    $Bar.BeginAnimation([Windows.Controls.Primitives.RangeBase]::ValueProperty, $null)
    $Bar.Value = $To
    if ($To -le $from -or (Get-Motion) -lt 2) { return }
    $a = New-Object Windows.Media.Animation.DoubleAnimation $from, $To, ([Windows.Duration][TimeSpan]::FromMilliseconds(250))
    $a.FillBehavior = 'Stop'; $a.EasingFunction = $script:Ease
    $Bar.BeginAnimation([Windows.Controls.Primitives.RangeBase]::ValueProperty, $a)
}

# The choice on the page "About and settings"
function Set-MotionChoice([string]$Name) {
    $script:Motion = $Name
    if (-not $script:Shared.U) { return }
    $s = Get-State; $s.Motion = $Name; Save-State $s
    if ([string](Get-State).Motion -ne $Name) { Show-Toast 'Windows did not let RigCare save that. It counts until you close the window.' }
    if ($script:PageNow -eq 'about') { Update-About }
}

function Show-Toast([string]$Text, [int]$Seconds = 6) {
    $UI.ToastText.Text = $Text
    if ($UI.Toast.Visibility -ne 'Visible') { Start-Move $UI.Toast 180 -Y 14 -Fade 0 }
    $UI.Toast.Visibility = 'Visible'
    $script:ToastUntil = (Get-Date).AddSeconds($Seconds)
    # A screen reader says it too. Only here, because an old .NET does not know it.
    try {
        [Windows.Automation.AutomationProperties]::SetLiveSetting($UI.ToastText, 'Polite')
        [Windows.Automation.Peers.UIElementAutomationPeer]::CreatePeerForElement($UI.ToastText).RaiseAutomationEvent('LiveRegionChanged')
    } catch {}
}

# A question or a result, shown over the page. $Rows is a list of (kind, name, text).
# Only one is on the screen: a new one waits until the open one is answered. -Now is
# for what cannot wait (a restart is counting down): it covers the open one, which
# comes back after. -Safe puts the keyboard on the "No" button, for what cannot be
# undone. -Esc says what the Esc key answers.
$script:AskQueue = New-Object System.Collections.Generic.List[object]

function Show-Ask {
    param([string]$Title, [string]$Text = '', $Rows = @(), [string]$Yes = 'Close', [string]$No = '', [string]$Alt = '', [string]$Option = '', [bool]$OptionOn = $true,
          [scriptblock]$OnYes = $null, [scriptblock]$OnAlt = $null, $Data = $null, [switch]$Now, [switch]$Safe, [string]$Esc = 'no')
    $list = @(foreach ($r in @($Rows)) { New-UiRow @{ Kind = $r[0]; Name = $r[1]; Text = [string]$r[2] } })
    $a = [pscustomobject]@{ Title = $Title; Text = $Text; Rows = $list; Yes = $Yes; No = $No; Alt = $Alt; Option = $Option; OptionOn = $OptionOn
                            OnYes = $OnYes; OnAlt = $OnAlt; Data = $Data; Safe = [bool]$Safe; Esc = $Esc; Back = $null }
    if ($script:AskNow) {
        if (-not $Now) {
            # The same question is open or waits already: once is enough
            if ($list.Count -eq 0 -and @(@($script:AskNow) + $script:AskQueue.ToArray() | Where-Object { $_.Title -eq $Title -and $_.Text -eq $Text }).Count -gt 0) { return }
            $script:AskQueue.Add($a); return
        }
        if ($script:AskNow.Title -eq $Title) { return }    # the same one is open already
        if ($script:AskNow.Option) { $script:AskNow.OptionOn = [bool]$UI.AskOpt.IsChecked }
        $a.Back = $script:AskNow.Back
        $script:AskQueue.Insert(0, $script:AskNow)
    }
    Open-Ask $a
}

function Open-Ask($A) {
    # Where the keyboard was, so it can go back there
    $was = [Windows.Input.Keyboard]::FocusedElement
    if (-not $A.Back -and $was -is [Windows.FrameworkElement] -and -not $UI.Ask.IsAncestorOf($was)) { $A.Back = $was }
    $script:AskNow = $A
    $UI.AskTitle.Text = $A.Title
    $UI.AskText.Text = $A.Text; $UI.AskText.Visibility = Get-Vis $A.Text
    Set-Rows $UI.AskRows $A.Rows
    $UI.AskPanel.Visibility = Get-Vis (@($A.Rows).Count -gt 0)
    $UI.AskYes.Content = $A.Yes
    $UI.AskNo.Content = $A.No; $UI.AskNo.Visibility = Get-Vis $A.No
    $UI.AskAlt.Content = $A.Alt; $UI.AskAlt.Visibility = Get-Vis $A.Alt
    $UI.AskOpt.Content = $A.Option; $UI.AskOpt.IsChecked = $A.OptionOn; $UI.AskOpt.Visibility = Get-Vis $A.Option
    $UI.AskScroll.ScrollToTop()
    if ($UI.Ask.Visibility -ne 'Visible') { Start-Move $UI.Ask 140 -Fade 0; Start-Move $UI.AskBox 180 -Y 14 }
    $UI.Ask.Visibility = 'Visible'
    # Someone who is typing does not press a button by accident: then no button is chosen yet
    if ($UI.AppSearch.IsKeyboardFocused -or $UI.TweakSearch.IsKeyboardFocused) { [void]$UI.AskBox.Focus() }
    elseif ($A.Safe -and $A.No) { [void]$UI.AskNo.Focus() }
    else { [void]$UI.AskYes.Focus() }
}

function Close-Ask([string]$Answer) {
    $a = $script:AskNow
    if (-not $a) { return }
    $opt = [bool]($a.Option -and $UI.AskOpt.IsChecked)
    $UI.Ask.Visibility = 'Collapsed'
    $script:AskNow = $null
    try {
        if ($a.Back) { try { [void]$a.Back.Focus() } catch {} }
        if ($Answer -eq 'yes' -and $a.OnYes) { & $a.OnYes $a.Data $opt }
        elseif ($Answer -eq 'alt' -and $a.OnAlt) { & $a.OnAlt $a.Data $opt }
    } finally {
        # The next one that waits, unless the answer opened one itself
        if (-not $script:AskNow -and $script:AskQueue.Count -gt 0) {
            $next = $script:AskQueue[0]; $script:AskQueue.RemoveAt(0)
            Open-Ask $next
        }
    }
}

# Says why nothing can be changed, and offers the fix
function Test-CanChange {
    if ($script:IsAdmin) { return $true }
    Show-Ask -Title 'RigCare needs admin rights for this' -Text 'It is open in look-only mode. Restart it as admin and click Yes on the Windows prompt, then try again.' -Yes 'Restart as admin' -No 'Not now' -OnYes { Restart-AsAdmin }
    return $false
}

# The same start as in the first lines of this file, with exactly the text that runs now, or with
# the text of a new version that was just checked. It never reads it from the drive again.
function Restart-AsAdmin([string]$Text = $script:OwnText) {
    if (Test-Working) { Show-Toast 'Wait until RigCare is finished with what it is doing now.'; return }
    if (Test-Working 'scan') { Show-Toast 'The virus scan is still running. Wait until it is done, or press Stop first.'; return }
    # After an update the new version opens, whichever button it was
    if ($script:NewReady) { $Text = $script:NewReady.Text }
    $code = [regex]::Match($Text, '(?m)^"%PS%" -NoProfile -ExecutionPolicy Bypass -Command "(if \(.+)"\r?$').Groups[1].Value
    $b = [Text.Encoding]::ASCII.GetBytes($Text.Replace("`r`n", "`n").Replace("`n", "`r`n"))
    $only = $true; $w = [string]$script:FromPath
    Exit-Single
    try { & ([ScriptBlock]::Create($code)) }
    catch {
        [void](Enter-Single)
        # 1223: "No" on the Windows prompt. Start-Process passes on only its text.
        $e = $_.Exception.GetBaseException()
        $no = (New-Object ComponentModel.Win32Exception 1223).Message
        Show-Toast $(if ($e.Message.Contains($no)) { 'Admin rights were not given, so nothing changed.' } else { 'RigCare could not restart: ' + $e.Message }) 10
        return
    }
    $script:Win.Close()
}

function New-Brush([string]$Hex) {
    $b = New-Object Windows.Media.SolidColorBrush ([Windows.Media.ColorConverter]::ConvertFromString($Hex))
    $b.Freeze()
    return $b.PSObject.BaseObject
}

# '' and 'light' are the light colors, 'windows' follows the setting of Windows
function Set-Theme([string]$Name) {
    if ($Name -eq 'windows') {
        $light = 1
        try { $light = (Get-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -ErrorAction Stop).AppsUseLightTheme } catch {}
        $Name = if ($light -eq 0) { 'dark' } else { 'light' }
    }
    if (-not $script:Themes.ContainsKey($Name)) { $Name = 'light' }
    $script:ThemeNow = $Name
    $t = $script:Themes[$Name]
    $all = @{}
    foreach ($k in $t.Keys) { $all['c' + $k] = New-Brush $t[$k] }
    if ($Name -eq 'dark') { $UI.ThemeDark.IsChecked = $true } else { $UI.ThemeLight.IsChecked = $true }
    # Each page carries its own color, so what is on it only has to ask for "the" color
    foreach ($p in $script:PageColors.Keys) { $all['p' + $p.Substring(0, 1).ToUpper() + $p.Substring(1)] = New-Brush $script:PageColors[$p].Tile }
    Set-Colors $script:Win ($all + (Get-PageColors 'home'))
    foreach ($p in $script:PageColors.Keys) { Set-PageColor $UI["P_$p"] $p }
    Set-FrameColor
}

# The switch above "About and settings", or the same choice on that page. It stays until someone picks another one.
function Set-ThemeChoice([string]$Name) {
    $script:ThemePicked = $Name
    Set-Theme $Name
    # Before it is known whose PC this is there is no place to save it yet: Start-First saves it then
    if ($script:Shared.U) {
        $s = Get-State; $s.Theme = $Name; Save-State $s
        if ([string](Get-State).Theme -ne $Name) { Show-Toast 'The colors are switched, but Windows did not let RigCare save that. The next time it opens with the old ones.' }
    }
    if ($script:PageNow -eq 'about' -and $script:Shared.U) { Update-About }
}

function Get-PageColors([string]$Page) {
    $c = $script:PageColors[$Page]; $v = $c[$script:ThemeNow]
    return @{ cTile = (New-Brush $c.Tile); cCyan = (New-Brush $v[0]); cCyanHot = (New-Brush $v[1]); cTint = (New-Brush $v[2]) }
}

# All colors of one place in one go: each single one would make Windows go through everything on it again
function Set-Colors($On, [hashtable]$Colors) {
    $d = New-Object Windows.ResourceDictionary
    foreach ($k in $Colors.Keys) { $d.Add($k, $Colors[$k]) }
    $m = $On.Resources.MergedDictionaries
    if ($m.Count) { $m[0] = $d } else { $m.Add($d) }
}

function Set-PageColor($On, [string]$Page) { Set-Colors $On (Get-PageColors $Page) }

# What is around the pages (the logo, the job bar, the questions) follows the page that is open
function Set-FrameColor {
    $p = if ($script:PageNow) { $script:PageNow } else { 'home' }
    foreach ($e in $UI.Logo, $UI.JobBar, $UI.Ask) { Set-PageColor $e $p }
}

# How many cards fit next to each other
function Update-Columns([double]$Width) {
    $n = @{ nCols = $(if ($Width -ge 1500) { 4 } elseif ($Width -ge 1200) { 3 } elseif ($Width -ge 620) { 2 } else { 1 })
            nApps = [math]::Max(1, [math]::Min(8, [int][math]::Floor(($Width + 70) / 360))) }
    $was = $script:Win.Resources['nApps']
    foreach ($k in $n.Keys) { if ($script:Win.Resources[$k] -ne $n[$k]) { $script:Win.Resources[$k] = [int]$n[$k] } }
    # The apps are drawn line by line, so another number of cards makes other lines
    if ($script:AppPage -and $was -ne $n.nApps) {
        $keys = $UI.AppGroups.IsKeyboardFocusWithin -and [Windows.Input.InputManager]::Current.MostRecentInputDevice -is [Windows.Input.KeyboardDevice]
        Show-AppList
        # Somebody who is in the list with the keyboard goes on at the first card on the screen
        if ($keys) { [void]$script:Win.Dispatcher.BeginInvoke([Windows.Threading.DispatcherPriority]::Loaded, [action]{ [void]$UI.AppGroups.MoveFocus((New-Object Windows.Input.TraversalRequest ([Windows.Input.FocusNavigationDirection]::First))) }) }
    }
}

# The font of the window: Inter, from RigCare's data folder. The file stays open while the window
# is, so it cannot be changed after its checksum was looked at. A folder that only leads to
# another place is not used.
$script:FontFile = $null

function Set-Font {
    if ($script:FontFile) { return $true }
    $f = Join-Path (Split-Path -Parent $script:StateFile) 'font\inter.ttc'; $s = $null
    try {
        if (-not [IO.File]::Exists($f)) { return $false }
        $s = New-Object IO.FileStream $f, ([IO.FileMode]::Open), ([IO.FileAccess]::Read), ([IO.FileShare]::Read)
        foreach ($d in (Split-Path -Parent $f), (Split-Path -Parent $script:StateFile)) { if ([IO.File]::GetAttributes($d) -band [IO.FileAttributes]::ReparsePoint) { $s.Dispose(); return $false } }
        $h = [Security.Cryptography.SHA256]::Create()
        try { $is = -join ($h.ComputeHash($s) | ForEach-Object { $_.ToString('x2') }) } finally { $h.Dispose() }
        if ($is -ne $script:FontHash) { $s.Dispose(); return $false }
        $dir = New-Object Uri ((Split-Path -Parent $f) + '\')
        if ((New-Object Windows.Media.FontFamily $dir, './inter.ttc#Inter').FamilyNames.Count -eq 0) { $s.Dispose(); return $false }
        # A letter that is not in it (Arabic, Chinese) comes from the font of Windows
        $script:Win.FontFamily = New-Object Windows.Media.FontFamily $dir, './inter.ttc#Inter, Segoe UI Variable Text, Segoe UI'
        $script:FontFile = $s
        return $true
    } catch { if ($s) { $s.Dispose() }; return $false }
}

# The first time: from next to RigCare.bat, or from RigCare's own GitHub page
function Start-FontLoad {
    if (Set-Font) { return }
    [void](Start-Work 'Getting the font' 'param($self) $b = Get-OwnFont $self; [bool]($b -and $b.Length)' $script:SelfPath { param($ok) if ($ok) { [void](Set-Font) } } 'icons' { param($e) })
}

# The RIG CARE logo, from the same letters as in the text version. The second half has the color of the page.
function Add-Logo {
    $x = 0
    foreach ($part in @(@('RIG', 'Text'), @('CARE', 'Tile'))) {
        $geo = New-Object Windows.Media.GeometryGroup
        foreach ($ch in $part[0].ToCharArray()) {
            $rows = $script:Font[[string]$ch]
            for ($r = 0; $r -lt 5; $r++) { for ($c = 0; $c -lt 5; $c++) { if ($rows[$r][$c] -eq '#') {
                $geo.Children.Add((New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect ($x + $c * 4), ($r * 4), 4.05, 4.05)))
            } } }
            $x += 24
        }
        $geo.FillRule = 'Nonzero'
        $p = New-Object Windows.Shapes.Path
        $p.Data = $geo
        $p.SetResourceReference([Windows.Shapes.Shape]::FillProperty, 'c' + $part[1])
        [void]$UI.Logo.Children.Add($p)
    }
    [Windows.Automation.AutomationProperties]::SetName($UI.Logo, 'RigCare')
}

function New-Chip([string]$Text, [string]$Tag, [string]$Group, [bool]$On) {
    $c = New-Object Windows.Controls.RadioButton
    $c.Style = $script:Win.FindResource('Chip')
    $c.Content = $Text; $c.Tag = $Tag; $c.GroupName = $Group; $c.IsChecked = $On
    return $c
}

# ------------------------------------------------------------------ home page --

function Update-Home {
    $s = Get-State
    # Say and Say2 are what the line shows. Later: it is on the list, but nothing is waiting for it.
    $pic = @{ 'Clean up' = 'iClean'; 'Virus scan' = 'iScan'; 'Old shader files' = 'iShader'; 'Tweaks' = 'iTweaks'; 'App updates' = 'iUpdate'; 'Windows health scan' = 'iHealth'; 'Restart' = 'iRestart' }
    $box = {
        param([string]$Name, [string]$When, [string]$Cmd, [string]$CmdText, [string]$State, [string]$Stamp, [string]$Stamp2, [string]$Say = $Stamp, [string]$Say2 = $Stamp2, [bool]$Later = $false)
        New-UiRow @{ Name = $Name; When = $When; Cmd = $Cmd; CmdText = $CmdText; State = $State; Stamp = $Stamp; Stamp2 = $Stamp2; Say = $(if ($State -eq 'wait') { 'Checking' } else { $Say }); Say2 = $Say2; Later = $Later; Shape = $script:Win.FindResource($pic[$Name]) }
    }
    $done = {
        param([string]$Name, [string]$When, $Last, [int]$Every, [string]$Cmd, [string]$CmdText)
        $d = Get-DaysSince $Last
        if ($null -eq $d) { & $box $Name $When $Cmd $CmdText 'due' 'Not done yet' '' }
        elseif ($d -ge $Every) { & $box $Name $When $Cmd $CmdText 'due' 'Due now' ('last done ' + (Get-AgoText $d)) 'Due now' ('Last done ' + (Get-AgoText $d)) }
        else { $t = Get-DateText ([datetime]$Last); & $box $Name $When $Cmd $CmdText 'done' 'SERVICED' $t.ToUpper() 'Done' $t }
    }
    $b = @()
    $b += & $done 'Clean up' 'Once a month' $s.LastPc 30 'go:clean' 'Clean up'
    $b += & $done 'Old shader files' 'Every 3 months' $s.LastShader 90 'go:clean' 'Clean up'
    $b += & $done 'Virus scan' 'Once a month' $s.LastScan 30 'go:scan' 'Scan'
    if ($script:TweakRows) {
        $rec = @($script:TweakRows | Where-Object { $_.Rec }); $left = @($rec | Where-Object { -not $_.On -and -not $_.Lock }).Count; $on = @($rec | Where-Object { $_.On }).Count
        if ($left -eq 0) { $b += & $box 'Tweaks' 'Once, and after a big Windows update' 'go:tweaks' 'Open tweaks' 'done' 'ALL SET' ('{0} OF {1} ON' -f $on, $rec.Count) 'All set' ('{0} of {1} on' -f $on, $rec.Count) }
        else { $b += & $box 'Tweaks' 'Once, and after a big Windows update' 'go:tweaks' 'Open tweaks' 'due' ('{0} to switch on' -f $left) ('{0} of {1} are on' -f $on, $rec.Count) }
    } else { $b += & $box 'Tweaks' 'Once, and after a big Windows update' 'go:tweaks' 'Open tweaks' 'wait' '' '' }
    if ($script:AppState) {
        $n = @($script:AppState.Updates).Count
        if (-not $script:AppState.Winget) { $b += & $box 'App updates' 'Once a month' 'go:repair' 'Fix winget' 'due' 'Cannot check' 'winget is missing' }
        elseif (-not $script:AppState.Ok) { $b += & $box 'App updates' 'Once a month' 'apps:reload' 'Check again' 'due' 'Cannot check' 'winget did not answer' }
        elseif ($n -eq 0) { $t = Get-DateText (Get-Date); $b += & $box 'App updates' 'Once a month' 'home:updates' 'Open apps' 'done' 'UP TO DATE' $t.ToUpper() 'Up to date' $t }
        else { $b += & $box 'App updates' 'Once a month' 'home:updates' 'See the updates' 'due' $(if ($n -eq 1) { '1 update' } else { "$n updates" }) 'ready to install' $(if ($n -eq 1) { '1 update' } else { "$n updates" }) 'Ready to install' }
    } else { $b += & $box 'App updates' 'Once a month' 'home:updates' 'See the updates' 'wait' '' '' }
    $h = Get-DaysSince $s.LastHealth
    if ($null -eq $h) { $b += & $box 'Windows health scan' 'When Windows crashes or acts strange' 'go:repair' 'Open repair' 'due' 'No scan yet' 'fine if all works well' 'No scan yet' 'Fine if all works well' $true }
    else { $t = Get-DateText ([datetime]$s.LastHealth); $b += & $box 'Windows health scan' 'When Windows crashes or acts strange' 'go:repair' 'Open repair' 'done' 'SCANNED' $t.ToUpper() 'Done' $t }
    $boot = $script:LastBoot
    $up = if ($boot) { [int][math]::Floor(((Get-Date) - $boot).TotalDays) } else { 0 }
    if (-not $boot) { $b += & $box 'Restart' 'Once a week. Shut down does not count' 'home:restart' 'Restart' 'wait' '' '' }
    elseif ($up -ge 7) { $b += & $box 'Restart' 'Once a week. Shut down does not count' 'home:restart' 'Restart' 'due' 'Due now' ('last one ' + (Get-AgoText $up)) 'Due now' ('Last one ' + (Get-AgoText $up)) }
    else { $t = Get-DateText $boot; $b += & $box 'Restart' 'Once a week. Shut down does not count' 'home:restart' 'Restart' 'done' 'RESTARTED' $t.ToUpper() 'Done' $t }
    # The first line: how this PC is doing, from the same list
    $due = @($b | Where-Object { $_.State -eq 'due' -and -not $_.Later } | ForEach-Object { ([string]$_.Name).ToLower() })
    $wait = @($b | Where-Object { $_.State -eq 'wait' }).Count
    $names = if ($due.Count -gt 1) { ($due[0..($due.Count - 2)] -join ', ') + ' and ' + $due[-1] } else { [string]$due }
    $UI.HomeTitle.Text = if ($due.Count -eq 0) { if ($wait) { 'Checking this PC' } else { 'This PC is up to date' } } elseif ($due.Count -eq 1) { '1 job is due on this PC' } else { "$($due.Count) jobs are due on this PC" }
    $UI.HomeSay.Text = if ($due.Count) { $names.Substring(0, 1).ToUpper() + $names.Substring(1) + $(if ($wait) { '. Still checking the rest.' } elseif ($due.Count -lt 5) { '. The rest is fine for now.' } else { '.' }) } elseif ($wait) { 'This takes a few seconds.' } else { 'No job on the list is due.' }
    Set-Rows $UI.HomeBoxes $b
    $UI.HomeFreed.Text = if ([double]$s.TotalFreed -gt 0) { 'RigCare has freed ' + (Format-Size ([double]$s.TotalFreed)) + ' on this PC so far.' } else { '' }
}

function Update-Drives($Drives) {
    Set-Rows $UI.HomeDrives @(foreach ($d in @($Drives)) {
        $used = 100 - [double]$d.Free / [math]::Max(1.0, [double]$d.Size) * 100
        $n = if ($d.Label) { '{0} ({1})' -f $d.Label, $d.Id } else { $d.Id }
        New-UiRow @{ Name = $n; Text = ('{0} free of {1}' -f (Format-Size $d.Free), (Format-Size $d.Size)); Pct = [double]$used; Kind = $(if ($used -gt 88) { 'warn' } else { 'ok' }) }
    })
}

function Start-HomeLoad { Start-PcLoad; Start-TweakLoad; Start-AppLoad }

# How updates arrive can have changed: read it again for the Windows page and Home
function Update-UpdateInfo {
    if ($script:PageNow -eq 'windows') { Start-WindowsLoad } else { $script:Seen['windows'] = $false }
    Start-PcLoad $true
}

function Start-PcLoad([bool]$Again = $false) {
    [void](Start-Work 'Looking at this PC' @'
$pc = Get-PcInfo
$script:PcSeen = $pc; $script:PcSeenAge = [Diagnostics.Stopwatch]::StartNew()
$script:IsLaptop = $pc.Laptop
$dr = @(Get-Drives | ForEach-Object { [pscustomobject]@{ Id = $_.DeviceID; Label = [string]$_.VolumeName; Free = [double]$_.FreeSpace; Size = [double]$_.Size } })
$gpu = @($pc.Gpus | ForEach-Object { Get-ShortGpu $_.Name })
$boot = $null; try { $boot = (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).LastBootUpTime } catch {}
$upd = $null; try { $upd = Get-UpdateState } catch {}
[pscustomobject]@{ Boot = $boot; Update = $upd; Pc = $pc; Drives = $dr; Line = ('{0}, {1}, {2} GB RAM' -f $pc.Cpu, ($gpu -join ' + '), $pc.RamGB); Tier = (Get-GpuTier $pc); Checks = @(Get-PcChecks $pc) }
'@ $null {
        param($r, $again)
        $script:PcNow = $r
        $script:LastBoot = $r.Boot
        Update-Home
        $UI.HomePc.Text = $r.Line
        Update-Drives $r.Drives
        $UI.CheckWait.Visibility = 'Collapsed'
        # What needs a look comes first
        $order = @{ warn = 0; info = 2; ok = 1 }
        $upd = @(if ($r.Update -and $r.Update.Far) { New-UiRow @{ Kind = 'warn'; Name = ('Windows updates are paused until {0}' -f (Get-DateText $r.Update.Until)); Text = 'No security fixes arrive until then. Pick "Windows default" to end the pause.'; Cmd = 'go:windows'; CmdText = 'Open' } }
                 elseif ($r.Update -and $r.Update.Id -eq 'off') { New-UiRow @{ Kind = 'warn'; Name = 'Windows updates are switched off'; Text = 'Another tool switched the Windows Update service off, so no security fixes arrive. "Fix Windows Update" switches it on again.'; Cmd = 'go:repair'; CmdText = 'Open' } }
                 elseif ($r.Update -and @($r.Update.Found | Where-Object { $_ -match '^(WUServer = |(NoAutoUpdate|DisableWindowsUpdateAccess|DoNotConnect\w+) = 1$)' }).Count -gt 0) { New-UiRow @{ Kind = 'warn'; Name = 'A rule on this PC blocks Windows updates'; Text = 'No security fixes arrive. Pick "Windows default" to remove the rule.'; Cmd = 'go:windows'; CmdText = 'Open' } })
        Set-Rows $UI.HomeChecks @($upd + @($r.Checks | Where-Object { $_.Text -notmatch 'press G for the GPU guide' } | Sort-Object { $order[[string]$_.Kind] } | ForEach-Object {
            $h = ([string]$_.Hint).Replace('The "Page file back on" tweak below fixes it.', 'The "Page file back on" tweak fixes it.')
            New-UiRow @{ Kind = $_.Kind; Name = $_.Text; Text = $h } }))
        # Someone can have opened another guide since
        if ($r.Tier -and -not $again) { Show-Guide $r.Tier }
    } 'look' $null $Again)
}

# ------------------------------------------------------------------ apps page --

$script:AppCat = 'Popular'
$script:AppRowById = @{}
$script:AppPage = $false
$script:AppAgain = $false
$script:OtherNote = 'RigCare runs with another account than the one that is signed in. Some apps install only for that other account.'

function Start-AppLoad {
    # It is reading already: read once more after that, because something changed since
    if (Test-Working 'apps') { $script:AppAgain = $true; return }
    $script:AppAgain = $false
    [void](Start-Work 'Asking winget' 'Get-AppState' $null { param($r) Complete-AppLoad $r } 'apps' {
        param($e)
        Complete-AppLoad ([pscustomobject]@{ Winget = $true; Ok = $false; Installed = @{}; Updates = @() })
    })
}

function Complete-AppLoad($State) {
    $script:AppState = $State
    foreach ($r in @($script:AppRowById.Values)) { Update-AppRow $r }
    if ($script:AppPage) { Show-AppList }
    Update-Home
    if ($script:AppAgain) { Start-AppLoad }
}

function New-AppRow($A) {
    $m = [regex]::Match([string]$A.Name, '[A-Za-z0-9]')
    $r = New-UiRow @{ Id = $A.Id; Name = $A.Name; Text = $A.Desc; Url = $A.Url; Cat = $A.Cat; Letter = $(if ($m.Success) { $m.Value.ToUpper() } else { '?' })
                      Top = [bool]$A.Top; NoAdmin = [bool]$A.NoAdmin; Paid = [string]$A.Paid; Cell = $(if ($null -ne $A.Cell) { [int]$A.Cell } else { -1 }); Busy = $false; Have = $false; New = ''; RemoveVis = 'Collapsed'; WebVis = (Get-Vis $A.Url) }
    # What the search looks in
    $r['Find'] = $A.Name, $A.Desc, $A.Id, $A.Cat -join "`n"
    return $r
}

# The update of an app, or nothing. The list is put in a table once, not searched for every app.
$script:UpdList = $null
$script:UpdById = @{}
function Get-AppUpdate([string]$Id) {
    if (-not [object]::ReferenceEquals($script:UpdList, $script:AppState.Updates)) {
        $script:UpdList = $script:AppState.Updates; $script:UpdById = @{}
        foreach ($u in $script:UpdList) { if ($u -and -not $script:UpdById.ContainsKey([string]$u.Id)) { $script:UpdById[[string]$u.Id] = $u } }
    }
    return $script:UpdById[$Id]
}

function Update-AppRow($R) {
    # An app that is waiting or being installed keeps saying so until it is finished
    if (-not $script:AppState -or $R['Busy']) { return }
    $id = [string]$R['Id']; $u = Get-AppUpdate $id
    $have = $script:AppState.Installed.ContainsKey($id)
    # Uninstall: not for the files other programs need, parts of Windows, and apps RigCare does not know
    $v = @{ Have = $have; New = ''; RemoveVis = (Get-Vis ($have -and $R['Cat'] -and $R['Cat'] -ne 'Files games need' -and $id -ne 'Microsoft.Edge')) }
    if ($u) { $v.New = $u.New; $v.Badge = 'Update: ' + $u.Now + ' to ' + $u.New; $v.BadgeKind = 'warn'; $v.Cmd = 'app:one'; $v.CmdText = 'Update'; $v.CmdVis = 'Visible' }
    elseif ($have) { $v.Badge = 'Installed'; $v.BadgeKind = 'good'; $v.CmdText = ''; $v.CmdVis = 'Collapsed'; $v.Sel = $false }
    else { $v.Badge = $R['Paid']; $v.BadgeKind = ''; $v.Cmd = 'app:one'; $v.CmdText = 'Install'; $v.CmdVis = 'Visible' }
    $R.Put($v)
}

# The logos are all in one picture. The Apps page cuts them out of it, and so does every
# other list that names a known app: Chrome cache, Discord in the startup list.
$script:LogoSheet = $null
$script:ThemePicked = ''
$script:LogoAsked = $false
$script:LogoRows = New-Object System.Collections.Generic.List[object]
$script:LogoNames = @(@('^Chrome\b', 'Google.Chrome'), @('^Edge\b', 'Microsoft.Edge'), @('^Opera GX\b', 'Opera.OperaGX'), @('^Steam\b', 'Valve.Steam'), @('^Epic Games\b|^EpicGames', 'EpicGames.EpicGamesLauncher'), @('^Minecraft\b', 'Mojang.MinecraftLauncher'), @('\bVS Code\b', 'Microsoft.VisualStudioCode'), @('^Discord\b', 'Discord.Discord'))

function Get-Catalog {
    if (-not $script:Catalog) { $script:Catalog = @(Get-AppCatalog) }
    return $script:Catalog
}

# Where the logo of a named app is in the picture, or -1
function Get-LogoCell([string]$Name) {
    $id = ''
    foreach ($x in $script:LogoNames) { if ($Name -match $x[0]) { $id = $x[1]; break } }
    $best = $null
    foreach ($a in Get-Catalog) {
        if ($id) { if ($a.Id -eq $id) { return [int]$a.Cell }; continue }
        $n = [string]$a.Name
        if ($n.Length -lt 4 -or $a.Cat -eq 'Files games need' -or ($best -and $n.Length -le $best.Name.Length) -or $Name.IndexOf($n, [StringComparison]::Ordinal) -lt 0) { continue }
        if ($Name -cmatch ('(?<![A-Za-z0-9])' + [regex]::Escape($n) + '(?![A-Za-z0-9])')) { $best = $a }
    }
    if ($best) { return [int]$best.Cell }
    return -1
}

# Gives a line the logo of its app, now or when the picture is there
function Add-Logo2($Row, [string]$Name) {
    $c = Get-LogoCell $Name
    if ($c -lt 0) { return }
    $Row.Cell = $c
    if ($script:LogoSheet) { Set-RowLogo $Row } else { $script:LogoRows.Add($Row) }
}

function Set-RowLogo($Row) {
    $i = $script:LogoSheet
    if (-not $i -or $null -eq $Row.Cell -or $Row.Cell -lt 0) { return }
    $x = ($Row.Cell % 14) * 64; $y = [math]::Floor($Row.Cell / 14) * 64
    if ($x + 64 -gt $i.PixelWidth -or $y + 64 -gt $i.PixelHeight) { return }
    $c = [Windows.Media.Imaging.CroppedBitmap]::new($i, [Windows.Int32Rect]::new($x, $y, 64, 64))
    $c.Freeze(); $Row.Put(@{ Icon = $c; LetterVis = 'Collapsed'; PicVis = 'Visible' })
}

function Show-AppIcons($Bytes) {
    if (-not $Bytes) { return }
    try {
        $m = New-Object IO.MemoryStream (, [byte[]]$Bytes)
        $i = New-Object Windows.Media.Imaging.BitmapImage
        $i.BeginInit(); $i.CacheOption = 'OnLoad'; $i.StreamSource = $m; $i.EndInit(); $i.Freeze()
        $script:LogoSheet = $i
        foreach ($r in $script:AppRows) { Set-RowLogo $r }
        foreach ($r in $script:LogoRows) { Set-RowLogo $r }
        $script:LogoRows.Clear()
    } catch {}
}

function Start-LogoLoad {
    if ($script:LogoAsked) { return }
    $script:LogoAsked = $true
    [void](Start-Work 'Getting the app logos' 'param($d) , (Get-AppIcons $d $false)' $script:SelfPath {
        param($b)
        if ($b) { Show-AppIcons $b; return }
        # Not on this PC yet: the download has a lane of its own, so nothing waits for a slow connection.
        # No internet right now: the next page with logos tries again.
        [void](Start-Work 'Getting the app logos' 'param($d) , (Get-AppIcons $d)' $script:SelfPath { param($b) if ($b) { Show-AppIcons $b } else { $script:LogoAsked = $false } } 'icons' { $script:LogoAsked = $false })
    } 'look' { $script:LogoAsked = $false })
}

function Open-AppsPage {
    if ($script:AppPage) { return }
    $script:AppPage = $true
    $script:AppRows = @(foreach ($a in Get-Catalog) { New-AppRow $a })
    $script:AppByName = @($script:AppRows | Sort-Object { $_.Name })
    if ($script:LogoSheet) { foreach ($r in $script:AppRows) { Set-RowLogo $r } }
    foreach ($r in $script:AppRows) { $script:AppRowById[$r.Id] = $r; Update-AppRow $r }
    foreach ($c in @('Popular') + @($script:AppCats) + @('On this PC', 'Updates')) { [void]$UI.AppCats.Children.Add((New-Chip $c ('apps:cat:' + $c) 'appcat' ($c -eq $script:AppCat))) }
    foreach ($s in $script:AppSets) {
        $b = New-Object Windows.Controls.Button
        $b.Style = $script:Win.FindResource('Quiet'); $b.Content = $s.Name; $b.Tag = 'apps:set:' + $s.Name; $b.ToolTip = $s.Text
        [void]$UI.AppSets.Children.Add($b)
    }
    foreach ($s in @(@('Save my list', 'apps:save', 'Saves the ticked apps in a small file, to load on another PC.'), @('Load a list', 'apps:load', 'Ticks the apps from a saved file.'))) {
        $b = New-Object Windows.Controls.Button
        $b.Style = $script:Win.FindResource('Quiet'); $b.Content = $s[0]; $b.Tag = $s[1]; $b.ToolTip = $s[2]
        [void]$UI.AppLists.Children.Add($b)
    }
    Show-AppList
}

$script:AppShown = @()    # every app on the page now, a heading's name in front of its apps
$script:AppHeads = @()    # the headings on the page now
$script:AppPer = 0        # so many cards in a line

# Puts groups of apps (name, apps) on the page, line by line: only the lines on the screen are drawn
function Show-AppGroups($Groups, [bool]$Top) {
    $n = [int]$script:Win.Resources['nApps']; $want = New-Object System.Collections.Generic.List[object]
    foreach ($g in $Groups) { if ($g[0]) { $want.Add([string]::Intern($g[0])) }; foreach ($r in $g[1]) { $want.Add($r.PSObject.BaseObject) } }
    # The same as before: the lines and the place in the list stay as they are
    if ($script:AppPer -eq $n -and (Test-SameRows $script:AppShown $want)) { if ($Top) { $UI.AppScroll.ScrollToTop() }; return }
    $script:AppPer = $n; $script:AppShown = $want.ToArray()
    $lines = New-Object System.Collections.Generic.List[object]
    $script:AppHeads = @(foreach ($g in $Groups) {
        $all = [object[]]@(foreach ($r in $g[1]) { $r.PSObject.BaseObject }); $head = $null
        if ($g[0]) { $head = New-UiRow @{ Name = $g[0]; NameVis = 'Visible'; Glyph = (Get-Glyph 'group' $g[0]); All = $all; AllText = ''; AllVis = 'Collapsed' }; $head }
        for ($i = 0; $i -lt $all.Count; $i += $n) {
            $end = [math]::Min($i + $n, $all.Count)
            $x = if ($i -eq 0 -and $head) { $head } else { @{ NameVis = 'Collapsed' } }
            $x['Rows'] = [object[]]$all[$i..($end - 1)]
            $x['Gap'] = if ($end -eq $all.Count) { '0,0,0,14' } else { '0' }
            $lines.Add($x.PSObject.BaseObject)
        }
    })
    if ($Top) { Reset-Long $UI.AppGroups }
    $UI.AppGroups.ItemsSource = $lines.ToArray()
}

function Show-AppList([switch]$Top) {
    # Cut at every kind of space: text from a document can have one that only looks like a normal one
    $words = $UI.AppSearch.Text.Split([char[]]$null, [StringSplitOptions]::RemoveEmptyEntries)
    $note = ''; $groups = New-Object System.Collections.Generic.List[object]
    $add = { param([string]$Name, $Rows) if (@($Rows).Count) { $groups.Add(@($Name, @($Rows))) } }
    if ($words.Count) {
        # Every word is somewhere in the app's texts. The ones with all words in the name come first.
        $first = New-Object System.Collections.Generic.List[object]; $rest = New-Object System.Collections.Generic.List[object]
        foreach ($r in $script:AppRows) {
            $find = [string]$r['Find']; $name = [string]$r['Name']; $hit = $true; $inName = $true
            foreach ($w in $words) {
                if ($find.IndexOf($w, [StringComparison]::OrdinalIgnoreCase) -lt 0) { $hit = $false; break }
                if ($name.IndexOf($w, [StringComparison]::OrdinalIgnoreCase) -lt 0) { $inName = $false }
            }
            if ($hit) { if ($inName) { $first.Add($r) } else { $rest.Add($r) } }
        }
        $first.AddRange($rest)
        if ($first.Count) { & $add '' $first.ToArray() } else { $note = 'No app on the list matches "' + $UI.AppSearch.Text.Trim() + '". Try a shorter word.' }
    } elseif ($script:AppCat -eq 'Popular') {
        foreach ($c in $script:AppCats) { & $add $c @(foreach ($r in $script:AppByName) { if ($r['Top'] -and $r['Cat'] -eq $c) { $r } }) }
    } elseif ($script:AppCat -eq 'Updates' -or $script:AppCat -eq 'On this PC') {
        if (-not $script:AppState) { $note = 'Asking winget what is on this PC. This takes about 10 seconds.' }
        elseif (-not $script:AppState.Winget) { $note = 'winget, the app installer built into Windows, is missing on this PC. Open Repair and choose "Fix winget".' }
        elseif (-not $script:AppState.Ok) { $note = 'winget did not answer, so it is not known what is on this PC. Check your internet and open RigCare again. If it stays like this, open Repair and choose "Fix winget".' }
        elseif ($script:AppCat -eq 'Updates') {
            $l = @(foreach ($u in $script:AppState.Updates) { Get-AnyAppRow $u.Id $u.Name })
            if ($l.Count) { & $add '' $l; $note = 'These apps have a newer version. Click the ones to update, or select them all. Close an app before you update it.' }
            else { $note = 'Every app winget knows about is up to date.' }
        } else {
            $l = @(foreach ($r in $script:AppByName) { if ($r['Have']) { $r } })
            if ($l.Count) { & $add '' $l } else { $note = 'None of the apps on this list are on this PC yet.' }
        }
    } else { & $add '' @(foreach ($r in $script:AppByName) { if ($r['Cat'] -eq $script:AppCat) { $r } }) }
    if ($script:AppState -and -not $script:AppState.Winget -and -not $note) { $note = 'winget, the app installer built into Windows, is missing on this PC. Open Repair and choose "Fix winget" before you install apps.' }
    if ($script:Shared.U.Other) { $note = ($note + ' ' + $script:OtherNote).Trim() }
    $UI.AppNote.Text = $note; $UI.AppNote.Visibility = Get-Vis $note
    Show-AppGroups $groups ([bool]$Top)
    foreach ($c in $UI.AppCats.Children) { if ($c.Tag -eq 'apps:cat:Updates') { $n = if ($script:AppState) { @($script:AppState.Updates).Count } else { 0 }; $c.Content = if ($n) { "Updates ($n)" } else { 'Updates' } } }
    Update-AppBar
}

# The row of an app: from the list, or made for one that is only on this PC
function Get-AnyAppRow([string]$Id, [string]$Name) {
    if (-not $script:AppRowById.ContainsKey($Id)) {
        $r = New-AppRow ([pscustomobject]@{ Id = $Id; Name = $Name; Desc = $Id; Url = ''; Cat = ''; Top = $false; NoAdmin = $false; Paid = '' })
        $script:AppRowById[$Id] = $r
        Update-AppRow $r
    }
    return $script:AppRowById[$Id]
}

function Get-PickedApps { return @(@(foreach ($r in $script:AppRowById.Values) { if ($r['Sel'] -and -not $r['Busy']) { $r } }) | Sort-Object { $_.Name }) }

function Update-AppBar {
    $p = @(Get-PickedApps)
    $up = @($p | Where-Object { $_.New }).Count
    $word = if ($up -eq $p.Count -and $up -gt 0) { 'Update' } elseif ($up -gt 0) { 'Install and update' } else { 'Install' }
    $UI.AppsGo.Content = if ($p.Count -eq 0) { 'Install' } elseif ($p.Count -eq 1) { "$word 1 app" } else { "$word $($p.Count) apps" }
    $UI.AppsGo.IsEnabled = ($p.Count -gt 0)
    $UI.AppsClear.Visibility = Get-Vis ($p.Count -gt 0)
    # With headings, each one has its own button
    Update-AllText $script:AppHeads
    $t = if (@($script:AppHeads).Count) { '' } else { Get-AllText $script:AppShown }
    $UI.AppAll.Visibility = Get-Vis $t
    if ($t -eq 'Select all') { $t += ' ' + @(Get-CanPick $script:AppShown).Count }
    if ($UI.AppAll.Content -ne $t) { $UI.AppAll.Content = $t }
}

function Start-AppInstall($Rows) {
    $rows = @($Rows)
    if ($rows.Count -eq 0) { return }
    if ($script:AppState -and -not $script:AppState.Winget) { Show-Toast 'winget is missing on this PC. Open Repair and choose "Fix winget" first.'; return }
    $list = @(foreach ($r in $rows) { , @('info', $r.Name, $(if ($r.New) { 'Update to ' + $r.New } elseif ($r.Paid) { $r.Paid } else { '' })) })
    if ($script:Shared.U.Other) { $list += , @('warn', $script:OtherNote, 'To install for the account that is signed in, use Settings > Apps or the app''s website.') }
    $t = if ($rows.Count -eq 1) { 'Install {0}?' -f $rows[0].Name } else { 'Install these {0} apps?' -f $rows.Count }
    if (@($rows | Where-Object { -not $_.New }).Count -eq 0) { $t = $t.Replace('Install', 'Update') }
    Show-Ask -Title $t -Text 'winget downloads each one from its maker or the maker''s download mirror, checks the file and installs it without extra windows. Going on accepts the license terms of these apps.' -Rows $list -Yes $t.Split(' ')[0] -No 'Cancel' -Data $rows -OnYes {
        param($rows)
        $data = @($rows | ForEach-Object { [pscustomobject]@{ Id = $_.Id; Name = $_.Name; NoAdmin = $_.NoAdmin; What = $(if ($_.New) { 'upgrade' } else { 'install' }) } })
        foreach ($r in @($rows)) { $r.Put(@{ Busy = $true; Badge = 'Waiting'; BadgeKind = ''; CmdVis = 'Collapsed'; RemoveVis = 'Collapsed'; Sel = $false }) }
        Update-AppBar
        [void](Start-Work 'Installing apps' @'
param($apps)
$out = @()
$out += Invoke-AppJob 'install' @($apps | Where-Object { $_.What -eq 'install' })
$out += Invoke-AppJob 'upgrade' @($apps | Where-Object { $_.What -eq 'upgrade' })
$out
'@ $data { param($r, $tag) Complete-AppJob $r $tag $(if (@($tag | Where-Object { -not $_.New }).Count -eq 0) { 'updated' } else { 'installed' }) } 'main' { param($e, $tag) Stop-AppJob $e $tag } $rows)
    }
}

function Start-AppRemove($Row) {
    if (-not (Test-CanChange)) { return }
    $more = @(switch ($Row.Id) {
        'Valve.Steam' { , @('warn', 'Every game installed in the Steam folder is deleted too', 'To keep them, move the folder "steamapps" out of the Steam folder first.') }
        'Docker.DockerDesktop' { , @('warn', 'All containers, images and volumes on this PC are deleted', '') }
    })
    Show-Ask -Safe -Title ('Uninstall {0}?' -f $Row.Name) -Text 'The app is removed with its own uninstaller. Some apps also delete their own data and settings.' -Rows $more -Yes 'Uninstall' -No 'Cancel' -Data $Row -OnYes {
        param($row)
        $row.Put(@{ Busy = $true; Badge = 'Waiting'; BadgeKind = ''; CmdVis = 'Collapsed'; RemoveVis = 'Collapsed'; Sel = $false }); Update-AppBar
        [void](Start-Work ('Removing ' + $row.Name) 'param($a) Invoke-AppJob "uninstall" @($a)' ([pscustomobject]@{ Id = $row.Id; Name = $row.Name; NoAdmin = $false }) { param($r, $tag) Complete-AppJob $r $tag 'removed' } 'main' { param($e, $tag) Stop-AppJob $e $tag } @($row))
    }
}

function Stop-AppJob([string]$Why, $Rows) {
    foreach ($r in @($Rows)) { $r.Busy = $false; Update-AppRow $r }
    Show-Ask -Title 'That did not finish' -Text (Get-Sentence $Why)
    Start-AppLoad
}

function Complete-AppJob($Results, $Rows, [string]$Word) {
    $res = @($Results | Where-Object { $_ })
    $rest = @()
    foreach ($r in @($Rows)) {
        $r.Busy = $false
        $x = @($res | Where-Object { $_.Id -eq $r.Id })[0]
        if ($x -and $x.Ok -and $script:AppState) {
            if ($Word -eq 'removed') { [void]$script:AppState.Installed.Remove($r.Id) } else { $script:AppState.Installed[$r.Id] = $true }
            $script:AppState.Updates = @($script:AppState.Updates | Where-Object { $_.Id -ne $r.Id })
        }
        Update-AppRow $r
        # Stop was pressed before its turn came: it is ticked again, for the next try
        if (-not $x) { $rest += $r; if ($Word -ne 'removed') { $r.Sel = $true } }
    }
    $bad = @($res | Where-Object { -not $_.Ok }); $good = @($res | Where-Object { $_.Ok }); $all = $res.Count + $rest.Count
    $restart = @($good | Where-Object { $_.Restart })
    if ($all -gt 1 -or $bad.Count -gt 0 -or $rest.Count -gt 0 -or $restart.Count -gt 0) {
        # Not named $rows: that is the parameter
        $lines = @(@($bad) + @($good) | ForEach-Object { , @($(if ($_.Ok) { 'ok' } else { 'bad' }), $_.Name, $(if ($_.Ok -and $_.Text -eq 'done') { '' } else { Get-Sentence $_.Text })) })
        foreach ($r in $rest) { $lines += , @('info', $r.Name, 'Not started.') }
        $t = if ($good.Count -eq 0) { 'Not {0}' -f $Word } elseif ($all -eq 1) { '{0} is {1}' -f $good[0].Name, $Word } elseif ($good.Count -eq $all) { 'All {0} {1}' -f $all, $Word } else { '{0} of {1} {2}' -f $good.Count, $all, $Word }
        if ($restart.Count -gt 0) { Show-Ask -Title $t -Text 'Restart the PC to finish.' -Rows $lines -Yes 'Restart now' -No 'Later' -Safe -OnYes { Start-RestartSoon } }
        else {
            # When winget cannot do it, the maker's own page can
            $page = $null
            if ($Word -ne 'removed') { foreach ($b in $bad) { $p = @($Rows | Where-Object { $_.Id -eq $b.Id -and $_.Url -like 'https://*' })[0]; if ($p) { $page = $p; break } } }
            Show-Ask -Title $t -Rows $lines -Alt $(if ($page) { 'Open the website of ' + $page.Name } else { '' }) -Data $page -OnAlt { param($p) Open-Page $p.Url }
        }
    } elseif ($good.Count -eq 1) { Show-Toast ('{0} is {1}.' -f $good[0].Name, $Word) }
    if ($script:AppPage) { Update-AppBar }
    Start-AppLoad
}

# Opens a page or a Settings page. When RigCare runs with another account, that
# account's browser can stay hidden: then the address is shown too.
function Open-Page([string]$Target) {
    Open-ForUser $Target
    if ($script:Shared.U.Other -and $Target -like 'http*') { Show-Toast ('If nothing opens, go to ' + $Target) 20 }
}

function Save-AppList {
    $ids = @(Get-PickedApps | ForEach-Object { $_.Id })
    if ($ids.Count -eq 0) { $ids = @($script:AppRows | Where-Object { $_.Have } | ForEach-Object { $_.Id }) }
    if ($ids.Count -eq 0) { Show-Toast 'Tick some apps first, then save the list.'; return }
    $d = New-Object Microsoft.Win32.SaveFileDialog
    $d.Filter = 'RigCare app list (*.json)|*.json'; $d.FileName = 'RigCare-apps.json'; $d.InitialDirectory = $script:Shared.U.Desktop
    if (-not $d.ShowDialog($script:Win)) { return }
    try { [IO.File]::WriteAllText($d.FileName, (ConvertTo-Json ([pscustomobject]@{ RigCareApps = $ids }))); Show-Toast ('Saved {0}. On another PC, choose "Load a list".' -f $(if ($ids.Count -eq 1) { '1 app' } else { "$($ids.Count) apps" })) }
    catch { Show-Toast ('The list was not saved: ' + $_.Exception.Message) }
}

function Open-AppList {
    $d = New-Object Microsoft.Win32.OpenFileDialog
    $d.Filter = 'RigCare app list (*.json)|*.json'; $d.InitialDirectory = $script:Shared.U.Desktop
    if (-not $d.ShowDialog($script:Win)) { return }
    $n = Select-AppList $d.FileName
    if (-not $n) { Show-Toast 'That file is not a RigCare app list.'; return }
    $t = if ($n.New -eq 1) { 'Ticked 1 app that is not on this PC yet.' } elseif ($n.New -gt 1) { 'Ticked {0} apps that are not on this PC yet.' -f $n.New } elseif ($n.Unknown -eq 0) { 'All apps on that list are already on this PC.' } else { '' }
    if ($n.Unknown -gt 0) { $t = ($t + ' ' + $(if ($n.Unknown -eq 1) { '1 app on that list is not known to this version of RigCare.' } else { '{0} apps on that list are not known to this version of RigCare.' -f $n.Unknown })).Trim() }
    Show-Toast $t 10
}

# Only ids that are on RigCare's own list are taken from a file
function Select-AppList([string]$Path) {
    try { $j = [IO.File]::ReadAllText($Path) | ConvertFrom-Json -ErrorAction Stop } catch { return $null }
    if ($null -eq $j.RigCareApps) { return $null }
    $n = [pscustomobject]@{ New = 0; Unknown = 0 }
    foreach ($id in @($j.RigCareApps)) {
        $r = @($script:AppRows | Where-Object { $_.Id -eq [string]$id })[0]
        if (-not $r) { $n.Unknown++ } elseif (-not $r.Have -and -not $r.Busy) { $r.Sel = $true; $n.New++ }
    }
    Update-AppBar
    return $n
}

# ---------------------------------------------------------------- tweaks page --

$script:TweakCat = 'All'

# Counts every change of a switch. A reading that was already on its way when one changed is too old.
$script:TweakSeq = 0

# The page can have been read again since: the row that is on it now
function Get-TweakRowNow($Row) {
    $x = @($script:TweakRows | Where-Object { $_.Id -eq $Row.Id })[0]
    if ($x) { return $x }
    return $Row
}

function Start-TweakLoad {
    [void](Start-Work 'Reading the settings' '$x = @(Get-TweakRows); [pscustomobject]@{ Rows = $x; Also = @(Get-OtherSaved $x); Damaged = (Get-DamagedBackup) }' $null {
        param($r, $seq)
        if ($r.Damaged) {
            Show-Ask -Title 'The saved old settings were damaged' -Text ('The file with the old values of your settings could not be read. A power cut can do that. Your settings stay as they are now. Most switches can still go to the Windows default. The privacy ones marked "Already set in Windows" are changed in Windows itself: Settings > Privacy & security. The damaged file is kept as "{0}".' -f $r.Damaged) -Alt 'Open the folder' -OnAlt { Open-ForUser (Split-Path -Parent $script:StateFile) }
        }
        # A switch changed while this was being read: read it once more
        if ($script:TweakRows -and $seq -ne $script:TweakSeq) { Start-TweakLoad; return }
        $script:TweakAlso = @($r.Also | Where-Object { $_ })
        $script:TweakRows = @(foreach ($t in @($r.Rows)) {
            $o = @($script:TweakRows | Where-Object { $_.Id -eq $t.Id })[0]
            # A switch that waits for its turn or is changing right now keeps its row
            if ($o -and $o.Busy) { $o; continue }
            $v = @{ Id = $t.Id; Name = $t.Name; Text = (Get-Sentence $t.Why); Group = $t.Group; Level = $t.Level; Rec = [bool]$t.Rec; On = [bool]$t.On; Mine = [bool]$t.Mine; Saved = [bool]$t.Saved; Apply = $t.Apply
                Does = (Get-Sentence $t.Does); Notice = (Get-Sentence $t.Notice); Down = (Get-Sentence $t.Down); Where = $t.Where; Lock = [string]$t.Lock; Keep = [bool]$t.Keep; Page = [string]$t.Page; Cmd = 'tweak:flip'; MoreText = 'Details'; MoreVis = 'Collapsed'; MoreBtn = 'Visible'; OneWay = [bool]$t.OneWay }
            # A line that is there already only gets the new values: open details stay open, and the list stays where it is
            if ($o) { foreach ($k in 'MoreVis', 'MoreText') { $v[$k] = $o[$k] }; $o.Put($v); $x = $o } else { $x = New-UiRow $v }
            Update-TweakRow $x
            $x
        })
        if ($UI.TweakCats.Children.Count -eq 0) { foreach ($c in 'All', 'Recommended', 'Changed by RigCare') { [void]$UI.TweakCats.Children.Add((New-Chip $c ('tweak:cat:' + $c) 'tweakcat' ($c -eq $script:TweakCat))) } }
        Show-TweakPage
        Update-Home
    } 'look' $null $script:TweakSeq)
}

function Update-TweakRow($R) {
    $can = -not (($R.OneWay -and $R.On) -or ($R.Lock -and -not ($R.Mine -and $R.On)) -or ($R.Keep -and $R.On -and -not $R.Mine))
    $b = if ($R.Lock) { $R.Lock, '' }
         elseif ($R.Keep -and $R.On -and -not $R.Mine) { 'Already set in Windows', '' }
         elseif ($R.Mine -and $R.On) { 'Set by RigCare', 'good' }
         elseif ($R.Rec -and -not $R.On) { 'Recommended', '' }
         elseif ($R.Level -eq 'care' -and -not $R.On) { 'Read the downside first', 'warn' }
         else { '', '' }
    $R.Put(@{ Busy = $false; Can = $can; Badge = $b[0]; BadgeKind = $b[1] })
}

function Show-TweakPage([switch]$Top) {
    if (-not $script:TweakRows) { return }
    $q = $UI.TweakSearch.Text.Trim()
    $l = @($script:TweakRows)
    if ($q) { $l = @($l | Where-Object { Test-Match @($_.Name, $_.Text, $_.Does, $_.Group) $q }) }
    elseif ($script:TweakCat -eq 'Recommended') { $l = @($l | Where-Object { $_.Rec }) }
    elseif ($script:TweakCat -eq 'Changed by RigCare') { $l = @($l | Where-Object { $_.Mine -or $_.Saved }) }
    $groups = @(foreach ($g in $script:TweakGroups) { $x = @($l | Where-Object { $_.Group -eq $g }); if ($x.Count) { New-UiGroup $g $x } })
    $l = @(foreach ($g in $groups) { $g['All'] })
    if (-not (Test-SameRows $script:TweakShown $l)) { $script:TweakShown = $l; Set-Rows $UI.TweakGroups $groups -Top:$Top } elseif ($Top) { $UI.TweakScroll.ScrollToTop() }
    $note = ''
    if ($groups.Count -eq 0) { $note = if ($q) { 'No tweak matches "' + $q + '".' } elseif ($script:TweakCat -eq 'Changed by RigCare') { 'RigCare has not changed any setting on this PC.' } else { 'Nothing here.' } }
    $UI.TweakNote.Text = $note; $UI.TweakNote.Visibility = Get-Vis $note
    Update-TweakBar
}

function Update-TweakBar {
    $n = @($script:TweakRows | Where-Object { $_.Rec -and -not $_.On -and -not $_.Lock }).Count
    $UI.TweakRec.Content = if ($n -eq 0) { 'All recommended ones are on' } elseif ($n -eq 1) { 'Switch on the 1 recommended' } else { "Switch on the $n recommended" }
    $UI.TweakRec.IsEnabled = ($n -gt 0)
    $UI.TweakUndo.IsEnabled = (@($script:TweakRows | Where-Object { $_.Mine -or $_.Saved }).Count + @($script:TweakAlso).Count -gt 0)
}

function Start-TweakFlip($Row) {
    $want = [bool]$Row.On    # the switch already moved with the click
    if (-not $script:IsAdmin) { $Row.On = -not $want; [void](Test-CanChange); return }
    if ($want -and $Row.Level -eq 'care') {
        $Row.On = $false
        Show-Ask -Title ('Switch on "{0}"?' -f $Row.Name) -Rows @(@('info', 'What it does', $Row.Does), @('warn', 'Downside', $Row.Down)) -Yes 'Switch it on' -No 'Leave it off' -Data $Row -OnYes { param($row) $row.On = $true; Start-TweakSet $row $true }
        return
    }
    Start-TweakSet $Row $want
}

function Start-TweakSet($Row, [bool]$On) {
    $Row = Get-TweakRowNow $Row; $Row.On = $On; $script:TweakSeq++
    $Row.Busy = $true; $Row.Can = $false; $Row.Badge = $(if ($On) { 'Switching on' } else { 'Putting it back' }); $Row.BadgeKind = ''
    [void](Start-Work ($(if ($On) { 'Switching on: ' } else { 'Switching off: ' }) + $Row.Name) 'param($d) Set-TweakState $d.Id $d.Name $d.On' ([pscustomobject]@{ Id = $Row.Id; Name = $Row.Name; On = $On }) {
        param($r, $row)
        $script:TweakSeq++; $row = Get-TweakRowNow $row
        Complete-Tweak $row $r
        if (-not $r.Ok -and $r.Blocked -and $row.Page) { Show-Ask -Title 'Windows blocks this change' -Text ('On this PC only the Settings app may change "{0}". Open it and switch it there.' -f $row.Name) -Yes 'Open Settings' -No 'Close' -Data $row.Page -OnYes { param($u) $script:ReadAgain = $true; Open-ForUser $u } }
        elseif (-not $r.Ok) { Show-Toast ('"{0}" was not changed. {1}' -f $row.Name, $r.Error) 10 } else { Show-ApplyHint @($row) }
        Update-TweakBar
        if (-not (Test-Working)) { Update-Home }
    } 'main' {
        param($e, $row)
        # A row that was read again since is right already
        $script:TweakSeq++
        if ((Get-TweakRowNow $row) -eq $row) { $row.On = -not $row.On; Update-TweakRow $row }
        Show-Toast $e
    } $Row)
}

function Complete-Tweak($Row, $R) {
    $Row.On = [bool]$R.On; $Row.Mine = [bool]$R.Mine; $Row.Saved = [bool]$R.Saved
    Update-TweakRow $Row
}

# What is still needed before a change shows: said once, for the most that is needed
function Show-ApplyHint($Rows) {
    $a = @($Rows | ForEach-Object { $_.Apply })
    if ($a -contains 'restart') { Show-Toast 'Done. Restart the PC to finish this change.' }
    elseif ($a -contains 'signout') { Show-Toast 'Done. Sign out and in again (or restart) to see this change.' }
    elseif ($a -contains 'explorer') {
        if ($script:Shared.U.Other) { Show-Toast 'Done. Sign out and in again to see this change.' }
        else { Show-ExplorerOffer }
    }
}

function Show-ExplorerOffer {
    # Said yes already, and the restart waits for the changes before it: it covers this one too
    if (@($script:Waiting | Where-Object { $_.Job.Code -eq 'Restart-Explorer' }).Count -gt 0) { return }
    Show-Ask -Title 'Restart Explorer to see the change?' -Text 'The taskbar closes and comes back in a second or two. Open folder windows close, and a file copy that is running stops. Apps and games stay open.' -Yes 'Restart Explorer' -No 'Later' -OnYes {
        [void](Start-Work 'Restarting Explorer' 'Restart-Explorer' $null { Show-Toast 'Done.' })
    }
}

function Start-TweakRecommended {
    if (-not (Test-CanChange)) { return }
    $todo = @($script:TweakRows | Where-Object { $_.Rec -and -not $_.On -and -not $_.Lock })
    if ($todo.Count -eq 0) { return }
    $rows = @(foreach ($t in $todo) { , @('info', $t.Name, $(if ($t.Down -match '^(none|nothing)\b') { $t.Text } else { 'Downside: ' + $t.Down })) })
    Show-Ask -Title $(if ($todo.Count -eq 1) { 'Switch on 1 tweak?' } else { "Switch on these $($todo.Count) tweaks?" }) -Text 'Your old settings are saved first. Every one of them can be switched off again on its own.' -Rows $rows -Yes 'Switch them on' -No 'Cancel' -Option 'Make a System Restore point first (up to a minute)' -Data $todo -OnYes {
        param($todo, $point)
        $script:TweakSeq++; $todo = @($todo | ForEach-Object { Get-TweakRowNow $_ })
        foreach ($t in $todo) { $t.Busy = $true; $t.Can = $false; $t.Badge = 'Waiting' }
        [void](Start-Work 'Switching on the tweaks' 'param($d) Invoke-TweakSet $d.Items $d.Point' ([pscustomobject]@{ Items = @($todo | ForEach-Object { [pscustomobject]@{ Id = $_.Id; Name = $_.Name } }); Point = $point }) {
            param($r, $todo)
            Complete-TweakSet $r $todo
            $rows = @(foreach ($x in @($r.Failed)) { , @('bad', $x.Name, $x.Error) }) + @(foreach ($x in @($r.Done)) { , @('ok', $x.Name, '') })
            $txt = Get-PointText $r.Point
            $n = @($r.Done | Where-Object { $_ }).Count; $ids = @($r.Done | ForEach-Object { $_.Id })
            if (@($todo | Where-Object { $ids -contains $_.Id -and $_.Apply -ne 'now' }).Count -gt 0) { $txt = ($txt + ' Restart the PC to finish.').Trim() }
            if ($r.Stopped) { $txt = ('Stopped before the end. ' + $txt).Trim() }
            Show-Ask -Title $(if ($n -eq 1) { '1 tweak is on' } else { "$n tweaks are on" }) -Text $txt -Rows $rows
        } 'main' { param($e, $todo) $script:TweakSeq++; foreach ($t in $todo) { Update-TweakRow (Get-TweakRowNow $t) }; Show-Toast $e; Start-TweakLoad } $todo)
    }
}

function Complete-TweakSet($R, $Todo) {
    $script:TweakSeq++
    foreach ($t in @($Todo | ForEach-Object { Get-TweakRowNow $_ })) {
        $x = @(@($R.Done) + @($R.Failed) | Where-Object { $_.Id -eq $t.Id })[0]
        if ($x) { Complete-Tweak $t $x } else { Update-TweakRow $t }
    }
    Update-TweakBar; Update-Home
}

function Get-PointText([string]$Point) {
    switch ($Point) {
        'ok' { return 'A System Restore point was made first.' }
        'recent' { return 'Windows made a restore point in the last 24 hours and allows one a day, so that one counts.' }
        'off' { return 'No restore point was made: System Restore is off on this PC. The old settings are still saved, so each switch can go back.' }
    }
    return ''
}

function Start-TweakUndoAll {
    if (-not (Test-CanChange)) { return }
    $mine = @($script:TweakRows | Where-Object { $_.Mine -or $_.Saved })
    Show-Ask -Title 'Put everything back?' -Text 'Every setting RigCare changed goes back to how it was before.' -Rows (@(foreach ($m in $mine) { , @('info', $m.Name, $(if ($m.Mine) { '' } else { 'You switched it off here. It goes back to how it was before.' })) }) + @(foreach ($n in @($script:TweakAlso)) { , @('info', $n, '') })) -Yes 'Put it all back' -No 'Cancel' -OnYes {
        [void](Start-Work 'Putting the old settings back' '$n = Invoke-Revert; $s = Get-State; if ($n -eq 0) { $s.LastTweaks = ""; Save-State $s }; $n' $null {
            param($left)
            $script:TweakSeq++
            Start-TweakLoad
            Update-UpdateInfo
            if ([int]$left -gt 0) { Show-Toast ('{0} setting(s) could not be put back. Restart the PC and try again.' -f $left) 10 }
            else { Show-Ask -Title 'Everything is back' -Text 'All settings RigCare changed are as they were. Restart the PC so every part of Windows notices.' }
        })
    }
}

# ----------------------------------------------------------------- clean page --

function Start-CleanScan {
    $UI.CleanNote.Text = 'Measuring. Nothing is deleted yet.'; $UI.CleanNote.Visibility = 'Visible'
    $UI.CleanGo.IsEnabled = $false
    [void](Start-Work 'Measuring what can go' 'Get-CleanScan' $null { param($r) Show-CleanScan $r } 'look')
}

function Show-CleanScan($Scan) {
    $script:CleanNow = $Scan
    $groups = @()
    $new = {
        param([string]$Id, [string]$Name, [double]$Bytes, [bool]$Sel, [string]$Text, $Target, [string]$Open)
        $r = New-UiRow @{ Id = $Id; Name = $Name; Bytes = $Bytes; Size = $(if ($Bytes -gt 0) { Format-Size $Bytes } else { '' }); Sel = $Sel; Text = $Text; Cmd = 'clean:pick'; Target = $Target; Glyph = (Get-Glyph 'clean' $Name) }
        if ($Id -eq 'target') { Add-Logo2 $r $Name }
        if ($Open) { $r.Can = $false; $r.Sel = $false; $r.Badge = 'Open right now, so it is skipped'; $r.BadgeKind = 'warn'; $r.Cmd2 = 'clean:close'; $r.Cmd2Text = 'Close ' + $Open; $r.Cmd2Vis = 'Visible'; $r.App = $Open }
        return $r
    }
    $all = @()
    $apps = @('Browser caches', 'Discord cache', 'Game and launcher caches', 'App caches')
    foreach ($g in @(@('Windows', @($script:GroupOrder | Where-Object { $apps -notcontains $_ })), @('Browsers, launchers and apps', $apps))) {
        $rows = @(foreach ($k in $g[1]) { foreach ($t in @($Scan.Targets | Where-Object { $_.Group -eq $k -and -not $_.Optional -and ($_.Bytes -gt 0 -or $_.Open) })) { & $new 'target' $t.Name $t.Bytes $true '' $t ([string]$t.Open) } })
        if ($rows.Count) { $groups += New-UiGroup $g[0] $rows; $all += $rows }
    }
    $more = @()
    if ($Scan.Shaders -and $Scan.Shaders.OldBytes -gt 0) { $more += & $new 'shaders' 'Old shader files' $Scan.Shaders.OldBytes ($Scan.Shaders.OldBytes -gt 0) ('Shader files no game used in the last {0} days. A game you have not played for a while can stutter a little at first.' -f $Scan.Shaders.Days) $null '' }
    if ($Scan.Recycle -gt 0) { $more += & $new 'recycle' 'Recycle Bin' $Scan.Recycle $false 'Everything in it is gone for good.' $null '' }
    foreach ($t in @($Scan.Targets | Where-Object { $_.Optional -and ($_.Bytes -gt 0 -or $_.Open) })) { $more += & $new 'target' $t.Name $t.Bytes $false 'Matches Fortnite saved by itself. Replays you named are kept.' $t ([string]$t.Open) }
    $dt = 'Removes replaced Windows Update files with Windows'' own tool. Takes 5 to 20 minutes. '
    $dt += if ($null -eq $Scan.DeepDays) { 'Not done yet. After it, updates already installed can no longer be uninstalled.' } else { 'Last done ' + (Get-AgoText $Scan.DeepDays) + '.' }
    $more += & $new 'deep' 'Deep Windows Update cleanup' 0 $false $dt $null ''
    $groups += New-UiGroup 'Your choice' $more
    $all += $more
    # The same lines as on the page now: they stay and get the new values, so the list does not move
    $old = @($script:CleanRows); $same = ($old.Count -eq $all.Count)
    for ($i = 0; $same -and $i -lt $all.Count; $i++) { if ($old[$i].Name -cne $all[$i].Name) { $same = $false } }
    if ($same) { for ($i = 0; $i -lt $all.Count; $i++) { $old[$i].Put($all[$i]) } }
    else { $script:CleanRows = $all; $script:CleanHeads = $groups; Set-Rows $UI.CleanGroups $groups }
    $UI.CleanNote.Text = if ($Scan.WindowsOld) { 'A copy of your previous Windows (Windows.old) is on this drive. Remove it in Settings > System > Storage > Temporary files if you do not want to go back.' } else { '' }
    $UI.CleanNote.Visibility = Get-Vis $UI.CleanNote.Text
    Update-CleanBar
}

function Update-CleanBar {
    $UI.CleanLast.Visibility = Get-Vis ([bool]$script:CleanLog -or [IO.File]::Exists((Get-LastCleanFile)))
    $sel = @($script:CleanRows | Where-Object { $_.Sel })
    $b = 0.0; foreach ($r in $sel) { $b += [double]$r.Bytes }
    $UI.CleanGo.Content = if ($b -gt 0) { 'Clean ' + (Format-Size $b) } else { 'Clean' }
    $UI.CleanGo.IsEnabled = ($sel.Count -gt 0 -and ($b -gt 0 -or @($sel | Where-Object { $_.Id -eq 'deep' }).Count -gt 0))
    $open = @($script:CleanRows | Where-Object { $_.Cmd2Text } | ForEach-Object { $_.App } | Select-Object -Unique)
    $UI.CleanSum.Text = if ($open.Count -gt 0) { 'Open and skipped: ' + ($open -join ', ') + '. Close them to clean their cache too.' } else { 'Untick anything you want to keep.' }
    Update-AllText $script:CleanHeads
}

function Start-Clean {
    if (-not (Test-CanChange)) { return }
    $sel = @($script:CleanRows | Where-Object { $_.Sel })
    if ($sel.Count -eq 0) { return }
    $data = [pscustomobject]@{ Targets = @($sel | Where-Object { $_.Id -eq 'target' } | ForEach-Object { $_.Target }); Shaders = $null
                               Recycle = (@($sel | Where-Object { $_.Id -eq 'recycle' }).Count -gt 0); Deep = (@($sel | Where-Object { $_.Id -eq 'deep' }).Count -gt 0) }
    if (@($sel | Where-Object { $_.Id -eq 'shaders' }).Count -gt 0) { $data.Shaders = $script:CleanNow.Shaders }
    $go = {
        param($data)
        $UI.CleanGo.IsEnabled = $false
        [void](Start-Work 'Cleaning' 'param($d) Invoke-CleanRun $d.Targets $d.Shaders $d.Recycle $d.Deep' $data { param($r) Set-CleanLog $r; Show-CleanResult $r; Start-CleanScan; Update-Home; Start-DriveLoad } 'main' {
            param($e, $since)
            Show-Ask -Title 'The cleanup did not finish' -Text (Get-Sentence $e) -Alt $(if (Set-CleanLogAfterError $since) { 'Show every deleted file' } else { '' }) -OnAlt { Show-CleanList }
            Start-CleanScan
        } (Get-Date))
    }
    # The files on the list are listed on the page already. Only what cannot come back is asked again.
    if ($data.Recycle -or $data.Deep) {
        $rows = @()
        if ($data.Recycle) { $rows += , @('warn', 'Recycle Bin', 'Everything in it is deleted for good.') }
        if ($data.Deep) { $rows += , @('warn', 'Deep Windows Update cleanup', 'Updates already installed can no longer be uninstalled.') }
        Show-Ask -Title 'Clean these too?' -Text 'This cannot be undone.' -Rows $rows -Safe -Yes 'Clean' -No 'Cancel' -Data $data -OnYes $go
    } else { & $go $data }
}

function Get-LastCleanFile { return (Join-Path (Split-Path -Parent $script:StateFile) 'last-clean.txt') }

# Keeps the list of a cleanup that just ended
function Set-CleanLog($R) {
    if (-not $R.List -and [double]$R.Freed -le 0) { return }    # nothing was deleted: the list before it stays
    $script:CleanLog = $script:LastLog; $script:CleanList = [string]$R.List
    if ($UI.JobLog.Visibility -eq 'Visible') { $UI.JobList.Visibility = Get-Vis $script:CleanList }
}

# After an error in the middle: what was deleted until then was saved. Is there such a list?
function Set-CleanLogAfterError($Since) {
    $f = Get-LastCleanFile
    try { $ok = [IO.File]::Exists($f) -and [IO.File]::GetLastWriteTime($f) -gt $Since } catch { $ok = $false }
    if ($ok) { Set-CleanLog ([pscustomobject]@{ List = $f; Freed = 0.0 }) }
    return [bool]$ok
}

function Show-CleanResult($R) {
    $rows = @(@($R.Rows) | Where-Object { $_.Bytes -gt 0 } | Sort-Object Bytes -Descending | Select-Object -First 12 | ForEach-Object { , @('ok', $_.Name, (Format-Size $_.Bytes)) })
    foreach ($x in @($R.Rows | Where-Object { $_.Name -match 'did not finish' })) { $rows = @(, @('warn', $x.Name, 'Restart the PC and try it again.')) + $rows }
    $t = @(Get-CleanMeaning ([double]$R.Freed)) -join ' '
    if ([int]$R.Files -gt 0) { $t = $(if ([int]$R.Files -eq 1) { '1 file was deleted. ' } else { '{0:N0} files were deleted. ' -f [int]$R.Files }) + $t }
    if (@($R.Skipped).Count -gt 0) { $t += ' Skipped because they are open: ' + (@($R.Skipped) -join ', ') + '.' }
    if ($R.Stopped) { $t = 'Stopped before the end. ' + $t }
    Show-Ask -Title ((Format-Size ([double]$R.Freed)) + ' freed') -Text $t.Trim() -Rows $rows -Alt $(if ($R.List) { 'Show every deleted file' } else { '' }) -OnAlt { Show-CleanList }
}

function Start-DriveLoad {
    [void](Start-Work 'Reading the drives' '@(Get-Drives | ForEach-Object { [pscustomobject]@{ Id = $_.DeviceID; Label = [string]$_.VolumeName; Free = [double]$_.FreeSpace; Size = [double]$_.Size } })' $null { param($r) Update-Drives $r } 'look')
}

function Start-CloseApp([string]$Name, [string[]]$Procs, [scriptblock]$Then, [bool]$Cache = $false) {
    Show-Ask -Title ('Close {0}?' -f $Name) -Text 'Save your work first. Closing it can end calls, downloads and matches. It is asked to close normally, so it can still ask you to save.' -Yes ('Close ' + $Name) -No 'Cancel' -Option 'If it stays open, force it to close' -OptionOn $false -Data ([pscustomobject]@{ Name = $Name; Procs = $Procs; Then = $Then; Cache = $Cache }) -OnYes { param($d, $force) Start-CloseWork $d $force }
}

function Start-CloseWork($App, [bool]$Force) {
    [void](Start-Work ('Closing ' + $App.Name) 'param($d) @(Close-ByName $d.Procs $d.Force $d.Cache)' ([pscustomobject]@{ Procs = $App.Procs; Force = $Force; Cache = $App.Cache }) {
        param($left, $t)
        $d = $t.App; $why = @(@($left) | Where-Object { $_ } | ForEach-Object { [string]$_.Why })
        if ($why.Count -eq 0) { Show-Toast ('{0} is closed.' -f $d.Name) }
        elseif (-not $t.Force -and $why -contains 'open') {
            Show-Ask -Title ('{0} is still open' -f $d.Name) -Text 'It can be asking you something in its own window, or keep running next to the clock. You can force it to close: anything not saved in it is lost.' -Safe -Yes 'Force it to close' -No 'Leave it open' -Data $d -OnYes { param($d) Start-CloseWork $d $true }
        } else { Show-Ask -Title ('{0} is still open' -f $d.Name) -Text (Get-StillOpenText $why $d.Name) }
        if ($d.Then) { & $d.Then }
    } 'main' $null ([pscustomobject]@{ App = $App; Force = $Force }))
}

# Why an app is open even after RigCare closed it by force, and what helps
function Get-StillOpenText([string[]]$Why, [string]$Name) {
    if ($Why -contains 'denied') { return $(if ($script:IsAdmin) { 'Windows or your antivirus does not let RigCare close it. Close it yourself, or restart the PC and clean up before you open it.' } else { 'Windows did not allow it, because RigCare runs without admin rights. Start RigCare again and click "Yes" on the Windows prompt.' }) }
    if ($Why -contains 'again') { return ('It was closed, but it starts itself again right away. In a browser, open Settings > System and switch off "Continue running background apps" (in Edge also "Startup boost"). Then close {0} again.' -f $Name) }
    if ($Why -contains 'inside') { return 'RigCare runs inside it, so closing it would close RigCare too. Start RigCare from the desktop instead.' }
    if ($Why -contains 'never') { return 'It is a part of Windows or an anti-cheat, so RigCare never closes it.' }
    return 'Close it from the tray next to the clock, or restart the PC and clean up before you open it.'
}

# --------------------------------------------------------------- quick boost --

function Start-QuickPlan {
    if (-not (Test-CanChange)) { return }
    $UI.QuickBtn.IsEnabled = $false; $UI.QuickBtn.Content = 'Looking what to do'
    [void](Start-Work 'Looking what to do' 'Get-QuickPlan' $null {
        param($plan)
        $UI.QuickBtn.IsEnabled = $true; $UI.QuickBtn.Content = 'Quick Boost'
        $run = @($plan.Scan.Targets | Where-Object { -not $_.Optional -and $_.Bytes -gt 0 })
        $b = 0.0; foreach ($t in $run) { $b += $t.Bytes }
        $sb = if ($plan.Scan.Shaders) { [double]$plan.Scan.Shaders.OldBytes } else { 0.0 }
        $rows = @()
        if ($b -gt 0) { $rows += , @('info', ('Clean up ' + (Format-Size $b)), 'Temp files, caches and leftovers. Your files, passwords, logins and game saves stay.') }
        if ($sb -gt 0) { $rows += , @('info', ('Clear {0} of old shader files' -f (Format-Size $sb)), 'Only ones no game used lately.') }
        foreach ($t in @($plan.Tweaks)) { $rows += , @('info', ('Switch on: ' + $t.Name), (Get-Sentence $t.Why)) }
        $open = @($plan.Scan.Targets | Where-Object { $_.Open -and -not $_.Optional } | ForEach-Object { $_.App } | Select-Object -Unique)
        if ($open.Count -gt 0) { $rows += , @('warn', ('Skipped because they are open: ' + ($open -join ', ')), 'Close them first if you want their cache cleaned too.') }
        if ($b + $sb -le 0 -and @($plan.Tweaks).Count -eq 0) { Show-Ask -Title 'Nothing to do' -Text 'This PC is clean and the recommended tweaks are on.' -Rows $rows; return }
        $opt = if (@($plan.Tweaks).Count -gt 0) { 'Make a System Restore point first (up to a minute)' } else { '' }
        Show-Ask -Title 'Quick Boost will do this' -Rows $rows -Yes 'Start' -No 'Cancel' -Option $opt -Data $plan -OnYes {
            param($plan, $point)
            [void](Start-Work 'Quick Boost' 'param($d) Invoke-QuickRun $d.Plan $d.Point' ([pscustomobject]@{ Plan = $plan; Point = $point }) {
                param($r)
                Set-CleanLog $r.Clean
                $done = @($r.Tweaks.Done)
                $rows = @(, @('ok', ((Format-Size ([double]$r.Clean.Freed)) + ' freed'), ''))
                foreach ($x in $done) { $rows += , @('ok', ($x.Name), 'Switched on') }
                foreach ($x in @($r.Tweaks.Failed)) { $rows += , @('bad', $x.Name, $x.Error) }
                Show-Ask -Title $(if ($r.Clean.Stopped -or $r.Tweaks.Stopped) { 'Quick Boost was stopped' } else { 'Quick Boost is done' }) -Text ($(if ($r.Clean.Stopped -or $r.Tweaks.Stopped) { 'Not everything was cleaned or switched on. ' }) + (Get-PointText $r.Tweaks.Point) + $(if ($done.Count) { ' Restart the PC to finish the tweaks.' } else { '' })).Trim() -Rows $rows -Alt $(if ($r.Clean.List) { 'Show every deleted file' } else { '' }) -OnAlt { Show-CleanList }
                Start-TweakLoad; Start-DriveLoad; Update-Home
                if ($script:CleanRows) { Start-CleanScan }
            } 'main' {
                param($e, $since)
                Show-Ask -Title 'Quick Boost did not finish' -Text (Get-Sentence $e) -Alt $(if (Set-CleanLogAfterError $since) { 'Show every deleted file' } else { '' }) -OnAlt { Show-CleanList }
                Start-TweakLoad; Start-DriveLoad
            } (Get-Date))
        }
    } 'look' { param($e) $UI.QuickBtn.IsEnabled = $true; $UI.QuickBtn.Content = 'Quick Boost'; Show-Toast $e })
}

# ------------------------------------------------------- startup and bloatware --

function Start-StartupLoad {
    [void](Start-Work 'Reading startup apps' 'Get-StartupList' $null {
        param($r)
        $rows = @(foreach ($a in @($r | Where-Object { $_ })) {
            $note = [string]$a.Note
            $x = New-UiRow @{ Name = $a.Display; Text = $(if ($a.Desc -and $a.Desc -ne $a.Display) { $a.Desc } else { '' }); On = [bool]$a.On; Cmd = 'start:flip'; App = $a; MoreBtn = 'Collapsed'; MoreVis = 'Collapsed'; MoreText = ''; Letter = $(if ([string]$a.Display -match '[A-Za-z0-9]') { $Matches[0].ToUpper() } else { '?' }) }
            Add-Logo2 $x ([string]$a.Display)
            if ($note -like 'keep*') { $x.Badge = 'Keep this on: ' + ($note -replace '^keep on: ', ''); $x.BadgeKind = 'warn' } elseif ($note) { $x.Badge = $note }
            $x
        })
        # The same apps as on the page now: their lines stay and get the new values. One that is changing right now is left alone.
        $old = @($script:StartRows); $same = ($rows.Count -gt 0 -and $old.Count -eq $rows.Count)
        for ($i = 0; $same -and $i -lt $rows.Count; $i++) { if ($old[$i].Name -cne $rows[$i].Name -or $old[$i].Badge -cne $rows[$i].Badge) { $same = $false } }
        if ($same) {
            for ($i = 0; $i -lt $rows.Count; $i++) { if ($old[$i].Can) { $old[$i].Put(@{ On = $rows[$i].On; Text = $rows[$i].Text; TextVis = $rows[$i].TextVis; App = $rows[$i].App }) } }
            $rows = $old
        }
        $free = @($rows | Where-Object { $_.Badge -notlike 'Keep*' }); $keep = @($rows | Where-Object { $_.Badge -like 'Keep*' })
        $g = @(); if ($free.Count) { $g += New-UiGroup 'Your choice' $free }; if ($keep.Count) { $g += New-UiGroup 'Better left on' $keep }
        if (-not $same) { Set-Rows $UI.StartGroups $g }
        $on = @($rows | Where-Object { $_.On }).Count
        $UI.StartNote.Text = if ($rows.Count -eq 0) { 'No apps start with Windows on this PC.' } else { '{0} of {1} apps start with Windows.' -f $on, $rows.Count }
        $script:StartRows = $rows
    } 'look')
}

function Start-StartupFlip($Row) {
    $want = [bool]$Row.On
    if (-not $script:IsAdmin) { $Row.On = -not $want; [void](Test-CanChange); return }
    $Row.Can = $false
    [void](Start-Work ('Changing ' + $Row.Name) 'param($d) Set-StartupApp $d.App $d.On' ([pscustomobject]@{ App = $Row.App; On = $want }) {
        param($ok, $row)
        $row.Can = $true
        if (-not $ok) { $row.On = -not $row.On; Show-Toast ('Windows did not let RigCare change "{0}".' -f $row.Name); return }
        $UI.StartNote.Text = '{0} of {1} apps start with Windows. This counts from the next start of the PC.' -f @($script:StartRows | Where-Object { $_.On }).Count, $script:StartRows.Count
    } 'main' { param($e, $row) $row.Can = $true; $row.On = -not $row.On; Show-Toast $e } $Row)
}

function Start-BloatLoad {
    [void](Start-Work 'Looking for bloatware' 'Get-BloatState' $null {
        param($r)
        $junk = @(); $own = @()
        foreach ($a in @($r.Apps)) {
            $x = New-UiRow @{ Name = $a.Name; Text = ''; Sel = [bool]$a.Junk; Cmd = 'bloat:pick'; App = $a; Glyph = (Get-Glyph 'bloat' $a.Name) }
            if (-not $x.Glyph) { $x.Letter = ([string]$a.Name).Substring(0, 1).ToUpper(); $x.PicVis = 'Visible' }
            if ($a.Junk) { $junk += $x } else { $own += $x }
        }
        $g = @()
        if ($junk.Count) { $g += New-UiGroup 'Most people never use these' $junk }
        if ($own.Count) { $g += New-UiGroup 'Your choice' $own 'Some people use these, so none are ticked.' }
        Set-Rows $UI.BloatGroups $g
        $script:BloatRows = @($junk) + @($own); $script:BloatHeads = $g
        $UI.BloatNote.Text = if ($script:BloatRows.Count -eq 0) { 'No preinstalled extras found. This PC is clean.' } else { '' }
        $UI.BloatNote.Visibility = Get-Vis $UI.BloatNote.Text
        $back = @(foreach ($p in @($r.Removed)) { New-UiRow @{ Name = $p.Name; Text = ''; Cmd = 'bloat:back'; CmdText = 'Put back'; App = $p; Glyph = (Get-Glyph 'bloat' $p.Name) } })
        Set-Rows $UI.BloatBack @(if ($back.Count) { New-UiGroup 'Removed by RigCare' $back })
        Update-BloatBar
    } 'look')
}

function Update-BloatBar {
    $n = @($script:BloatRows | Where-Object { $_.Sel }).Count
    $UI.BloatGo.Content = if ($n -eq 0) { 'Remove' } elseif ($n -eq 1) { 'Remove 1 app' } else { "Remove $n apps" }
    $UI.BloatGo.IsEnabled = ($n -gt 0)
    Update-AllText $script:BloatHeads
}

function Start-BloatRemove {
    if (-not (Test-CanChange)) { return }
    $sel = @($script:BloatRows | Where-Object { $_.Sel })
    if ($sel.Count -eq 0) { return }
    Show-Ask -Title $(if ($sel.Count -eq 1) { 'Remove 1 app?' } else { "Remove these $($sel.Count) apps?" }) -Text 'They are uninstalled for your account, with the settings and files each app keeps inside itself. You can put them back from this page while Windows still has a copy. Microsoft no longer offers a few old ones in its Store: Paint 3D, 3D Viewer, 3D Builder and Maps.' -Rows @(foreach ($s in $sel) { , @('info', $s.Name, '') }) -Yes 'Remove' -No 'Cancel' -Safe -Data @($sel | ForEach-Object { $_.App }) -OnYes {
        param($apps)
        [void](Start-Work 'Removing apps' 'param($a) $a = @($a); $n = Invoke-BloatRemove $a; [pscustomobject]@{ Done = $n; Apps = @($a | ForEach-Object { [pscustomobject]@{ Name = $_.Name; Ok = [bool]$_.Ok; Tried = ($null -ne $_.Ok) } }) }' $apps {
            param($r)
            $bad = @($r.Apps | Where-Object { -not $_.Ok })
            if ($bad.Count -gt 0) { Show-Ask -Title ('{0} removed, {1} not' -f $r.Done, $bad.Count) -Rows @(foreach ($b in $bad) { , @($(if ($b.Tried) { 'bad' } else { 'info' }), $b.Name, $(if ($b.Tried) { 'Windows would not remove it' } else { 'Not started, because you stopped it.' })) }) }
            else { Show-Toast $(if ($r.Done -eq 1) { '1 app removed.' } else { '{0} apps removed.' -f $r.Done }) }
            Start-BloatLoad
        })
    }
}

function Start-BloatBack($Row) {
    if (-not (Test-CanChange)) { return }
    [void](Start-Work ('Putting back ' + $Row.Name) @'
param($p)
$all = @(Read-Removed)
$mine = @($all | Where-Object { $_.Name -eq $p.Name }); $rest = @($all | Where-Object { $_.Name -ne $p.Name })
$left = @(Invoke-BloatRestore $mine $rest)
($left.Count -eq 0)
'@ $Row.App {
        param($ok, $row)
        if ($ok) { Show-Toast ('{0} is back in the Start menu.' -f $row.Name) }
        else { Show-Ask -Title ('Get {0} from the Microsoft Store' -f $row.Name) -Text 'Windows no longer has a copy of it on this PC. Look for it in the Store and click Get. If it is not there, Microsoft does not offer it any more.' -Yes 'Open the Store' -No 'Close' -Data $row.Name -OnYes { param($n) Open-ForUser ('ms-windows-store://search/?query=' + [uri]::EscapeDataString($n)) } }
        Start-BloatLoad
    } 'main' $null $Row)
}

# ----------------------------------------------------------------- games page --

function Start-SlowScan {
    $UI.SlowBtn.IsEnabled = $false; $UI.SlowNote.Text = 'Measuring for two seconds'
    [void](Start-Work 'Measuring' @'
$r = Get-SlowApps
[pscustomobject]@{ Cpu = $r.Cpu; RamUsed = $r.RamUsed; RamTotal = $r.RamTotal; Gpu = $r.Gpu
    Top = @($r.Top | ForEach-Object { [pscustomobject]@{ Name = $_.Name; Display = $_.Display; Cpu = $_.Cpu; Ram = $_.Ram; Gpu = $_.Gpu; Closable = $_.Closable } }) }
'@ $null {
        param($r)
        $UI.SlowBtn.IsEnabled = $true; $UI.SlowBtn.Content = 'Measure again'
        $ram = [double]$r.RamUsed / [math]::Max(1.0, [double]$r.RamTotal) * 100
        $say = if ($r.Cpu -ge 85) { 'The processor is the limit right now.' } elseif ($ram -ge 88) { 'RAM is almost full: close what you do not need.' } elseif ($null -ne $r.Gpu -and $r.Gpu -ge 90) { 'The graphics card is fully used. In a game that is normal.' } else { 'Nothing is at its limit right now.' }
        $UI.SlowNote.Text = ('{0} Processor {1:N0}%, RAM {2} of {3}{4}.' -f $say, $r.Cpu, (Format-Size $r.RamUsed), (Format-Size $r.RamTotal), $(if ($null -ne $r.Gpu) { ', graphics card {0:N0}%' -f $r.Gpu } else { '' }))
        Set-Rows $UI.SlowRows @(foreach ($a in @($r.Top)) { New-UiRow @{ Name = $(switch ($a.Name) { 'MsMpEng' { 'Microsoft Defender (antivirus)' } 'powershell' { 'Windows PowerShell (RigCare runs in it)' } default { $a.Display } }); Proc = $a.Name; Cpu = ('{0:N0}%' -f $a.Cpu); Ram = (Format-Size $a.Ram); Gpu = $(if ($null -ne $r.Gpu) { '{0:N0}%' -f $a.Gpu } else { '-' }); CmdText = $(if ($a.Closable) { 'Close' } else { '' }) } })
        $UI.SlowPanel.Visibility = 'Visible'
    } 'look' { param($e) $UI.SlowBtn.IsEnabled = $true; $UI.SlowNote.Text = 'Windows did not give the numbers. Try again in a moment.' })
}

function Start-FilesLoad { [void](Start-Work 'Checking game files' 'Get-GameFileRows' $null { param($r) Show-GameFileRows $r } 'look') }

function Show-GameFileRows($R) {
    $script:FilesNow = $R
    Set-Rows $UI.FilesRows @(foreach ($x in @($R.Rows)) {
        $u = if ($x.Kind -eq 'ok') { '' } elseif ($x.Name -like 'DirectX*') { 'open:' + $script:DxUrl } else { '' }
        New-UiRow @{ Kind = $x.Kind; Name = $x.Name; Text = ($x.Text + $(if ($x.Hint) { '. ' + $x.Hint } else { '' })); Cmd = $u; CmdText = $(if ($u) { 'Get it from Microsoft' } else { '' }); Letter = $(if ($x.Name -like 'DirectX*') { 'DX' } else { 'C++' }) }
    })
    $n = @($R.Fix).Count
    $UI.FilesFix.Visibility = Get-Vis ($n -gt 0)
    $need = @($R.Rows | Where-Object { $_.Kind -eq 'warn' }).Count
    $UI.FilesNote.Text = if ($need -gt 0) { 'Something most games need is missing or old.' } elseif ($n -gt 0) { 'New games have what they need. Some older games may ask for the rest.' } else { 'Everything is there.' }
}

function Start-FilesFix {
    if (-not (Test-CanChange)) { return }
    $fix = @($script:FilesNow.Fix)
    if ($fix.Count -eq 0) { return }
    Show-Ask -Title 'Install these from Microsoft?' -Text 'winget gets them from Microsoft and checks each file. Close your games first. Going on accepts Microsoft''s license terms for them.' -Rows @(foreach ($f in $fix) { , @('info', $f.Name, '') }) -Yes 'Install' -No 'Cancel' -Data $fix -OnYes {
        param($fix)
        [void](Start-Work 'Installing game files' 'param($l) Invoke-VcFix @($l)' $fix {
            param($r, $fix)
            Show-GameFileRows $r.State
            $res = @($r.Results | Where-Object { $_ }); $did = @($res | ForEach-Object { $_.Id })
            $rest = @($fix | Where-Object { $did -notcontains $_.Id })
            $bad = @($res | Where-Object { -not $_.Ok }).Count
            $rows = @(foreach ($x in $res) { , @($(if ($x.Ok) { 'ok' } else { 'bad' }), $x.Name, $(if ($x.Ok) { '' } else { $x.Text })) }) + @(foreach ($x in $rest) { , @('info', $x.Name, 'Not started.') })
            Show-Ask -Title $(if ($bad + $rest.Count -eq 0) { 'Game files are installed' } else { 'Some are still missing' }) -Text $(if (@($res | Where-Object { -not $_.Ok -and $_.Code -eq -1978335189 }).Count) { 'The list says what to do. Then press "Check again".' } elseif ($bad) { 'Restart the PC and check again.' } elseif ($rest.Count) { 'Press "Install what is missing" again for the rest.' } else { 'A game that said a file like MSVCP140.dll was missing should start now.' }) -Rows $rows
        } 'main' $null $fix)
    }
}

function Show-Guide([string]$Tier) {
    if ($UI.GuideTabs.Children.Count -eq 0) { foreach ($t in 'gtx', 'rtx2030', 'rtx4050', 'amd', 'intel') { [void]$UI.GuideTabs.Children.Add((New-Chip $script:TierNames[$t] ('guide:' + $t) 'guide' ($t -eq $Tier))) } }
    foreach ($c in $UI.GuideTabs.Children) { if ($c.Tag -eq ('guide:' + $Tier) -and -not $c.IsChecked) { $c.IsChecked = $true } }
    $script:GuideTier = $Tier
    $mine = ($script:PcNow -and $script:PcNow.Tier -eq $Tier)
    Set-Rows $UI.GuideRows @(Get-GpuGuideRows $Tier $mine | ForEach-Object { New-UiRow @{ Kind = $_.Kind; Name = $_.Name; Text = $_.Text } })
    $app = $null
    if ($script:Shared.U) { $script:U = $script:Shared.U; $app = Get-VendorApp $Tier }
    $script:GuideApp = $app
    $UI.GuideOpen.Visibility = Get-Vis ([bool]$app)
    if ($app) { $UI.GuideOpen.Content = 'Open ' + $app.Name }
}

# -------------------------------------------------------------- internet page --

function Start-NetTest {
    $UI.NetBtn.IsEnabled = $false; $UI.NetNote.Text = 'Testing. This takes about 7 seconds.'
    [void](Start-Work 'Testing the connection' 'Invoke-NetTest' $null {
        param($r)
        $UI.NetBtn.IsEnabled = $true; $UI.NetBtn.Content = 'Test again'
        $how = switch ($r.Link.Kind) { 'wifi' { 'Wi-Fi' + $(if ($r.Link.Band) { ' ' + $r.Link.Band + ' GHz' } else { '' }) + $(if ($null -ne $r.Link.Signal) { ', signal ' + $r.Link.Signal + '%' } else { '' }) } 'cable' { 'Cable' } 'other' { 'VPN or virtual adapter' } default { 'Not connected' } }
        $UI.NetNote.Text = $how + $(if ($r.Link.Mbps -gt 0) { ', link speed {0:N0} Mbps' -f $r.Link.Mbps } else { '' })
        # One table: your router, then the cities, the closest first. The verdict is about the marked one.
        $far = [math]::Max(80.0, [double](@($r.Places | ForEach-Object { $_.Avg }) | Measure-Object -Maximum).Maximum)
        $line = { param($What, $S, $Main) New-UiRow @{ Name = $What; Size = $(if ($S.Avg -lt 1) { 'under 1 ms' } else { '{0:N0} ms' -f $S.Avg }); Pct = [math]::Max(1.0, $S.Avg / $far * 100); Main = $Main } }
        Set-Rows $UI.NetPlaces @(if ($r.Gw -and $r.Gw.Ok) { & $line 'Your router' $r.Gw $false }; foreach ($p in $r.Places) { & $line $p.City $p ($p.City -eq $r.Net.City) })
        $UI.NetFacts.Text = if ($r.Net.Ok) { 'On the way to {0}, ping jumps by {1:N1} ms and {2:N0}% of the packets get lost.' -f $r.Net.City, $r.Net.Jitter, $r.Net.Loss } else { 'No answer from Europe.' }
        $rows = @(); $last = $null
        foreach ($v in @($r.Verdicts)) {
            if ($v[0] -eq 'hint' -and $last) { $last.Text = ($last.Text + ' ' + $v[1]).Trim(); $last.TextVis = 'Visible' }
            else { $last = New-UiRow @{ Kind = $v[0]; Name = $v[1] }; $rows += $last }
        }
        Set-Rows $UI.NetRows $rows
        $UI.NetPanel.Visibility = 'Visible'
    } 'look' { param($e) $UI.NetBtn.IsEnabled = $true; $UI.NetNote.Text = 'The test did not finish: ' + $e })
}

function Start-DnsLoad([bool]$Measure = $false) {
    if ($Measure) { $UI.DnsNote.Text = 'Asking each one a few questions' }
    [void](Start-Work 'Reading the DNS' 'param($m) Get-DnsState $m' $Measure { param($r) Show-DnsState $r } 'look')
}

function Show-DnsState($R) {
    $script:DnsNow = $R
    $UI.DnsNote.Text = if ($R.Info.IfIndex) { 'Now: ' + $R.Info.Label + $(if ($script:IsAdmin -and $R.Link.Kind -eq 'other') { '. This is a VPN or a mobile connection: change the DNS in its own app.' } else { '' }) } else { 'No internet connection found.' }
    $best = $null
    foreach ($k in $R.Speed.Keys) { if ($null -ne $R.Speed[$k] -and ($null -eq $best -or $R.Speed[$k] -lt $R.Speed[$best])) { $best = $k } }
    $rows = @(foreach ($p in $script:DnsList) {
        $on = ($R.Info.Id -eq $p.Id)
        $sp = if ($R.Speed.ContainsKey($p.Id)) { if ($null -ne $R.Speed[$p.Id]) { '{0:N0} ms' -f $R.Speed[$p.Id] } else { 'no answer' } } else { '' }
        if ($sp -and $p.Id -eq $best) { $sp += ', the fastest here' }
        $x = New-UiRow @{ Id = $p.Id; Name = $p.Name; Text = ($p.Note.Substring(0, 1).ToUpper() + $p.Note.Substring(1) + $(if ($sp) { '. Answered in ' + $sp } else { '' })).Replace('Answered in no answer', 'It did not answer'); Cmd = 'dns:set'; CmdText = $(if ($on) { '' } else { 'Use this' }); Can = [bool]($R.CanSet -or -not $script:IsAdmin); Glyph = (Get-Glyph 'id' $p.Id) }
        if ($on) { $x.Badge = 'In use'; $x.BadgeKind = 'good' }
        $x
    })
    if ($R.Old) { $rows += New-UiRow @{ Id = 'old'; Name = 'Your own DNS from before'; Text = ((@($R.Old.V4) + @($R.Old.V6) | Where-Object { $_ }) -join ', '); Cmd = 'dns:set'; CmdText = 'Put back'; Can = [bool]$R.CanSet; Glyph = (Get-Glyph 'id' 'old') } }
    Set-Rows $UI.DnsRows $rows
}

function Start-DnsSet($Row) {
    if (-not (Test-CanChange)) { return }
    $ask = if ($Row.Id -eq 'quad9') { 'Quad9 also refuses addresses of known malware and scam sites.' } else { '' }
    $net = $Row.Id -eq 'auto' -and (@($script:DnsNow.Info.Net4).Count + @($script:DnsNow.Info.Net6).Count) -gt 0
    $d = [pscustomobject]@{ Id = $Row.Id; Name = $(if ($Row.Id -eq 'old') { 'your own DNS' } else { $Row.Name }); Net = $(if ($script:DnsNow.Old) { [string]$script:DnsNow.Old.Net } else { '' }); Page = $(if ($script:DnsNow.Link.Kind -eq 'wifi') { 'ms-settings:network-wifi' } else { 'ms-settings:network-ethernet' }) }
    Show-Ask -Title ('Switch the DNS to {0}?' -f $d.Name) -Text (('It changes the DNS of "{0}"{1}, and checks that names still work. If they do not, your old DNS goes back by itself. {2}' -f $script:DnsNow.Info.Alias, $(if ($net) { ', also the one Windows Settings keeps for this network' } else { '' }), $ask).Trim() + ' On a work or school PC, leave it on Automatic.') -Yes 'Switch' -No 'Cancel' -Data $d -OnYes {
        param($d)
        [void](Start-Work 'Switching the DNS' 'param($id) Set-DnsChoice $id' $d.Id {
            param($r, $d)
            $a = Get-DnsAnswer ([string]$r) $d.Name $d.Net
            if ($a.Good -and $r -eq 'ok') { Show-Toast ($a.Title + '. ' + $a.Text) }
            elseif ($a.Settings) { Show-Ask -Title $a.Title -Text $a.Text -Yes 'Open Windows Settings' -No 'Close' -Data $d.Page -OnYes { param($page) Invoke-Command2 ('open:' + $page) } }
            else { Show-Ask -Title $a.Title -Text $a.Text }
            Start-DnsLoad
        } 'main' $null $d)
    }
}

# ------------------------------------------------- repair, Windows, about pages --

function Start-Health {
    if (-not (Test-CanChange)) { return }
    Show-Ask -Title 'Start the health scan?' -Text 'It takes 5 to 15 minutes. Only when Windows files are damaged it takes longer: then DISM gets good copies from Windows Update. Your own files are not touched, and stopping it is safe.' -Yes 'Start the scan' -No 'Cancel' -Option 'Full scan (5 to 15 minutes more, for updates that keep failing)' -OptionOn $false -OnYes {
        param($none, $full)
        [void](Start-Work 'Windows health scan' 'param($full) Invoke-HealthWork $full' ([bool]$full) {
            param($r)
            if ($r.Pending) { Show-Ask -Title 'Restart first' -Text 'Windows is waiting for a restart to finish an update or a repair. The scan cannot work until then.' -Yes 'Restart now' -No 'Later' -Safe -OnYes { Start-RestartSoon }; return }
            if ($r.Stopped) { Show-Toast 'The scan was stopped. Nothing is broken by that.'; return }
            $names = @{ ok = 'The repair store is fine'; skip = 'No damage noted in the repair store'; source = 'Windows could not get repair files'; admin = 'Needs admin rights'; fail = 'DISM did not finish'
                        clean = 'No damaged files found'; repaired = 'Damaged files were found and repaired'; notfixed = 'Some files could not be repaired'; pending = 'Waiting for a restart'; unknown = 'Finished' }
            $good = @('ok', 'skip', 'clean', 'repaired')
            $rows = @(, @($(if ($good -contains $r.Dism) { 'ok' } else { 'warn' }), $names[[string]$r.Dism], 'DISM')) + @(, @($(if ($good -contains $r.Sfc) { 'ok' } else { 'warn' }), $names[[string]$r.Sfc], $(if ($r.Sfc -eq 'unknown') { $r.Words } else { 'sfc /scannow' })))
            $title = $r.Summary.Big.Substring(0, 1) + $r.Summary.Big.Substring(1).ToLower() + ': ' + $r.Summary.Small
            Show-Ask -Title $title -Text (@($r.Summary.Tips) -join ' ') -Rows $rows -Yes $(if ($r.Need) { 'Restart now' } else { 'Close' }) -No $(if ($r.Need) { 'Later' } else { '' }) -Safe -OnYes $(if ($r.Need) { { Start-RestartSoon } } else { $null })
            Update-HealthLast; Update-Home
        })
    }
}

function Update-HealthLast {
    $d = Get-DaysSince (Get-State).LastHealth
    $UI.HealthLast.Text = if ($null -eq $d) { 'You have not run it yet.' } else { 'Last scan: ' + (Get-AgoText $d) }
}

# Restarts in 30 seconds. The same window can stop it.
function Start-RestartSoon([bool]$Anyway = $false) {
    if (-not $Anyway -and (Test-Working)) {
        Show-Ask -Title 'RigCare is still busy' -Text ('"{0}" is not finished. A restart now can leave it half done.' -f (Get-WorkName)) -Yes 'Wait' -Alt 'Restart anyway' -OnAlt { Start-RestartSoon $true }
        return
    }
    if (-not $Anyway -and (Test-Working 'scan')) {
        Show-Ask -Title 'The virus scan is still running' -Text 'A restart stops it, and what it found until now is not saved.' -Yes 'Wait' -Alt 'Restart anyway' -OnAlt { Start-RestartSoon $true }
        return
    }
    if ((Invoke-Shutdown @('/r', '/t', '30', '/c', 'RigCare: restarting. Save your work.')) -ne 0) { Show-Toast 'Windows did not start the restart. Use Start > Power > Restart.' 10; return }
    Show-Countdown 'Save your work now.' ''
}

# Windows is counting down now. Esc and the button both cancel it.
function Show-Countdown([string]$Text, [string]$Kind) {
    $script:RestartSoon = $true
    Show-Ask -Now -Esc 'yes' -Title 'Restarting in 30 seconds' -Text ($Text + ' Closing the RigCare window does not stop the restart.') -Yes 'Cancel the restart' -Data $Kind -OnYes { param($kind) Stop-RestartSoon $kind }
}

function Stop-RestartSoon([string]$Kind) {
    # A restart into the BIOS has its own way to cancel
    $codes = @(if ($Kind -eq 'bios') { Invoke-Shutdown @('/a', '/fw') }) + @(Invoke-Shutdown @('/a'))
    if ($codes -contains 0) { $script:RestartSoon = $false; Show-Toast 'The restart is canceled.' }
    elseif ($codes -contains 1116) { $script:RestartSoon = $false; Show-Toast 'No restart is waiting any more.' }
    else { Show-Toast 'Windows did not cancel the restart. Save your work now.' 25 }
}

function Show-RestartAsk {
    Show-Ask -Title 'Restart this PC?' -Text 'Save your work first. You get 30 seconds, and you can cancel in that time.' -Yes 'Restart' -No 'Cancel' -Safe -OnYes { Start-RestartSoon }
}

function Open-RepairPage {
    Update-HealthLast
    if ($UI.RepairGroups.ItemsSource) { return }
    $g = @(foreach ($n in $script:RepairGroups) {
        $rows = @(foreach ($r in @($script:RepairData | Where-Object { $_.Group -eq $n })) { New-UiRow @{ Id = $r.Id; Name = $r.Name; Text = $r.Why; Cmd = 'repair:ask'; CmdText = 'Fix'; Def = $r; Glyph = (Get-Glyph 'id' $r.Id) } })
        if ($rows.Count) { New-UiGroup $n $rows }
    })
    Set-Rows $UI.RepairGroups $g
}

function Start-Repair($Row) {
    if (-not (Test-CanChange)) { return }
    $d = $Row.Def
    $rows = @(@($d.Steps) | ForEach-Object { , @('info', $_, '') })
    if ($d.Side) { $rows += , @('warn', $d.Side, '') }
    Show-Ask -Title ($d.Name + '?') -Text ('Use it when: ' + $d.When) -Rows $rows -Yes 'Start' -No 'Cancel' -Option ([string]$d.Option) -OptionOn $false -Data $Row -OnYes {
        param($row, $full)
        [void](Start-Work $row.Name 'param($d) Invoke-Repair $d.Id $d.Full' ([pscustomobject]@{ Id = $row.Id; Full = [bool]$full }) {
            param($r, $row)
            if ($row.Id -eq 'winget') { Start-AppLoad }
            if ($row.Id -eq 'update') { Update-UpdateInfo }
            $rows = @(foreach ($x in @($r.Rows)) { if ($x) { , @($x.Kind, $x.Name, $x.Text) } })
            if ($r.Count) {
                Show-Countdown ('Save your work now. ' + $r.Text) $r.Count
            } elseif ($r.Restart) { Show-Ask -Title $(if ($r.Ok) { 'Restart to finish' } else { 'Restart first' }) -Text $r.Text -Rows $rows -Yes 'Restart now' -No 'Later' -Safe -OnYes { Start-RestartSoon } }
            else {
                $t = if ($r.Ok) { 'Done' } elseif ($row.Id -eq 'disk') { 'A drive needs your attention' } else { 'That did not fully work' }
                if ($r.Open) { Show-Ask -Title $t -Text $r.Text -Rows $rows -Yes $(if ($r.Open -like 'ms-windows-store*') { 'Open the Store' } else { 'Open Settings' }) -No 'Close' -Data $r.Open -OnYes { param($u) Open-ForUser $u } }
                else { Show-Ask -Title $t -Text $r.Text -Rows $rows }
            }
        } 'main' $null $row)
    }
}

function Start-WindowsLoad {
    [void](Start-Work 'Reading Windows settings' '$f = @(); try { $f = @(Get-FeatureRows) } catch {}; [pscustomobject]@{ Update = (Get-UpdateState); Features = $f }' $null {
        param($r)
        $u = $r.Update
        $rows = @(foreach ($c in $script:UpdateChoices) {
            if ($u.Home -and -not $c.Home) { continue }
            $on = ($u.Id -eq $c.Id)
            New-UiRow @{ Id = $c.Id; Name = $c.Name; Text = $c.Text; Cmd = 'upd:set'; CmdText = $(if ($on -or $u.Id -in 'managed', 'off') { '' } else { 'Use this' }); Badge = $(if ($on) { 'In use' } else { '' }); BadgeKind = 'good'; Glyph = (Get-Glyph 'id' $c.Id) }
        })
        if ($u.Id -eq 'pause') {
            $x = New-UiRow @{ Name = ('Updates are paused until {0}' -f (Get-DateText $u.Until)); Badge = 'Now'; BadgeKind = 'warn'; Glyph = (Get-Glyph 'id' 'pause7')
                              Text = $(if ($u.Far) { 'That is much longer than Windows itself allows. No security fixes arrive until then. Pick "Windows default" to end it.' } else { 'Pick "Windows default" to end the pause sooner.' }) }
            $rows = @($x) + $rows
        }
        if ($u.Id -eq 'off') {
            $rows = @(New-UiRow @{ Name = 'No updates arrive on this PC'; Badge = 'Now'; BadgeKind = 'warn'; Glyph = [string][char]0xE7BA; Text = 'Another tool switched the Windows Update service off. "Fix Windows Update" switches it on again.'; Cmd = 'go:repair'; CmdText = 'Open' }) + $rows
        }
        $txt = switch ($u.Id) {
            'managed' { 'The updates of this PC are managed by your work or school, so nothing can be changed here.' }
            'other' { 'This PC has its own update rules, set by you or another tool. Picking one here replaces them, and the old ones are saved.' }
            default { 'RigCare never turns updates off completely: that leaves the PC open to attacks.' }
        }
        Set-Rows $UI.UpdGroups @(New-UiGroup 'Windows updates' $rows $txt)
        $f = @(foreach ($x in @($r.Features)) { New-UiRow @{ Id = $x.Id; Name = $x.Name; Text = $x.Text; On = [bool]$x.On; Can = [bool]$x.Known; Cmd = 'feat:flip'; Badge = $(if (-not $x.Known) { $x.Why } else { '' }); MoreBtn = 'Collapsed'; MoreVis = 'Collapsed'; MoreText = ''; Glyph = (Get-Glyph 'id' $x.Id) } })
        Set-Rows $UI.FeatGroups @(if ($f.Count) { New-UiGroup 'Extra Windows features' $f 'Parts of Windows that are off until you need them. Most need a restart.' })
    } 'look')
    if ($UI.PanelBtns.Children.Count -eq 0) {
        foreach ($p in $script:PanelList) {
            if (-not (Get-PanelStart $p[1])) { continue }    # not part of this Windows
            $b = New-Object Windows.Controls.Button
            $b.Content = $p[0]; $b.Tag = 'panel:' + $p[0]; $b.Margin = '0,0,8,8'; $b.ToolTip = $p[2]
            [void]$UI.PanelBtns.Children.Add($b)
        }
    }
}

function Start-UpdateSet($Row) {
    if (-not (Test-CanChange)) { return }
    Show-Ask -Title ('Use "{0}"?' -f $Row.Name) -Text $Row.Text -Yes 'Use this' -No 'Cancel' -Data $Row.Id -OnYes {
        param($id)
        [void](Start-Work 'Changing how updates arrive' 'param($id) Set-UpdateChoice $id' $id { param($err) if ($err) { Show-Toast $err 10 } else { Show-Toast 'Done. Windows Update follows this from its next check.' }; Start-WindowsLoad; Start-TweakLoad; Start-PcLoad $true } 'main' { param($e) Show-Toast ('That did not work: ' + $e) 10; Start-WindowsLoad })
    }
}

function Start-FeatureFlip($Row) {
    $want = [bool]$Row.On
    $Row.On = -not $want
    if (-not (Test-CanChange)) { return }
    Show-Ask -Title ('Switch {0} {1}?' -f $(if ($want) { 'on' } else { 'off' }), $Row.Name) -Text $(if ($want) { 'Windows adds it with its own tool. This takes a few minutes, and can download files from Windows Update.' } else { 'Windows removes it with its own tool. This takes a few minutes. Anything that needs it stops working.' }) -Yes $(if ($want) { 'Switch on' } else { 'Switch off' }) -No 'Cancel' -Data ([pscustomobject]@{ Row = $Row; On = $want }) -OnYes {
        param($d)
        $d.Row.Can = $false; $d.Row.Badge = 'Working on it'
        [void](Start-Work ($d.Row.Name) 'param($d) Set-Feature $d.Id $d.On' ([pscustomobject]@{ Id = $d.Row.Id; On = $d.On }) {
            param($r)
            if ($r.Ok -and $r.Restart) { Show-Ask -Title 'Restart to finish' -Text 'Windows adds or removes this during the next restart.' -Yes 'Restart now' -No 'Later' -Safe -OnYes { Start-RestartSoon } }
            elseif ($r.Ok) { Show-Toast 'Done.' } else { Show-Toast ('That did not work: ' + $r.Text) 10 }
            Start-WindowsLoad
        } 'main' { param($e) Show-Toast $e; Start-WindowsLoad })
    }
}

function Update-About {
    $UI.AboutVer.Text = 'RigCare v' + $script:Version + ', made by Temp.'
    $kept = Test-Kept
    $g = @(New-UiGroup 'Version and updates' @((Get-UpdateRow), (New-UiRow @{ Name = 'What is new'; Text = 'What changed in the newest version, on the GitHub page.'; Cmd = 'open:' + $script:RepoPage; CmdText = 'Open'; Glyph = [string][char]0xE8A1 })))
    $rows = @()
    if ($kept) {
        $rows += New-UiRow @{ Name = 'RigCare is kept on this PC'; Text = 'It is in the Start menu. Right-click it there to pin it to the taskbar.'; Cmd = 'about:unkeep'; CmdText = 'Remove it'; Badge = 'Kept'; BadgeKind = 'good'; Glyph = [string][char]0xE718 }
    } else { $rows += New-UiRow @{ Name = 'Keep RigCare on this PC'; Text = 'Puts it in Program Files with a Start menu shortcut, so you do not need the download or the command again. Nothing runs in the background.'; Cmd = 'about:keep'; CmdText = 'Keep it'; Glyph = [string][char]0xE718 } }
    $g += New-UiGroup 'This app' $rows
    $th = if ($script:ThemePicked) { $script:ThemePicked } else { [string](Get-State).Theme }
    if (-not $th) { $th = 'light' }
    $look = @(foreach ($t in @(@('light', 'Light'), @('dark', 'Dark'), @('windows', 'Same as Windows'))) {
        $x = New-UiRow @{ Id = $t[0]; Name = $t[1]; Cmd = 'about:theme'; CmdText = $(if ($th -eq $t[0]) { '' } else { 'Use this' }); Glyph = (Get-Glyph 'id' $t[0]) }
        if ($th -eq $t[0]) { $x.Badge = 'In use'; $x.BadgeKind = 'good' }
        $x
    })
    $g += New-UiGroup 'Colors' $look
    $mo = if ($script:Motion) { $script:Motion } else { 'windows' }
    $g += New-UiGroup 'Animations' @(foreach ($t in @(
            @('on', 'On', 'Pages and switches move a little when you use them.', 0xE768),
            @('windows', 'Same as Windows', $(if ([Windows.SystemParameters]::ClientAreaAnimation) { 'Windows has its animations on, so RigCare does too.' } else { 'Windows has its animations off, so RigCare only fades softly.' }), 0xE770),
            @('off', 'Off', 'Nothing moves or fades.', 0xE769))) {
        $x = New-UiRow @{ Id = $t[0]; Name = $t[1]; Text = $t[2]; Cmd = 'about:motion'; CmdText = $(if ($mo -eq $t[0]) { '' } else { 'Use this' }); Glyph = [string][char]$t[3] }
        if ($mo -eq $t[0]) { $x.Badge = 'In use'; $x.BadgeKind = 'good' }
        $x
    })
    $g += New-UiGroup 'How it keeps your PC safe' @(
        (New-UiRow @{ Glyph = [string][char]0xE8B7; Name = 'Your files are never touched'; Text = 'Desktop, Documents, Downloads, Pictures, Videos, game saves, passwords, logins, history and bookmarks are not on any list in RigCare. The virus scan only looks: a file goes when you click Remove on it.' }),
        (New-UiRow @{ Glyph = [string][char]0xE7A7; Name = 'Every setting can go back'; Text = 'The old value of a setting is saved before it is changed. Tweaks > Put everything back uses that. Deleted files cannot come back, so the Clean up page shows them first.'; Cmd = 'about:data'; CmdText = 'Open the saved data' }),
        (New-UiRow @{ Glyph = [string][char]0xE72E; Name = 'Nothing about you is sent'; Text = 'RigCare asks GitHub for its newest version number when it opens, for the new version when you click Update, and once for its font and the picture with the app logos. It asks winget for apps, Windows Update for repairs and features, Microsoft for the newest virus list, and the servers it tests on the Internet page.' }),
        (New-UiRow @{ Glyph = [string][char]0xE8A5; Name = 'You can read all of it'; Text = 'RigCare is one text file. Open it in Notepad to see exactly what it does.'; Cmd = 'about:read'; CmdText = 'Open in Notepad' }))
    $g += New-UiGroup 'Tips' @(
        (New-UiRow @{ Glyph = [string][char]0xEA99; Name = 'Clean once a month, not every day'; Text = 'Caches help apps open faster. Emptying them daily makes the PC slower.' }),
        (New-UiRow @{ Glyph = [string][char]0xE777; Name = 'Restart once a week'; Text = 'Use Restart. With Fast Startup on, Shut down does not fully reset Windows.' }),
        (New-UiRow @{ Glyph = [string][char]0xE711; Name = 'Skip "RAM cleaners" and "registry cleaners"'; Text = 'They make PCs slower or less stable. So do most "FPS boost" registry files from videos.' }))
    Set-Rows $UI.AboutGroups $g
}

# Which version this is, and what is known about a newer one
function Get-UpdateRow {
    $x = @{ Name = 'RigCare v' + $script:Version; Glyph = [string][char]0xE895; Cmd = 'about:check'; CmdText = 'Check for updates' }
    $new = Get-NewerVersion
    if ($script:NewReady) {
        $x.Name = 'RigCare v{0} is ready' -f $script:NewReady.Version; $x.Text = 'This window is still v{0}. The new one opens the next time you start RigCare, or now.' -f $script:Version
        $x.Badge = 'Ready'; $x.BadgeKind = 'good'; $x.Cmd = 'about:update'; $x.CmdText = 'Open it now'
    } elseif ($script:Updating) { $x.Text = 'Getting the new version.'; $x.CmdText = '' }
    elseif (-not (Test-CanUpdate)) { $x.Text = 'You started it with the command, which gets the newest version every time. There is nothing to update.'; $x.CmdText = '' }
    elseif ($script:UpdJob) { $x.Text = 'Asking GitHub for the newest version.'; $x.CmdText = '' }
    elseif ($new) {
        $x.Name = "RigCare v$new is out"; $x.Badge = 'New'; $x.BadgeKind = 'warn'; $x.Glyph = [string][char]0xE896; $x.Cmd = 'about:update'; $x.CmdText = 'Update'
        $x.Text = $(if ((Get-StartKind $script:FromPath) -eq 'temp' -and -not (Test-Kept)) { 'You have v{0}. Click Update to see how to get the new one.' } else { 'You have v{0}. RigCare downloads the new one, checks it and puts it in place of the old one. Your settings stay.' }) -f $script:Version
    } elseif ($script:UpdFailed) { $x.Text = 'GitHub did not answer, so it is not known if there is a newer version. Check your internet.'; $x.CmdText = 'Try again' }
    else {
        $at = (Get-State).LastUpdateCheck; $day = Get-DaysSince $at
        $x.Text = 'It looks for an update each time it opens.'
        if ($null -ne $day) {
            $x.Badge = 'Newest version'; $x.BadgeKind = 'good'
            $x.Text += ' Last answer from GitHub: ' + $(if ($day -le 0) { 'today at ' + ([datetime]$at).ToString('HH:mm') } else { Get-DateText ([datetime]$at) }) + '.'
        }
    }
    return (New-UiRow $x)
}

# With the one-line command there is no file to update, unless RigCare is kept on this PC too
function Test-CanUpdate { return ((Get-StartKind $script:FromPath) -ne 'command' -or (Test-Kept)) }

# "Check for updates". The clock of the window takes the answer.
function Start-UpdateLook {
    Start-UpdateCheck
    Update-About
}

function Start-OwnUpdate {
    if ($script:NewReady) { Restart-AsAdmin $script:NewReady.Text; return }
    if ($script:Updating) { return }
    $new = Get-NewerVersion
    if (-not $new) { Start-UpdateLook; return }
    $kind = Get-StartKind $script:FromPath
    if ($kind -ne 'file' -and -not (Test-Kept)) {
        Show-Ask -Title "Get RigCare v$new" -Text $(if ($kind -eq 'temp') { 'You opened RigCare from inside the zip or from a temp folder, so there is no file to update. Get the new zip, right-click it, pick "Extract All", and open RigCare.bat from there. The next update is then one click.' } elseif ($kind -eq 'kept') { 'You removed RigCare from this PC, so there is no file to update. Get the new zip, right-click it, pick "Extract All", and open RigCare.bat from there.' } else { 'Close RigCare and run the command again. It gets the new version by itself.' }) `
            -Yes $(if ($kind -ne 'command') { 'Open the download page' } else { 'OK' }) -No $(if ($kind -ne 'command') { 'Close' } else { '' }) -Data $kind -OnYes { param($kind) if ($kind -ne 'command') { Open-ForUser $script:RepoPage } }
        return
    }
    # Only an admin can change the copy in Program Files
    if ($kind -ne 'file' -and -not (Test-CanChange)) { return }
    $script:Updating = $true
    [void](Start-Work 'Updating RigCare' 'param($d) Update-RigCare $d' ([pscustomobject]@{ Version = $new; From = $script:FromPath }) {
        param($r)
        $script:Updating = $false
        if ($r.Files.Count) {
            $script:NewReady = $r; $rows = @()
            if ($r.Why) { $rows += , @('warn', 'One copy is still the old version', $r.Why) }
            Show-Ask -Title ('RigCare v{0} is ready' -f $r.Version) -Text ('The new version is in place of the old one: {0}. Open it now, or just start RigCare again later.' -f ($r.Files -join ' and ')) -Rows $rows -Yes 'Open it now' -No 'Later' -OnYes { Restart-AsAdmin $script:NewReady.Text }
        } else { Show-UpdateFail $r.Why }
        Update-NewBox; if ($script:PageNow -eq 'about') { Update-About }
    } 'main' { param($e) $script:Updating = $false; Show-UpdateFail (Get-Sentence $e); Update-NewBox; if ($script:PageNow -eq 'about') { Update-About } })
    Update-NewBox; if ($script:PageNow -eq 'about') { Update-About }
}

function Show-UpdateFail([string]$Why) {
    Show-Ask -Title 'RigCare was not updated' -Text ($Why + ' The version you have still works. You can also get the new one by hand.') -Yes 'Open the download page' -No 'Close' -Safe -OnYes { Open-ForUser $script:RepoPage }
}

function Start-Keep {
    if (-not (Test-CanChange)) { return }
    Show-Ask -Title 'Keep RigCare on this PC?' -Text ('It is saved in {0} with a shortcut in the Start menu. Only an admin can change a file there, so nothing can swap it for something else.' -f (Get-KeepPaths).Dir) -Yes 'Keep it' -No 'Cancel' -Option 'Put a shortcut on the desktop too' -OnYes {
        param($d, $desk)
        [void](Start-Work 'Saving RigCare on this PC' 'param($d) Invoke-Keep $d.Text $d.Icon $d.Desk' ([pscustomobject]@{ Text = $(if ($script:NewReady) { $script:NewReady.Text } else { $script:OwnText }); Icon = (Get-IconBytes); Desk = $desk }) { Show-Toast 'RigCare is in your Start menu now.'; Update-About })
    }
}

function Start-Unkeep {
    if (-not (Test-CanChange)) { return }
    Show-Ask -Title 'Remove RigCare from this PC?' -Text 'The app and its shortcuts go. Tweaks you switched on stay on, and the saved old settings are kept, so a later RigCare can still put them back.' -Yes 'Remove it' -No 'Cancel' -OnYes {
        [void](Start-Work 'Removing RigCare' 'Remove-Kept' $null { Show-Toast 'RigCare is removed from this PC. This window stays open until you close it.'; Update-About })
    }
}

# The icon for the shortcut: a magenta R and a cyan C on dark, drawn here
function Get-IconBytes {
    try {
        $frames = @(foreach ($size in 16, 32, 48, 256) { , (Get-IconPng $size) })
        $sizes = 16, 32, 48, 0
        $ms = New-Object IO.MemoryStream
        $w = New-Object IO.BinaryWriter $ms
        $w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]$frames.Count)
        $at = 6 + 16 * $frames.Count
        for ($i = 0; $i -lt $frames.Count; $i++) {
            $w.Write([byte]$sizes[$i]); $w.Write([byte]$sizes[$i]); $w.Write([byte]0); $w.Write([byte]0); $w.Write([uint16]1); $w.Write([uint16]32)
            $w.Write([uint32]$frames[$i].Length); $w.Write([uint32]$at); $at += $frames[$i].Length
        }
        foreach ($f in $frames) { $w.Write([byte[]]$f) }
        $w.Flush()
        return , $ms.ToArray()
    } catch { return $null }
}

function Get-IconPng([int]$Size) {
    $v = New-Object Windows.Media.DrawingVisual
    $c = $v.RenderOpen()
    $brush = { param($x) New-Object Windows.Media.SolidColorBrush ([Windows.Media.ColorConverter]::ConvertFromString($x)) }
    $c.DrawRoundedRectangle((& $brush '#1D2127'), $null, (New-Object Windows.Rect 0, 0, $Size, $Size), ($Size * 0.16), ($Size * 0.16))
    # 13 cells wide: R, a gap, C, with a margin of 1
    $cell = $Size / 13.0
    $x0 = 1
    foreach ($p in @(@('R', '#E85AAD'), @('C', '#3CC8E0'))) {
        for ($r = 0; $r -lt 5; $r++) { for ($k = 0; $k -lt 5; $k++) { if ($script:Font[$p[0]][$r][$k] -eq '#') {
            $c.DrawRectangle((& $brush $p[1]), $null, (New-Object Windows.Rect (($x0 + $k) * $cell), ((4 + $r) * $cell), ($cell * 1.02), ($cell * 1.02)))
        } } }
        $x0 += 6
    }
    $c.Close()
    $b = New-Object Windows.Media.Imaging.RenderTargetBitmap $Size, $Size, 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
    $b.Render($v)
    $e = New-Object Windows.Media.Imaging.PngBitmapEncoder
    $e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($b))
    $ms = New-Object IO.MemoryStream
    $e.Save($ms)
    return , $ms.ToArray()
}

# --------------------------------------------------------- pages and commands --

$script:Pages = @('home', 'apps', 'tweaks', 'clean', 'scan', 'startup', 'bloat', 'games', 'net', 'repair', 'windows', 'about')
$script:Seen = @{}

$script:AllDrawn = $false    # the long lists are drawn completely, not only what is on the screen

# Only the lines on the screen are drawn, and a screen reader does not find the others. Many programs
# listen to a window, so it has to be one of these: for everybody else the lists stay fast.
function Test-Reader {
    return [Windows.Automation.Peers.AutomationPeer]::ListenerExists('AutomationFocusChanged') -and
           [bool](Get-Process -Name 'Narrator', 'nvda', 'jfw' -ErrorAction SilentlyContinue)
}

function Show-Page([string]$Name) {
    if (-not $script:AllDrawn -and (Test-Reader)) {
        $script:AllDrawn = $true
        foreach ($n in 'AppGroups', 'TweakGroups', 'CleanGroups', 'StartGroups') { [Windows.Controls.VirtualizingPanel]::SetIsVirtualizing($UI[$n], $false) }
    }
    foreach ($p in $script:Pages) { $UI["P_$p"].Visibility = if ($p -eq $Name) { 'Visible' } else { 'Collapsed' } }
    if ($script:PageNow -and $script:PageNow -ne $Name) { Start-Move $UI["P_$Name"] 180 -Y 10 -Fade 0 }
    $script:PageNow = $Name
    Set-FrameColor
    foreach ($n in $script:NavButtons) { if ($n.Tag -eq "go:$Name" -and -not $n.IsChecked) { $n.IsChecked = $true } }
    $first = -not $script:Seen[$Name]
    $script:Seen[$Name] = $true
    switch ($Name) {
        'home' { Update-Home }
        'apps' { Open-AppsPage; Start-LogoLoad }
        # Settings can have been changed somewhere else since
        'tweaks' { if ($script:Shared.U -and -not (Test-Working 'look') -and (-not $script:TweakRows -or (-not $first -and -not (Test-Working)))) { Start-TweakLoad } }
        'clean' { if ($first) { Start-CleanScan; Start-LogoLoad } }
        'scan' { Open-ScanPage }
        'startup' { Start-StartupLoad; Start-LogoLoad }
        'bloat' { if ($first) { Start-BloatLoad } }
        'games' { if ($first) { Start-FilesLoad; if (-not $script:GuideTier) { Show-Guide 'rtx4050' } } }
        'net' { if ($first) { Start-DnsLoad } }
        'repair' { Open-RepairPage }
        'windows' { if ($first) { Start-WindowsLoad } }
        'about' { if ($script:Shared.U) { Update-About } }
    }
}

# While nothing else happens, the biggest pages are made ready, so the first click opens them at once
$script:Early = @('apps', 'tweaks', 'repair')

function Step-Early {
    if ($script:Early.Count -eq 0 -or -not $script:TweakRows -or -not $script:AppState -or $script:AskNow -or $script:Waiting.Count -gt 0) { return }
    foreach ($l in $script:Lanes.Values) { if ($l -and $l.Work) { return } }
    if ([Windows.Input.Mouse]::LeftButton -eq 'Pressed') { return }
    $p = $script:Early[0]; $script:Early = @($script:Early | Where-Object { $_ -ne $p })
    if ($script:PageNow -eq $p -or $script:Seen[$p]) { return }
    if ($p -eq 'apps') { Open-AppsPage } elseif ($p -eq 'repair') { Open-RepairPage }
    # Hidden: it gets its place and its lines, but nothing of it is on the screen
    $UI["P_$p"].Visibility = 'Hidden'
    try { $UI["P_$p"].UpdateLayout() } finally { $UI["P_$p"].Visibility = 'Collapsed' }
}

# Every button has a command in its Tag. $Row is the line the button is on.
function Invoke-Command2([string]$Cmd, $Row) {
    $p = $Cmd.Split([char[]]':', 2)
    $arg = if ($p.Count -gt 1) { $p[1] } else { '' }
    switch ($p[0]) {
        'go' { Show-Page $arg; return }
        'open' { Open-Page $arg; return }
        'panel' { $x = @($script:PanelList | Where-Object { $_[0] -eq $arg })[0]; if ($x) { Open-Panel $x[1] }; return }
        'guide' { if ($arg -eq 'open') { if ($script:GuideApp) { Open-ForUser $script:GuideApp.Path } } else { Show-Guide $arg }; return }
    }
    if ($Cmd -like 'scan:kind:*') { $script:ScanKind = $Cmd.Substring(10); Show-ScanKind; return }
    if ($Cmd -like 'apps:cat:*') { $script:AppCat = $Cmd.Substring(9); $UI.AppSearch.Text = ''; Show-AppList -Top; Start-Move $UI.AppGroups 140 -Y 6 -Fade 0; return }
    if ($Cmd -like 'tweak:cat:*') { $script:TweakCat = $Cmd.Substring(10); $UI.TweakSearch.Text = ''; Show-TweakPage -Top; Start-Move $UI.TweakGroups 140 -Y 6 -Fade 0; return }
    if ($Cmd -like 'apps:set:*') {
        $s = @($script:AppSets | Where-Object { $_.Name -eq $Cmd.Substring(9) })[0]
        $n = @(foreach ($id in $s.Ids) { $r = $script:AppRowById[$id]; if ($r -and -not $r.Have -and -not $r.Busy) { $r.Sel = $true; $r.Name } })
        Update-AppBar
        Show-Toast $(if ($n.Count -eq 1) { 'Ticked ' + $n[0] + '. You have the rest.' } elseif ($n.Count) { 'Ticked {0} apps: {1}.' -f $n.Count, ($n -join ', ') } else { 'You already have all of them.' })
        return
    }
    switch ($Cmd) {
        'win:min' { $script:Win.WindowState = 'Minimized' }
        'win:max' { $script:Win.WindowState = if ($script:Win.WindowState -eq 'Maximized') { 'Normal' } else { 'Maximized' } }
        'win:close' { $script:Win.Close() }
        'ask:yes' { Close-Ask 'yes' }
        'ask:no' { Close-Ask 'no' }
        'ask:alt' { Close-Ask 'alt' }
        'job:more' { $v = $UI.JobLog.Visibility -eq 'Visible'; $UI.JobLog.Visibility = Get-Vis (-not $v); $UI.JobMore.Content = if ($v) { 'Show details' } else { 'Hide details' }; $script:BarLen = -1 }
        'job:list' { if ($script:CleanList) { Open-ForUser $script:CleanList } }
        'job:stop' {
            $w = if ($script:Lanes.main) { $script:Lanes.main.Work } else { $null }
            if (-not $w) { $UI.JobLog.Visibility = 'Collapsed'; $UI.JobList.Visibility = 'Collapsed'; $UI.JobLog.Height = 150; $UI.JobMore.Content = 'Show details'; $UI.JobBar.Visibility = 'Collapsed' }
            else { $w.Job.Stop = [int]$w.Job.Stop + 1; if ($w.Job.Stop -ge 2) { $UI.JobStop.IsEnabled = $false } else { $UI.JobStop.Content = 'Stop now' } }
        }
        'app:elevate' { Restart-AsAdmin }
        'home:report' {
            if (-not $script:PcNow) { Show-Toast 'Still checking the PC. Try again in a moment.' }
            else { [void](Start-Work 'Saving the report' 'param($d) Read-Backup; Save-Report $d.Pc $d.Checks' $script:PcNow { param($p) if ($p) { Show-Toast ('Saved on your desktop: ' + (Split-Path -Leaf $p)); Open-ForUser $p } else { Show-Toast 'The report could not be saved.' } } 'look') }
        }
        'home:updates' { $script:AppCat = 'Updates'; Show-Page 'apps'; foreach ($c in $UI.AppCats.Children) { if ($c.Tag -eq 'apps:cat:Updates') { $c.IsChecked = $true } }; $UI.AppSearch.Text = ''; Show-AppList -Top }
        'apps:reload' { $script:AppState = $null; Update-Home; Start-AppLoad }
        'home:restart' { Show-RestartAsk }
        'quick:plan' { Start-QuickPlan }
        'app:pick' { Update-AppBar }
        'app:web' { if ($Row.Url -like 'https://*') { Open-Page $Row.Url } }
        'app:one' { Start-AppInstall @($Row) }
        'app:remove' { Start-AppRemove $Row }
        'apps:all' { Set-AllPicks $script:AppShown; Update-AppBar }
        'pick:all' { Set-AllPicks $Row['All']; switch ($script:PageNow) { 'apps' { Update-AppBar } 'clean' { Update-CleanBar } 'bloat' { Update-BloatBar } } }
        'apps:none' { foreach ($r in @(Get-PickedApps)) { $r.Sel = $false }; Update-AppBar }
        'apps:install' { Start-AppInstall @(Get-PickedApps) }
        'apps:save' { Save-AppList }
        'apps:load' { Open-AppList }
        'row:more' { $v = $Row.MoreVis -eq 'Visible'; $Row.MoreVis = Get-Vis (-not $v); $Row.MoreText = if ($v) { 'Details' } else { 'Hide' } }
        'tweak:flip' { Start-TweakFlip $Row }
        'tweak:rec' { Start-TweakRecommended }
        'tweak:undoall' { Start-TweakUndoAll }
        'clean:scan' { Start-CleanScan }
        'clean:pick' { Update-CleanBar }
        'clean:go' { Start-Clean }
        'clean:last' { if ($script:CleanLog) { Show-CleanList } elseif (Test-Path -LiteralPath (Get-LastCleanFile)) { Open-ForUser (Get-LastCleanFile) } }
        'files:scan' { $UI.FilesNote.Text = 'Checking Visual C++ and DirectX'; Start-FilesLoad }
        'clean:close' { Start-CloseApp $Row.App @($Row.Target.Procs) { Start-CleanScan } $true }
        'scan:pick' { Update-ScanGo }
        'scan:folderadd' { Add-ScanFolder }
        'scan:fileadd' { Add-ScanFile }
        'scan:unadd' { $script:ScanOwn = @($script:ScanOwn | Where-Object { $_.Path -ne $Row.Path }); Show-ScanKind }
        'scan:go' { Start-VirusScan }
        'scan:stop' { Stop-VirusScan }
        'scan:keep' { Start-ScanKeep $Row }
        'scan:remove' { Show-ScanRemove @($Row) }
        'scan:all' { Show-ScanRemove @($script:ScanRows | Where-Object { $_.Kind -eq 'bad' -and $_.CmdText -and $_.Can }) }
        'scan:folder' { Open-ScanFolder $Row }
        'scan:about' { Open-ScanAbout $Row }
        'scan:unkeep' { Start-ScanUnkeep $Row }
        'scan:back' { Show-ScanBack $Row }
        'scan:forget' { Show-ScanForget $Row }
        'scan:offline' { Show-OfflineScan }
        'start:flip' { Start-StartupFlip $Row }
        'bloat:pick' { Update-BloatBar }
        'bloat:remove' { Start-BloatRemove }
        'bloat:back' { Start-BloatBack $Row }
        'slow:scan' { Start-SlowScan }
        'slow:close' { Start-CloseApp $Row.Name @($Row.Proc) { Start-SlowScan } }
        'files:fix' { Start-FilesFix }
        'net:test' { Start-NetTest }
        'dns:set' { Start-DnsSet $Row }
        'dns:speed' { Start-DnsLoad $true }
        'dns:flush' { [void](Start-Work 'Flushing the DNS' 'Clear-DnsCache' $null { param($n) Show-Toast ('DNS flushed: {0} remembered addresses are gone.' -f [int]$n) }) }
        'health:ask' { Start-Health }
        'repair:ask' { Start-Repair $Row }
        'upd:set' { Start-UpdateSet $Row }
        'feat:flip' { Start-FeatureFlip $Row }
        'about:keep' { Start-Keep }
        'about:unkeep' { Start-Unkeep }
        'about:theme' { Set-ThemeChoice $Row.Id }
        'about:motion' { Set-MotionChoice $Row.Id }
        'theme:light' { if ($script:ThemePicked -ne 'light') { Set-ThemeChoice 'light' } }
        'theme:dark' { if ($script:ThemePicked -ne 'dark') { Set-ThemeChoice 'dark' } }
        'about:data' { Open-ForUser (Split-Path -Parent $script:StateFile) }
        'about:read' { Open-OwnText }
        'about:check' { Start-UpdateLook }
        'about:update' { Start-OwnUpdate }
    }
}

# What a line of the panel list starts: file and arguments, or nothing when it is not on this Windows
function Get-PanelStart([string]$What) {
    $sys = Join-Path $env:SystemRoot 'System32'
    $k, $v = $What.Split([char[]]':', 2)
    switch ($k) {
        'control' { return @((Join-Path $sys 'control.exe'), [string]$v) }
        'cpl' { if (Test-Path -LiteralPath (Join-Path $sys $v)) { return @((Join-Path $sys 'control.exe'), $v) } }
        'msc' { if (Test-Path -LiteralPath (Join-Path $sys $v)) { return @((Join-Path $sys 'mmc.exe'), (Join-Path $sys $v)) } }
        'exe' { $p = $v.Split([char[]]' ', 2); $f = Join-Path $sys $p[0]; if (Test-Path -LiteralPath $f) { return @($f, $(if ($p.Count -gt 1) { $p[1] } else { '' })) } }
        'uri' { return @((Join-Path $env:SystemRoot 'explorer.exe'), $v) }
        'shell' { return @((Join-Path $env:SystemRoot 'explorer.exe'), ('shell:' + $v)) }
    }
    return $null
}

function Open-Panel([string]$What) {
    $s = @(Get-PanelStart $What)
    if ($s.Count -lt 2) { Show-Toast 'This Windows does not have it.'; return }
    try { if ($s[1]) { Start-Process -FilePath $s[0] -ArgumentList $s[1] -ErrorAction Stop } else { Start-Process -FilePath $s[0] -ErrorAction Stop } }
    catch { Show-Toast 'Windows did not open it.' }
}

# RigCare's own text in Notepad: a copy, so nothing in it can be changed by accident
function Open-OwnText {
    try {
        $f = Join-Path $script:Shared.U.Temp 'RigCare-code.txt'
        [IO.File]::WriteAllText($f, $script:OwnText.Replace("`r`n", "`n").Replace("`n", "`r`n"))
        Open-ForUser $f
    } catch { Show-Toast 'The file could not be opened.' }
}

# ---------------------------------------------------------------- the window --

function New-RigWindow {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
    $r = New-Object Xml.XmlNodeReader ([xml]$script:Xaml)
    $script:Win = [Windows.Markup.XamlReader]::Load($r)
    # Small screen, or a big one with 150% scaling: never larger than what is free on it
    $wa = [Windows.SystemParameters]::WorkArea
    $script:Win.MinWidth = [math]::Min(940, $wa.Width); $script:Win.MinHeight = [math]::Min(600, $wa.Height)
    $script:Win.Width = [math]::Min(1180, $wa.Width); $script:Win.Height = [math]::Min(780, $wa.Height)
    $global:UI = @{}
    foreach ($m in [regex]::Matches($script:Xaml, 'x:Name="(\w+)"')) { $n = $m.Groups[1].Value; $c = $script:Win.FindName($n); if ($c) { $UI[$n] = $c } }
    # The part of a long list that scrolls
    foreach ($n in 'App', 'Tweak') { $l = $UI[$n + 'Groups']; [void]$l.ApplyTemplate(); $UI[$n + 'Scroll'] = $l.Template.FindName('Scroll', $l) }
    $script:Ease = New-Object Windows.Media.Animation.CubicEase; $script:Ease.EasingMode = 'EaseOut'; $script:Ease.Freeze()
    $script:Motion = [string](Get-State).Motion
    $script:NavButtons = @(Get-NavButtons $UI.Root)
    Set-Theme ([string](Get-State).Theme)
    Add-Logo
    [void](Set-Font)
    $UI.LookBar.Visibility = Get-Vis (-not $script:IsAdmin)

    # One handler for every button, tick box and switch
    $script:Win.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent, [Windows.RoutedEventHandler]{
        param($s, $e)
        try {
            $b = $e.OriginalSource
            if ($b.Tag -isnot [string] -or -not $b.Tag) { return }
            $on = $b.IsChecked
            Invoke-Command2 $b.Tag $b.DataContext
            # Only when it is still where the click put it
            if ($b -is [Windows.Controls.CheckBox] -and $b.IsChecked -eq $on) { Show-Tick $b }
            elseif ($b.Tag -eq 'row:more' -and $b.DataContext.MoreVis -eq 'Visible') { Start-Move (Get-RowPart $b 'more') 160 -Y -6 -Fade 0 }
        } catch { Show-Toast ('Something went wrong: ' + $_.Exception.Message) }
    })
    # A card or a line with a tick box: a click anywhere on it, pressed and let go on the same one
    $UI.Pages.Add_MouseLeftButtonDown({ param($s, $e) try { $script:CardDown = Get-Card $e.OriginalSource; $script:CardRow = if ($script:CardDown) { $script:CardDown.DataContext } } catch { $script:CardDown = $null } })
    $UI.Pages.Add_MouseLeftButtonUp({
        param($s, $e)
        $c = $script:CardDown; $script:CardDown = $null
        if (-not $c) { return }
        try { if ([object]::ReferenceEquals((Get-Card $e.OriginalSource), $c) -and [object]::ReferenceEquals($c.DataContext, $script:CardRow)) { Invoke-Card $c } }
        catch { Show-Toast ('Something went wrong: ' + $_.Exception.Message) }
    })
    # The mouse wheel goes as far as in other programs: one row of cards. By itself a window
    # like this goes less than half of that, but just as far for every tiny step of a touchpad.
    $UI.Root.Add_PreviewMouseWheel({
        param($s, $e)
        try {
            $v = Get-Scroller $e.OriginalSource
            if (-not $v) { return }
            $lines = [Windows.SystemParameters]::WheelScrollLines
            $v.ScrollToVerticalOffset($v.VerticalOffset - $e.Delta / 120 * $(if ($lines -lt 0) { $v.ViewportHeight } else { $lines * 40 }))
            $e.Handled = $true
        } catch {}
    })
    # A screen reader can pick a side of the switch without a click
    $UI.ThemeLight.Add_Checked({ try { if ($script:ThemeNow -ne 'light') { Set-ThemeChoice 'light' } } catch {} })
    $UI.ThemeDark.Add_Checked({ try { if ($script:ThemeNow -ne 'dark') { Set-ThemeChoice 'dark' } } catch {} })
    $UI.AppSearch.Add_TextChanged({ try { Show-AppList -Top } catch {} })
    $UI.Pages.Add_SizeChanged({ param($s, $e) try { Update-Columns $e.NewSize.Width } catch {} })
    $UI.JobLog.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'C' -and ([Windows.Input.Keyboard]::Modifiers -band [Windows.Input.ModifierKeys]::Control)) { Copy-JobLog; $e.Handled = $true } })
    $UI.Toast.Add_MouseLeftButtonUp({ $script:ToastUntil = $null; $UI.Toast.Visibility = 'Collapsed' })
    # Back from the Settings app, where Windows made you change something by hand
    $script:Win.Add_Activated({ try { if ($script:ReadAgain) { $script:ReadAgain = $false; Start-TweakLoad } } catch {} })
    $UI.TweakSearch.Add_TextChanged({ try { Show-TweakPage -Top } catch {} })
    $script:Win.Add_PreviewKeyDown({
        param($s, $e)
        try {
            if ($e.Key -eq 'Escape' -and $script:AskNow) { Close-Ask $script:AskNow.Esc; $e.Handled = $true }
            elseif ($e.Key -eq 'F' -and [Windows.Input.Keyboard]::Modifiers -eq 'Control' -and -not $script:AskNow) {
                if ($script:PageNow -eq 'tweaks') { [void]$UI.TweakSearch.Focus() } else { Show-Page 'apps'; [void]$UI.AppSearch.Focus() }
                $e.Handled = $true
            }
        } catch {}
    })
    # A maximized window sticks out of the screen by the size of its border
    $script:Win.Add_StateChanged({ $m = $script:Win.WindowState -eq 'Maximized'; $UI.Root.Margin = if ($m) { '7' } else { '0' }; $UI.MaxBtn.Content = [string][char]$(if ($m) { 0xE923 } else { 0xE922 }) })
    $script:Win.Add_Closing({
        param($s, $e)
        if ((Test-Working) -and -not $script:CloseAnyway) {
            $e.Cancel = $true
            Show-Ask -Now -Title 'Something is still running' -Text ('"{0}" is not finished. Press Stop and wait for it, or close anyway.' -f (Get-WorkName)) -Yes 'Keep it open' -Alt 'Close anyway' -OnAlt { $script:CloseAnyway = $true; $script:Win.Close() }
        }
        elseif ((Test-Working 'scan') -and -not $script:CloseAnyway) {
            $e.Cancel = $true
            Show-Ask -Now -Title 'The virus scan is still running' -Text 'It stops when you close RigCare, and what it found until now is not saved.' -Yes 'Keep it open' -Alt 'Close anyway' -OnAlt { $script:CloseAnyway = $true; $script:Win.Close() }
        }
    })
    $script:Clock = New-Object Windows.Threading.DispatcherTimer
    $script:Clock.Interval = [TimeSpan]::FromMilliseconds(100)
    $script:Clock.Add_Tick({
        try {
            Step-Work
            Step-Scan
            Step-Early
            if ($script:ToastUntil -and (Get-Date) -gt $script:ToastUntil) { $UI.Toast.Visibility = 'Collapsed'; $script:ToastUntil = $null }
            if ($script:UpdJob) { Receive-UpdateCheck; if (-not $script:UpdJob) { Update-NewBox; if ($script:PageNow -eq 'about') { Update-About } } }
        } catch {}
    })
}

function Get-NavButtons($Node) {
    foreach ($c in [Windows.LogicalTreeHelper]::GetChildren($Node)) {
        if ($c -is [Windows.Controls.RadioButton] -and $c.GroupName -eq 'nav') { $c }
        elseif ($c -is [Windows.DependencyObject]) { Get-NavButtons $c }
    }
}

# The box above the Light and Dark switch: there is a new version, or it is ready
function Update-NewBox {
    $v = Get-NewerVersion
    $UI.UpdateBox.Visibility = Get-Vis ($script:NewReady -or ($v -and (Test-CanUpdate)))
    $UI.UpdateText.Text = if ($script:NewReady) { 'v{0} is ready' -f $script:NewReady.Version } else { "v$v is out" }
    $UI.UpdateBtn.Content = if ($script:NewReady) { 'Open' } else { 'Update' }
    $UI.UpdateBtn.IsEnabled = -not $script:Updating
}

# First: whose PC is this? Everything else waits for that answer.
function Start-First {
    [void](Start-Work 'Starting' '$u = Get-TargetUser; [pscustomobject]@{ U = $u; StateFile = (Join-Path (Get-DataFolder $u.Local) "state.json") }' $null {
        param($r)
        $script:Shared.StateFile = $r.StateFile
        $script:Shared.U = $r.U
        $script:U = $r.U; $script:StateFile = $r.StateFile
        if ($script:ThemePicked) { Set-ThemeChoice $script:ThemePicked } else { Set-Theme ([string](Get-State).Theme) }
        $script:Motion = [string](Get-State).Motion
        Update-Home
        if ($script:PageNow -eq 'about') { Update-About }
        Start-FontLoad
        Start-HomeLoad
        if (Test-CanUpdate) { try { Start-UpdateCheck } catch {} }
        Update-NewBox
    } 'first' {
        param($e)
        # Without this answer nothing else can start
        Show-Ask -Title 'RigCare could not start its work' -Text ('Windows did not say whose PC this is. ' + (Get-Sentence $e)) -Yes 'Try again' -Alt 'Open the text version' -Esc 'yes' -OnYes { Start-First } -OnAlt { if (Open-TextVersion) { $script:Win.Close() } else { Show-Toast 'The text version could not be started.' } }
    })
}

function Start-Window {
    $script:SelfPath = [string]$env:RIGCARE_SELF    # the copy in the temp folder that runs
    $script:FromPath = [string]$env:RIGCARE_FROM    # the file that was double-clicked
    # Not left behind for apps that are started or installed from here
    Remove-Item Env:RIGCARE_SELF, Env:RIGCARE_FROM -ErrorAction SilentlyContinue
    $script:OwnText = $ownAst.Extent.Text
    $script:StateFile = Join-Path $env:LOCALAPPDATA 'RigCare by Temp\state.json'
    New-RigWindow
    Update-Home
    $script:Win.Add_ContentRendered({ $script:Clock.Start(); Start-First })
    try { [void]$script:Win.ShowDialog() }
    finally {
        $script:Clock.Stop()
        if ($script:FontFile) { $script:FontFile.Dispose() }
        foreach ($l in $script:Lanes.Values) { if ($l) { try { if ($l.Work) { $l.Work.Job.Stop = 2 } } catch {} } }
        # Closed in the middle of a cleanup: it stops at the next file and saves the list of what it deleted
        $x = if ($script:Lanes.main) { $script:Lanes.main.Work } else { $null }
        if ($x -and $x.Handle -and $x.Job.Name -in 'Cleaning', 'Quick Boost') { try { [void]$x.Handle.AsyncWaitHandle.WaitOne(8000) } catch {} }
        # The engine is told to stop too
        $x = if ($script:Lanes.scan) { $script:Lanes.scan.Work } else { $null }
        if ($x -and $x.Handle) { try { [void]$x.Handle.AsyncWaitHandle.WaitOne(3000) } catch {} }
    }
}

# ------------------------------------------------------------- virus scan page --

$script:ScanKind = 'quick'
$script:ScanOwn = @()       # folders and files somebody added for a custom scan
$script:ScanRows = @()      # what was found and is not decided yet
$script:ScanWork = $null
$script:ScanInfo = $null    # how the PC is protected, the drives, what is kept and removed
$script:ScanTicks = @{}     # what was ticked or not, for the next look at the list

function Open-ScanPage {
    if ($UI.ScanTabs.Children.Count -eq 0) {
        foreach ($k in @('quick', 'Quick scan'), @('full', 'Full scan'), @('custom', 'Custom scan')) { [void]$UI.ScanTabs.Children.Add((New-Chip $k[1] ('scan:kind:' + $k[0]) 'scankind' ($k[0] -eq $script:ScanKind))) }
    }
    Show-ScanKind
    Start-ScanLists
}

function Start-ScanLists {
    [void](Start-Work 'Looking at the protection' 'Get-ScanLists' $null { param($r) $script:ScanInfo = $r; Show-ScanShield; Show-ScanKind; Show-ScanLists } 'look')
}

function Show-ScanShield {
    $i = $script:ScanInfo; if (-not $i) { return }
    $s = $i.Shield; $rows = @()
    $day = if ($s.Updated) { Get-DateText $s.Updated } else { '' }
    if ($s.Engine -and $s.Live) { $rows += New-UiRow @{ Kind = 'ok'; Name = 'Microsoft Defender protects this PC'; Text = $(if ($day) { 'Its virus list is from ' + $day + '.' } else { '' }) } }
    elseif ($s.Other) { $rows += New-UiRow @{ Kind = 'ok'; Name = $s.Other + ' protects this PC'; Text = $(if ($s.Engine) { "Microsoft's engine can still scan when you ask it to." } else { 'While it is on, Windows keeps its own virus engine off. So RigCare looks at the hiding places, and the files are for the scan of ' + $s.Other + '.' }) } }
    elseif ($s.Engine -and $s.Known) { $rows += New-UiRow @{ Kind = 'bad'; Name = 'Real-time protection is off'; Text = 'Nothing stops a virus in the moment it starts. Switch it on in Windows Security. Scanning works.'; Cmd = 'open:windowsdefender://threatsettings'; CmdText = 'Open' } }
    elseif ($s.Engine) { $rows += New-UiRow @{ Kind = 'info'; Name = 'Windows did not say how this PC is protected'; Text = 'Scanning works.' } }
    else { $rows += New-UiRow @{ Kind = 'bad'; Name = 'Microsoft Defender is off, and there is no other antivirus'; Text = 'Files cannot be scanned until it is on again. RigCare can still look at the hiding places, which often shows why it is off.'; Cmd = 'open:windowsdefender://threat'; CmdText = 'Open' } }
    if ($s.Engine -and $s.Updated -and ((Get-Date) - $s.Updated).TotalDays -gt 7) { $rows += New-UiRow @{ Kind = 'warn'; Name = 'The virus list is old'; Text = 'The scan gets the newest one first. This needs the internet and admin rights.' } }
    Set-Rows $UI.ScanShield $rows
}

# What can be ticked for the full and the custom scan
function Get-ScanChoices {
    $tick = { param($id, $on) $id = $script:ScanKind + ' ' + $id; if ($script:ScanTicks.ContainsKey($id)) { [bool]$script:ScanTicks[$id] } else { $on } }
    $row = { param($id, $name, $text, $size, $glyph, $on = $true) New-UiRow @{ Id = $id; Path = ''; Name = $name; Text = $text; Size = $size; Glyph = [string][char]$glyph; Sel = (& $tick $id $on); Cmd = 'scan:pick' } }
    if ($script:ScanKind -eq 'full') {
        foreach ($d in @($script:ScanInfo.Drives)) {
            if (-not $d) { continue }
            $x = & $row ('drive ' + $d.Id) $(if ($d.Label) { '{0} ({1})' -f $d.Label, $d.Id } else { 'Drive ' + $d.Id }) $(if ($d.Usb) { 'USB drive' } else { '' }) ((Format-Size $d.Used) + ' used') $(if ($d.Usb) { 0xE88E } else { 0xEDA2 })
            $x.Path = $d.Id; $x
        }
        & $row 'games' 'Game folders' 'Steam, Epic, EA, Riot and others on these drives. Often the biggest part. Untick it to be done sooner.' '' 0xE7FC
        & $row 'windows' 'The Windows folder' 'All files of Windows itself.' '' 0xE770
    }
    if ($script:ScanKind -eq 'custom') {
        foreach ($o in $script:ScanOwn) { New-UiRow @{ Id = $o.Path; Path = $o.Path; Name = $o.Path; Text = ''; Glyph = [string][char]$(if ($o.File) { 0xE8A5 } else { 0xE8B7 }); Sel = (& $tick $o.Path $true); Cmd = 'scan:pick'; Cmd2 = 'scan:unadd'; Cmd2Text = 'Take off' } }
    }
    & $row 'hide' 'Hiding places' 'What starts by itself, tasks, services, browser settings, the hosts file, and whether the protection was switched off.' '' 0xE721 ($script:ScanKind -eq 'full')
    if ($script:IsAdmin) { & $row 'boot' 'The start of the drive' 'The small part that runs before Windows does (boot sector).' '' 0xE7E8 ($script:ScanKind -eq 'full') }
}

function Show-ScanKind {
    $k = $script:ScanKind
    $UI.ScanSay.Text = switch ($k) {
        'quick' { 'The programs that run now, downloads, the desktop, temp files and small app folders, and all hiding places. Viruses mostly sit there. Takes some minutes.' }
        'full' { 'Every file on every drive, also inside zip files and installers, and all hiding places. Takes from half an hour to some hours. You can use the PC meanwhile. Untick what you want to skip.' }
        'custom' { 'Only what you pick: a folder, one file, a USB drive.' }
    }
    if (-not $script:IsAdmin) { $UI.ScanSay.Text += ' RigCare has no admin rights now, so it can find things but not keep or remove them. Press "Restart as admin" above before you scan: a restart later empties the list.' }
    $show = ($k -ne 'quick')
    if ($show) { $script:ScanChoice = @(Get-ScanChoices); Set-Rows $UI.ScanParts $script:ScanChoice } else { $script:ScanChoice = @() }
    $UI.ScanPartsBox.Visibility = Get-Vis $show
    $UI.ScanAdd.Visibility = Get-Vis ($k -eq 'custom')
    Update-ScanGo
}

function Update-ScanGo {
    foreach ($r in $script:ScanChoice) { $script:ScanTicks[$script:ScanKind + ' ' + $r.Id] = [bool]$r.Sel }
    $UI.ScanGo.Content = 'Start the {0} scan' -f $script:ScanKind
    $on = @($script:ScanChoice | Where-Object { $_.Sel -and $_.Id -notin 'games', 'windows' })
    # Not before the drives are known: a full scan without them would look at nothing
    $UI.ScanGo.IsEnabled = [bool]($script:ScanKind -eq 'quick' -or ($script:ScanInfo -and $on.Count -gt 0))
}

function Add-ScanOwn([string]$Path, [bool]$File) {
    if (-not $Path) { return }
    if ($Path -match '^\\\\') { Show-Toast 'That is on another PC in the network. Pick a folder on this PC.'; return }
    if (@($script:ScanOwn | Where-Object { $_.Path -eq $Path }).Count -eq 0) { $script:ScanOwn = @($script:ScanOwn) + @([pscustomobject]@{ Path = $Path; File = $File }) }
    $script:ScanTicks['custom ' + $Path] = $true
    Show-ScanKind
}

function Add-ScanFile {
    $d = New-Object Microsoft.Win32.OpenFileDialog
    $d.Title = 'Pick a file to scan'; $d.Filter = 'All files (*.*)|*.*'; $d.DereferenceLinks = $false; $d.InitialDirectory = $script:Shared.U.Profile
    if ($d.ShowDialog($script:Win)) { Add-ScanOwn $d.FileName $true }
}

function Add-ScanFolder {
    Add-Type -AssemblyName System.Windows.Forms
    $d = New-Object Windows.Forms.FolderBrowserDialog
    $d.Description = 'Pick a folder or a drive to scan'; $d.ShowNewFolderButton = $false
    # So it opens in front of this window
    $n = New-Object Windows.Forms.NativeWindow
    $n.AssignHandle((New-Object Windows.Interop.WindowInteropHelper $script:Win).Handle)
    try { if ($d.ShowDialog($n) -eq 'OK') { Add-ScanOwn $d.SelectedPath $false } } finally { $n.ReleaseHandle(); $d.Dispose() }
}

# ------------------------------------------------------------- a scan runs --

function Start-VirusScan {
    if (Test-Working 'scan') { return }
    if (-not $script:Shared.U) { Show-Toast 'Still checking the PC. Try again in a moment.'; return }
    $k = $script:ScanKind
    $on = @{}; foreach ($r in $script:ScanChoice) { $on[[string]$r.Id] = [bool]$r.Sel }
    $skip = @(if ($k -eq 'full') { if (-not $on['games']) { $script:GameDirs }; if (-not $on['windows']) { '^[A-Z]:\\Windows$' } }) -join '|'
    $plan = [pscustomobject]@{ Kind = $k; Paths = @($script:ScanChoice | Where-Object { $_.Sel -and $_.Path } | ForEach-Object { [string]$_.Path }); Skip = $skip
                               Hide = ($k -eq 'quick' -or [bool]$on['hide']); Boot = [bool]$on['boot']; Easy = [bool]$UI.ScanEasy.IsChecked }
    if (-not $plan.Hide -and $script:ScanInfo -and -not $script:ScanInfo.Shield.Engine) { Show-Toast 'The virus engine of Windows is off, so files cannot be scanned here. Tick "Hiding places", or scan the files with your antivirus.' 12; return }
    $script:ScanCounts = ($k -eq 'quick' -or ($k -eq 'full' -and $plan.Paths.Count -gt 0))    # counts as done on Home
    $script:ScanRows = @(); $script:ScanLine = 0; $script:ScanFrom = $null; Show-ScanFinds
    $UI.ScanPick.Visibility = 'Collapsed'; $UI.ScanEnd.Visibility = 'Collapsed'; $UI.ScanRun.Visibility = 'Visible'
    $UI.ScanHead.Text = @{ quick = 'Quick scan'; full = 'Full scan'; custom = 'Custom scan' }[$k]
    $UI.ScanStop.IsEnabled = $true; $UI.ScanStop.Content = 'Stop'; $UI.ScanPct.Text = ''; $UI.ScanNow.Text = 'Getting ready'; $UI.ScanTime.Text = ''; $UI.ScanBar.Value = 0
    $UI.ScanScroll.ScrollToTop()
    $script:ScanWork = Start-Work 'Virus scan' 'param($p) Invoke-VirusScan $p' $plan { param($r) Complete-Scan $r } 'scan' {
        param($e)
        Read-ScanLines; $script:ScanWork = $null; Show-ScanFinds
        $UI.ScanRun.Visibility = 'Collapsed'; $UI.ScanPick.Visibility = 'Visible'
        Show-Ask -Title 'The virus scan did not finish' -Text (Get-Sentence $e)
    }
}

function Stop-VirusScan {
    if (-not $script:ScanWork) { return }
    $script:ScanWork.Job.Stop = 2
    $UI.ScanStop.IsEnabled = $false; $UI.ScanStop.Content = 'Stopping'
}

function Get-TimeText([double]$Seconds) {
    if ($Seconds -lt 60) { return 'less than a minute' }
    $m = [int][math]::Round($Seconds / 60)
    if ($m -eq 1) { return '1 minute' }
    if ($m -lt 60) { return "$m minutes" }
    $h = [math]::Floor($m / 60); $m = $m % 60
    return ($(if ($h -eq 1) { '1 hour' } else { "$h hours" }) + $(if ($m -gt 0) { " and $m min" } else { '' }))
}

# Each find is on the page at once, not only at the end
function Read-ScanLines {
    $w = $script:ScanWork; if (-not $w) { return }
    $new = $false
    while ($script:ScanLine -lt $w.Lines.Count) {
        $l = [string]$w.Lines[$script:ScanLine]; $script:ScanLine++
        if (-not $l.StartsWith('FOUND ')) { continue }
        try { $script:ScanRows = @($script:ScanRows) + @(New-FindRow ($l.Substring(6) | ConvertFrom-Json)); $new = $true } catch {}
    }
    if ($new) { $script:ScanDirty = $true }
    # Drawing a long list again takes time, and it takes the keyboard out of the list
    if ($script:ScanDirty -and -not $UI.ScanFinds.IsKeyboardFocusWithin -and (-not $script:ScanDrawn -or ((Get-Date) - $script:ScanDrawn).TotalMilliseconds -gt 300 + 20 * $script:ScanRows.Count)) { $script:ScanDirty = $false; Show-ScanFinds; $script:ScanDrawn = Get-Date }
}

# Called 10 times a second
function Step-Scan {
    $w = $script:ScanWork; if (-not $w) { return }
    Read-ScanLines
    if ($script:PageNow -ne 'scan') { return }
    $p = [int]$w.Job.Pct
    $label = [string]$w.Job.Label
    if ($UI.ScanNow.Text -ne $label) { $UI.ScanNow.Text = $label }
    if ($p -gt 0) { if (-not $script:ScanFrom) { $script:ScanFrom = Get-Date }; $UI.ScanPct.Text = "$p%"; if ($UI.ScanBar.Value -ne $p) { $UI.ScanBar.Value = $p } }
    $t = ''
    if ($script:ScanFrom) {
        $s = ((Get-Date) - $script:ScanFrom).TotalSeconds
        if ($s -gt 20 -and $p -ge 3) { $t = Get-TimeText ($s / $p * (100 - $p)); $t = $(if ($t -like 'less*') { 'Less than a minute left.' } else { "About $t left." }) }
    }
    $n = $script:ScanRows.Count
    if ($n -gt 0) { $t = ($t + ' ' + $(if ($n -eq 1) { '1 thing found so far.' } else { "$n things found so far." })).Trim() }
    if ($UI.ScanTime.Text -ne $t) { $UI.ScanTime.Text = $t }
}

function Complete-Scan($R) {
    Read-ScanLines; $script:ScanWork = $null
    $UI.ScanRun.Visibility = 'Collapsed'; $UI.ScanPick.Visibility = 'Visible'; $UI.ScanEnd.Visibility = 'Visible'
    $n = [int]$R.Found
    $UI.ScanTitle.Text = if ($R.Stopped) { 'You stopped the scan' } elseif ($n -eq 0) { if ($R.Engine -and $R.Files -eq 0 -and @($R.Failed).Count) { 'The files were not scanned' } else { 'Nothing found' } } elseif (-not $script:ScanRows.Count) { 'Everything is decided' } elseif ($n -eq 1) { '1 thing found' } else { "$n things found" }
    $t = @()
    if ($R.Engine -and $R.Files -gt 0) { $t += '{0} in {1}{2}.' -f $(if ($R.Files -eq 1) { '1 file' } else { ([double]$R.Files).ToString('N0', [Globalization.CultureInfo]::InvariantCulture) + ' files' }), (Get-TimeText $R.Secs), $(if ($R.Updated) { ", with Microsoft's virus list of " + (Get-DateText $R.Updated) } else { '' }) }
    elseif (-not $R.Engine) { $t += 'Only the hiding places were looked at, because the virus engine of Windows is off.' }
    if ($R.Stopped) { $t += 'What was not looked at yet can still hide something.' }
    if ($R.Kept -gt 0) { $t += $(if ($R.Kept -eq 1) { '1 thing you keep is not shown.' } else { '{0} things you keep are not shown.' -f $R.Kept }) }
    $bad = @($R.Failed)
    if ($bad.Count) { $t += 'Not looked at, because it is not there any more or Windows did not allow it: {0} ({1}{2}).' -f $(if ($bad.Count -eq 1) { '1 place' } else { "$($bad.Count) places" }), (@($bad | Select-Object -First 3) -join ', '), $(if ($bad.Count -gt 3) { ' and others' } else { '' }) }
    $UI.ScanSum.Text = $t -join ' '
    Show-ScanFinds
    if (-not $R.Stopped -and $script:ScanCounts -and ($R.Other -or ($R.Engine -and $R.Files -gt 0))) { $s = Get-State; $s.LastScan = (Get-Date).ToString('yyyy-MM-dd'); Save-State $s; Update-Home }
    if ($script:PageNow -ne 'scan') { Show-Toast ('Virus scan: ' + $UI.ScanTitle.Text.ToLower() + '.') 12 }
    Start-ScanLists
}

# --------------------------------------------------------- what was found --

function New-FindRow($F) {
    $w = @(if ($F.Size -gt 0) { Format-Size ([double]$F.Size) }; if ($F.Date) { 'changed ' + $F.Date }) -join ', '
    $url = [string]$F.Url
    New-UiRow @{
        Key = [string]$F.Key; Find = $F; Name = [string]$F.Name; Text = [string]$F.What; Does = [string]$F.Does; Advice = [string]$F.Advice
        Kind = $(if ($F.Level -eq 'bad') { 'bad' } elseif ($F.Level -eq 'maybe') { 'warn' } else { 'info' }); Badge = [string]$F.Kind; BadgeKind = $(if ($F.Level -eq 'bad') { 'bad' } elseif ($F.Level -eq 'maybe') { 'warn' } else { '' })
        Where = ([string]$F.Where + $(if ($w) { "`n" + $w } else { '' })); SeenAs = $(if ($F.Threat) { 'Found as' } elseif ($F.FixSay) { 'The button' } else { '' }); SeenText = $(if ($F.Threat) { [string]$F.Threat } else { [string]$F.FixSay })
        Cmd = 'scan:remove'; CmdText = [string]$F.FixText; MoreText = 'Details'; MoreVis = 'Collapsed'
        FolderVis = (Get-Vis ([string]$F.File)); AboutVis = (Get-Vis ($url -or $F.Source -eq 'own')); AboutText = $(if ($url) { 'What Microsoft says about it' } else { 'Look it up on VirusTotal' }) }
}

function Show-ScanFinds {
    $g = @()
    $a = @($script:ScanRows | Where-Object { $_.Kind -eq 'bad' }); $b = @($script:ScanRows | Where-Object { $_.Kind -eq 'warn' }); $c = @($script:ScanRows | Where-Object { $_.Kind -eq 'info' })
    if ($a.Count) { $g += New-UiGroup 'Dangerous' $a 'Better removed. Keep one only if you are sure what it is.' }
    if ($b.Count) { $g += New-UiGroup 'For you to decide' $b 'Some people have these on purpose, for example tools and mods for games. Keep what you know.' }
    if ($c.Count) { $g += New-UiGroup 'Good to know' $c 'Mostly fine. Look if you did this yourself.' }
    Set-Rows $UI.ScanFinds $g
    $n = @($a | Where-Object { $_.CmdText -and $_.Can }).Count
    $UI.ScanAll.Visibility = Get-Vis ($n -gt 1)
}

function Show-ScanLists {
    $g = @()
    $kept = @(foreach ($k in @($script:ScanInfo.Kept)) { if ($k) { New-UiRow @{ Name = $k.Name; Badge = $k.Kind; Text = $k.Where; Entry = $k; Cmd = 'scan:unkeep'; CmdText = 'Ask again' } } })
    if ($kept.Count) { $g += New-UiGroup 'You keep these' $kept 'The scan does not show them, unless the file changes.' }
    $gone = @(foreach ($k in @($script:ScanInfo.Removed)) { if ($k) {
        New-UiRow @{ Name = $k.Name; Badge = $k.Kind; Text = $k.Where; Entry = $k; Cmd = 'scan:back'; CmdText = $(if ($k.How -ne 'place' -or $k.Undo) { 'Put back' } else { '' }); Cmd2 = 'scan:forget'; Cmd2Text = $(if ($k.How -eq 'vault' -or $k.Undo.Kind -eq 'file') { 'Delete for good' } else { 'Take off the list' }) } } })
    if ($gone.Count) { $g += New-UiGroup 'Removed' $gone 'Files are in quarantine, where nothing can start them. Settings were removed or switched off.' }
    Set-Rows $UI.ScanLists $g
}

function Remove-ScanRows([string[]]$Keys) {
    $script:ScanRows = @($script:ScanRows | Where-Object { $Keys -notcontains $_.Key })
    Show-ScanFinds
    if ($script:ScanRows.Count -eq 0 -and $UI.ScanEnd.IsVisible) { $UI.ScanTitle.Text = 'Everything is decided' }
}

function Start-ScanKeep($Row) {
    if (-not (Test-CanChange)) { return }
    $Row.Can = $false
    [void](Start-Work ('Keeping ' + $Row.Name) 'param($f) Add-KeptFind $f' $Row.Find {
        param($r, $row)
        Remove-ScanRows @($row.Key)
        Show-Toast $(if ($row.Find.Source -eq 'file') { '{0} stays. If Windows itself blocks it later: Windows Security, Protection history, Allow.' -f $row.Name } else { 'It stays as it is: {0}' -f $row.Name }) 10
        Start-ScanLists
    } 'main' { param($e, $row) $row.Can = $true; Show-Toast ('That was not saved: ' + $e) } $Row)
}

function Start-ScanUnkeep($Row) {
    if (-not (Test-CanChange)) { return }
    [void](Start-Work 'Changing the list' 'param($k) Remove-KeptFind $k' ([string]$Row.Entry.Key) { Show-Toast 'The next scan shows it again.'; Start-ScanLists })
}

function Show-ScanRemove($Rows) {
    $rows = @($Rows | Where-Object { $_ -and $_.Can }); if ($rows.Count -eq 0) { return }
    if (-not (Test-CanChange)) { return }
    $one = $rows[0].Find; $files = @($rows | Where-Object { $_.Find.Source -ne 'place' })
    $go = if ($rows.Count -eq 1) { [string]$rows[0].CmdText } else { 'Remove' }
    $text = if ($rows.Count -eq 1 -and $one.Source -eq 'place') { [string]$one.FixSay }
            elseif ($rows.Count -gt 1) { $no = @($rows | Where-Object { $_.Find.Fix -and $_.Find.Fix.Kind -in 'event', 'exclusion' } | ForEach-Object { $_.Name }); 'Files go into quarantine, where nothing can start them, and programs that are running are closed first. Settings are removed or switched off. You can put it back from this page' + $(if ($no.Count) { ', but not this: ' + ($no -join ', ') + '.' } else { '.' }) }
            else { 'It goes into quarantine, where nothing can start it. A program that is running is closed first. You can put it back from this page.' + $(if (@($files | Where-Object { $_.Find.What -like '*inside this file*' }).Count) { ' The whole file goes, with everything that is in it.' } else { '' }) }
    Show-Ask -Title $(if ($rows.Count -eq 1) { if ($one.Source -eq 'place') { $go + ': ' + $one.Name } else { 'Remove ' + $one.Name + '?' } } else { "Remove these $($rows.Count)?" }) -Text $text -Rows @(if ($rows.Count -gt 1) { foreach ($r in $rows) { , @($r.Kind, $r.Name, [string]$r.Find.Where) } }) -Yes $go -No 'Cancel' -Data $rows -OnYes {
        param($rows)
        $rows = @($rows); foreach ($r in $rows) { $r.Can = $false }
        [void](Start-Work $(if ($rows.Count -eq 1) { 'Removing ' + $rows[0].Name } else { 'Removing what was found' }) 'param($f) @(Remove-Found $f)' @($rows | ForEach-Object { $_.Find }) {
            param($r, $rows)
            $ok = @($r | Where-Object { $_.Ok }); $bad = @($r | Where-Object { -not $_.Ok })
            foreach ($x in @($rows)) { $x.Can = $true }
            Remove-ScanRows @($ok | ForEach-Object { [string]$_.Key })
            $steal = @($rows | Where-Object { $_.Find.Advice -match 'change your passwords' -and $_.Kind -eq 'bad' -and @($ok | ForEach-Object { $_.Key }) -contains $_.Key })
            if ($bad.Count) { Show-Ask -Title $(if ($ok.Count) { '{0} removed, {1} not' -f $ok.Count, $bad.Count } else { 'It was not removed' }) -Rows @(foreach ($b in $bad) { , @('bad', $b.Name, $b.Why) }) }
            elseif (-not $steal.Count) { Show-Toast $(if ($ok.Count -eq 1) { 'Done: {0}' -f $ok[0].Name } else { '{0} are taken care of.' -f $ok.Count }) }
            if ($steal.Count) { Show-Ask -Title 'Removed. Now change your passwords' -Text 'This kind of virus can steal passwords and logins, and removing it does not bring them back. Change the ones for your mail, bank, Steam and Discord, best from your phone or another PC, and sign out all other devices there.' }
            Start-ScanLists
        } 'main' { param($e, $rows) foreach ($x in @($rows)) { $x.Can = $true }; Show-Ask -Title 'Removing did not finish' -Text (Get-Sentence $e); Start-ScanLists } $rows)
    }
}

function Open-ScanFolder($Row) {
    $d = Split-Path -Parent ([string]$Row.Find.File)
    if (Test-Path -LiteralPath $d) { Open-ForUser $d } else { Show-Toast 'That folder is not there any more.' }
}

# Only the checksum of the file goes to VirusTotal, as a part of the address. Files Defender named are
# not opened for this: its protection would take them away before anybody decided.
function Open-ScanAbout($Row) {
    if ($Row.Find.Url) { Open-Page ([string]$Row.Find.Url); return }
    [void](Start-Work 'Reading the file' 'param($f) $s = New-Object IO.FileStream $f, ([IO.FileMode]::Open), ([IO.FileAccess]::Read), ([IO.FileShare]::ReadWrite); try { Get-StreamHash $s } finally { $s.Dispose() }' ([string]$Row.Find.File) {
        param($h) if ($h -match '^[0-9a-f]{64}$') { Open-Page ('https://www.virustotal.com/gui/file/' + $h) } else { Show-Toast 'The file could not be read.' }
    } 'look' { param($e) Show-Toast ('The file could not be read: ' + $e) })
}

function Show-ScanBack($Row) {
    if (-not (Test-CanChange)) { return }
    $k = $Row.Entry
    Show-Ask -Title $(if ($k.How -eq 'place') { 'Put this back?' } else { 'Put {0} back?' -f $k.Name }) -Text $(if ($k.How -eq 'place') { $k.Name + '. It is set again the way it was: ' + $k.Where } else { 'Only do this when you know where it came from. It goes back to ' + $k.Where + '. Windows can block it again when it starts.' }) -Yes 'Put back' -No 'Cancel' -Safe -Data $k -OnYes {
        param($k)
        [void](Start-Work ('Putting back ' + $k.Name) 'param($id) Restore-Removed $id' ([string]$k.Id) {
            param($why, $name)
            if ($why) { Show-Ask -Title 'It was not put back' -Text ([string]$why) } else { Show-Toast ('Put back: {0}' -f $name) }
            Start-ScanLists
        } 'main' $null ([string]$k.Name))
    }
}

function Show-ScanForget($Row) {
    if (-not (Test-CanChange)) { return }
    $k = $Row.Entry; $go = { param($id) [void](Start-Work 'Changing the list' 'param($id) Clear-Removed $id' ([string]$id) { Start-ScanLists }) }
    if ($k.How -ne 'vault' -and $k.Undo.Kind -ne 'file') { & $go $k.Id; return }
    Show-Ask -Title ('Delete {0} for good?' -f $k.Name) -Text 'The copy in quarantine is deleted. It cannot be put back after that.' -Yes 'Delete for good' -No 'Cancel' -Safe -Data $k.Id -OnYes $go
}

function Show-OfflineScan {
    if (-not (Test-CanChange)) { return }
    if ($script:ScanInfo -and -not $script:ScanInfo.Shield.Engine) { Show-Toast 'This is a scan of Microsoft Defender, which is off on this PC.'; return }
    if ((Test-Working) -or (Test-Working 'scan')) { Show-Toast 'Wait until RigCare is finished with what it is doing now.'; return }
    Show-Ask -Title 'Restart and scan before Windows starts?' -Text 'Save your work first: the PC restarts within a minute. Microsoft Defender then scans for about 15 minutes, while no virus can run, and Windows starts again by itself. In this scan Defender decides by itself what it removes. You see it after in Windows Security, under Protection history.' -Yes 'Restart and scan' -No 'Not now' -Safe -OnYes {
        [void](Start-Work 'Starting the scan before Windows' 'Start-OfflineScan' $null { Show-Toast 'The PC restarts in a moment.' 60 })
    }
}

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
