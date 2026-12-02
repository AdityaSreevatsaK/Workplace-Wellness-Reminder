# IT and Information Security: Pilot review and release note

**Document type:** Proposed review request, not an approval, deployment instruction or completed security assessment.  
**Product:** Workplace Wellness Reminder, Windows 11 x64.  
**Current baseline:** v0.3.3 unsigned engineering candidate, with all automated Windows/Linux hardening checks passed in [CI run 46823934667](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46823934667). Code signing, publisher validation, managed installation and real Windows 11 acceptance remain separate IT/user-device gates.  
**Repository:** Public, generic prototype only: https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder

## Purpose

Request guidance on whether a small, opt-in desktop reminder utility may proceed through formal review for a controlled pilot. It aims to encourage hydration and periodic movement without tracking employee actions or needing a backend.

## Function and technical footprint

- A native C++17, single-process, interactive-session Windows utility with a system-tray icon and native notifications.
- Default hydration reminder after 45 active minutes and movement reminder after 60 active minutes; limited per-user customisation.
- Countdown is intended to stop whilst the session is locked/disconnected or the computer is asleep; reminders are intended to respect Windows Do Not Disturb and presentation/full-screen settings.
- Preferences are local to the current user (HKCU). The design calls for no network communication, employee telemetry, identity collection, cloud infrastructure, privileged service or administrator access.
- Optional sign-in startup is available only through a separate per-user pilot install helper, not from simply running the executable.

These are implementation/design observations and intentions, **not a completed independent security audit**.

## Current evidence and unresolved items

- [Windows x64 and Linux CI build/test passed for v0.2](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46717350284).
- A tester observed a working Windows native test notification after disabling Do Not Disturb.
- A single Task Manager screenshot showed 1.7 MB memory and 0% CPU at capture. No sustained idle, battery or startup benchmarks are available.
- A tester also observed the **Microsoft Defender SmartScreen "Windows protected your PC" / "Unknown publisher"** warning on an unsigned build. This is expected for some unsigned or low-reputation binaries and is not evidence that the executable is malicious or safe.
- Signing, publisher identity, endpoint-security inspection, managed installation/uninstallation, rollback, accessibility, longer-duration stability and formal Windows compatibility remain **unverified**.
- No employee deployment has been authorised or performed.

## SmartScreen and publisher identity

Adding a logo, version resource, file description or `CompanyName` field **does not certify the publisher and does not bypass reputation checking**. The actual publisher shown by Windows comes from certificate-based signing; a newly signed build may still encounter SmartScreen reputation checks. Enterprise App Control, Smart App Control and EDR decisions are separate controls.

**Requested IT decisions:**
1. Which approved publisher/legal identity and code-signing process should be used (organisation-controlled certificate/service, trusted signing or another approved route)?
2. Who owns signing credentials? They must remain outside the public GitHub repository, workflow logs and unsigned CI artefacts, with restrictive release permissions and audited access.
3. Which deployment tool or packaging format is required: Intune/approved managed installer, MSI, MSIX or another standard method? Who signs and verifies the release and controls updates?
4. What App Control for Business / WDAC, AppLocker, Defender SmartScreen, Smart App Control, endpoint detection/response and application allowlisting policies apply? Do not ask users to disable protection or bypass warnings on managed machines.
5. Is a per-user, no-elevation application with an HKCU startup entry acceptable? If not, what managed startup or uninstall requirements apply?
6. Is a small, voluntary pilot permissible? Who owns user communications, opt-out, support, incident response, privacy review and rollback?

## Proposed verification and release gate

**Engineering:** Complete the v0.3 identity/metadata/manifest implementation, compare resource footprint, run Windows/Linux CI, verify source and produced hashes, and test reminder/lock/sleep/DND/startup/uninstall on an approved Windows 11 endpoint.

**Security:** Inspect source, dependencies, manifest, executable imports, file/hash provenance, antivirus/EDR outcomes and data-flow assumptions. Decide and execute approved signing, timestamping and signature verification; validate on devices with standard policies.

**Deployment:** IT supplies the controlled distribution and uninstall/rollback mechanism. No bypass instructions, automatic public release or organisation-wide deployment. Any pilot metrics must be optional, aggregated, non-identifying, and collected through an approved channel rather than embedded employee surveillance.

**Decision requested:** Approve or reject a limited technical review and, separately, a voluntary pilot. This document does **not** imply organisational sponsorship or authorisation.

## Reference material

- [Microsoft: SmartScreen reputation for Windows apps](https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/smartscreen-reputation)
- [Microsoft: Code signing options for Windows app developers](https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/code-signing-options)
- [Microsoft: Manage App Control for Business with Intune](https://learn.microsoft.com/en-us/intune/device-configuration/endpoint-security/manage-app-control)
- [Microsoft: Microsoft Defender SmartScreen FAQ](https://learn.microsoft.com/en-us/windows/security/threat-protection/microsoft-defender-smartscreen/microsoft-defender-smartscreen-overview)

## v0.3 development-only resource change

The executable build now embeds original two-runner icon artwork, version details and a standard-user application manifest. No employer branding, publisher certification, code signing, telemetry, elevation or deployment controls have been added. This does **not** eliminate SmartScreen warnings. Release trust decisions and signing must be made by IT.
