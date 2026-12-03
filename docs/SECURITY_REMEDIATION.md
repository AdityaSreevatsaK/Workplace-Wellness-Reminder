# Security remediation register

**Review basis:** independent v0.3.4 research and subsequent v0.3.5–0.3.7 engineering hardening. **Candidate:** v0.3.8, unapproved for workplace release. This is an evidence register, not a claim that the software has no vulnerabilities.

| Threat / concern | Mitigation or current disposition |
| --- | --- |
| Unsigned executable and scripts | **Release blocker:** obtain an IT-approved signing identity and verify all distributed files before a workplace pilot. No signing keys in CI. |
| Same-user reparse/TOCTOU in reference PowerShell install | Best-effort ancestor checks and hash/ownership validation; **release blocker:** managed installation must replace race-prone scripts. |
| Predictable named mutex and spoofable WM_COMMAND | Replaced with a per-user file lock and direct menu dispatch; isolated CI injection regression. Same-user denial of service is still possible. |
| DLL search/order hijacking | System32-only DLL search policy, direct PE import validation and binary security mitigation flags. Independent dynamic VM/EDR test remains. |
| Incomplete C++/PowerShell scanning | MSVC /analyze, CodeQL C++, Clang/Linux ASan/UBSan, Windows ASan, PSScriptAnalyzer. Review actual Code Scanning alert state separately. |
| CI dependency and provenance risk | SHA-pinned Actions, read-only checkout, no ordinary PR binary uploads, scoped main-branch attestation. GitHub governance and release keys need owner/IT control. |
| Installer damage/data loss | Reject unknown/modified files, refuse running installed executable, preserve unknown HKCU data, test injected rollback. Sudden-loss transactions are not atomic. |
| OS notification/audio policies | Check Windows user-notification state, session/power status, respect quiet time and use OS-managed sound only. Real-device policy tests remain. |
| False security or performance claims | Automated CI cannot prove no exploits, sound UX, DND suppression across enterprise policies, energy impact or IT approval. |

**Open work:** [trusted publisher/installer issue #2](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/issues/2), [real Windows security/UX acceptance #3](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/issues/3). For the dated original review, see [SECURITY_AUDIT_2026-12-02.md](SECURITY_AUDIT_2026-12-02.md). For test results, see [TEST_REPORT.md](TEST_REPORT.md).

The current release remains an unsigned prototype and must not be promoted to production without an independent, documented IT/security decision.
