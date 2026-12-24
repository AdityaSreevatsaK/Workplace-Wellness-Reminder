# CI-only, bounded observation of the actual Win32 process.
# Any exit during the probe is a failure. If the runner has no usable notification
# area, the app does not exit: it waits in an error dialog that nobody dismisses.
# Only that dialog is tolerated, and it is reported as NOT VERIFIED, not as a pass.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$ExecutablePath,
    [ValidateRange(5,180)]
    [int]$DurationSeconds = 25
)
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_OS -ne 'Windows') {
    throw 'The isolated process probe may only run on a GitHub-hosted Windows runner.'
}
$path = (Resolve-Path -LiteralPath $ExecutablePath).Path
$summaryFile = $env:GITHUB_STEP_SUMMARY
function Summarise([string]$line) {
    Write-Output $line
    if ($summaryFile) { Add-Content -LiteralPath $summaryFile -Value $line }
}
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
public static class WellnessDialogProbe {
    [DllImport("user32.dll")]
    private static extern IntPtr GetDlgItem(IntPtr dialog, int id);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)]
    private static extern IntPtr SendMessageTimeout(IntPtr hwnd, uint message, UIntPtr wparam,
        StringBuilder lparam, uint flags, uint timeoutMs, out UIntPtr result);
    public static string ReadMessage(IntPtr dialog) {
        const int MessageTextId = 0xFFFF;
        const uint WM_GETTEXT = 0x000D;
        const uint SMTO_ABORTIFHUNG = 0x0002;
        StringBuilder text = new StringBuilder(1024);
        UIntPtr length;
        SendMessageTimeout(GetDlgItem(dialog, MessageTextId), WM_GETTEXT,
            new UIntPtr((uint)text.Capacity), text, SMTO_ABORTIFHUNG, 5000, out length);
        return text.ToString();
    }
}
'@
# True while the app runs normally, false for the known runner limitation.
function Test-AppRunning([System.Diagnostics.Process]$app) {
    $app.Refresh()
    if ($app.HasExited) {
        throw "The app exited unexpectedly with code $($app.ExitCode) during the probe."
    }
    # The app's own window is never visible, so a main window is an error dialog.
    if ($app.MainWindowHandle -eq [IntPtr]::Zero) { return $true }
    $message = [WellnessDialogProbe]::ReadMessage($app.MainWindowHandle)
    if ($message.StartsWith('Unable to initialise the notification area')) { return $false }
    throw "The app showed an unexpected dialog: '$message'"
}
$unavailable = '- **NOT VERIFIED:** this runner has no usable notification area or lock detection, so the app stopped at its start-up error dialog. Nothing was measured.'
$preexisting = @(Get-Process -Name 'WorkplaceWellnessReminder' -ErrorAction SilentlyContinue)
if ($preexisting.Count -gt 0) {
    throw 'Refusing to probe while another Workplace Wellness Reminder process exists.'
}
$proc = $null
try {
    $start = Get-Date
    $proc = Start-Process -FilePath $path -PassThru
    # Opening the handle now keeps ExitCode readable after an early exit.
    $null = $proc.Handle
    Start-Sleep -Seconds 2
    Summarise '### Windows native process probe (CI runner only)'
    $readings = [System.Collections.Generic.List[object]]::new()
    $end = (Get-Date).AddSeconds($DurationSeconds)
    $previous = $null
    $prevAt = $null
    while ((Get-Date) -lt $end) {
        if (-not (Test-AppRunning $proc)) {
            Summarise $unavailable
            Write-Output '::warning title=Process probe not verified::The runner has no usable notification area, so the app was not measured.'
            return
        }
        $now = Get-Date
        $cpu = $proc.TotalProcessorTime.TotalSeconds
        $cpuPercentage = $null
        if ($null -ne $previous) {
            $elapsed = ($now - $prevAt).TotalSeconds
            if ($elapsed -gt 0) {
                $cpuPercentage = 100 * ($cpu - $previous) / ($elapsed * [Environment]::ProcessorCount)
            }
        }
        $readings.Add([pscustomobject]@{
            WorkingSetMiB = [math]::Round($proc.WorkingSet64 / 1MB, 3)
            PrivateBytesMiB = [math]::Round($proc.PrivateMemorySize64 / 1MB, 3)
            CpuPercent = $cpuPercentage
            Handles = $proc.HandleCount
            Threads = $proc.Threads.Count
        })
        $previous = $cpu
        $prevAt = $now
        Start-Sleep -Seconds 2
    }
    # Catch an exit or dialog that appeared after the last sample.
    if (-not (Test-AppRunning $proc)) { throw 'The app stopped at its start-up error dialog after sampling began.' }
    if ($readings.Count -lt 3) { throw 'Insufficient process samples' }
    $maxRam = ($readings | Measure-Object -Property PrivateBytesMiB -Maximum).Maximum
    $meanRam = ($readings | Measure-Object -Property PrivateBytesMiB -Average).Average
    $maxWS = ($readings | Measure-Object -Property WorkingSetMiB -Maximum).Maximum
    $observedCPU = @($readings | Where-Object { $null -ne $_.CpuPercent })
    $maxCPU = ($observedCPU | Measure-Object -Property CpuPercent -Maximum).Maximum
    $uptime = [math]::Round(((Get-Date) - $start).TotalSeconds, 1)
    Summarise "- **Observed on CI only:** $($readings.Count) samples over $uptime seconds."
    Summarise "- Private bytes: average $([math]::Round($meanRam, 3)) MiB, maximum $maxRam MiB."
    Summarise "- Working set: maximum $maxWS MiB. CPU: maximum sampled $([math]::Round($maxCPU,4))% across logical processors."
    $first = $readings[0]
    $last = $readings[$readings.Count - 1]
    Summarise "- Handles: $($first.Handles) to $($last.Handles); threads: $($first.Threads) to $($last.Threads)."
    Summarise "- Change in private bytes: $([math]::Round($last.PrivateBytesMiB - $first.PrivateBytesMiB, 3)) MiB."
    Summarise '- Not a laptop, battery, notification, sign-in or endurance benchmark.'
} finally {
    if ($proc) {
        $proc.Refresh()
        if (-not $proc.HasExited) {
            Stop-Process -Id $proc.Id -Force -ErrorAction Stop
            $proc.WaitForExit(10000) | Out-Null
        }
        $proc.Dispose()
    }
}
