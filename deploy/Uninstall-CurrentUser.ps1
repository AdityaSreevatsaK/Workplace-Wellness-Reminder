# Pilot-only per-user uninstall helper. Run in the intended user's context.
[CmdletBinding()]
param([switch]$KeepPreferences)
$ErrorActionPreference = 'Stop'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
Remove-ItemProperty -Path $runKey -Name 'WorkplaceWellnessReminder' -ErrorAction SilentlyContinue
$processes = @(Get-Process -Name 'WorkplaceWellnessReminder' -ErrorAction SilentlyContinue)
foreach ($proc in $processes) {
    Stop-Process -Id $proc.Id -Force -ErrorAction Stop
    $proc.WaitForExit(10000) | Out-Null
}
$installDir = Join-Path $env:LOCALAPPDATA 'Programs\WorkplaceWellnessReminder'
if (Test-Path -LiteralPath $installDir) {
    Remove-Item -LiteralPath $installDir -Recurse -Force -ErrorAction Stop
}
if (-not $KeepPreferences -and (Test-Path 'HKCU:\Software\WorkplaceWellnessReminder')) {
    Remove-Item -Path 'HKCU:\Software\WorkplaceWellnessReminder' -Recurse -Force -ErrorAction Stop
}
Write-Output 'Uninstalled for the current user.'
