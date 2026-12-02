# Smoke-test per-user installation on an ephemeral GitHub Actions runner only.
# Verifies copy integrity, startup registration, and cleanup. No app launch.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [string]$ExecutablePath
)
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_OS -ne 'Windows') {
    throw 'Installation round-trip is restricted to an ephemeral Windows GitHub Actions runner.'
}
$installer = Join-Path $PSScriptRoot 'Install-CurrentUser.ps1'
$uninstaller = Join-Path $PSScriptRoot 'Uninstall-CurrentUser.ps1'
$target = Join-Path $env:LOCALAPPDATA 'Programs\WorkplaceWellnessReminder\WorkplaceWellnessReminder.exe'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$registration = 'WorkplaceWellnessReminder'
$source = (Resolve-Path -LiteralPath $ExecutablePath -ErrorAction Stop).Path
if ((Test-Path -LiteralPath $target) -or
    ((Get-ItemProperty -Path $runKey -Name $registration -ErrorAction SilentlyContinue) -ne $null)) {
    throw 'Refusing to overwrite an existing installation during CI smoke testing.'
}
try {
    & $installer -ExecutablePath $source -Quiet
    if (-not (Test-Path -LiteralPath $target -PathType Leaf)) {
        throw 'The installer failed to copy the executable.'
    }
    $sourceHash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
    $installedHash = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
    if ($sourceHash -ne $installedHash) {
        throw 'Installed executable hash differs from source.'
    }
    $startup = (Get-ItemProperty -Path $runKey -Name $registration -ErrorAction Stop).$registration
    if ($startup -ne ('"' + $target + '"')) {
        throw 'Sign-in startup entry is missing or incorrect.'
    }
    Write-Output 'Install, file hash and startup registration checks passed.'
}
finally {
    & $uninstaller
}
if ((Test-Path -LiteralPath $target) -or
    ((Get-ItemProperty -Path $runKey -Name $registration -ErrorAction SilentlyContinue) -ne $null)) {
    throw 'Uninstall left executable or startup registration behind.'
}
Write-Output 'Uninstall cleanup passed.'
