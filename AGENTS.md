# Agent guidance

This repository is a **generic Windows wellness reminder prototype**, not an authorised employer distribution channel.

## Source of truth

1. Review README.md, docs/PRD.md, docs/DECISIONS.md and docs/TEST_REPORT.md.
2. Inspect the current C++ source, PowerShell scripts, tests and CI before changes.
3. Default branch: master. Prefer one meaningful consolidated commit per cohesive change.

## Guardrails

- Keep the application local-only and low-overhead. No cloud service, telemetry, employee monitoring, network traffic, administrator privileges or privileged Windows service.
- Never commit employer or client information, secrets, private pilot data or measurements that identify individuals.
- Treat the repository as public. Do not claim IT approval, Windows compatibility, notification quality or measured performance without evidence.
- Respect locked sessions, system sleep and Windows notification policies. Do not bypass presentation or Do Not Disturb modes.
- Require a clear MVP justification and tests for new features.

## Quality gates

- Compile and run CTest on Linux CI, and compile the full Win32 application on Windows x64 CI.
- Manually validate notification appearance, lock/unlock, sleep, first sign-in, tray usability, accessibility and uninstall on an approved Windows 11 test laptop.
- Record actual RAM, CPU, installed size and startup measurements before any enterprise rollout.
- Build artefacts are unsigned prototypes. No automated employee deployment.

## Developer test mode

- The only accepted optional launch argument is `--dev-test`. It accelerates notifications to 30/60 seconds without persisting those periods or changing the normal 45/60-minute defaults.
- Keep unit tests on simulated monotonic time. Do not replace production intervals with short values.
- Generic icons use a native in-memory drawing path; no company-logo or branding assets.

## Approved app icon (v0.3.1)

- The owner approved the **pixel-art** two-runner badge: man and woman in matching formal trousers, shirts and ties. Do not replace it with simplified silhouettes or vector-cartoon art.
- Its compact authoritative source is `assets/pixel-runners.palette.b64`; `tools/generate_icon.py` generates the Windows ICO at build time.
- CI checks a SHA-256 checksum of the source pixels in `tests/test_icon_asset.py`. Do not regenerate art without explicit owner direction.
- Keep distinct water/movement reminder icons, no additional runtime dependencies and no employer logo.

## Notification regression and startup feedback

- v0.3.2 restores NIIF_INFO and removes custom notification balloon icons, while preserving the approved pixel-art application/tray icon. Do not confuse tray identity with notification content.
- Keep auto-reminders silent when blocked by OS/session policy. Test and Status actions may provide diagnostic dialogues when explicitly selected.
- Launching the EXE is not installing the application. The per-user install helper confirms completion after copy and HKCU Run verification, with -Quiet for IT automation. Do not auto-install.

## Pilot packaging

- CI produces two distinct **unsigned** artefacts: portable EXE, and pilot package with scripts and guide. Neither is an organisation-approved installer.
- Do not introduce execution-policy bypasses, embedded signing credentials or automatic employee deployment.
- Test installation + HKCU startup + uninstall only in an isolated Windows CI runner; separately validate graphical confirmation on an approved interactive Windows 11 device.

## v0.3.3 installation hardening and quality gates

- The per-user install scripts now use a registry ownership marker, SHA-256 integrity checks, staged same-directory replacement and best-effort rollback. No Windows service or admin privileges.
- The uninstaller **never terminates processes**. It refuses removal when the verified installed EXE is running, its hash is altered, or ownership cannot be established. Never use a process-name-only kill or recursive deletion of unknown files.
- Prior pilot scripts did not create an ownership marker. Do not auto-adopt or overwrite legacy installations. Any migration must be explicit and IT reviewed.
- Exercise failure/rollback, tampering, same-named unrelated processes, installation detection and uninstall in isolated Windows CI. Preserve `--dev-test` behaviour and the approved pixel-art icon.
- CI imports/static-analysis checks are partial security evidence. Do not claim absence of network behaviour or vulnerability solely from static DLL imports; independent security review and endpoint testing remain outstanding.
- Build artefacts are unsigned, with build SHA-256 and source commit in the pilot package. Signing and distribution are external approval gates.

## Registry safety regression

- Microsoft's PowerShell `New-Item -Force` can overwrite an existing registry key and **clear its unrelated values**. Use `Ensure-RegistryKey` or equivalent existence checks before creating keys; never unconditionally recreate `HKCU:\Software\Microsoft\Windows\CurrentVersion\Run`.
- v0.3.3 CI validates unrelated startup-entry preservation during installation, rollback, upgrade and uninstall. Do not remove that regression test.

