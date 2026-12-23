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
