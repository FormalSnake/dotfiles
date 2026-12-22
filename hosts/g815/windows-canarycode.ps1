#Requires -RunAsAdministrator
# CanaryCode on the g815's Windows as a client of the skaibox: no local server, every thread there.
# Idempotent. Close CanaryCode first: it writes its settings back when it quits. From the skaibox,
# with a release's CanaryCode-<version>-x64.exe and a Linux client's /etc/t3code/policy.json, which
# holds the update feed's token and so stays out of this repo:
#   scp <installer> <policy> hosts/g815/windows-canarycode.ps1 windows:
#   ssh -n windows 'powershell -ExecutionPolicy Bypass -File windows-canarycode.ps1 <installer> policy.json'
# After that the app updates itself.
param([string]$Installer, [string]$Policy)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$skaibox = 'e43c2bc5-8735-4fe3-b3d4-4e88b2844d33'

function Write-Text($Path, $Text) {
    if ((Test-Path $Path) -and [IO.File]::ReadAllText($Path) -ceq $Text) { return $false }
    [IO.File]::WriteAllText($Path, $Text)
    Write-Host "wrote $Path"
    return $true
}

if (Get-Process | Where-Object ProcessName -match '^(CanaryCode|T3 Code)') { throw 'Close CanaryCode and run this again.' }

# Tailscale only: with a Match exec that tried the LAN first, `ssh skaibox` hung on this machine.
$config = "$HOME\.ssh\config"
$text = if (Test-Path $config) { [IO.File]::ReadAllText($config) } else { '' }
if ($text -notmatch '(?m)^Host skaibox\s*$') {
    Write-Text $config (@"
Host skaibox
    HostName 100.87.8.31
    HostKeyAlias skaibox
    User kyandesutter
    IdentityFile ~/.ssh/id_ed25519
    ServerAliveInterval 60


"@ + $text) | Out-Null
}
$known = "$HOME\.ssh\known_hosts"
$text = if (Test-Path $known) { [IO.File]::ReadAllText($known) } else { '' }
if ($text -notmatch '(?m)^skaibox,') {
    if ($text -and -not $text.EndsWith("`n")) { $text += "`n" }
    Write-Text $known ($text + "skaibox,192.168.86.5,100.87.8.31 ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPvwMl+zLj63192BBfbUKWL/lyzFkP+RiAitt/Pf5zKl`n") | Out-Null
}

if ($Policy) {
    $dir = 'C:\Program Files\T3Code'
    New-Item -ItemType Directory -Force $dir | Out-Null
    $file = "$dir\policy.json"
    if (-not (Test-Path $file)) { New-Item -ItemType File $file | Out-Null }
    # The app reads it unelevated, as this account.
    $me = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    icacls $file /inheritance:r /grant:r '*S-1-5-18:F' '*S-1-5-32-544:F' "*${me}:R" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not restrict who reads $file." }
    Write-Text $file ([IO.File]::ReadAllText((Resolve-Path $Policy))) | Out-Null
}

# The app moves ~\.t3 to ~\.canarycode-app on its first start.
$data = @("$HOME\.canarycode-app", "$HOME\.t3") | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $data) { $data = "$HOME\.canarycode-app" }
$data = "$data\userdata"
New-Item -ItemType Directory -Force $data | Out-Null

function Set-Json($Name, $Values) {
    $path = "$data\$Name"
    $json = if (Test-Path $path) { [IO.File]::ReadAllText($path) | ConvertFrom-Json } else { [pscustomobject]@{} }
    $before = $json | ConvertTo-Json -Depth 32 -Compress
    # The app nests its client settings under `settings` once it has saved them.
    $target = if ($json.settings) { $json.settings } else { $json }
    foreach ($key in $Values.Keys) { $target | Add-Member -NotePropertyName $key -NotePropertyValue $Values[$key] -Force }
    $after = $json | ConvertTo-Json -Depth 32 -Compress
    if ($before -cne $after) { Write-Text $path $after | Out-Null }
}
Set-Json 'desktop-settings.json' @{ localEnvironmentEnabled = $false }
Set-Json 'client-settings.json' @{ loadBalancingEnabled = $true; loadBalancingWeights = [pscustomobject]@{ $skaibox = 100 } }

$environments = @{
    version = 1
    records = @([ordered]@{
        environmentId = $skaibox
        label = 'skaibox'
        httpBaseUrl = 'http://127.0.0.1:3775'
        wsBaseUrl = 'ws://127.0.0.1:3775'
        createdAt = '2026-10-25T00:00:00.000Z'
        lastConnectedAt = $null
        desktopSsh = [ordered]@{ alias = 'skaibox'; hostname = 'skaibox'; username = $null; port = $null }
    })
} | ConvertTo-Json -Depth 8 -Compress
# The app reads this list only while it has no catalog of its own.
if ((Write-Text "$data\saved-environments.json" $environments) -and (Test-Path "$data\connection-catalog.json")) {
    Move-Item -Force "$data\connection-catalog.json" "$data\connection-catalog.before-skaibox.json"
}

if ($Installer) {
    $installer = (Resolve-Path $Installer).Path
    $installed = { Get-ItemProperty HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\* | Where-Object DisplayName -match '^CanaryCode' }
    $offered = [version]([regex]::Match((Get-Item $installer).VersionInfo.ProductVersion, '^\d+\.\d+\.\d+').Value)
    # The installer replaces whatever is there, and the app may have updated itself past this one.
    if (-not (& $installed | Where-Object { [version]$_.DisplayVersion -ge $offered })) {
        $setup = Start-Process -FilePath $installer -ArgumentList '/S' -PassThru -Wait
        if ($setup.ExitCode -ne 0) { throw "The installer exited with $($setup.ExitCode)." }
        & $installed | ForEach-Object { "installed $($_.DisplayName)" }
    }
}
