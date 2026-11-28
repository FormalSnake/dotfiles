#Requires -RunAsAdministrator
# Run as kyan from an elevated shell (ssh windows gives one): HKCU below is that user's hive.
# Idempotent. Prints only what it changes, so an empty run means the machine already matches.
# Windows Update, its policies and Defender's real-time scanning are left alone on purpose.

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

function Set-Reg($Path, $Name, $Value, $Type = 'DWord') {
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    $old = (Get-ItemProperty -Path $Path -Name $Name -ErrorAction SilentlyContinue).$Name
    if ("$old" -ne "$Value") {
        New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType $Type -Force | Out-Null
        $shown = if ($null -eq $old) { '<unset>' } else { $old }
        "reg  $Path\$Name : $shown -> $Value"
    }
}

function Remove-RegValue($Path, $Name) {
    if ($null -ne (Get-ItemProperty -Path $Path -Name $Name -ErrorAction SilentlyContinue)) {
        Remove-ItemProperty -Path $Path -Name $Name
        "reg  $Path\$Name : removed"
    }
}

function Disable-Svc($Name) {
    $svc = Get-Service -Name $Name -ErrorAction SilentlyContinue
    if ($svc -and $svc.StartType -ne 'Disabled') {
        Stop-Service -Name $Name -Force -ErrorAction SilentlyContinue
        Set-Service -Name $Name -StartupType Disabled
        "svc  $Name : $($svc.StartType) -> Disabled"
    }
}

function Disable-Task($Path, $Name) {
    $task = Get-ScheduledTask -TaskPath $Path -TaskName $Name -ErrorAction SilentlyContinue
    if ($task -and $task.State -ne 'Disabled') {
        $task | Disable-ScheduledTask | Out-Null
        "task $Path$Name : disabled"
    }
}

function Remove-App($Name) {
    $provisioned = Get-AppxProvisionedPackage -Online | Where-Object DisplayName -eq $Name
    foreach ($p in $provisioned) { Remove-AppxProvisionedPackage -Online -PackageName $p.PackageName | Out-Null }
    $installed = Get-AppxPackage -AllUsers -Name $Name
    foreach ($p in $installed) { Remove-AppxPackage -Package $p.PackageFullName -AllUsers }
    if ($provisioned -or $installed) { "appx $Name : removed" }
}

$restorePoints = Get-ComputerRestorePoint | Where-Object Description -eq 'before windows-tweaks'
if (-not $restorePoints) {
    Enable-ComputerRestore -Drive 'C:\'
    # Windows skips a new restore point when one was made in the last 24 hours unless this is 0.
    Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore' 'SystemRestorePointCreationFrequency' 0
    Checkpoint-Computer -Description 'before windows-tweaks' -RestorePointType MODIFY_SETTINGS
    'restore point : before windows-tweaks'
}

# Recall, web results in Start, ads and suggested apps. The widgets policy key (Policies\Microsoft\Dsh)
# is write-protected on this build; the widgets package is uninstalled instead.
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' 'AllowRecallEnablement' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' 'DisableAIDataAnalysis' 1
Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent' 'DisableWindowsConsumerFeatures' 1
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 0
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' 'TailoredExperiencesWithDiagnosticDataEnabled' 0
$cdm = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
foreach ($name in 'SilentInstalledAppsEnabled', 'SystemPaneSuggestionsEnabled', 'SoftLandingEnabled', 'PreInstalledAppsEnabled', 'OemPreInstalledAppsEnabled',
    'SubscribedContent-310093Enabled', 'SubscribedContent-338388Enabled', 'SubscribedContent-338389Enabled', 'SubscribedContent-353694Enabled', 'SubscribedContent-353696Enabled') {
    Set-Reg $cdm $name 0
}

