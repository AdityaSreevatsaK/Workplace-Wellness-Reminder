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
$detect = Join-Path $PSScriptRoot '../../deploy/Detect-CurrentUser.ps1'
$version = (Get-Item -LiteralPath $source).VersionInfo.ProductVersion
$PSNativeCommandUseErrorActionPreference = $false
function Assert-Detection([string]$case, [string[]]$arguments, [bool]$expected) {
    # Intune uses Windows PowerShell, so check that host as well as PowerShell 7.
    foreach ($shell in (Join-Path $PSHOME 'pwsh.exe'), 'powershell.exe') {
        $output = @(& $shell -NoProfile -NonInteractive -File $detect @arguments 2>&1)
        $code = $LASTEXITCODE
        $stderr = @($output | Where-Object { $_ -is [Management.Automation.ErrorRecord] })
        $stdout = @($output | Where-Object { $_ -isnot [Management.Automation.ErrorRecord] })
        $correct = if ($expected) { $code -eq 0 -and $stdout.Count -gt 0 }
                   else { $code -eq 1 -and $stdout.Count -eq 0 -and $stderr.Count -gt 0 }
        if (-not $correct) { throw "Detection with $case in ${shell}: exit $code, output: $output" }
        Write-Output "Verified detection with $case in $(Split-Path $shell -Leaf): exit $code, $output"
    }
}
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
    Assert-Detection 'the right version' @('-ExpectedVersion', $version) $true
    Assert-Detection 'a wrong version' @('-ExpectedVersion', '0.0.0.1') $false
    Assert-Detection 'no version' @() $false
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
Assert-Detection 'the app uninstalled' @('-ExpectedVersion', $version) $false
# GitHub's PowerShell wrapper propagates the last child process exit code.
# The expected detector exit code was already asserted; clear it before leaving.
$global:LASTEXITCODE = 0
Write-Output 'Verified safe uninstallation and registry cleanup.'

# A quarantined or deleted EXE must not block removal of the remaining records.
$settings = 'HKCU:\Software\WorkplaceWellnessReminder'
& $install -ExecutablePath $source -Quiet
Remove-Item -LiteralPath $dest -Force -ErrorAction Stop
New-ItemProperty -Path $settings -Name WaterMinutes -Value 45 -PropertyType DWord -Force | Out-Null
Set-ItemProperty -Path $runKey -Name WorkplaceWellnessReminder -Value 'C:\Other\app.exe'
$rejected = $false
try { & $uninstall -KeepPreferences } catch { $rejected = $true }
if (-not $rejected -or -not (Test-Path $marker)) {
    throw 'Uninstall with a missing EXE accepted a foreign startup entry.'
}
Set-ItemProperty -Path $runKey -Name WorkplaceWellnessReminder -Value ('"' + $dest + '"')
$message = & $uninstall -KeepPreferences
if ("$message" -notmatch 'already missing') { throw "Missing EXE was not reported: $message" }
if ((Test-Path $marker) -or (Test-Path (Split-Path $dest)) -or
    (Get-ItemProperty -Path $runKey -Name WorkplaceWellnessReminder -ErrorAction SilentlyContinue)) {
    throw 'Uninstall with a missing EXE left records behind.'
}
if ((Get-ItemProperty -Path $settings -Name WaterMinutes).WaterMinutes -ne 45) {
    throw 'Uninstall with a missing EXE ignored -KeepPreferences.'
}
Remove-ItemProperty -Path $settings -Name WaterMinutes -ErrorAction Stop
Write-Output 'Verified uninstall with a missing EXE, and refusal of a foreign startup entry.'
