# Automated test evidence

**Current candidate:** v0.3.8 (repository cleanup and safe instance-lock uninstall). **Pending:** new CI verification for the cleanup commit. Do not reuse a prior green run as proof for new code.

## Most recent successful pre-cleanup baseline (v0.3.7)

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
