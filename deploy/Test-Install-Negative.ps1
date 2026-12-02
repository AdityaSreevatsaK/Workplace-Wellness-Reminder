# Verify malformed installation requests do not create startup registrations.
# This script runs only on an ephemeral Windows GitHub Actions runner.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_OS -ne 'Windows') {
    throw 'Negative-path installation test requires isolated Windows CI.'
}
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$target = Join-Path $env:LOCALAPPDATA 'Programs\WorkplaceWellnessReminder\WorkplaceWellnessReminder.exe'
$install = Join-Path $PSScriptRoot 'Install-CurrentUser.ps1'
if (Test-Path -LiteralPath $target) { throw 'Test requires a clean installation state' }
$missingFile = Join-Path $env:RUNNER_TEMP 'this-file-does-not-exist.exe'
if (Test-Path -LiteralPath $missingFile) { throw 'Negative fixture unexpectedly exists' }
$failed = $false
try {
    & $install -ExecutablePath $missingFile -Quiet
} catch {
    $failed = $true
}
if (-not $failed) { throw 'Invalid source path was not rejected' }
if ((Get-ItemProperty -Path $runKey -Name WorkplaceWellnessReminder -ErrorAction SilentlyContinue) -ne $null) {
    throw 'Invalid install left startup registration'
}
if (Test-Path -LiteralPath $target) { throw 'Invalid install created a destination executable' }
Write-Output 'Missing executable rejected without installation side effects.'
