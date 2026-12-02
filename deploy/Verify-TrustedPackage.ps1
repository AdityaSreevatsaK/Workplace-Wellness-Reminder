# Explicit IT release gate: accepts only an independently identified valid signer.
# The current GitHub artefacts are unsigned and MUST fail this check.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [string]$PackageDirectory,
    [Parameter(Mandatory=$true)]
    [ValidatePattern('^[0-9A-Fa-f]{40}$')]
    [string]$ExpectedSignerThumbprint
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $PackageDirectory).Path
if (-not (Test-Path -LiteralPath $root -PathType Container)) {
    throw 'Expected an existing package directory.'
}
$required = @(
    'WorkplaceWellnessReminder.exe',
    'Install-CurrentUser.ps1',
    'Uninstall-CurrentUser.ps1',
    'Detect-CurrentUser.ps1'
)
foreach ($name in $required) {
    $path = Join-Path $root $name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Required package file is absent: $name"
    }
    $file = Get-Item -LiteralPath $path -Force
    if (($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
        throw "Refusing a linked file: $name"
    }
    $signature = Get-AuthenticodeSignature -LiteralPath $path
    if ($signature.Status -ne 'Valid' -or
        -not $signature.SignerCertificate -or
        $signature.SignerCertificate.Thumbprint -ne $ExpectedSignerThumbprint) {
        throw "Unsigned, modified or wrong-publisher package file: $name"
    }
}
Write-Output 'All required package binaries/scripts have a valid signature from the specified IT-approved signer.'
