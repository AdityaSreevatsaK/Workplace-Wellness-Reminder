# A positive signer trust policy must reject the unsigned engineering prototype.
[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$PackageDirectory)
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_OS -ne 'Windows') {
    throw 'Signature rejection test requires isolated Windows CI.'
}
$verification = Join-Path $PSScriptRoot '../../deploy/Verify-TrustedPackage.ps1'
if (-not (Test-Path -LiteralPath $verification -PathType Leaf)) {
    throw "Verification script not found: $verification"
}
if (-not (Test-Path -LiteralPath $PackageDirectory -PathType Container)) {
    throw "Package directory not found: $PackageDirectory"
}
$rejection = $null
try {
    & $verification -PackageDirectory $PackageDirectory -ExpectedSignerThumbprint ('A' * 40)
} catch {
    $rejection = $_.Exception.Message
}
if ($null -eq $rejection) {
    throw 'Unsigned prototype was incorrectly accepted by the IT trust gate.'
}
# Any other error, such as an absent package file, means the signature was never judged.
if ($rejection -notlike 'Unsigned, modified or wrong-publisher package file: *') {
    throw "The trust gate failed for an unexpected reason: $rejection"
}
Write-Output "Trust gate rejection: $rejection"
Write-Output 'Verified unsigned engineering package is rejected by the publisher-authenticity gate.'
