# Test and verification evidence

**As of 2 December 2026:** v0.3.3 *engineering candidate*. New hardening tests added but their results must be checked against the corresponding CI run. No employer deployment authorised.

## Verified before v0.3.3

- v0.3.2 Windows/Linux builds and scheduler tests passed: [CI run 46731623594](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46731623594).
- Owner reported successful native Windows 11 reminders and accelerated developer-mode reminders using v0.3.2. This is user-observed desktop evidence, not a device-compatibility matrix.
- The initial laptop screenshot showed **1.7 MB memory and 0% CPU at capture**, not a sustained average.
- An ephemeral Windows runner reported 13 samples over 28.2 seconds, **1.547 MiB private bytes (maximum)**, **7.945 MiB working set (maximum)** and **0% maximum sampled CPU** in [CI run 46818891775](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46818891775).
- A silent Windows CI install/copy/hash/HKCU startup/uninstall check passed in that run. This proves registry configuration, not startup following a real sign-in.

## New v0.3.3 gates, awaiting CI evidence

- Unit tests for delayed timer callbacks, long inactive sessions, pause expiry, interval reset and disabling reminders.
- Clang ASan/UBSan and MSVC /analyze (static analysis).
- Direct imported networking-DLL check on the Windows executable. Dynamic networking is not ruled out by this check.
- Missing/invalid source refusal, ownership/tamper refusal, staged binary upgrade and CI-injected rollback, unrelated same-named process survival, refusal to uninstall a running installed instance.
- Current-user installation detection before/after uninstall, package build manifest and 90-second process observation (RAM, CPU, threads and handles).
- Two unsigned artefacts: portable executable and optional pilot package. No signing or employee deployment.

## Not verified, and not covered by CI

- Confirmation dialogue visible on an interactive Windows 11 installation.
- Startup following an actual user sign-in, including credentials/session policies.
- Physical lock/unlock, sleep/wake, RDP session, fast user switching, Explorer restart and Do Not Disturb across organisational configurations.
- Keyboard/screen-reader accessibility, user experience and consent/opt-out in a pilot.
- Workday-scale private-memory/working-set/CPU trends, battery use, wakeups and installed footprint on actual employee laptops.
- Microsoft Defender/EDR/App Control, certificate signing, verified publisher reputation, company ownership and deployment approval.

See [RELEASE_REVIEW.md](RELEASE_REVIEW.md) and [IT_REVIEW.md](IT_REVIEW.md). All automated results must be grounded in an actual successful CI run; a green compilation alone does not verify Windows UI behaviour.
