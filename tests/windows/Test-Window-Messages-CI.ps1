# Isolated Windows CI only: legacy mutex squatting and spoofed window messages.
[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$ExecutablePath)
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_OS -ne 'Windows') {
    throw 'Window-message regression tests require isolated Windows GitHub Actions.'
}
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class WellnessWindowTest {
    [DllImport("user32.dll", CharSet=CharSet.Unicode)]
    public static extern IntPtr FindWindow(string className, string title);
    [DllImport("user32.dll", SetLastError=true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool PostMessage(IntPtr hwnd, uint message, UIntPtr wparam, IntPtr lparam);
    [DllImport("user32.dll")]
    public static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint processId);
}
'@
$exe = (Resolve-Path -LiteralPath $ExecutablePath).Path
$legacy = [Threading.Mutex]::new($false, 'Local\WorkplaceWellnessReminder.SingleInstance')
$process = $null
try {
    # Normal mode: --dev-test never saves preferences, so it would hide a regression.
    $process = Start-Process -FilePath $exe -PassThru
    $window = [IntPtr]::Zero
    for ($attempt = 0; $attempt -lt 24; ++$attempt) {
        Start-Sleep -Milliseconds 500
        $process.Refresh()
        if ($process.HasExited) { throw 'Application exited while the legacy mutex was occupied.' }
        $window = [WellnessWindowTest]::FindWindow(
            'WorkplaceWellnessReminder.HiddenWindow', 'Workplace Wellness Reminder')
        if ($window -ne [IntPtr]::Zero) {
            [uint32]$ownerPid = 0
            [void][WellnessWindowTest]::GetWindowThreadProcessId($window, [ref]$ownerPid)
            if ($ownerPid -eq $process.Id) { break }
        }
        $window = [IntPtr]::Zero
    }
    if ($window -eq [IntPtr]::Zero) {
        throw 'Application did not open its hidden window while old mutex was occupied.'
    }
    $settingsKey = 'HKCU:\Software\WorkplaceWellnessReminder'
    $before = (Get-ItemProperty -Path $settingsKey -Name WaterEnabled -ErrorAction SilentlyContinue).WaterEnabled
    # Historically WM_COMMAND 100 toggled preferences, and 399 exited the app.
    foreach ($id in @(100, 399)) {
        if (-not [WellnessWindowTest]::PostMessage(
                $window, [uint32]0x0111, [UIntPtr]$id, [IntPtr]::Zero)) {
            throw "Unable to post negative-test command $id"
        }
    }
    Start-Sleep -Seconds 2
    $process.Refresh()
    if ($process.HasExited) { throw 'A spoofed WM_COMMAND terminated the application.' }
    $after = (Get-ItemProperty -Path $settingsKey -Name WaterEnabled -ErrorAction SilentlyContinue).WaterEnabled
    if ($before -ne $after) { throw 'A spoofed WM_COMMAND changed stored reminder preferences.' }
    Write-Output 'Verified old mutex squatting does not block start and spoofed WM_COMMAND cannot change settings or exit.'
} finally {
    if ($process) {
        $process.Refresh()
        if (-not $process.HasExited) {
            Stop-Process -Id $process.Id -Force -ErrorAction Stop
            $process.WaitForExit(10000) | Out-Null
        }
        $process.Dispose()
    }
    $legacy.Dispose()
}
