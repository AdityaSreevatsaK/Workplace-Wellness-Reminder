# Pilot-only per-user installation helper. Obtain IT approval and code signing first.
# Run in the intended user's interactive context, not SYSTEM. No elevation needed.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$ExecutablePath
)
$ErrorActionPreference = 'Stop'
$installDir = Join-Path $env:LOCALAPPDATA 'Programs\WorkplaceWellnessReminder'
$destination = Join-Path $installDir 'WorkplaceWellnessReminder.exe'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
New-Item -ItemType Directory -Force -Path $installDir | Out-Null
Copy-Item -LiteralPath (Resolve-Path -LiteralPath $ExecutablePath).Path -Destination $destination -Force
New-ItemProperty -Path $runKey -Name 'WorkplaceWellnessReminder' -PropertyType String -Value ('"' + $destination + '"') -Force | Out-Null
Write-Output "Installed for current user. Starts at next sign-in: $destination"
