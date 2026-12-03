# Malformed request and unowned-file cases; isolated Windows CI only.
[CmdletBinding()]
param([Parameter(Mandatory=$true)] [string]$ExecutablePath)
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_OS -ne 'Windows') {
    throw 'Negative tests require isolated Windows GitHub Actions.'
}
$install = Join-Path $PSScriptRoot '../../deploy/Install-CurrentUser.ps1'
$uninstall = Join-Path $PSScriptRoot '../../deploy/Uninstall-CurrentUser.ps1'
$folder = Join-Path $env:LOCALAPPDATA 'Programs\WorkplaceWellnessReminder'
$dest = Join-Path $folder 'WorkplaceWellnessReminder.exe'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$marker = 'HKCU:\Software\WorkplaceWellnessReminder\Installation'
if ((Test-Path $dest) -or (Test-Path $marker)) { throw 'Expected clean CI test account' }
function Verify-NoRegistration {
    if ((Get-ItemProperty -Path $runKey -Name WorkplaceWellnessReminder -ErrorAction SilentlyContinue) -or (Test-Path $marker)) {
        throw 'Rejected install left registry records.'
    }
}
function Expect-Rejected([scriptblock]$request) {
    $failed = $false
    try { & $request } catch { $failed = $true }
    if (-not $failed) { throw 'Invalid request unexpectedly succeeded.' }
}
$missing = Join-Path $env:RUNNER_TEMP 'nonexistent-wellness.exe'
if (Test-Path $missing) { throw 'Missing fixture path exists' }
Expect-Rejected { & $install -ExecutablePath $missing -Quiet }
Verify-NoRegistration
# A caller with an independently verified hash must reject mismatched content.
Expect-Rejected { & $install -ExecutablePath $ExecutablePath -ExpectedSha256 ('0' * 64) -Quiet }
Verify-NoRegistration
Expect-Rejected { & $install -ExecutablePath $ExecutablePath -ExpectedSignerThumbprint ('A' * 40) -Quiet }
Verify-NoRegistration
$sourceJunctionTarget = Join-Path $env:RUNNER_TEMP ('wellness-target-' + [guid]::NewGuid().ToString('N'))
$sourceJunction = Join-Path $env:RUNNER_TEMP ('wellness-link-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $sourceJunctionTarget -ErrorAction Stop | Out-Null
try {
    Copy-Item -LiteralPath $ExecutablePath -Destination (Join-Path $sourceJunctionTarget 'WorkplaceWellnessReminder.exe')
    New-Item -ItemType Junction -Path $sourceJunction -Target $sourceJunctionTarget -ErrorAction Stop | Out-Null
    Expect-Rejected { & $install -ExecutablePath (Join-Path $sourceJunction 'WorkplaceWellnessReminder.exe') -Quiet }
    Verify-NoRegistration
    if (Test-Path $dest) { throw 'Source junction caused an installation.' }
} finally {
    if (Test-Path -LiteralPath $sourceJunction) {
        Remove-Item -LiteralPath $sourceJunction -Force -ErrorAction Stop
    }
    Remove-Item -LiteralPath $sourceJunctionTarget -Recurse -Force -ErrorAction Stop
}
$fake = Join-Path $env:RUNNER_TEMP 'not-wellness.exe'
try {
    Copy-Item -LiteralPath (Join-Path $env:WINDIR 'System32\ping.exe') -Destination $fake -Force
    Expect-Rejected { & $install -ExecutablePath $fake -Quiet }
    Verify-NoRegistration
    if (Test-Path $dest) { throw 'Invalid installer source created executable.' }
} finally {
    Remove-Item -LiteralPath $fake -Force -ErrorAction SilentlyContinue
}
# Pre-existing unmanaged binary must not be overwritten or deleted.
New-Item -Path $folder -ItemType Directory -Force | Out-Null
try {
    [IO.File]::WriteAllText($dest, 'UNOWNED TEST FILE')
    Expect-Rejected { & $install -ExecutablePath $ExecutablePath -Quiet }
    Expect-Rejected { & $uninstall }
    if ([IO.File]::ReadAllText($dest) -ne 'UNOWNED TEST FILE') {
        throw 'An unowned executable was modified or removed.'
    }
    Verify-NoRegistration
} finally {
    Remove-Item -LiteralPath $dest -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $folder -ErrorAction SilentlyContinue
}
Write-Output 'Verified missing/invalid source and unowned-file safety.'