# Telemetry leftovers. DiagTrack itself was already disabled on this machine.
Disable-Svc 'dmwappushservice'
Disable-Svc 'MapsBroker'
Disable-Svc 'RetailDemo'
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting' 'Disabled' 1
Disable-Task '\Microsoft\Windows\Customer Experience Improvement Program\' 'Consolidator'
Disable-Task '\Microsoft\Windows\Customer Experience Improvement Program\' 'UsbCeip'
Disable-Task '\Microsoft\Windows\Feedback\Siuf\' 'DmClient'
Disable-Task '\Microsoft\Windows\Feedback\Siuf\' 'DmClientOnScenarioDownload'
Disable-Task '\Microsoft\Windows\Windows Error Reporting\' 'QueueReporting'
Disable-Task '\Microsoft\Windows\Maps\' 'MapsToastTask'
Disable-Task '\Microsoft\Windows\Maps\' 'MapsUpdateTask'

# Updates still download from Microsoft, just not from or to other PCs.
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' 'DODownloadMode' 0

# Edge stays installed (WebView2 apps need its runtime) but no longer preloads or lingers.
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'StartupBoostEnabled' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'BackgroundModeEnabled' 0
$run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
foreach ($name in (Get-Item $run).Property | Where-Object { $_ -like 'MicrosoftEdgeAutoLaunch_*' -or $_ -eq 'OneDriveSetup' }) {
    Remove-RegValue $run $name
}
Get-ScheduledTask -TaskPath '\' | Where-Object TaskName -like 'OneDrive Startup Task-*' | ForEach-Object { Disable-Task '\' $_.TaskName }

Remove-App 'Microsoft.YourPhone'
Remove-App 'MicrosoftWindows.CrossDevice'
Remove-App 'Microsoft.Edge.GameAssist'

# Gaming. Game Bar capture off (OBS and the NVIDIA app record here), Game Mode and GPU scheduling on.
Set-Reg 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 0
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' 'AllowGameDVR' 0
Set-Reg 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled' 1
Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 2
$mm = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
Set-Reg $mm 'SystemResponsiveness' 10
# 0xffffffff turns the multimedia network throttle off.
Set-Reg $mm 'NetworkThrottlingIndex' 4294967295
Set-Reg "$mm\Tasks\Games" 'GPU Priority' 8
Set-Reg "$mm\Tasks\Games" 'Priority' 6
Set-Reg "$mm\Tasks\Games" 'Scheduling Category' 'High' 'String'

# Multiplane overlays stay on (no OverlayTestMode). With them off, any screen capture (Discord Clips
# or a stream) makes Windows compose the game and VRR stops following the frame rate.
Remove-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm' 'OverlayTestMode'

# Fast startup leaves the NTFS volumes hibernated, and Linux mounts them on this dual boot.
Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled' 0

# VBS runs a hypervisor under every game for no feature in use here (memory integrity was already off).
Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard' 'EnableVirtualizationBasedSecurity' 0
# The Windows Hello scenario alone keeps VBS loaded with the switch above at 0. PIN and password sign-in do not need it.
Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\WindowsHello' 'Enabled' 0

# Defender keeps scanning downloads and everything else; game libraries and build trees are skipped.
$exclude = @(
    'D:\SteamLibrary', 'Z:\SteamLibrary', 'Z:\Epic', 'Z:\Ubisoft', 'Z:\build', 'Z:\nd-build',
    'C:\Program Files (x86)\Steam\steamapps',
    'C:\Users\Kyan\Developer', 'C:\Users\Kyan\.cargo', 'C:\Users\Kyan\.rustup'
)
$pref = Get-MpPreference
$missing = $exclude | Where-Object { $pref.ExclusionPath -notcontains $_ }
if ($missing) {
    Add-MpPreference -ExclusionPath $missing
    "defender exclusions added : $($missing -join ', ')"
}
if ($pref.ScanAvgCPULoadFactor -ne 20) {
    Set-MpPreference -ScanAvgCPULoadFactor 20
    "defender ScanAvgCPULoadFactor : $($pref.ScanAvgCPULoadFactor) -> 20"
}
if (-not $pref.EnableLowCpuPriority) {
    Set-MpPreference -EnableLowCpuPriority $true
    'defender EnableLowCpuPriority : False -> True'
}
