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
