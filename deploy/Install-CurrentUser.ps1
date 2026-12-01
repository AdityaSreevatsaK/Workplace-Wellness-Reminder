# Pilot-only current-user helper. IT/security approval is required.
# Run in the intended user's interactive context, never SYSTEM.
# -Quiet suppresses graphical confirmation for controlled IT automation.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$ExecutablePath,
    [switch]$Quiet
)
$ErrorActionPreference = 'Stop'
$installDir = Join-Path $env:LOCALAPPDATA 'Programs\WorkplaceWellnessReminder'
$destination = Join-Path $installDir 'WorkplaceWellnessReminder.exe'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$source = (Resolve-Path -LiteralPath $ExecutablePath).Path
New-Item -ItemType Directory -Force -Path $installDir | Out-Null
if ([IO.Path]::GetFullPath($source) -ine [IO.Path]::GetFullPath($destination)) {
    Copy-Item -LiteralPath $source -Destination $destination -Force -ErrorAction Stop
}
New-ItemProperty -Path $runKey -Name 'WorkplaceWellnessReminder' -PropertyType String -Value ('"' + $destination + '"') -Force -ErrorAction Stop | Out-Null
if (-not (Test-Path -LiteralPath $destination -PathType Leaf)) {
    throw 'Installation failed: executable missing from destination.'
}
$startup = (Get-ItemProperty -Path $runKey -Name 'WorkplaceWellnessReminder' -ErrorAction Stop).WorkplaceWellnessReminder
if ($startup -ne ('"' + $destination + '"')) {
    throw 'Installation failed: sign-in startup entry could not be verified.'
}
$message = "Installation completed for this user.`nThe app will start automatically at next sign-in.`nTo start now, open:`n$destination`nNotifications respect Windows Do Not Disturb and organisation policy."
Write-Output $message
if (-not $Quiet -and [Environment]::UserInteractive) {
    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
        [void][System.Windows.Forms.MessageBox]::Show(
            $message, 'Workplace Wellness Reminder installed',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information)
    } catch {
        Write-Warning 'Graphical confirmation unavailable; installation details were printed above.'
    }
}
