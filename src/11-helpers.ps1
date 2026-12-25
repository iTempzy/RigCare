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
