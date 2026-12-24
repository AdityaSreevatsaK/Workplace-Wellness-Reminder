# Exercise upgrades, fault-injected rollback, modified-file refusal and process scope.
[CmdletBinding()]
param([Parameter(Mandatory=$true)] [string]$ExecutablePath)
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_OS -ne 'Windows') {
    throw 'Upgrade tests require isolated Windows GitHub Actions.'
}
$install = Join-Path $PSScriptRoot '../../deploy/Install-CurrentUser.ps1'
$uninstall = Join-Path $PSScriptRoot '../../deploy/Uninstall-CurrentUser.ps1'
$dest = Join-Path $env:LOCALAPPDATA 'Programs\WorkplaceWellnessReminder\WorkplaceWellnessReminder.exe'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$marker = 'HKCU:\Software\WorkplaceWellnessReminder\Installation'
$settings = 'HKCU:\Software\WorkplaceWellnessReminder'
$source = (Resolve-Path -LiteralPath $ExecutablePath).Path
$tempDir = Join-Path $env:RUNNER_TEMP ('wellness-install-ci-' + [guid]::NewGuid().ToString('N'))
$old = Join-Path $tempDir 'previous.exe'
$decoy = Join-Path $tempDir 'WorkplaceWellnessReminder.exe'
$decoyProc = $null
$ownProc = $null
if ((Test-Path $dest) -or (Test-Path $marker)) { throw 'Expected clean test account' }
$canaryName = 'WellnessCITestOtherStartup'
$canaryValue = 'C:\Windows\System32\notepad.exe'
if (Get-ItemProperty -Path $runKey -Name $canaryName -ErrorAction SilentlyContinue) {
    throw 'Unrelated startup canary already exists.'
}
New-ItemProperty -Path $runKey -Name $canaryName -Value $canaryValue -PropertyType String -Force -ErrorAction Stop | Out-Null
function Assert-Canary {
    $actual = (Get-ItemProperty -Path $runKey -Name $canaryName -ErrorAction Stop).$canaryName
    if ($actual -ne $canaryValue) {
        throw 'Installer modified an unrelated startup registry entry.'
    }
}

