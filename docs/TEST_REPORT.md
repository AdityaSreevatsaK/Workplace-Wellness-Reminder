# Test and verification record

**Date:** 1 December 2026. **Version:** 0.1.0 unsigned source prototype.

## Verified locally in the development environment

- Portable scheduler: CMake + GCC release build and CTest PASS.
- Clang debug build with AddressSanitizer and UndefinedBehaviourSanitizer, CTest PASS.
- Tests cover 45/60-minute intervals, unlock/lock timing, paused/resumed countdowns, disabling reminders, custom intervals, backlog suppression and simultaneous events.

## Not verified

- Windows x64 compilation/CI result (workflow added, must confirm the run).
- Native Windows 11 notification presentation, quiet-mode and policy behaviour.
- Lock/unlock, remote reconnect, sleep/resume, Explorer restart, sign-in startup, multiple logins, keyboard and screen-reader use.
- Actual Windows process RAM, CPU, disk size, battery, handles, startup and uptime.
- Antivirus/EDR policy, code signing, Windows installation/uninstallation and enterprise deployment.
- Employee pilot participation or observed wellbeing outcomes.

## Windows acceptance steps

1. Run Windows x64 CI compilation and CTest; download unsigned artefact only for an approved, isolated test machine.
2. Launch executable, check one tray icon, right-click and select Test notification.
3. Validate notifications in normal mode, Do Not Disturb, full-screen/presentation and system notification settings.
4. Test lock/unlock, sleep/resume, fast user switching, remote disconnect/reconnect and Explorer restart; verify no stale notifications.
5. Test custom intervals, pause/resume, enable/disable, settings persistence and exit.
6. Verify startup registration and complete uninstall on an approved test account.
7. Measure process resources with deploy/Measure-Resources.ps1. Report only anonymised aggregates outside the public repository.
