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
