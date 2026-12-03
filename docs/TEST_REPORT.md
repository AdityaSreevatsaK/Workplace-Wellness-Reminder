# Test and verification evidence

**As of 2 December 2026:** v0.3.3 unsigned engineering candidate. All new automated Linux/Windows hardening gates passed in [CI run 46823934667](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46823934667). No employer deployment authorised.

## Verified before v0.3.3

- v0.3.2 Windows/Linux builds and scheduler tests passed: [CI run 46731623594](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46731623594).
- Owner reported successful native Windows 11 reminders and accelerated developer-mode reminders using v0.3.2. This is user-observed desktop evidence, not a device-compatibility matrix.
- The initial laptop screenshot showed **1.7 MB memory and 0% CPU at capture**, not a sustained average.
- An ephemeral Windows runner reported 13 samples over 28.2 seconds, **1.547 MiB private bytes (maximum)**, **7.945 MiB working set (maximum)** and **0% maximum sampled CPU** in [CI run 46818891775](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46818891775).
- A silent Windows CI install/copy/hash/HKCU startup/uninstall check passed in that run. This proves registry configuration, not startup following a real sign-in.

## Verified v0.3.3 CI gates

- PASS: scheduler tests for delayed timer callbacks, long inactive sessions, pause expiry, interval reset and disabling reminders.
- PASS: Clang AddressSanitizer/UndefinedBehaviourSanitizer and MSVC /analyze.
- PASS: PE direct imports checked for prohibited networking DLLs. The imported modules were advapi32, kernel32, shell32, user32 and wtsapi32; dynamically resolved networking remains outside this check.
- PASS: invalid/unowned source refusal, tamper refusal, staged upgrade, deliberately injected failure with correct rollback (file, ownership and startup), running-installed-instance refusal, and survival of an unrelated same-named process. An unrelated HKCU Run entry survived install, rollback, upgrade and uninstall.
- PASS: current-user deployment detection before/after uninstall and BUILD-INFO.txt provenance manifest. Windows CI process probe: **45 samples over 92.5 seconds**, average private bytes **1.491 MiB**, maximum private bytes **1.547 MiB**, maximum working set **7.945 MiB**, maximum sampled CPU **0%**, handles **142 to 142**, threads **4 to 1**. No laptop or battery claims.
- PASS: two unsigned artefacts published, portable EXE and pilot package. No signing or employee deployment.

## Critical defect prevented during hardening

The initial rollback regression exposed a PowerShell registry-write defect: `New-Item -Force` can clear an already existing registry key, including unrelated Windows sign-in startup entries. The installer now creates registry keys **only when absent**. An automated canary verifies that an unrelated startup entry survives every install/upgrade/rollback/uninstall operation. See [run 46823934667](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46823934667).

## Not verified, and not covered by CI

- Confirmation dialogue visible on an interactive Windows 11 installation.
- Startup following an actual user sign-in, including credentials/session policies.
- Physical lock/unlock, sleep/wake, RDP session, fast user switching, Explorer restart and Do Not Disturb across organisational configurations.
- Keyboard/screen-reader accessibility, user experience and consent/opt-out in a pilot.
- Workday-scale private-memory/working-set/CPU trends, battery use, wakeups and installed footprint on actual employee laptops.
- Microsoft Defender/EDR/App Control, certificate signing, verified publisher reputation, company ownership and deployment approval.

See [RELEASE_REVIEW.md](RELEASE_REVIEW.md) and [IT_REVIEW.md](IT_REVIEW.md). All automated results must be grounded in an actual successful CI run; a green compilation alone does not verify Windows UI behaviour.

## v0.3.4 additional tests (pending their own CI run)

