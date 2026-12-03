# Workplace Wellness Reminder

A small, offline Windows 11 tray utility that gently prompts hydration and movement. It runs as the current user, needs no cloud, account, telemetry, administrator rights or background service.

**Status:** unsigned v0.3.8 engineering prototype. **Not authorised for employee deployment.** CI verifies engineering behaviour, not publisher identity or organisation-specific security policies.

## What it does

| | Water | Movement |
| --- | --- | --- |
| Default | Every 45 minutes, aligned to local midnight | Every 60 minutes, on the hour |
| Examples | 20:15, 21:00, 21:45 | 20:00, 21:00, 22:00 |
| Other choices | 30 / 45 / 60 minutes | 45 / 60 / 90 minutes |
| Icon | Approved glass-and-droplet artwork | Approved stretching-worker artwork |

When both fall due together, Windows receives **one** combined notification. Missed reminders are not queued after sleep, lock, pause, or Do Not Disturb. Windows controls the exact banner timing, appearance and notification sound.

Right-click the tray icon to change intervals, pause for 15/30 minutes, disable either reminder, toggle **Windows-controlled notification sound**, preview each reminder, inspect status or exit. The familiar two-runner pixel-art **app/tray icon** remains unchanged. Vibration and a fixed-duration custom tone are **not** implemented.

## Test locally

Build with Visual Studio 2022 C++ tools, CMake and build-time Python 3:

~~~powershell
cmake -S . -B build -G "Visual Studio 17 2022" -A x64
cmake --build build --config Release
ctest --test-dir build -C Release --output-on-failure
.\build\Release\WorkplaceWellnessReminder.exe
~~~

For rapid UI checks, first exit the existing tray instance, then run:

~~~powershell
.\build\Release\WorkplaceWellnessReminder.exe --dev-test
~~~

Developer mode uses **30 seconds (water) / 60 seconds (movement)**, without changing normal timing or saved intervals. For immediate manual checks, use **Preview hydration reminder** and **Preview movement reminder**. System Settings → Notifications controls whether Windows shows or sounds them.

**Starting the EXE is not installation.** The separate per-user scripts in `deploy/` are only for approved testing, not an enterprise-grade installer. Do not bypass SmartScreen or organisation policy. See [pilot instructions](deploy/README-PILOT.md).

## Repository guide

| Path | Responsibility |
| --- | --- |
| `src/` | C++ Win32 tray/notifications, elapsed test scheduler and clock-aligned production scheduler |
| `assets/` | Approved compact pixel-art icon sources and Windows manifest |
| `tests/` | Pure C++/Python checks, native resource tests; `tests/windows/` for isolated Windows CI integration |
| `tools/` | Build-time icon/PE tooling and optional resource measurement |
| `deploy/` | Current-user reference install, detect, uninstall and signature verification, plus package guide |
| `.github/workflows/` | Build, CodeQL, static analysis and unsigned prototype provenance |
| `docs/` | Product requirements, architecture, development, verified test evidence, decisions and IT release gates |

The compiled app does **not** need Python, external images, network connectivity or a redistributable installer service.

## Documentation and security

Read [architecture](docs/ARCHITECTURE.md), [product requirements](docs/PRD.md), [development/testing](docs/DEVELOPMENT.md), [test evidence](docs/TEST_REPORT.md), [security remediation](docs/SECURITY_REMEDIATION.md) and [IT release gates](docs/RELEASE_REVIEW.md). Architectural decision history is in [DECISIONS.md](docs/DECISIONS.md).

For vulnerability reports, use [SECURITY.md](SECURITY.md) rather than publishing sensitive details in issues.

**Release blockers remain:** IT-authorised Authenticode signing, trusted managed installation (the PowerShell helper has same-user race limits), protected release governance and independent Windows 11/EDR/VM acceptance. [Signing/deployment issue #2](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/issues/2) and [device/security issue #3](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/issues/3) are intentionally open. There is no employee rollout or claim of zero vulnerabilities.

## Current CI baseline

[Build and test](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/workflows/build.yml) · [Security analysis](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/workflows/security.yml)

**v0.3.8 cleanup verified:** [Build and test #47164257009](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/47164257009) and [Security analysis #47164256933](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/47164256933) passed. This includes the documentation restructure, test relocations and safer instance-lock uninstall. Verify the latest Actions status after any later repository change. Artefacts are unsigned, time-limited engineering outputs, not signed releases.