## Security audit v0.3.4

- Windows timer creation must be checked for failure. Do not allow the app to stay running silently without a reminder timer; recover a temporarily unavailable tray after Explorer restart.
- Installer/uninstaller must refuse reparse-point app paths and must preserve unknown preferences/registry subkeys. Never perform recursive removal of `HKCU:\Software\WorkplaceWellnessReminder` or delete future-version data.
- `-ExpectedSha256` is only useful against tampering when the expected digest was obtained from a **trusted independent source**. Never conflate it or BUILD-INFO.txt with Authenticode trust.
- Build security mitigations (CFG/ASLR/DEP), immutable GitHub Action revisions and PR artefact restrictions are required automated gates.
- See `docs/SECURITY_AUDIT_2026-12-02.md`. No pilot/distribution without IT approval.

- Use a Node.js 24 supported, SHA-pinned upload-artifact release. Node.js 20 actions are deprecated on hosted runners. Pinning a moving major tag is not sufficient.

- CI checkouts use the SHA-pinned Node.js 24-based checkout v7.0.1 and set `persist-credentials: false`; do not persist read-only tokens into untrusted build steps.

## Independent security assessment remediation (v0.3.5)

- Preserve the original `--dev-test` mode, lightweight native Windows behaviour, zero telemetry and zero app-originated network calls.
- Do not reinstate fixed named-mutex single-instance checking or `WM_COMMAND`-driven settings mutation/exit. The new file lock is not a security boundary against a same-user hostile process.
- Keep `SetDefaultDllDirectories(LOAD_LIBRARY_SEARCH_SYSTEM32)` unless a documented, reviewed dependency requires an explicit safe path.
- Installer ancestor reparse checks and optional signer thumbprint are **defence in depth** only. They do not eliminate TOCTOU or authenticate the unsigned installer scripts. Release packaging must be chosen and verified by IT.
- Do not enable a signing secret in untrusted PR CI. Provenance attestation is not Authenticode signing. Never describe unsigned build artefacts as organisation-approved or safe to deploy.
- Verify `docs/SECURITY_REMEDIATION.md` and `docs/TEST_REPORT.md` before declaring any issue closed. CodeQL, Windows-native ASan, PSScriptAnalyzer and provenance gates must actually pass.

## Owner-approved water and movement reminder visuals (v0.3.6)

- The latest pre-existing stretching-worker and water-glass/droplet pixel-art images are approved for the **notification icon**, separate from the two-runner app/tray icon. Do not create or substitute new artwork.
- Source files: `assets/pixel-stretch.palette.b64`, `assets/pixel-water.palette.b64`. These are deterministic, compact pixel/alpha snapshots of the approved images. The Python standard-library icon generator creates embedded ICO resources at build time.
- `src/WindowsApp.cpp` uses `NIIF_USER | NIIF_LARGE_ICON` and `hBalloonIcon`, and falls back to `NIIF_INFO` if necessary; live reminders and user-triggered previews share the same notification path.
- Windows toast presentation is controlled by the OS. Never claim screenshot-level appearance from headless CI tests. Verify in an interactive Windows 11 session through the two existing preview-menu actions.
- Simultaneous hydration+movement events intentionally keep the single combined information notification to avoid multiple disruptive alerts.

## Clock-aligned reminders and sound policy (v0.3.7)

- Normal reminders are anchored to local midnight. 60-minute intervals are on the hour, including 9:00 pm; 45-minute intervals are 00:00, 00:45, 01:30 and so forth. Do not revert to launch-relative timers in normal mode.
- Only the developer test mode retains elapsed-monotonic 30/60-second countdowns. Test the timing logic independently.
- No missed reminders after launch, lock/sleep/resume, pause, quiet time or wall-clock changes. Normal mode may use one low-cost clock check per minute for time changes.
- NIIF_NOSOUND must be conditional on the saved SoundEnabled preference. Never call PlaySound, Beep or any independent custom audio that could bypass Windows sound and Do Not Disturb settings.
- Preserve approved water/stretch icons, original app icon, zero network/telemetry and IT signing/distribution gates.
- Vibration and exact custom-tone duration are unsupported with the existing notification-area API. Do not claim otherwise.
