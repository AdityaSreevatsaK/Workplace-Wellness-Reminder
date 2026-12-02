# Workplace Wellness Reminder: Optional Windows pilot package

**Unsigned prototype, NOT approved for employee rollout.** Use only a personally controlled or explicitly IT-approved Windows 11 test device. Do not bypass SmartScreen, PowerShell execution policy or endpoint protection.

## Contents

- WorkplaceWellnessReminder.exe: portable, native application. Double-clicking it **runs**, but does not install it or configure startup.
- Install-CurrentUser.ps1: per-user install/upgrade with file hash validation, staged copy, rollback and a confirmation dialogue when run interactively.
- Uninstall-CurrentUser.ps1: safe removal of verified installer-owned files. **Exit the running app using its tray menu first.** The script never terminates any processes.
- Detect-CurrentUser.ps1: optional user-context IT deployment detection script.
- BUILD-INFO.txt: build commit, executable version and SHA-256 to support verification. It does not provide publisher identity or a digital signature.

## Reference installation (approved test account only)

1. Exit any existing running instance from its tray menu.
2. Extract the package into one folder.
3. Open PowerShell *as the intended user*, without elevation.
4. Only if permitted by IT execution policy, run:

       .\Install-CurrentUser.ps1 -ExecutablePath .\WorkplaceWellnessReminder.exe

If your IT team supplies an independently verified executable SHA-256, also pass `-ExpectedSha256 <64-digit hash>`. A digest copied from the *same unsigned package* does not independently establish trust.

5. An interactive install verifies the copied file and sign-in registration, prints confirmation and attempts a single confirmation dialogue. Start the installed app manually now if desired; otherwise it launches on your **next sign-in**.

For an approved non-interactive deployment use -Quiet. Neither mode launches the application during installation. Do not claim the confirmation will appear for service/SYSTEM-context installations.

## Safe upgrade and removal

Run the same installation command with a new approved executable. The installer refuses running binaries, mismatched ownership, altered files or conflicting startup registrations. It attempts to restore the previous version after any failed upgrade, but cannot guarantee recovery following sudden power loss.

To remove the verified installation after exiting the tray app:

       .\Uninstall-CurrentUser.ps1

Add -KeepPreferences if the user wants to retain their interval settings. Unrecognised files are never deleted recursively.

**Legacy installs:** Earlier reference installers did not set the ownership marker. This installer deliberately refuses to overwrite those installs. Refer the case to IT for a controlled migration; do not force overwrite or delete unexpected files.

## Optional IT detection

In the same user's 64-bit PowerShell context:

       .\Detect-CurrentUser.ps1 -ExpectedVersion 0.3.3.0

Exit 0 **with stdout** indicates the requested version, hash, registered location and startup entry match. Exit 1 indicates absent/mismatch. Enterprise packaging and invocation settings require IT approval.

## Limitations

The files remain unsigned and may trigger SmartScreen. CI verifies installation logic in an isolated Windows runner, not visual confirmation, a real Windows logon, organisation-managed policies, energy use, or device-specific compatibility.

## Registry and path safeguards

The installer refuses reparse-point executable/installation paths. The uninstaller will not remove unknown settings or future-version installation metadata, and never recursively deletes the entire application registry subtree. Running the executable alone does not configure startup or show an installation confirmation. Windows desktop confirmation and verified publisher identity require separate testing/IT signing.

## Publisher verification for IT-managed signed builds (v0.3.5)

For an **IT-approved, independently signed** executable only, supply the certificate
thumbprint independently through the approved IT deployment channel:

       .\Install-CurrentUser.ps1 -ExecutablePath .\WorkplaceWellnessReminder.exe -ExpectedSignerThumbprint <approved-certificate-thumbprint> -Quiet

The installer rejects an unsigned, modified or different-signer executable when
this parameter is supplied. The separate `deploy/Verify-TrustedPackage.ps1`
reference gate rejects an unsigned executable or unsigned/mismatched installation
scripts. **The current GitHub artefacts are unsigned and must fail this gate.**
Neither script is itself a trusted bootstrapper unless independently authenticated.

The PowerShell helper remains vulnerable to same-user path-substitution races that
cannot be eliminated with `Test-Path` checks. Do not use it as the enterprise
deployment trust boundary. Use an IT-approved managed package and signing process.
