# Workplace Wellness Reminder: Optional Windows Pilot Package

**Status: unsigned prototype, not approved for employee rollout.**
Use only on a personally controlled or explicitly IT-approved Windows 11
test device. Do not bypass SmartScreen, execution policies or endpoint security.

## Running versus installing

- WorkplaceWellnessReminder.exe is the portable app. Running it directly does
  not install anything, register startup or show installation confirmation.
- Install-CurrentUser.ps1 installs in the current user's profile, registers
  sign-in startup and confirms success after verifying both.
- Uninstall-CurrentUser.ps1 removes that installation and startup entry.

## Optional installation (only with IT approval)

1. Extract this entire package into one folder.
2. Open PowerShell as the intended user, without elevation, in that folder.
3. If script execution is permitted by organisational policy, run:

       .\Install-CurrentUser.ps1 -ExecutablePath .\WorkplaceWellnessReminder.exe

4. An interactive installer prints confirmation and shows a success dialog.
5. Launch the installed app from the path in that dialog to use it now,
   otherwise it will start at the next Windows sign-in.

For authorised IT automation, append -Quiet to suppress the success dialog.
This does not sign the app or bypass enterprise security.

## Uninstallation

Close the running app from the system tray and run:

       .\Uninstall-CurrentUser.ps1

Add -KeepPreferences to retain saved interval choices.

## Troubleshooting

- Unknown publisher: the binary is unsigned; product metadata is not signing.
- If script execution is blocked, consult IT; do not bypass policy.
- Only one instance can run. Exit the previous instance before starting new.
- Right-click the tray icon and select Status and diagnostics for current
  reminder mode and OS notification restrictions.
- Normal intervals: 45-minute hydration, 60-minute movement.
- Short test: launch the app with --dev-test for 30/60-second intervals while
  no other instance is running.

## Verification limits

CI exercises non-interactive install/startup/uninstall on an ephemeral Windows
runner. It does not verify a visible confirmation dialog, SmartScreen behaviour,
sign-in launch, or the enterprise rollout process.
