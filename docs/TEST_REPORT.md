# Automated test evidence

**Current candidate:** v0.3.8 (repository cleanup and safe instance-lock uninstall). **Verified source:** commit [983a297](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/983a2971096c493c8f6815d7a2d085172ec89813eb5caad1f13a2f01a4198872), [Build and test #47164257009](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/47164257009) and [Security analysis #47164256933](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/47164256933), all passed. A subsequent governance-only change must also pass CI on its own SHA.

## Previous successful baseline (v0.3.7)

- [Build and test #47142514501](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/47142514501): Linux/Windows builds and CTest, icon/PE checks, Clang sanitiser tests, MSVC static analysis, install/detect/upgrade/rollback/uninstall safety, Win32 message-isolation tests, Windows ASan smoke, bounded process sample, unsigned package rejection, portable/pilot artefacts and GitHub build attestation.
- [Security analysis #47142514389](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/47142514389): CodeQL C++ workflow and PSScriptAnalyzer error checks completed successfully.
- **Owner-verified interactive behaviour** before v0.3.8: Windows 11 water/movement notification icons and live banners. New clock-aligned sound behaviour has not yet been independently confirmed by screenshots/recordings or a device acceptance matrix.

## What CI actually validates

| Gate | Coverage |
| --- | --- |
| Pure C++ | Monotonic developer tests, local midnight/alignment tests, pause, lock, delayed callbacks, midnight and clock-backward cases |
| Native Windows | Build, embedded icon/version/manifest, MSVC /analyze, CFG/ASLR/NX PE flags and direct import allow-list |
| Filesystem/registry | Invalid/unsigned source rejection, ownership/hash checks, no unrelated process termination, no unintended registry deletion, upgrade failure rollback |
| Local process | Existing legacy mutex cannot block startup, externally posted `WM_COMMAND` cannot toggle settings/exit |
| Dependencies/CI | Pinned Actions, CodeQL, PSScriptAnalyzer, bounded runtime resource sample, SHA/provenance attestation for **unsigned** artefacts |

The direct import test is not a dynamic network-traffic monitor. Security analysis returning success is not proof of zero alerts or exploitable bugs. Bounded CI process samples are not full-day laptop battery benchmarks.

## Remaining real-world acceptance

- Interactive Windows 11: sign-in startup, normal/preview reminders, per-app sound option and DND, lock/disconnect/sleep/RDP, Explorer recovery, clock changes, accessibility.
- Workday laptop memory, CPU/wakeups, startup impact, battery, disk usage and network trace.
- Actual signed package/managed deployment review, EDR/WDAC/AppLocker/SmartScreen and trusted signer verification.
- Independent human security review and IT authorisation. See [release review](RELEASE_REVIEW.md) and [issues #2 and #3](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/issues).

After this cleanup passes, record the new run IDs and any constraints here. Do not claim human/IT gates have passed.

## v0.3.8 post-cleanup lock regression

The updated uninstall helper now treats an active portable instance lock as a **non-fatal, retained** file; this prevents a partially completed uninstall from failing after the installed EXE and registry were already removed. Windows CI checks both paths: a free empty lock is deleted, while an in-use lock remains until the separate holder releases it. Results must be checked in the next build workflow; this description alone is not verification.

**First locked-file CI attempt:** [run 47165942464](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/47165942464) caught a PowerShell provider exception when removing a non-empty directory after retaining a locked file. Directory cleanup was changed to enumerate children and remove only verified-empty directories. The next CI run must confirm the fix.
