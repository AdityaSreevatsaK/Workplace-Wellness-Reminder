# Project state and maintenance roadmap

**Observed 24 December 2026:** master [2612557](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/2612557a76da634b5aa0edc8e849efe98ef485cec672283f4adbeda55c69af2b), v0.3.8, unsigned engineering prototype, not approved for workplace use. Source and automated evidence only; no workplace release, hosted service or GitHub release. Recheck current refs before using this dated checkpoint.

## Vision and evolution

A voluntary, unobtrusive Windows 11 tray reminder for hydration and movement, with minimal resources and no employee tracking. The agreed MVP deliberately avoids accounts, servers, telemetry, privileged services and external runtime packages.

| Milestone | Evidence and lesson |
| --- | --- |
| v0.1 initial MVP | [42b0ebb6](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/42b0ebb6): native scheduler/tray; build and deployment boundaries established. |
| v0.2.0 | [9ecfb678](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/9ecfb678): accelerated test mode and distinct reminder icons. |
| v0.3.0–0.3.2 | [5faf3461](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/5faf3461), [5634af32](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/5634af32), [821dc7ba](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/821dc7ba): embedded icon, version details and manifest; approved two-runner icon; reliable native notifications restored. |
| v0.3.3 installer hardening | [07468058](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/07468058), [31dc8a67](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/31dc8a67): test install/upgrade/rollback and preserve unrelated registry values; never recreate existing HKCU keys with force. |
| v0.3.4–0.3.5 | [aa620fb7](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/aa620fb7), [cf2a7644](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/cf2a7644): path checks, PE mitigations, file lock instead of predictable mutex, direct menu dispatch instead of external WM_COMMAND, safe DLL search, pinned CI and provenance. Same-user races remain. |
| v0.3.6–0.3.7 | [1afecdca](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/1afecdca), [194343e1](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/194343e1): separate approved artwork, local-clock alignment and Windows-controlled sound. |
| v0.3.8 | [983a2971](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/983a2971): tests separated from deploy helpers. [ec126a9f](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/ec126a9f), [5bdaaaaf](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/5bdaaaaf): uninstall retains an occupied lock and removes only empty directories. [ddf82f90](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/ddf82f90), [cc1fdab1](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/cc1fdab1), [d3ff7787](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/d3ff7787): README artwork with integrity checks. |
| v0.3.8 fixes, 24 December 2026 (version unchanged) | [72c00858](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/72c00858) ([#6](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/pull/6)): CodeQL before merging and stricter CI tests. [7d94c4d1](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/7d94c4d1) ([#7](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/pull/7)): clock rollback, tray recovery, slow sign-in and `--dev-test` preferences. [18aa1b1c](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/18aa1b1c) ([#8](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/pull/8)): version detection, staged-file verification and uninstall with a missing EXE. [2612557a](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/2612557a) ([#4](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/pull/4)): CodeQL action update. |

Further history: [decisions](DECISIONS.md), [dated security audit](SECURITY_AUDIT_2026-12-02.md), [test evidence](TEST_REPORT.md). Historical plans in archive are not current instructions. CI failures included SHA-256 checkout compatibility, MSVC annotations/ASan runtime discovery, palette trailing newline and nonempty-directory cleanup. Fix underlying regression and keep failing evidence, rather than suppress checks.

## Capability and verification matrix

| Capability | State |
| --- | --- |
| 45-minute hydration, 60-minute movement, configurable intervals, combined reminders, pause/resume and opt-out | Implemented; automated scheduler checks passed. |
| Local midnight alignment, missed-slot suppression, time/session handling | Implemented; automated coverage; final physical desktop acceptance outstanding. Clock scheduler accepts a fresh boundary within 10 seconds and resamples at most every minute when enabled; reminders resume after a clock rollback of more than 75 minutes. Windows delivery is best effort. |
| Approved app/tray and water/stretch icons; notification previews | Implemented; resource and integrity tests passed; earlier interactive banners owner-observed, not final-candidate acceptance. |
| Windows-controlled sound, DND and presentation/session restrictions | Implemented; actual sound and endpoint policies require device testing. No custom tone or vibration. |
| Current-user settings and duplicate launch protection | Implemented; HKCU DWORDs and per-user file lock; automated checks passed. `--dev-test` never saves preferences. |
| Reference install/detect/upgrade/rollback/uninstall | Implemented and CI-tested for bounded cases. Detection needs an expected version, which CI stamps into the packaged script. Not trusted managed packaging or crash-atomic. Portable EXE does not install or register startup. |
| Signature verifier and CI provenance | Implemented; unsigned rejection and attestation jobs passed. No approved signer, signed package or independent final binary verification. |
| Windows 11 accessibility, workday resource/battery/network tests, EDR/IT sign-off | Pending external acceptance; hosted runner results are not device measurements. |
| Custom haptics/audio, active-time production schedule | Haptics/custom audio not supported; active-time production timing superseded by clock alignment. |

### Known limits

- A clock rollback of 75 minutes or less, such as some time zone changes, can still delay reminders until local time catches up.
- Validly signed and wrong-signer files are untested, because no signed build exists.
- The desktop checks listed in [#7](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/pull/7) have not been done: tray icon after a display scaling change and an Explorer restart, slow sign-in, and saved preferences after `--dev-test`.

## Current evidence and priorities

- Exact source [2612557](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/2612557a76da634b5aa0edc8e849efe98ef485cec672283f4adbeda55c69af2b): [build/test #51554049776](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/51554049776) and [security #51554049750](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/51554049750) succeeded, including CodeQL and attestation. See the [test report](TEST_REPORT.md#24-december-2026-reliability-and-ci-fixes) for earlier runs.
- Code Scanning on 24 December 2026: one alert recorded, `cpp/integer-multiplication-cast-to-long` in `src/ClockAlignedSchedule.cpp`. It was open on `7221d889`, was fixed without suppression by [#7](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/pull/7), and was marked fixed when the list was last read, on `18aa1b1c`; no others were listed. Recheck the alert list for each candidate, because a successful job does not mean zero findings.
- [Dependabot PR #4](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/pull/4) was merged on 24 December 2026 as [2612557](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/commit/2612557a76da634b5aa0edc8e849efe98ef485cec672283f4adbeda55c69af2b). It updated the CodeQL action from 4.39.5 to 4.39.7, which fixes GHSA-r4rr-x8p7-qv2x. No automatic merge.
- [Issue #1](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/issues/1): authorised Windows 11 acceptance. [#2](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/issues/2): publisher/signing, managed installer and protected release governance. [#3](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/issues/3): independent adversarial/device review. Master was unprotected with no rulesets when last checked on 20 December 2026.
- MVP source is feature-complete for its agreed scope. Prioritise these gates, not speculative enhancements. Maintenance: review dependency/security updates, fix evidence-backed regressions and preserve offline/privacy boundaries. Only consider broader features following new owner requirements and an explicit design/security review.
- No cloud storage, network services, data migrations or cross-repository runtime dependency. GitHub Actions produces unsigned test artefacts, not deployments. Release and pilot decisions belong to authorised owner/IT/security reviewers; never publish employee packages as part of ordinary documentation work.

## Documentation map

[PRD](PRD.md) = scope; [architecture](ARCHITECTURE.md) = runtime and trust; [development](DEVELOPMENT.md) = reproducible build/test and troubleshooting; [decisions](DECISIONS.md) = rationale; [test report](TEST_REPORT.md) = dated results; [release review](RELEASE_REVIEW.md) = acceptance authority; [security remediation](SECURITY_REMEDIATION.md) = risk register. Maintain these sources rather than copying their contents into multiple files.
