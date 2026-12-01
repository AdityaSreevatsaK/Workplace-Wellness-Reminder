# Architecture decisions (MVP v0.1)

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
