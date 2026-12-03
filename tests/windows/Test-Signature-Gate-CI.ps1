# A positive signer trust policy must reject the unsigned engineering prototype.
[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$PackageDirectory)
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_OS -ne 'Windows') {
    throw 'Signature rejection test requires isolated Windows CI.'
}
$verification = Join-Path $PSScriptRoot '../../deploy/Verify-TrustedPackage.ps1'
$rejected = $false
try {
    & $verification -PackageDirectory $PackageDirectory -ExpectedSignerThumbprint ('A' * 40)
} catch {
    $rejected = $true
}
if (-not $rejected) {
    throw 'Unsigned prototype was incorrectly accepted by the IT trust gate.'
}
Write-Output 'Verified unsigned engineering package is rejected by the publisher-authenticity gate.'