- Verify SHA-256 mismatch is rejected **before** install side effects.
- Verify uninstallation refuses unknown marker fields, preserves unknown user preferences and clears only the four known preference values.
- Verify Windows PE security flags for CFG, high-entropy ASLR, ASLR and DEP/NX. This verifies metadata/compilation, not exploit immunity.
- Verify CI Actions are pinned and fork/PR builds cannot publish unsigned prototype packages.
- Verify native Win32 app compiles with timer failure detection, Explorer tray retry and correct `TaskbarCreated` message guard. Desktop recovery is **not** simulated by CI.
- Repeat all prior scheduler, sanitizer, static-analysis, install/upgrade/rollback and process-footprint tests.

## Verified hardening run: 46825315320

- **Windows and Linux jobs PASS** for commit `aa620fb7`.
- Tests cover reminder scheduler, Windows icon/resources, Clang ASan/UBSan, MSVC static analysis, script syntax, full per-user install/uninstall, failed-upgrade rollback, unknown registry marker/preference preservation, modified-file refusal, and an independently supplied incorrect SHA-256.
- PE image mitigation flags were all present: high-entropy ASLR, ASLR, DEP/NX, and Control Flow Guard.
- Windows process observation: **45 samples, 92.5 seconds**; private bytes **1.542 MiB average**, **1.598 MiB maximum**, working set **8.129 MiB maximum**, sampled CPU **0% maximum** (coarse sampling), handles **142→142**, threads **4→1**. CI runner only, not a laptop/battery result.
- Portable and pilot unsigned artefacts uploaded. No code signing or company deployment.
- The pinned `actions/upload-artifact` v4 commit emitted a Node.js 20 deprecation warning, so a further change updates to the Node.js 24-based v7.0.2 release. That new revision must pass its own CI run.

## v0.3.5 additional security gates (initial results pending)

- Windows regression: holding the legacy predictable mutex must not block startup;
  spoofed WM_COMMAND must not exit the app or persist settings.
- Windows-native AddressSanitizer build and executable smoke run.
- Linux/Windows existing CI scheduler, resource, static-analysis, binary-mitigation,
  installer roundtrip/rollback and no-direct-networking-import checks.
- Source-junction and ancestor reparse refusal tests; wrong-signer/unsigned rejection.
- Pinned PSScriptAnalyzer and CodeQL C++ static security analysis.
- A separate post-build provenance-attestation job restricted to the main-branch
  push and scoped OIDC/attestation permissions.
- Uploaded unsigned files must fail a valid-IT-signature release gate.

These are **planned automated checks**, not signed-release or real-device proof.
Consult the resulting Actions run and update observed outcomes afterwards.

## v0.3.6 reminder-specific notification artwork

- The owner-approved existing stretch and water illustrations are converted to compact, transparent pixel-art resources and embedded inside the EXE, not loaded at runtime from user files or URLs.
- New Python regression test validates approved art pixel SHA-256 digests, deterministic ICO build and all 16/32/48/256 icon frames.
- Windows resource regression verifies the separate `IDI_WELLNESS_WATER` and `IDI_WELLNESS_MOVEMENT` icon groups both provide 32px frames. The main app icon stays in place.
- Both automatic alerts and tray-menu **Preview water/movement** actions use the corresponding icon resource. A combined reminder remains one default-information alert.
- **Pending until this source's CI completes:** final compiler, Python resource tests, Windows native resource tests and relevant static security analysis.
- **Not CI-verifiable:** whether Windows 11 actually displays each embedded image in the toast/banner rather than its own application identity. That needs a real unlocked desktop test. There is no change to security/signing or organisational deployment status.

## v0.3.7 clock-alignment and sound checks (awaiting CI)

- New pure C++ tests: 9:00 pm shared slot, 45-minute water offsets, 90-minute intervals, starting at a boundary, duplicates, midnight, backward clock change, blocked/resumed slots and bounded wakeups.
- Existing developer-mode 30s/60s and core scheduler regression tests must remain green.
- Windows must compile with conditional NIIF_NOSOUND, retain SHQueryUserNotificationState and NIIF_RESPECT_QUIET_TIME; no direct sound or haptic playback.
- Interactive Windows 11 audio, notification content and Do Not Disturb checks remain manual, outside headless CI.
