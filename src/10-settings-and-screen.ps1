# Many checks below expect missing folders, apps or settings, so errors are
# quiet by default. Every change is checked after it is made (each tweak is
# read back, each deleted file is counted), so a failure is shown, not hidden.
$ErrorActionPreference = 'SilentlyContinue'
$ProgressPreference    = 'SilentlyContinue'
# Only modules that need admin rights to change are loaded
$env:PSModulePath = "$env:ProgramFiles\WindowsPowerShell\Modules;$env:SystemRoot\System32\WindowsPowerShell\v1.0\Modules"
# On some PCs a part of Windows never answers: ask 15 seconds, then go on without it
$PSDefaultParameterValues['Get-CimInstance:OperationTimeoutSec'] = 15

$script:Version = '2.2'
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
