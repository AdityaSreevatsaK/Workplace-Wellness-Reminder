# Reference detection script for an explicitly approved current-user deployment.
# Intune script detection must run under the intended USER context and use 64-bit PowerShell.
# Exit code 0 with stdout means detected; 1 means missing/mismatched, with the
# reason on stderr only. Intune passes no arguments, so the packaged copy carries
# its version as the default below; an unstamped copy never reports "detected".
[CmdletBinding()]
param([string]$ExpectedVersion = '')
$ErrorActionPreference = 'Stop'
try {
    if ([string]::IsNullOrWhiteSpace($ExpectedVersion)) {
        throw 'No expected version: use the packaged copy or pass -ExpectedVersion'
    }
    $dest = [IO.Path]::GetFullPath((Join-Path $env:LOCALAPPDATA 'Programs\WorkplaceWellnessReminder\WorkplaceWellnessReminder.exe'))
    $marker = 'HKCU:\Software\WorkplaceWellnessReminder\Installation'
    $runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    if (-not (Test-Path -LiteralPath $dest -PathType Leaf)) { throw 'Executable absent' }
    $record = Get-ItemProperty -Path $marker -ErrorAction Stop
    $startup = (Get-ItemProperty -Path $runKey -Name WorkplaceWellnessReminder -ErrorAction Stop).WorkplaceWellnessReminder
    if (-not [string]::Equals($record.InstallPath, $dest, [StringComparison]::OrdinalIgnoreCase) -or
        $startup -ne ('"' + $dest + '"')) { throw 'Startup or installation ownership mismatch' }
    if ((Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash -ne $record.InstalledSha256) {
        throw 'Executable has changed since installation'
    }
    $metadata = (Get-Item -LiteralPath $dest).VersionInfo
    if ($metadata.ProductName -ne 'Workplace Wellness Reminder' -or
        $metadata.ProductVersion -ne $record.Version) { throw 'Product metadata mismatch' }
    if ($metadata.ProductVersion -ne $ExpectedVersion) {
        throw 'Detected version differs from expected deployment version'
    }
    Write-Output ('Detected Workplace Wellness Reminder ' + $metadata.ProductVersion)
    exit 0
} catch {
    # Not Write-Warning: powershell.exe sends every stream except errors to stdout.
    [Console]::Error.WriteLine('Not detected: ' + $_.Exception.Message)
    exit 1
}
