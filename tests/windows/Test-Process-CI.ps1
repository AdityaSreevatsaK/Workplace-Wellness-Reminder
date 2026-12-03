# CI-only, bounded observation of the actual Win32 process.
# Github hosted Windows runners may not expose an interactive notification area.
# A skipped probe is NOT a passed GUI or resource test.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$ExecutablePath,
    [ValidateRange(5,120)]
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
$preexisting = @(Get-Process -Name 'WorkplaceWellnessReminder' -ErrorAction SilentlyContinue)
if ($preexisting.Count -gt 0) {
    throw 'Refusing to probe while another Workplace Wellness Reminder process exists.'
}
$proc = $null
try {
    $start = Get-Date
    $proc = Start-Process -FilePath $path -PassThru
    Start-Sleep -Seconds 2
    $proc.Refresh()
    Summarise '### Windows native process probe (CI runner only)'
    if ($proc.HasExited) {
        Summarise "- **NOT VERIFIED:** app exited with code $($proc.ExitCode) before measurement. A hosted runner may lack an interactive desktop or notification tray."
        return
    }
    $readings = [System.Collections.Generic.List[object]]::new()
    $end = (Get-Date).AddSeconds($DurationSeconds)
    $previous = $null
    $prevAt = $null
    while ((Get-Date) -lt $end) {
        $proc.Refresh()
        if ($proc.HasExited) {
            Summarise '- **NOT VERIFIED:** process exited during the observation window.'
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
