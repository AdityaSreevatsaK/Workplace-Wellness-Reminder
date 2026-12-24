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
function Assert-NoReparseAncestors([string]$path) {
    # This is best-effort defence, NOT protection from same-user TOCTOU.
    $current = [IO.Path]::GetFullPath($path)
    while ($current) {
        if (Test-Path -LiteralPath $current) {
            $item = Get-Item -LiteralPath $current -Force -ErrorAction Stop
            if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw "Refusing reparse point in path: $current"
            }
        }
        $parent = [IO.Path]::GetDirectoryName($current)
        if (-not $parent -or $parent -eq $current) { break }
        $current = $parent
    }
}
Assert-NoReparseAncestors $dir
Assert-NoReparseAncestors $dest
function Read-Value([string]$key, [string]$name) {
    $item = Get-ItemProperty -LiteralPath $key -Name $name -ErrorAction SilentlyContinue
    if ($null -eq $item) { return $null }
    return $item.$name
}
$ownedPath = Read-Value $marker 'InstallPath'
$ownedHash = Read-Value $marker 'InstalledSha256'
$run = Read-Value $runKey $runName
# The installation marker is managed by this utility, but unknown additions
# could belong to a future version. Never erase them through recursive removal.
$markerItem = Get-Item -LiteralPath $marker -ErrorAction SilentlyContinue
if ($null -ne $markerItem) {
    $known = @('InstallPath', 'InstalledSha256', 'Version')
    $unknownValues = @($markerItem.GetValueNames() | Where-Object { $_ -notin $known })
    $unknownSubKeys = @($markerItem.GetSubKeyNames())
    if ($unknownValues.Count -gt 0 -or $unknownSubKeys.Count -gt 0) {
        throw 'Installation record contains unrecognised data; manual review required.'
    }
}
if (-not $ownedPath -or -not $ownedHash -or
    -not [string]::Equals($ownedPath, $dest, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'No matching installation ownership marker. No files were removed.'
}
if ($run -and $run -ne ('"' + $dest + '"')) {
    throw 'Startup entry points elsewhere. Refusing unsafe removal.'
}
# Quarantine, manual deletion or an interrupted uninstall can remove the EXE first.
# The checks above still prove ownership, so finish removing what is left.
$exeMissing = -not (Test-Path -LiteralPath $dest)
if (-not $exeMissing -and -not (Test-Path -LiteralPath $dest -PathType Leaf)) {
    throw 'Installed executable path is not a file. Manual reconciliation needed.'
}
if (-not $exeMissing -and (Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash -ne $ownedHash) {
    throw 'Installed executable was modified. Refusing to delete it.'
}
foreach ($process in @(Get-CimInstance Win32_Process -Filter "Name = 'WorkplaceWellnessReminder.exe'" -ErrorAction Stop)) {
    if ($process.ExecutablePath -and
        [string]::Equals([IO.Path]::GetFullPath($process.ExecutablePath), $dest,
                         [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Exit the installed app from its system tray first. No processes were terminated.'
    }
}
Assert-NoReparseAncestors $dest
if (-not $exeMissing) { Remove-Item -LiteralPath $dest -Force -ErrorAction Stop }
if ($run) { Remove-ItemProperty -LiteralPath $runKey -Name $runName -ErrorAction Stop }
Remove-Item -LiteralPath $marker -Force -ErrorAction Stop
if (-not $KeepPreferences -and (Test-Path -LiteralPath $settings)) {
    # Delete only the preferences created by this version. Leave unknown
    # settings/values/subkeys intact, rather than removing the whole subtree.
    foreach ($name in @('WaterMinutes', 'MovementMinutes',
                        'WaterEnabled', 'MovementEnabled', 'SoundEnabled')) {
        Remove-ItemProperty -LiteralPath $settings -Name $name -ErrorAction SilentlyContinue
    }
}
# The native instance lock lives outside the installer-owned EXE directory.
# Remove only its known empty regular lock file, and never recursively delete
# other files which may belong to this user or a future application version.
$lockDir = Join-Path $env:LOCALAPPDATA 'WorkplaceWellnessReminder'
$lockFile = Join-Path $lockDir 'instance.lock'
Assert-NoReparseAncestors $lockFile
if (Test-Path -LiteralPath $lockFile -PathType Leaf) {
    $file = Get-Item -LiteralPath $lockFile -Force -ErrorAction Stop
    if ($file.Length -eq 0 -and
        ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0) {
        # A separate portable instance may still hold this lock. Preserve the
        # file and finish removal of the verified installed copy instead of
        # failing after the executable and startup entry were already removed.
        try {
            Remove-Item -LiteralPath $lockFile -Force -ErrorAction Stop
        } catch {
            Write-Warning 'Instance lock is in use or unavailable; retained for the running or future user session.'
        }
    } else {
        Write-Warning 'Unexpected instance-lock content was retained for manual review.'
    }
}
# Avoid PowerShell provider errors from removing a non-empty directory.
# Never use -Recurse: unknown user-owned files and active locks must survive.
function Remove-EmptyDirectory([string]$path) {
    if (-not (Test-Path -LiteralPath $path -PathType Container)) { return }
    $children = @(Get-ChildItem -LiteralPath $path -Force -ErrorAction Stop)
    if ($children.Count -gt 0) { return }
    try {
        Remove-Item -LiteralPath $path -ErrorAction Stop
    } catch {
        Write-Warning "Empty directory could not be removed; retained: $path"
    }
}
Remove-EmptyDirectory $lockDir
Remove-EmptyDirectory $dir
if ($exeMissing) {
    Write-Output 'The installed executable was already missing; its remaining per-user records were removed. No processes were terminated.'
} else {
    Write-Output 'The verified per-user application was removed; no processes were terminated.'
}
