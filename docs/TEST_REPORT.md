# Automated test evidence

**Current candidate:** v0.3.8, unsigned. **Latest verified source:** [2612557](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/2612557a76da634b5aa0edc8e849efe98ef485cec672283f4adbeda55c69af2b); see [24 December 2026](#24-december-2026-reliability-and-ci-fixes). Later commits must pass CI on their own SHA.

**First v0.3.8 baseline:** commit [983a297](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/983a2971096c493c8f6815d7a2d085172ec89813eb5caad1f13a2f01a4198872) (repository cleanup and safe instance-lock uninstall), [Build and test #47164257009](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/47164257009) and [Security analysis #47164256933](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/47164256933), all passed.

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

## 9 December 2026 engineering close-out

The latest tested master candidate was [d3ff778](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/d3ff7787d03f7aeb09d8c5040c841bf4a5967f4ee43cb5e6bb87b26c8cae8dd4), v0.3.8. Both [build/test #47188368880](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/47188368880) and [security #47188369062](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/47188369062) passed. Job and step results were inspected individually: Linux and Windows tests, sanitiser checks, MSVC analysis, PE imports, installer negative/round-trip/rollback tests, message isolation, bounded resource probe, rejection of unsigned packages, CodeQL, PSScriptAnalyzer and unsigned executable provenance all succeeded. The two unsigned artefacts were not expired at the time of review. This verifies the documentation/artwork candidate, including the earlier uninstall lock fix; it does not certify later commits.

### Remaining acceptance and responsible party

| Gate | Evidence / remaining action |
| --- | --- |
| Engineering tests | Passed on the exact source above; no outstanding failing automated job identified. |
| Windows 11 acceptance | Owner or authorised IT tester must record the interactive notification, sound/DND, clock alignment, session transition, accessibility, startup and workday performance results. Earlier owner-confirmed banners do not establish final-candidate acceptance. Issue #1. |
| Security acceptance | CodeQL execution passed; alert inventory was inaccessible through the connector and must be inspected by an authorised maintainer. Independent reviewer must complete dynamic DLL/network, path-race, abrupt-loss, endpoint and signed-package tests. Issue #3. |
| Release governance | API reports master unprotected and no rulesets. Owner/admin must protect master and release tags and configure independent reviewer and protected signing environment. Issue #2. |
| Signing and packaging | IT must approve the publisher, controlled signing keys, managed installer and signed-package verification. Unsigned artefacts deliberately fail trust verification. Issue #2. |
| Employee pilot | Only after independent security and IT approval; no distribution or production release authorised. |

No new runtime functionality is required for the agreed MVP. The engineering candidate is frozen for demonstration and review; issues #1–#3 remain open for actual acceptance, not further speculative feature development. No credentials, employer identity, sensitive device logs or signing keys belong in this public repository.

## 20 December 2026 baseline reconciliation

The previous documentation-only close-out commit [7221d889](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/7221d8892dd7798d2ce01d4cea2b4814111819d7bbc3997b90cbde33c4d16f2a) subsequently passed [build/test #48245028898](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/48245028898) and [security #48245028855](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/48245028855). This supersedes the earlier unknown CI result for that commit; external acceptance remains unchanged. See [project state](PROJECT_STATE.md) for current capability classifications. Dependency PR [#4](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/pull/4), open at the time, was merged on 24 December. Future changes require their own verification; do not continually commit merely to record the CI run of the preceding documentation commit.

## 24 December 2026 reliability and CI fixes

Every job in these `master` push runs succeeded, including CodeQL, PSScriptAnalyzer and attestation of the unsigned executable.

| Commit | Change | Runs |
| --- | --- | --- |
| [72c0085](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/72c008582076dad24b3d87e609624b99004d4b0e4db074cc0cd9f29092c6d227) | [#6](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/pull/6): CodeQL on pull requests, stricter process and signature tests, version stamp in the packaged detection script | [build #51550714820](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/51550714820), [security #51550714801](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/51550714801) |
| [7d94c4d](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/7d94c4d10135b9564f11526182eb00c3c7ffeefe620f4c2ef27262ae83c41bcf) | [#7](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/pull/7): clock rollback, tray recovery, slow sign-in, `--dev-test` preferences, CodeQL alert fix | [build #51551699969](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/51551699969), [security #51551699996](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/51551699996) |
| [18aa1b1](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/18aa1b1c432527980f0528deb5afa89122c4068f58aa065679a944553b73288d) | [#8](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/pull/8): version detection, staged-file verification, uninstall with a missing EXE, registry rollback test | [build #51552557417](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/51552557417), [security #51552557518](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/51552557518) |
| [2612557](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/2612557a76da634b5aa0edc8e849efe98ef485cec672283f4adbeda55c69af2b) | [#4](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/pull/4): CodeQL action 4.39.5 to 4.39.7, which fixes GHSA-r4rr-x8p7-qv2x | [build #51554049776](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/51554049776), [security #51554049750](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/51554049750) |

- **Build log on `18aa1b1c`:** registry rollback was verified, the detection script was stamped 0.3.8.0, and the unsigned package was rejected. The process probe took 75 samples over 152.6 seconds, with at most 1.629 MiB of private bytes. This is a CI sample, not a device benchmark.
- **Code Scanning:** the alert list, unavailable to earlier reviews, was read on 24 December, on `18aa1b1c`. Its only alert, `cpp/integer-multiplication-cast-to-long` in `src/ClockAlignedSchedule.cpp`, was open on `7221d889` and had been fixed.
- **Not covered:** the desktop checks in [#7](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/pull/7), and validly signed or wrong-signer files. Issues #1–#3 remain open. See [known limits](PROJECT_STATE.md#known-limits).
