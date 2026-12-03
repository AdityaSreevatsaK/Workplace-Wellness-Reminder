# Architecture decisions (MVP v0.2)

## ADR-001: Native C++17 Win32 utility

**Status:** provisional until Windows 11 validation.

Chosen: a hidden Win32 message window, an event-driven one-shot timer, notification-area icon and session/power messages. Scheduler is portable C++17.

Alternatives considered:
- C# / .NET: easier Windows development, but brings managed runtime dependency and potentially higher private memory.
- WinUI / Windows App SDK: modern notification APIs, but additional runtime and packaging complexity.
- Electron: disproportionate overhead for two timers and tray menu.
- Rust / Go native: viable, but further integration complexity is not justified without measured benefits.

**Risk:** legacy notification-area information balloons might not provide the expected Windows 11 banner experience. Verify on a real device before choosing a modern notification implementation.

## ADR-002: No service, network or telemetry

**Status:** accepted.

- Run in the signed-in user's interactive session. Do not request elevation.
- Local settings in HKCU. No central tracking, cloud dependency, network calls or behaviour logging.
- Do not override Windows Do Not Disturb, presentation modes or enterprise policy.
- IT-managed deployment must be reviewed and approved separately.

## ADR-003: Active-time countdowns, not clock-time alerts

**Status:** accepted.

- Use a monotonic clock for intervals.
- Lock/disconnect/suspend freezes active countdown; unlock/reconnect/resume continues remaining time.
- Manual pause restarts a full interval once the pause ends; no stale backlog or immediate notifications.
- No repeated polling; timers are armed only for the next relevant event.

## ADR-004: Deployment remains a controlled pilot

**Status:** accepted.

- CI publishes an unsigned artefact for verification, never auto-installs on employee machines.
- Per-user install/uninstall scripts are a reference implementation, not a managed release.
- Signing, packaging, IT review, endpoint security, adoption and performance must be validated before organisation-wide use.

## ADR-005: Developer test mode, not a configurable production interval

**Status:** accepted for v0.2.

- Launch with `--dev-test` for water reminders at 30 seconds and movement reminders at 60 seconds.
- The scheduler's test profile is in-memory only; persisted user interval settings stay intact.
- Visibly label the mode in the tray menu/tooltip and disable normal interval selection while it is active.
- Simulated-clock unit tests verify long production intervals without sleeping for 45 or 60 minutes.
- Do not include the flag in installed startup entries or IT-managed deployment.

## ADR-006: Draw simple icons in memory

**Status:** provisional until visual verification on Windows 11.

- Native Shell_NotifyIconW notifications remain unchanged, using a water-glass glyph and walking-person glyph with different colours.
- Two 32-pixel icons are rendered once at startup, without image assets, runtime dependencies or company branding.
- Notification icon handling uses NIIF_USER when an icon is available and falls back to NIIF_INFO when not.
- Actual appearance depends on the Windows notification implementation and must be checked on a target laptop.
- Do not invent or transform an employer logo until its use is explicitly approved.

## ADR-007: Build-time icon and version resources (v0.3)

**Status:** implemented in source; Windows CI and visual acceptance required.

- Embed an original two-runner application symbol and standard `VS_VERSION_INFO` resource. Preserve different hydration and movement reminder icons.
- Generate a multi-resolution ICO using a build-time Python standard-library script; no image libraries or Python runtime are deployed with the executable.
- Embed one explicit `asInvoker` Windows manifest, disabling the MSVC-generated duplicate.
- Do not claim a legal or organisational publisher using `CompanyName` without approval. Only Authenticode signing can assert certificate-backed publisher identity, and it does not guarantee SmartScreen reputation.
- Keep the utility offline, event-driven, single-process and IT-approval gated.

## ADR-008: Approved pixel-art icon (v0.3.1)

**Status:** accepted; automated binary integration and Windows visual verification required.

- Replace the disliked programmatically drawn two-silhouette app identity with the approved pixel-art two-runner badge: a man and woman wearing formal trousers, shirts and ties.
- Retain a compact 96-pixel, 48-colour, transparent palette representation of the approved icon as `assets/pixel-runners.palette.b64`. This is an optimised icon derivative, not the original full-resolution PNG.
- Build a 16/32/48/256-pixel Windows ICO using a deterministic standard-library-only build tool. No runtime processing or additional dependencies.
- Remove the obsolete procedural SVG and test the source checksum so it cannot silently revert.
- Preserve distinct water and movement notification icons. Keep code signing and SmartScreen trust separate from visual design.

## ADR-009: Restore standard Windows notification icon and expose diagnostics (v0.3.2)

**Status:** implemented in source, pending Windows visual verification.

- Separate application identity from notification content: preserve approved pixel-art ICO for Explorer and tray; use reliable standard `NIIF_INFO` for reminder notifications, rather than custom `NIIF_USER` `hBalloonIcon` graphics.
- Existing short water/movement messages remain distinct. Avoid modern notification frameworks and any new runtime dependencies until justified by verified behaviour.
- Expose **Status and diagnostics** only from the tray. Normal reminders stay non-modal and respect Windows quiet/presentation/lock restrictions. Do not promise the banner appeared merely because Shell_NotifyIcon returned success.
- Per-user installer verifies startup registration and gives an explicit success confirmation when interactive, with a `-Quiet` option for authorised IT automation. Launching an extracted EXE remains portable, with no installation.

## v0.3.6: Separate water and stretching reminder icons

**Decision:** Incorporate the two already-approved, latest pixel-art graphics into Windows notification **balloon icon** resources. Do not replace the previously approved two-runner executable/tray icon.

**Implementation:** Use `NOTIFYICONDATAW.hBalloonIcon` with `NIIF_USER | NIIF_LARGE_ICON` for water and movement. The same path services timed reminders and user-selected tray-menu previews; keep a stock information-icon fallback. Keep combined due events to a single notification to minimise disruption.

**Constraints:** Build-time deterministic conversion only, no new runtime Python/PIL dependency, external image files, telemetry, network requests or elevation. Windows ultimately decides how its notification UI renders, so manual desktop verification is required.

## ADR-010: Clock-aligned reminders and Windows-managed sound (v0.3.7)

**Status:** implemented in source, pending live Windows 11 timing and audio verification.

- The owner requested reminders such as **9:00 pm exactly on the clock**, rather than N minutes after installing or starting the process. This supersedes ADR-003 in normal mode only.
- Normal slots are anchored to local midnight: 60 minutes on the hour, 45 minutes from 00:00, and user-selectable 30/60/90-minute intervals likewise aligned. The developer-only 30/60-second elapsed-time profile remains intact.
- A pure C++ clock helper consumes each due slot once, avoids backlog after lock/sleep/pause and prevents clock-backward/DST duplicate alerts. Windows timers are best-effort, not real-time.
- Let Windows play its configured notification audio when the app sound toggle is enabled. Remove NIIF_NOSOUND only for that choice; do not play audio independently because that could bypass per-app sound preferences or Do Not Disturb.
- Windows controls sound style and duration. Exact half-second monotone audio and vibration are not guaranteed by the existing Shell_NotifyIcon API.
- Preserve the original water/stretch/tray artwork and offline, standard-user security properties.
