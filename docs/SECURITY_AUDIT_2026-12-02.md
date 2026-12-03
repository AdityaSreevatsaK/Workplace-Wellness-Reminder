> **Historical security assessment dated 2 December 2026.** Findings and CI statuses below describe earlier revisions. See [current remediation register](SECURITY_REMEDIATION.md), [current test evidence](TEST_REPORT.md) and [IT release gates](RELEASE_REVIEW.md). No employee deployment was authorised.

# Independent engineering security and resilience audit

**Date:** 2 December 2026  
**Repository:** AdityaSreevatsaK/Workplace-Wellness-Reminder  
**Scope:** Native Win32 scheduler/UI, per-user PowerShell install/detect/uninstall scripts, CI and artefact provenance.  
**Basis:** source review of v0.3.3 at commit f57c58ed; fixes proposed in v0.3.4.

## Findings and dispositions

| ID | Severity | Finding | v0.3.4 action |
| --- | --- | --- | --- |
| WWR-01 | Medium | Uninstall removed the entire HKCU preference tree recursively, including unfamiliar future keys/data. The marker key could also be deleted with unknown fields. | Remove only known preferences; reject unexpected marker fields/subkeys; leave other data intact. |
| WWR-02 | Medium | Installer could follow user-controlled reparse-point source/install locations. These scripts do not elevate, but a misplaced path can remove or overwrite unintended user-accessible files. | Reject explicitly detected reparse-point paths; full path/race protection is not a security boundary without IT-managed installation. |
| WWR-03 | Medium | Reminder SetTimer return value was unchecked, allowing a silent loss of reminders after timer creation failure. | Check return; fail visibly and exit rather than look operational. |
| WWR-04 | Medium | Explorer TaskbarCreated registration was attempted only once; a transient failure could permanently hide the tray. A failed RegisterWindowMessage could compare equal to WM_NULL. | Retry tray registration on a bounded Windows timer, handle its failure and guard a zero registered message ID. |
| WWR-05 | Medium | Windows executable did not explicitly request CFG and CI did not verify security mitigation flags. | Enable MSVC /guard:cf, ASLR/DEP and PE header assertions. |
| WWR-06 | Medium | GitHub Actions dependencies were referenced by mutable tags, and untrusted pull requests could produce downloadable unsigned binary artefacts. | Pin checkout/upload-artifact actions to resolved commit SHAs; do not upload binaries from pull_request runs. |
| WWR-07 | Low | Installers compared executable metadata and a self-computed digest, which does not authenticate an unsigned publisher. | Add optional independently supplied SHA-256 validation; retain requirement for IT-managed code signing and policy. |

## Confirmed controls retained

- The app is a single native, normal-user Win32 process. It has no cloud database, network client implementation, built-in telemetry, user identifier or elevated service.
- Preferences reside under HKCU only. The install script operates under the current user, refuses unknown existing installations and verifies installed-file hashes.
- OS notification state is consulted before Windows notification requests. The owner confirmed v0.3.2 notifications and the developer short-timer mode on Windows 11.
- Previously verified C++ scheduler tests, icon integrity, Clang sanitizers, MSVC static analysis, PE direct-import inspection, installer negative paths, failed-upgrade rollback, preservation of unrelated startup entries/processes and native Windows CI footprint.
- The approved pixel-art application/tray icon and default 45/60-minute reminder intervals are unchanged.

## Important limits

1. **Publisher authentication remains absent.** The binary and scripts remain unsigned, and BUILD-INFO.txt or a digest stored alongside the binary can be edited by an attacker. An independently verified hash can detect alteration of that particular payload; it is not an organisational signing policy.
2. **Path validation is best effort.** The install directory remains per-user writable and there are possible time-of-check/time-of-use races or reparse points at ancestor paths. Treat this as a reference pilot script, not a privileged package manager or tamper-resistant endpoint installer.
3. **CI cannot prove desktop recovery.** Explorer restarts, sleep/resume, RDP/lock, real sign-in, UI accessibility and battery impact require controlled Windows 11 device testing.
4. **No security certification claimed.** MSVC static analysis, CFG/DEP/ASLR, import inspection and automated tests reduce known risks but cannot exclude malware, dynamically loaded code, runtime errors or supply-chain compromise.
5. **Updates are best-effort rollback**, not crash-atomic across registry and NTFS. Abrupt power loss can still require IT reconciliation. Legacy pre-v0.3.3 installs require explicit migration.
6. **No employee deployment or user data collection** has been authorised. Formal IT review, software ownership, EDR policy, accessibility and code-signing decision precede any pilot.

## Gate checklist

- [ ] v0.3.4 Windows and Linux CI green; inspect emitted mitigation flags and new installer regression test logs.
- [ ] Run interactive install/uninstall, registration after sign-in and recovery from Explorer restart on an IT-approved Windows 11 device.
- [ ] Review and approve the signing identity and distributor independently of this public repository.
- [ ] Verify the approved endpoint policies and secure update/rollback strategy before voluntary pilot distribution.

This document records observed source-level concerns and explicit implementation boundaries, not a security clearance.

## Initial code-build verification and dependency follow-up

[CI run 46825315320](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46825315320) passed all Windows/Linux hardening tests, including explicit CFG/DEP/ASLR mitigation checks and installer safety tests. The run detected a remaining Node.js 20 deprecation warning in the pinned v4 artefact upload action. The action was subsequently updated to an immutable SHA for official `actions/upload-artifact` **v7.0.2** (Node.js 24), preserving the default zipped artefact behaviour and retention settings. Verify the follow-up CI run before declaring the replacement action tested.

- CI hardening follow-up: pinned `actions/checkout` to official v7.0.1 (Node.js 24; includes input/argument handling improvements) with `persist-credentials: false`. Both Linux and Windows builds must pass on the final SHA.
