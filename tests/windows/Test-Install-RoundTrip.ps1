# Non-interactive lifecycle smoke test, restricted to ephemeral Windows CI.
[CmdletBinding()]
param([Parameter(Mandatory=$true)] [string]$ExecutablePath)
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_OS -ne 'Windows') {
    throw 'Install test requires an isolated Windows GitHub Actions runner.'
}
$install = Join-Path $PSScriptRoot '../../deploy/Install-CurrentUser.ps1'
$uninstall = Join-Path $PSScriptRoot '../../deploy/Uninstall-CurrentUser.ps1'
$dest = Join-Path $env:LOCALAPPDATA 'Programs\WorkplaceWellnessReminder\WorkplaceWellnessReminder.exe'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$marker = 'HKCU:\Software\WorkplaceWellnessReminder\Installation'
$source = (Resolve-Path -LiteralPath $ExecutablePath).Path
if ((Test-Path $dest) -or (Test-Path $marker)) { throw 'Expected clean CI install state' }
try {
    $hash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
    & $install -ExecutablePath $source -ExpectedSha256 $hash -Quiet
    if (-not (Test-Path $dest -PathType Leaf)) { throw 'Install did not copy file' }
    $hash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
    if ((Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash -ne $hash) {
        throw 'Installed file hash mismatch'
    }
    $record = Get-ItemProperty -Path $marker -ErrorAction Stop
    if ($record.InstalledSha256 -ne $hash -or $record.InstallPath -ne $dest) {
        throw 'Missing installation ownership metadata'
    }
    $startup = (Get-ItemProperty -Path $runKey -Name WorkplaceWellnessReminder -ErrorAction Stop).WorkplaceWellnessReminder
    if ($startup -ne ('"' + $dest + '"')) { throw 'Incorrect sign-in startup' }
    $detect = Join-Path $PSScriptRoot '../../deploy/Detect-CurrentUser.ps1'
    $version = (Get-Item -LiteralPath $source).VersionInfo.ProductVersion
    $PSNativeCommandUseErrorActionPreference = $false
    & (Join-Path $PSHOME 'pwsh.exe') -NoProfile -NonInteractive -File $detect -ExpectedVersion $version | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Installed app detection returned not installed.' }
    # Simulate the empty native lock left by a fully stopped application.
    $lockDir = Join-Path $env:LOCALAPPDATA 'WorkplaceWellnessReminder'
    $lockFile = Join-Path $lockDir 'instance.lock'
    if (Test-Path -LiteralPath $lockFile) {
        throw 'Expected a clean instance-lock fixture.'
    }
    New-Item -ItemType Directory -Force -Path $lockDir | Out-Null
    [IO.File]::WriteAllBytes($lockFile, [byte[]]@())
    Write-Output 'Verified installation, SHA-256, ownership record and startup registration.'
} finally {
    if (Test-Path $marker) { & $uninstall }
}
if (Test-Path -LiteralPath $lockFile) {
    throw 'Uninstaller failed to remove an unused empty native instance lock.'
}
if ((Test-Path $dest) -or (Test-Path $marker) -or
    (Get-ItemProperty -Path $runKey -Name WorkplaceWellnessReminder -ErrorAction SilentlyContinue)) {
    throw 'Uninstall left an executable, ownership record or startup entry.'
}
$detect = Join-Path $PSScriptRoot '../../deploy/Detect-CurrentUser.ps1'
$PSNativeCommandUseErrorActionPreference = $false
& (Join-Path $PSHOME 'pwsh.exe') -NoProfile -NonInteractive -File $detect | Out-Null
if ($LASTEXITCODE -ne 1) { throw 'Deployment detection did not clear after uninstall.' }
# GitHub's PowerShell wrapper propagates the last child process exit code.
# The expected detector exit code was already asserted; clear it before leaving.
$global:LASTEXITCODE = 0
Write-Output 'Verified safe uninstallation and registry cleanup.'
