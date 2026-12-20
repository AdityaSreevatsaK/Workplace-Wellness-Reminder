# Project state and maintenance roadmap

**Observed 20 December 2026:** master `7221d889`, v0.3.8, unsigned engineering prototype. Source and automated evidence only; no workplace release, hosted service or GitHub release. Recheck current refs before using this dated checkpoint.

## Vision and evolution

A voluntary, unobtrusive Windows 11 tray reminder for hydration and movement, with minimal resources and no employee tracking. The agreed MVP deliberately avoids accounts, servers, telemetry, privileged services and external runtime packages.

| Milestone | Evidence and lesson |
| --- | --- |
| v0.1 initial MVP | [42b0ebb6](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/42b0ebb6): native scheduler/tray; build and deployment boundaries established. |
| Early v0.3 | [9ecfb678](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/9ecfb678), [821dc7ba](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/821dc7ba): accelerated test mode and resource identity; restored reliable native notifications. |
| Installer hardening | [07468058](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/07468058), [31dc8a67](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/31dc8a67): test install/upgrade/rollback and preserve unrelated registry values; never recreate existing HKCU keys with force. |
| v0.3.4–0.3.5 | [aa620fb7](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/aa620fb7), [cf2a7644](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/cf2a7644): path checks, PE mitigations, file lock instead of predictable mutex, direct menu dispatch instead of external WM_COMMAND, safe DLL search, pinned CI and provenance. Same-user races remain. |
| v0.3.6–0.3.7 | [1afecdca](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/1afecdca), [194343e1](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/194343e1): separate approved artwork, local-clock alignment and Windows-controlled sound. |
| v0.3.8 | [5bdaaaaf](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/5bdaaaaf), [d3ff7787](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/d3ff7787): separated tests/deploy helpers; uninstall retains occupied lock and only removes empty directories; README artwork integrity checks. |

Further history: [decisions](DECISIONS.md), [dated security audit](SECURITY_AUDIT_2026-12-02.md), [test evidence](TEST_REPORT.md). Historical plans in archive are not current instructions. CI failures included SHA-256 checkout compatibility, MSVC annotations/ASan runtime discovery, palette trailing newline and nonempty-directory cleanup. Fix underlying regression and keep failing evidence, rather than suppress checks.

## Capability and verification matrix

| Capability | State |
| --- | --- |
| 45-minute hydration, 60-minute movement, configurable intervals, combined reminders, pause/resume and opt-out | Implemented; automated scheduler checks passed. |
| Local midnight alignment, missed-slot suppression, time/session handling | Implemented; automated coverage; final physical desktop acceptance outstanding. Clock scheduler accepts a fresh boundary within 10 seconds and resamples at most every minute when enabled; Windows delivery is best effort. |
| Approved app/tray and water/stretch icons; notification previews | Implemented; resource and integrity tests passed; earlier interactive banners owner-observed, not final-candidate acceptance. |
| Windows-controlled sound, DND and presentation/session restrictions | Implemented; actual sound and endpoint policies require device testing. No custom tone or vibration. |
| Current-user settings and duplicate launch protection | Implemented; HKCU DWORDs and per-user file lock; automated checks passed. |
| Reference install/detect/upgrade/rollback/uninstall | Implemented and CI-tested for bounded cases; not trusted managed packaging or crash-atomic. Portable EXE does not install or register startup. |
| Signature verifier and CI provenance | Implemented; unsigned rejection and attestation jobs passed. No approved signer, signed package or independent final binary verification. |
| Windows 11 accessibility, workday resource/battery/network tests, EDR/IT sign-off | Pending external acceptance; hosted runner results are not device measurements. |
| Custom haptics/audio, active-time production schedule, historical registry-based test intervals | Haptics/custom audio not supported; active-time production timing superseded; use current `--dev-test` rather than old test overrides. |

## Current evidence and priorities

- Exact source [7221d889](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/7221d8892dd7798d2ce01d4cea2b4814111819d7bbc3997b90cbde33c4d16f2a): [build/test #48245028898](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/48245028898) and [security #48245028855](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/48245028855) succeeded. Code Scanning alert inventory not independently accessible in the connector; do not equate success with zero findings.
- [Dependabot PR #4](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/pull/4) is open at inspection; review actual pinned changes and exact-head checks separately, no automatic merge.
- [Issue #1](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/issues/1): authorised Windows 11 acceptance. [#2](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/issues/2): publisher/signing, managed installer and protected release governance. [#3](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/issues/3): independent adversarial/device review. Master unprotected and rulesets empty at inspection.
- MVP source is feature-complete for its agreed scope. Prioritise these gates, not speculative enhancements. Maintenance: review dependency/security updates, fix evidence-backed regressions and preserve offline/privacy boundaries. Only consider broader features following new owner requirements and an explicit design/security review.
- No cloud storage, network services, data migrations or cross-repository runtime dependency. GitHub Actions produces unsigned test artefacts, not deployments. Release and pilot decisions belong to authorised owner/IT/security reviewers; never publish employee packages as part of ordinary documentation work.

## Documentation map

[PRD](PRD.md) = scope; [architecture](ARCHITECTURE.md) = runtime and trust; [development](DEVELOPMENT.md) = reproducible build/test and troubleshooting; [decisions](DECISIONS.md) = rationale; [test report](TEST_REPORT.md) = dated results; [release review](RELEASE_REVIEW.md) = acceptance authority; [security remediation](SECURITY_REMEDIATION.md) = risk register. Maintain these sources rather than copying their contents into multiple files.
