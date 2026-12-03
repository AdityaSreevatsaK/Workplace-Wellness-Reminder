# Run locally on an approved Windows 11 test laptop with the reminder app running.
# Collects only process-level resource metrics, never employee activity or usage.
[CmdletBinding()]
param(
    [ValidateRange(2, 3600)] [int]$DurationSeconds = 300,
    [ValidateRange(1, 60)] [int]$IntervalSeconds = 5,
    [string]$OutputCsv = (Join-Path $PWD 'wellness-resource-samples.csv')
)
$ErrorActionPreference = 'Stop'
$logicalProcessors = [Environment]::ProcessorCount
$previousCpu = $null
$previousTime = $null
$samples = [System.Collections.Generic.List[object]]::new()
$end = (Get-Date).AddSeconds($DurationSeconds)
while ((Get-Date) -lt $end) {
    $proc = Get-Process -Name 'WorkplaceWellnessReminder' -ErrorAction Stop | Select-Object -First 1
    $now = Get-Date
    $cpuPercent = $null
    if ($null -ne $previousCpu -and $null -ne $proc.CPU) {
        $elapsed = ($now - $previousTime).TotalSeconds
        if ($elapsed -gt 0) {
            $cpuPercent = [math]::Round(100 * ($proc.CPU - $previousCpu) / ($elapsed * $logicalProcessors), 4)
        }
    }
    $samples.Add([pscustomobject]@{
        Timestamp          = $now.ToString('o')
        ProcessId          = $proc.Id
        WorkingSetMiB      = [math]::Round($proc.WorkingSet64 / 1MB, 3)
        PrivateBytesMiB    = [math]::Round($proc.PrivateMemorySize64 / 1MB, 3)
        CpuPercentAllCores = $cpuPercent
        Threads            = $proc.Threads.Count
        Handles            = $proc.HandleCount
    })
    $previousCpu = $proc.CPU
    $previousTime = $now
    Start-Sleep -Seconds $IntervalSeconds
}
$samples | Export-Csv -Path $OutputCsv -NoTypeInformation -Encoding UTF8
Write-Output "Saved $($samples.Count) local process-performance samples to $OutputCsv"
