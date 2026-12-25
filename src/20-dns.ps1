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
