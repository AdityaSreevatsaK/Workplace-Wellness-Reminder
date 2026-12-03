# Agent instructions

This is a public, **unsigned and unauthorised-for-workplace-use** Windows 11 wellness reminder prototype. Read `README.md`, `docs/ARCHITECTURE.md`, `docs/PRD.md`, `docs/SECURITY_REMEDIATION.md` and `docs/TEST_REPORT.md` before editing. Default branch: `master`. Prefer one meaningful commit per cohesive change; do not create repetitive micro-commits.

## Boundaries

- Preserve offline, native C++17 Win32, standard-user operation. No service, elevation, network calls, AI, telemetry, user activity logging or employer/client branding.
- Water defaults to 45-minute **local-midnight-aligned** slots; movement defaults to 60-minute on-hour slots. `--dev-test` retains monotonic 30s/60s timing only. Suppress missed/backlogged reminders after lock, sleep, pause and clock changes.
- Honour Windows notification state, Do Not Disturb, presentation/quiet time and per-user sound preferences. Never bypass OS audio policies with direct `PlaySound` or `Beep`. No vibration claim.
- Keep approved two-runner main icon and distinct approved water/stretch icons: `assets/pixel-*.palette.b64`. Do not regenerate artwork. Source is deterministic; embedded via build-time Python standard-library tooling.
- Protect local file lock and native tray-menu message handling. Do not reintroduce predictable named mutex or remote-postable `WM_COMMAND` settings mutations.
- All release scripts remain **reference only** in `deploy/`; CI integration tests belong in `tests/windows/`. Preserve their failure handling, ownership/hash verification and refusal to terminate other processes. PowerShell path checks cannot eliminate same-user TOCTOU.
- Keep code signing, release keys, employee deployment and publisher claims outside this repository's unsigned CI. Never bypass SmartScreen or EDR. GitHub provenance does not replace Authenticode.

## Test requirements

- Linux CTest and Python icon/PE fixtures; Clang ASan/UBSan.
- Windows x64 build, resource and scheduler tests, MSVC /analyze, PE mitigations/import check, installer/detection/rollback and related-process regressions, Windows ASan, process probe and package checks.
- CodeQL and PSScriptAnalyzer. CI configuration uses SHA-pinned Actions, read-only checkout tokens, scoped provenance permissions and no binary upload from ordinary PRs.
- Real Windows 11 notification audio/visual, sign-in, lock/sleep/Explorer/RDP, accessibility, energy and security policy checks are **not** proven by hosted CI. Never invent those results.

Maintain the short canonical docs and append evidence to `docs/TEST_REPORT.md` when a run passes. Keep independent IT/security blockers open in issues #2 and #3. Never describe an unsigned build as an approved distribution.

- Treat the GitHub branch governance as an **external release gate**: CODEOWNERS alone does not protect `master`. The owner/admin must enable protections and independent review before any signed release. Grouped Dependabot Actions PRs are for controlled dependency refresh, not auto-merging.
