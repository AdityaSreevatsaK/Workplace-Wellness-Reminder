# Per-user reference installer; only for specifically approved pilot testing.
# Same-folder staged upgrade and fail-safe rollback. Never kills running processes.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$ExecutablePath,
    [ValidatePattern('^[0-9a-fA-F]{64}$')]
    [string]$ExpectedSha256 = '',
    [ValidatePattern('^[0-9A-Fa-f]{40}$')]
    [string]$ExpectedSignerThumbprint = '',
    [switch]$Quiet
)
$ErrorActionPreference = 'Stop'
$dir = Join-Path $env:LOCALAPPDATA 'Programs\WorkplaceWellnessReminder'
$dest = Join-Path $dir 'WorkplaceWellnessReminder.exe'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$runName = 'WorkplaceWellnessReminder'
$installKey = 'HKCU:\Software\WorkplaceWellnessReminder\Installation'
$source = (Resolve-Path -LiteralPath $ExecutablePath).Path
$target = [IO.Path]::GetFullPath($dest)
$runValue = '"' + $target + '"'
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
# Examine original source spelling before Resolve-Path can dereference a link.
Assert-NoReparseAncestors $ExecutablePath
Assert-NoReparseAncestors $source
Assert-NoReparseAncestors $dir
Assert-NoReparseAncestors $dest
function Get-VerifiedExecutable([string]$path, [string]$label) {
    if ($ExpectedSignerThumbprint) {
        $signature = Get-AuthenticodeSignature -LiteralPath $path
        if ($signature.Status -ne 'Valid' -or -not $signature.SignerCertificate -or
            $signature.SignerCertificate.Thumbprint -ne $ExpectedSignerThumbprint) {
            throw "$label executable does not match the approved valid publisher signature."
        }
    }
    $fileHash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
    if ($ExpectedSha256 -and $fileHash -ne $ExpectedSha256) {
        throw "$label SHA-256 does not match the independently supplied expected hash."
    }
    $info = (Get-Item -LiteralPath $path -Force).VersionInfo
    if ($info.ProductName -ne 'Workplace Wellness Reminder' -or $info.OriginalFilename -ne 'WorkplaceWellnessReminder.exe') {
        throw "$label executable has an unexpected product identity."
    }
    return [pscustomobject]@{ Hash = $fileHash; Version = $info.ProductVersion }
}
# Fail fast before touching the profile. The staged copy is verified again below.
$preflight = Get-VerifiedExecutable $source 'Source'
function Read-Value([string]$key, [string]$name) {
    $item = Get-ItemProperty -LiteralPath $key -Name $name -ErrorAction SilentlyContinue
    if ($null -eq $item) { return $null }
    return $item.$name
}
function Ensure-RegistryKey([string]$key) {
    # New-Item -Force REPLACES an existing registry key and CLEARS its values.
    # Never invoke it on an existing key, especially the shared HKCU Run key.
    if (-not (Test-Path -LiteralPath $key)) {
        New-Item -Path $key -Force -ErrorAction Stop | Out-Null
    }
}
function Restore-Value([string]$key, [string]$name, $value) {
    if ($null -eq $value) {
        Remove-ItemProperty -LiteralPath $key -Name $name -ErrorAction SilentlyContinue
    } else {
        Ensure-RegistryKey $key
        New-ItemProperty -Path $key -Name $name -Value ([string]$value) -PropertyType String -Force -ErrorAction Stop | Out-Null
    }
}
function Assert-NotRunning([string]$path) {
    foreach ($process in @(Get-CimInstance Win32_Process -Filter "Name = 'WorkplaceWellnessReminder.exe'" -ErrorAction Stop)) {
        if ($process.ExecutablePath -and
            [string]::Equals([IO.Path]::GetFullPath($process.ExecutablePath), $path, [StringComparison]::OrdinalIgnoreCase)) {
            throw 'Exit the installed application using its tray icon before updating.'
        }
    }
}
$fileExisted = Test-Path -LiteralPath $dest -PathType Leaf
$oldMarker = Read-Value $installKey 'InstallPath'
$oldHash = Read-Value $installKey 'InstalledSha256'
$oldVersion = Read-Value $installKey 'Version'
$oldRun = Read-Value $runKey $runName
if ($oldMarker -and -not [string]::Equals($oldMarker, $target, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Installation ownership marker refers to another path.'
}
if ($fileExisted -and (-not $oldMarker -or -not $oldHash)) {
    throw 'Unrecognised existing application. Refusing to overwrite unmanaged files.'
}
if ($oldRun -and $oldRun -ne $runValue) {
    throw 'Existing startup entry refers to another path. Refusing to overwrite it.'
}
if ($fileExisted -and ((Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash -ne $oldHash)) {
    throw 'Existing installed binary differs from its verified hash.'
}
if ($fileExisted) { Assert-NotRunning $target }
$createdDir = -not (Test-Path -LiteralPath $dir)
New-Item -ItemType Directory -Force -Path $dir | Out-Null
Assert-NoReparseAncestors $dir
$stage = Join-Path $dir ('.wellness-stage-' + [guid]::NewGuid().ToString('N') + '.exe')
$backup = Join-Path $dir ('.wellness-backup-' + [guid]::NewGuid().ToString('N') + '.exe')
$oldMoved = $false
$newInstalled = $false
$ok = $false
try {
    Assert-NoReparseAncestors $source
    Assert-NoReparseAncestors $dest
    Copy-Item -LiteralPath $source -Destination $stage -ErrorAction Stop
    # $source can change after preflight, so only the staged file decides what is
    # installed and recorded.
    $verified = Get-VerifiedExecutable $stage 'Staged'
    if ($verified.Hash -ne $preflight.Hash) {
        throw 'Source executable changed after preflight verification.'
    }
    if ($fileExisted) {
        Assert-NoReparseAncestors $backup
        Move-Item -LiteralPath $dest -Destination $backup -ErrorAction Stop
        $oldMoved = $true
    }
    Assert-NoReparseAncestors $stage
    Assert-NoReparseAncestors $dest
    Move-Item -LiteralPath $stage -Destination $dest -ErrorAction Stop
    $newInstalled = $true
    if ($env:GITHUB_ACTIONS -eq 'true' -and $env:WELLNESS_INSTALL_TEST_FAIL_AFTER_SWAP -eq '1') {
        throw 'Deliberate CI-only injected rollback test.'
    }
    Ensure-RegistryKey $runKey
    New-ItemProperty -Path $runKey -Name $runName -Value $runValue -PropertyType String -Force -ErrorAction Stop | Out-Null
    Ensure-RegistryKey $installKey
    New-ItemProperty -Path $installKey -Name 'InstallPath' -Value $target -PropertyType String -Force -ErrorAction Stop | Out-Null
    New-ItemProperty -Path $installKey -Name 'InstalledSha256' -Value $verified.Hash -PropertyType String -Force -ErrorAction Stop | Out-Null
    New-ItemProperty -Path $installKey -Name 'Version' -Value $verified.Version -PropertyType String -Force -ErrorAction Stop | Out-Null
    if ($env:GITHUB_ACTIONS -eq 'true' -and $env:WELLNESS_INSTALL_TEST_FAIL_AFTER_REGISTRY -eq '1') {
        throw 'Deliberate CI-only injected registry rollback test.'
    }
    if (-not (Test-Path -LiteralPath $dest -PathType Leaf) -or
        (Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash -ne $verified.Hash -or
        (Read-Value $runKey $runName) -ne $runValue) {
        throw 'Installation verification failed.'
    }
    $ok = $true
} finally {
    # Remove the stage file first, so that a failing rollback step cannot leave it behind.
    if (Test-Path -LiteralPath $stage) {
        try {
            Remove-Item -LiteralPath $stage -Force -ErrorAction Stop
        } catch {
            Write-Warning "Staged file could not be removed: $stage"
        }
    }
    if ($ok) {
        if ($oldMoved -and (Test-Path -LiteralPath $backup)) {
            Remove-Item -LiteralPath $backup -Force -ErrorAction Stop
        }
    } else {
        if ($newInstalled -and (Test-Path -LiteralPath $dest)) {
            Remove-Item -LiteralPath $dest -Force -ErrorAction Stop
        }
        if ($oldMoved -and (Test-Path -LiteralPath $backup)) {
            Move-Item -LiteralPath $backup -Destination $dest -ErrorAction Stop
        }
        Restore-Value $runKey $runName $oldRun
        Restore-Value $installKey 'InstallPath' $oldMarker
        Restore-Value $installKey 'InstalledSha256' $oldHash
        Restore-Value $installKey 'Version' $oldVersion
    }
    if (-not $ok -and $createdDir -and (Test-Path -LiteralPath $dir)) {
        Remove-Item -LiteralPath $dir -ErrorAction SilentlyContinue
    }
}
$nl = [Environment]::NewLine
$message = 'Installation verified: ' + $target + $nl + 'Starts at next Windows sign-in.' + $nl +
           'The app will not start during installation. Windows notification and security policies still apply.'
Write-Output $message
if (-not $Quiet -and [Environment]::UserInteractive) {
    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
        [void][System.Windows.Forms.MessageBox]::Show(
            $message, 'Workplace Wellness Reminder installed',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information)
    } catch {
        Write-Warning 'Graphical confirmation unavailable; installation details printed above.'
    }
}
