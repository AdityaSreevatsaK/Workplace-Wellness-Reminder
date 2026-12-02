# Test and verification record

**Date:** 2 December 2026. **Version:** v0.2.0 verified baseline; v0.3.0 unsigned build pending CI validation.

## Verified locally in the development environment

- Portable scheduler: v0.1 CMake + GCC release build and CTest PASS; v0.2 Linux and Windows x64 CI scheduler tests PASS.
- Clang debug build with AddressSanitizer and UndefinedBehaviourSanitizer, CTest PASS.
- Tests cover 45/60-minute intervals, unlock/lock timing, paused/resumed countdowns, disabling reminders, custom intervals, backlog suppression and simultaneous events.

## Not verified

- v0.1 Linux and Windows x64 CI builds/tests passed on [run #46713757347](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46713757347). v0.2 CI builds/tests passed on [run #46717350284](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46717350284).
- v0.1 user screenshots show 1.7 MB Task Manager memory, 0% CPU at capture and one successful test notification after disabling Do Not Disturb. Neither long-running performance nor the short-interval mode has been measured yet.
- v0.2 water/movement icon rendering, automatic notifications on short developer timers, quiet-mode and policy behaviour.
- Lock/unlock, remote reconnect, sleep/resume, Explorer restart, sign-in startup, multiple logins, keyboard and screen-reader use.
- Actual Windows process RAM, CPU, disk size, battery, handles, startup and uptime.
- Antivirus/EDR policy, code signing, Windows installation/uninstallation and enterprise deployment.
- Employee pilot participation or observed wellbeing outcomes.

## Windows acceptance steps

1. Run Windows x64 CI compilation and CTest; download unsigned artefact only for an approved, isolated test machine.
2. Exit any existing tray instance, then start the new executable with `--dev-test`. Confirm the menu visibly says **TEST MODE: water 30s, movement 60s**. Verify both timers within a minute, and compare with separate preview actions and their icons.
3. Launch normally without the test flag and validate 45/60-minute defaults remain saved. Check Do Not Disturb, full-screen/presentation and system notification settings.
4. Test lock/unlock, sleep/resume, fast user switching, remote disconnect/reconnect and Explorer restart; verify no stale notifications.
5. Test custom intervals, pause/resume, enable/disable, settings persistence and exit.
6. Verify startup registration and complete uninstall on an approved test account.
7. Measure process resources with deploy/Measure-Resources.ps1. Report only anonymised aggregates outside the public repository.

## v0.3 identity validation (pending current build)

- Reproducible 16/32/48/256px ICO generator and original design reference added.
- Windows VERSIONINFO, standard-user asInvoker manifest and tray identity added to source.
- Linux icon format/determinism unit test and Windows embedded resource test introduced. **Do not mark these passed until the v0.3 CI run completes.**
- Windows 11 visual tests, App properties, SmartScreen prompt, signing, sustained resource usage and enterprise approval still require target-device and IT checks.

## v0.3.1 artwork replacement (pending build)

- User explicitly approved the final pixel-art man/woman icon with formal trousers, shirts and ties.
- New deterministic generator uses a compressed, transparent 96-pixel palette source derived from the approved artwork; the previous procedural SVG is deleted.
- Automated source-checksum and Windows resource tests are in place. CI must pass before declaring the new binary verified.
- The image is pixel-art and will necessarily lose some detail at a 16-pixel Windows tray size. Its real Windows 11 appearance remains to be checked.
- This is an icon replacement only. No new SmartScreen trust, code signing, installation permission or employee deployment has been added.

## v0.3.2 reported notification regression

- A user reported no visible notifications after upgrading to v0.3.1. **The exact cause has not been verified on the target laptop.** The application could also be in normal (45/60-minute) mode, blocked by Do Not Disturb, paused or silently prevented from launching a second copy.
- v0.3.2 restores the standard `NIIF_INFO` notification mode that produced an initial successful smoke-test screenshot, while preserving the approved pixel-art app/tray icon.
- A new user-invoked **Status and diagnostics** menu and explicit test failure explanations help separate application/session restrictions from a Windows-accepted request. Windows may still hide a request for other reasons.
- Starting `--dev-test` whilst another process is running now explains why the new test session did not start.
- Installation script now verifies copied file and Run registry entry and provides interactive confirmation; `-Quiet` suppresses GUI confirmation. This is **not** a signed installer or approved IT distribution.
- CI compilation/tests and actual notification delivery, lock/session behaviour, startup installation, GUI confirmation and performance must be tested separately. Do not claim the regression resolved until target-device testing succeeds.

## Owner-confirmed notification recovery (2 December 2026)

The owner reported v0.3.2 notifications and accelerated developer-mode notifications working on their Windows laptop. This is user-verified manual behaviour, not a sustained reliability or resource benchmark. The previously reported missing notification issue is resolved in that smoke test.

## Pilot packaging and installation CI verification

A separate unsigned pilot artefact now bundles the EXE, install/uninstall scripts and instructions. The Windows workflow exercises a **silent** current-user installation, checks the copied executable SHA-256 and HKCU sign-in startup entry, then uninstalls and checks removal on an ephemeral GitHub Actions runner. The interactive confirmation dialogue, real sign-in startup, endpoint policy and SmartScreen behaviour remain unverified on the target laptop.

Publisher identity and SmartScreen trust still require approved Authenticode signing; the file version metadata does not establish a verified publisher.

## Additional autonomous checks: Windows CI (2 December 2026)

New CI-only scripts run (a) an invalid-install-path test ensuring no startup registration is created and (b) a bounded, process-level resource observation of the **actual Win32 executable**, if the hosted Windows runner can keep its GUI/tray process alive. Measurements, if collected, appear in the GitHub Actions job summary, not in user-level telemetry or a public employee record.

**Scope limits:** GitHub-hosted Windows runners may not expose an interactive desktop or notification area. If the executable exits or GUI startup cannot be established, the probe reports **NOT VERIFIED**, not PASS. Even a successful CI-runner process sample is not a Windows 11 laptop, battery, long-duration, lock/unlock, sign-in or notification-delivery test. The existing installation round-trip verifies a registration only, not an actual sign-in launch. The unsigned binary remains subject to SmartScreen and IT review.

CI results must be confirmed in the corresponding run before checking either new test off.
