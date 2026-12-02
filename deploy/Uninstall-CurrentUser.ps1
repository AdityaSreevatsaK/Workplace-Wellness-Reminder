# Only removes an installer-owned, hash-verified per-user executable.
# Never terminate arbitrary processes with a matching filename.
[CmdletBinding()]
param([switch]$KeepPreferences)
$ErrorActionPreference = 'Stop'
$dir = Join-Path $env:LOCALAPPDATA 'Programs\WorkplaceWellnessReminder'
$dest = [IO.Path]::GetFullPath((Join-Path $dir 'WorkplaceWellnessReminder.exe'))
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$runName = 'WorkplaceWellnessReminder'
$settings = 'HKCU:\Software\WorkplaceWellnessReminder'
$marker = Join-Path $settings 'Installation'
function Read-Value([string]$key, [string]$name) {
    $item = Get-ItemProperty -LiteralPath $key -Name $name -ErrorAction SilentlyContinue
    if ($null -eq $item) { return $null }
    return $item.$name
}
$ownedPath = Read-Value $marker 'InstallPath'
$ownedHash = Read-Value $marker 'InstalledSha256'
$run = Read-Value $runKey $runName
if (-not $ownedPath -or -not $ownedHash -or
    -not [string]::Equals($ownedPath, $dest, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'No matching installation ownership marker. No files were removed.'
}
if ($run -and $run -ne ('"' + $dest + '"')) {
    throw 'Startup entry points elsewhere. Refusing unsafe removal.'
}
if (-not (Test-Path -LiteralPath $dest -PathType Leaf)) {
    throw 'Installed executable is missing. Manual reconciliation needed.'
}
if ((Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash -ne $ownedHash) {
    throw 'Installed executable was modified. Refusing to delete it.'
}
foreach ($process in @(Get-CimInstance Win32_Process -Filter "Name = 'WorkplaceWellnessReminder.exe'" -ErrorAction Stop)) {
    if ($process.ExecutablePath -and
        [string]::Equals([IO.Path]::GetFullPath($process.ExecutablePath), $dest,
                         [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Exit the installed app from its system tray first. No processes were terminated.'
    }
}
Remove-Item -LiteralPath $dest -Force -ErrorAction Stop
if ($run) { Remove-ItemProperty -LiteralPath $runKey -Name $runName -ErrorAction Stop }
Remove-Item -LiteralPath $marker -Recurse -Force -ErrorAction Stop
if (-not $KeepPreferences -and (Test-Path -LiteralPath $settings)) {
    Remove-Item -LiteralPath $settings -Recurse -Force -ErrorAction Stop
}
# This fails safely if the directory contains files not owned by the installer.
Remove-Item -LiteralPath $dir -ErrorAction SilentlyContinue
Write-Output 'The verified per-user application was removed; no processes were terminated.'
