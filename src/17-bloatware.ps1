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