New-Item -ItemType Directory -Force -Path $tempDir | Out-Null
try {
    Copy-Item -LiteralPath $source -Destination $old
    [IO.File]::AppendAllText($old, 'CI previous-build fixture')
    $oldHash = (Get-FileHash -LiteralPath $old -Algorithm SHA256).Hash
    $newHash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
    if ($oldHash -eq $newHash) { throw 'Upgrade fixture did not differ' }
    & $install -ExecutablePath $old -Quiet
    Assert-Canary
    $oldRun = (Get-ItemProperty -Path $runKey -Name WorkplaceWellnessReminder).WorkplaceWellnessReminder
    if ((Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash -ne $oldHash) {
        throw 'Previous-version fixture did not install.'
    }
    $beforeRegistryHash = (Get-ItemProperty -Path $marker).InstalledSha256
    Write-Output "Before upgrade: ownership hash=$beforeRegistryHash, expected=$oldHash"
    $env:WELLNESS_INSTALL_TEST_FAIL_AFTER_SWAP = '1'
    $rejected = $false
    try { & $install -ExecutablePath $source -Quiet }
    catch { $rejected = $true }
    finally { Remove-Item Env:WELLNESS_INSTALL_TEST_FAIL_AFTER_SWAP -ErrorAction SilentlyContinue }
    if (-not $rejected) { throw 'Injected upgrade failure was not surfaced' }
    $actualFileHash = (Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash
    $actualRegistryHash = (Get-ItemProperty -Path $marker).InstalledSha256
    Write-Output "After failed upgrade: ownership hash=$actualRegistryHash, expected=$oldHash, new=$newHash"
    $actualStartup = (Get-ItemProperty -Path $runKey -Name WorkplaceWellnessReminder).WorkplaceWellnessReminder
    $fileMatch = $actualFileHash -eq $oldHash
    $registryMatch = $actualRegistryHash -eq $oldHash
    $startupMatch = $actualStartup -eq $oldRun
    Write-Output "Rollback components: file=$fileMatch, ownership=$registryMatch, startup=$startupMatch"
    Assert-Canary
    if (-not ($fileMatch -and $registryMatch -and $startupMatch)) {
        throw 'Rollback failed to preserve previous binary, record or startup.'
    }
    # Fail again after the registry writes. The installer compares paths without
    # case, so upper-case fixtures show whether each value was really restored.
    $before = @{
        Run = $oldRun.ToUpperInvariant()
        InstallPath = $dest.ToUpperInvariant()
        InstalledSha256 = $oldHash
        Version = '0.0.0.1'
    }
    Set-ItemProperty -Path $runKey -Name WorkplaceWellnessReminder -Value $before.Run
    Set-ItemProperty -Path $marker -Name InstallPath -Value $before.InstallPath
    Set-ItemProperty -Path $marker -Name Version -Value $before.Version
    $env:WELLNESS_INSTALL_TEST_FAIL_AFTER_REGISTRY = '1'
    $failure = ''
    try { & $install -ExecutablePath $source -Quiet }
    catch { $failure = $_.Exception.Message }
    finally { Remove-Item Env:WELLNESS_INSTALL_TEST_FAIL_AFTER_REGISTRY -ErrorAction SilentlyContinue }
    if ($failure -ne 'Deliberate CI-only injected registry rollback test.') {
        throw "Injected registry failure was not surfaced: $failure"
    }
    $record = Get-ItemProperty -Path $marker
    $after = @{
        Run = (Get-ItemProperty -Path $runKey -Name WorkplaceWellnessReminder).WorkplaceWellnessReminder
        InstallPath = $record.InstallPath
        InstalledSha256 = $record.InstalledSha256
        Version = $record.Version
    }
    foreach ($name in $before.Keys) {
        if ($after[$name] -cne $before[$name]) {
            throw "Registry rollback did not restore ${name}: $($after[$name])"
        }
    }
    if ((Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash -ne $oldHash) {
        throw 'Registry rollback did not restore the previous binary.'
    }
    if (Get-ChildItem -LiteralPath (Split-Path $dest) -Filter '.wellness-*' -Force) {
        throw 'Failed upgrade left a stage or backup file.'
    }
    Assert-Canary
    Write-Output 'Verified registry rollback of Run, InstallPath, InstalledSha256 and Version.'
    & $install -ExecutablePath $source -Quiet
    Assert-Canary
    if ((Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash -ne $newHash -or
        (Get-ItemProperty -Path $marker).InstalledSha256 -ne $newHash) {
        throw 'Upgrade did not replace and register expected executable.'
    }
    Write-Output 'Verified failure rollback and successful binary upgrade.'
    # Reject removal when the current or a future version owns unknown marker data.
    New-ItemProperty -Path $marker -Name FutureInstallField -Value 'PRESERVE' -Force | Out-Null
    $rejected = $false
    try { & $uninstall } catch { $rejected = $true }
    if (-not $rejected -or -not (Test-Path $dest)) {
        throw 'Uninstaller modified an unrecognised installation record'
    }
    Remove-ItemProperty -Path $marker -Name FutureInstallField -ErrorAction Stop
    # An unknown preference is not ours to delete.
    New-ItemProperty -Path $settings -Name FuturePreference -Value 'PRESERVE' -Force | Out-Null
    # Refuse deleting externally changed installed file; preserve unrelated data.
    [IO.File]::AppendAllText($dest, 'tamper-fixture')
    $rejected = $false
    try { & $uninstall } catch { $rejected = $true }
    if (-not $rejected -or -not (Test-Path $dest)) {
        throw 'Uninstaller did not reject a modified executable'
    }
    Copy-Item -LiteralPath $source -Destination $dest -Force
    # Same-named unrelated process must not be killed.
    Copy-Item -LiteralPath (Join-Path $env:WINDIR 'System32\ping.exe') -Destination $decoy
    $decoyProc = Start-Process -FilePath $decoy -ArgumentList '-t','127.0.0.1' -PassThru -WindowStyle Hidden
    Start-Sleep -Seconds 2
    $decoyProc.Refresh()
    if ($decoyProc.HasExited) { throw 'Unrelated decoy process failed to stay alive' }
    # The installed binary itself must not be removed whilst running.
    $ownProc = Start-Process -FilePath $dest -PassThru
    Start-Sleep -Seconds 2
    $ownProc.Refresh()
    if (-not $ownProc.HasExited) {
        $rejected = $false
        try { & $uninstall } catch { $rejected = $true }
        if (-not $rejected -or -not (Test-Path $dest)) {
            throw 'Uninstaller failed to protect the running installed binary'
        }
        Stop-Process -Id $ownProc.Id -Force -ErrorAction Stop
        $ownProc.WaitForExit(10000) | Out-Null
    } else {
        Write-Output 'Installed executable could not run on CI desktop; running-app refusal unverified.'
    }
    $lockDir = Join-Path $env:LOCALAPPDATA 'WorkplaceWellnessReminder'
    $lockFile = Join-Path $lockDir 'instance.lock'
    New-Item -ItemType Directory -Force -Path $lockDir | Out-Null
    if (-not (Test-Path -LiteralPath $lockFile)) {
        [IO.File]::WriteAllBytes($lockFile, [byte[]]@())
    }
    # Portable copy holds the lock: uninstall should still complete safely,
    # preserving the locked file until that separate process exits.
    $heldLock = [IO.File]::Open(
        $lockFile, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
    try {
        & $uninstall
    } finally {
        $heldLock.Dispose()
    }
    Assert-Canary
    if (-not (Test-Path -LiteralPath $lockFile)) {
        throw 'Uninstall removed an in-use native instance lock.'
    }
    Remove-Item -LiteralPath $lockFile -Force -ErrorAction Stop
    Remove-Item -LiteralPath $lockDir -ErrorAction SilentlyContinue
    $futureValue = (Get-ItemProperty -Path $settings -Name FuturePreference).FuturePreference
    if ($futureValue -ne 'PRESERVE') { throw 'Uninstaller removed an unknown preference' }
    if ((Get-ItemProperty -Path $settings -Name WaterMinutes -ErrorAction SilentlyContinue)) {
        throw 'Uninstall left known reminder settings behind'
    }
    $decoyProc.Refresh()
    if ($decoyProc.HasExited) { throw 'Uninstaller terminated an unrelated process' }
    if ((Test-Path $dest) -or (Test-Path $marker)) { throw 'Uninstall incomplete' }
    Write-Output 'Verified modified-file refusal and preservation of unrelated same-name process.'
} finally {
    if ($ownProc) {
        $ownProc.Refresh()
        if (-not $ownProc.HasExited) { Stop-Process -Id $ownProc.Id -Force -ErrorAction SilentlyContinue }
        $ownProc.Dispose()
    }
    if ($decoyProc) {
        $decoyProc.Refresh()
        if (-not $decoyProc.HasExited) { Stop-Process -Id $decoyProc.Id -Force -ErrorAction SilentlyContinue }
        $decoyProc.Dispose()
    }
    Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue
    Remove-ItemProperty -Path $runKey -Name $canaryName -ErrorAction SilentlyContinue
    Remove-ItemProperty -Path $settings -Name FuturePreference -ErrorAction SilentlyContinue
}
