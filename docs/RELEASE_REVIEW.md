# IT technical review and release readiness

**Current state:** v0.3.8 **unsigned engineering candidate**. Not a corporate product, not production, not approved for employee distribution. GitHub Actions artefacts are short-lived prototypes.

## Overview

Native C++17, Windows 11 x64, current-user tray utility with 45-minute water and 60-minute movement prompts aligned to local clock times. No service, admin rights, telemetry, user identification, accounts or network requests. Only preference DWORDs in HKCU; optional reference installation adds a verified HKCU Run entry.

Windows controls DND, notification appearance and sound. User may pause/disable reminders and disable app-requested sound. No forced notification positioning, independent audio or haptic output.

## Trust boundaries

1. **Executable and publisher:** the bundled version manifest and signed-source provenance are *not* an Authenticode identity. Unsigned EXE/scripts must fail the IT signature gate. Obtain an approved independently controlled code-signing identity and sign the final distributed payloads.
2. **Installation:** `deploy/` scripts are per-user, test/reference only. Reparse, path and hash checks mitigate ordinary mistakes, but same-user path races and abrupt-power-loss recovery remain. IT must package and manage trusted installation, upgrade, rollback and software inventory.
3. **CI:** GitHub Actions compile, analyse and attest the unsigned output. They do not hold signing keys, trigger employee deployments or make a verified business publisher claim. Review repository rules, protected release tags, independent reviewer and secrets before signing.
4. **OS session:** no notification when the app detects lock/sleep/disconnect or Windows restriction. A normal user's same-integrity hostile process can still interfere. Windows notifications are best-effort; CI cannot prove actual desktop UX.

## Evidence

The latest baseline, observed 24 December 2026, is [2612557](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/2612557a76da634b5aa0edc8e849efe98ef485cec672283f4adbeda55c69af2b), with [build #51554049776](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/51554049776) and [security #51554049750](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/51554049750) successful. The Code Scanning alert list, last read on `18aa1b1c`, showed one alert, fixed by [#7](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/pull/7). The baseline before the 24 December changes was [7221d889](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/7221d8892dd7798d2ce01d4cea2b4814111819d7bbc3997b90cbde33c4d16f2a), with [build #48245028898](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/48245028898) and [security #48245028855](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/48245028855). See [TEST_REPORT.md](TEST_REPORT.md), [SECURITY_REMEDIATION.md](SECURITY_REMEDIATION.md) and [historical security audit](SECURITY_AUDIT_2026-12-02.md). Recheck the actual release candidate and Code Scanning alert inventory; automated checks alone do not approve distribution.

## Release-gating checklist

- [ ] New candidate build and security workflows pass; review Code Scanning **alerts**, not just job exit status.
- [ ] IT verifies publisher identity, cert custody, revocation, timestamp policy and script/EXE signatures from an independent trust channel.
- [ ] Managed installer and user-context startup validated on supported Windows 11 versions without reference-helper TOCTOU exposure.
- [ ] Protected source/release branches, distinct independent reviewer, controlled signing environment and verifiable artifact provenance.
- [ ] Clean Windows 11 VM/adversarial tests, physical device notification audio/DND/lock/RDP/Explorer, battery and accessibility.
- [ ] EDR and endpoint policy approval, rollback/uninstall and operational/incident ownership.
- [ ] Voluntary pilot with consent and no built-in employee tracking.

Issue [#2: signing and packaging](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/issues/2) and [#3: independent Windows acceptance](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/issues/3) remain **open release blockers**. No automatic release tag or rollout is justified by tidy documentation alone.
