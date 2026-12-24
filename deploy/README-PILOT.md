# Current-user reference pilot package

**Unsigned engineering prototype.** Only use on your own Windows 11 device or an explicitly authorised IT test machine. Never bypass SmartScreen, PowerShell policy or EDR. This is **not** a trusted enterprise installer.

## Package files

- `WorkplaceWellnessReminder.exe`, the portable native app
- `Install-CurrentUser.ps1` and `Uninstall-CurrentUser.ps1` (per-user reference helpers)
- `Detect-CurrentUser.ps1`, optional user-context deployment detection
- `README-PILOT.md` and `BUILD-INFO.txt` (commit, version and EXE checksum, **not** a publisher signature)

## Approved test-account steps

1. Exit any existing tray instance; extract the package to a regular folder.
2. In the intended user's PowerShell, without elevation, only if organisation policy permits:

~~~powershell
.\Install-CurrentUser.ps1 -ExecutablePath .\WorkplaceWellnessReminder.exe
~~~

This validates source metadata/hash, stages a copy, repeats every check on that staged copy before installing it, records ownership and verifies HKCU sign-in startup. It **does not start** the program during installation. Start it manually, or let the user sign in again. An interactive confirmation is attempted. Use `-Quiet` only in an authorised automation scenario.

Where IT independently supplies an expected source checksum and/or approved signing-certificate thumbprint, add `-ExpectedSha256` and/or `-ExpectedSignerThumbprint`. **The current unsigned EXE cannot pass a genuine signed-publisher gate.** Copying a checksum from the same untrusted ZIP does not authenticate the source.

### Verify and uninstall

~~~powershell
.\Detect-CurrentUser.ps1 -ExpectedVersion 0.3.8.0
# Exit the installed app through its tray menu first:
.\Uninstall-CurrentUser.ps1
~~~

Detection returns exit status 0 and output when version, hash, installation marker and Run entry match. Otherwise it returns 1 with no standard output and gives the reason on standard error.

Intune runs detection scripts without arguments, so the packaged `Detect-CurrentUser.ps1` carries the four-part version it was built with as its default. Upload that copy, from the same package as the EXE. A copy taken straight from the source repository has no version and never reports "detected" unless you pass `-ExpectedVersion`.

Removal refuses unknown/modified binaries and still-running installed processes, never kills other processes, and preserves unknown files/registry settings. Add `-KeepPreferences` to preserve user reminder settings. It also safely removes the known empty app-owned instance lock. If the installed EXE is already missing, for example after antivirus quarantine, removal still clears the matching startup entry, ownership record and settings, and says that the EXE was missing.

## Known limitations

A pre-v0.3.3 installation lacks an ownership marker: do **not** force an upgrade. IT must reconcile legacy installs. PowerShell checks do not prevent malicious same-user path swaps, registry/file updates are not crash-atomic and per-user scripts are not managed enterprise packaging. Verify signing, distribution, startup, endpoint policy and device support with IT before any pilot.

See [release-review checklist](../docs/RELEASE_REVIEW.md).
