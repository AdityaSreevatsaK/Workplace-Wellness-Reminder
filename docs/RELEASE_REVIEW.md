# Engineering Release Candidate: IT review brief

**Candidate:** v0.3.4 security-hardening candidate (unsigned; new CI verification pending). v0.3.3 remains the last fully tested baseline.  
**Repository:** public generic prototype. No organisational sponsorship or deployment approval is implied.

## Product and intended benefit

An offline, standard-user Windows 11 notification-area utility with periodic water (45 active minutes) and movement (60 active minutes) reminders, optional interval choices, pause/disable controls, and no employee monitoring. It is a wellbeing *prompt*, not a clinically validated wellbeing intervention.

## Architecture, permissions and data flow

- Native C++17 Win32 process in the interactive user session; no Windows service, elevated rights, web requests, cloud, AI, accounts, local database or telemetry.
- Only two categories of HKCU state: reminder preferences and an installer-owned registration for sign-in startup. Installation is opt-in and requires explicit organisational permission on managed devices.
- OS notifications respect session/Do Not Disturb/presentation restrictions. User-supplied v0.3.2 Windows smoke test confirmed normal and developer-mode notifications; broader OS configurations remain unverified.
- Build-time Python only for the approved pixel-art ICO. Final executable requires no Python runtime. MSVC links the C/C++ runtime statically, which creates a duty to rebuild for relevant security fixes.
- Source provenance and SHA-256 of the unsigned executable are included in the optional pilot package's BUILD-INFO.txt. This is *not* a certificate signature, verified publisher, supply-chain attestation or security guarantee.

## Installer and rollback controls

- Current-user reference scripts only; no MSI/MSIX, update service, scheduled task, or IT-managed distribution.
- Installer validates product/version metadata, refuses unmanaged existing files or conflicting startup entries, checks hashes, stages the replacement in the same directory, and restores the previous executable/registry settings if a step fails.
- Uninstaller requires matching installer ownership and SHA-256, refuses an active installed process, and never terminates processes solely by name. It leaves unknown files alone rather than recursively deleting the install directory.
- These steps address expected failures, but file and registry operations are **not** an ACID transaction across abrupt power loss. Preserve recovery/rollback documentation.
- An older v0.3.2 pilot installed by the previous script has no ownership marker; v0.3.3 intentionally refuses to adopt/overwrite it automatically. IT must plan a controlled legacy removal/migration.
- Reference detection script validates exact version (when supplied), startup entry, product identity and installed file hash in the **user's context**. Use only after IT validates its distribution tool settings.

## Automated quality gates

1. Linux CTest and Python icon/PE parser tests; Clang AddressSanitizer and UndefinedBehaviourSanitizer C++ tests.
2. Windows x64 build, CTest, embedded application icon/version/asInvoker manifest check and compiler static analysis.
3. Direct PE import list reviewed for explicit networking DLL imports. **This cannot rule out indirect/dynamic network access** and is not a substitute for an independent source review.
4. Installer negative-path tests, ownership/modified-file refusal, upgrade/rollback, startup-registration/detection and uninstall round-trips on an **ephemeral** Windows runner.
5. Bounded Windows process observation with RAM, CPU, handle and thread readings; figures are specific to the runner, not an employee laptop.
6. Separate unsigned portable and optional pilot artefacts. CI is not allowed to perform employee deployment or access signing keys.

**All automated Linux/Windows checks passed in [run 46823934667](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46823934667).** See [TEST_REPORT.md](TEST_REPORT.md) for detailed evidence and its limits.

## Open review and deployment gates

- **IT and security:** confirm whether this source/repository is approved for an organisational trial, formal ownership, software inventory, publisher/legal identity, code-signing certificate custody, time-stamping, EDR/WDAC/AppLocker/SmartScreen policy, updates and incident response.
- **Real Windows 11:** interactive installer confirmation, actual launch at next sign-in, lock/unlock/sleep/resume/RDP/Explorer restart, screen-reader and keyboard usability, normal/quiet notifications and opt-out/uninstall.
- **Performance:** full workday sustained CPU/working set/private bytes, wakeups and battery effect on a supported laptop; compare against an agreed baseline. Current hosted runner readings do not establish those metrics.
- **Deployment:** choose an approved Win32/Intune/MSIX/MSI process, user-context settings and signed artefact. Do not bypass script execution or SmartScreen policies.
- **Pilot:** voluntary participants only after explicit authorisation. Collect consent-based non-identifying feedback through approved channels, not built-in activity telemetry. Report adoption and impact only when measured.

## Release decision

**Engineering candidate only.** CI green does not clear these human/IT gates. No automatic pilot, production release, release signing or organisational distribution is authorised by this document.

## Corrected installer regression

An initial test exposed that an unconditional `New-Item -Force` may replace an existing HKCU registry key and erase unrelated values. The installer now ensures keys exist **without recreating existing keys**. Tests explicitly preserve another application's Run entry across installation, rollback and uninstall. The fix was verified on the hosted Windows runner, not on employee devices.

## v0.3.4 follow-up audit

Additional source review identified: uninstallation of unrecognised settings, missing Windows timer error checks, possible tray loss after a transient Explorer restart, insufficient executable hardening assertions and mutable CI Action tags. Source-level fixes and regression checks are included in the 0.3.4 candidate. They **do not** supersede 0.3.3 evidence until the new CI run is complete. See [security audit](SECURITY_AUDIT_2026-12-02.md). Real Windows 11 interactive and organisational gates remain.

## Verified v0.3.4 code checks

The hardening code and scripts passed [CI run 46825315320](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46825315320). This included C++ sanitizer/static-analysis checks, Windows PE security flags, installation rollback and unknown-data protection. A subsequent workflow-only follow-up updates artefact upload from deprecated Node.js 20 to a SHA-pinned Node.js 24 action; its run must also pass. The candidate remains unsigned, and Windows 11 interactive security/IT approval gates remain open.

## v0.3.5 security-remediation candidate

The independent deep-research assessment of v0.3.4 found two **organisational
release blockers**: lack of approved publisher authenticity/provenance, and
same-user filesystem races in reference PowerShell deployment. Remediation
implements isolated runtime hardening, static/dynamic analysis and build provenance,
but deliberately does not claim to close those external gates.

See [SECURITY_REMEDIATION.md](SECURITY_REMEDIATION.md) for a finding-by-finding
disposition. Require a green v0.3.5 build + security workflow, **then** an
independently signed and managed Windows 11/IT review before pilot approval.
