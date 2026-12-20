<p align="center">
  <img src="assets/readme/app-logo.png" alt="Workplace Wellness Reminder app logo: two pixel-art office workers running" width="128" height="128">
</p>

# Workplace Wellness Reminder

A lightweight, offline **Windows 11** tray app for gentle water and movement reminders. No account, network connection, tracking, background service or administrator access is required.

> **Status:** Unsigned v0.3.8 engineering prototype. Not approved for employee distribution.

## Reminders

| Hydration | Movement |
| :---: | :---: |
| ![Blue glass of water with a droplet](assets/readme/reminder-water.png) | ![Office worker stretching with one arm above his head](assets/readme/reminder-movement.png) |
| Every **45 minutes**, aligned to midnight | Every **60 minutes**, on the hour |
| For example, 8:15 pm, 9:00 pm, 9:45 pm | For example, 8:00 pm, 9:00 pm, 10:00 pm |

*These are previews of the approved notification illustrations, not screenshots of Windows banners. The icons are embedded in the application; the preview PNGs are documentation-only.*

When both reminders are due together, you receive one combined notification. Missed reminders are not replayed after sleep, lock or pause. Windows decides when and how banners appear, including notification sound and Do Not Disturb behaviour.

### Controls

Right-click the tray icon to change reminder intervals, enable or disable either reminder, pause for 15 or 30 minutes, preview the notifications, toggle **Windows-controlled notification sound**, or exit.

Water intervals: **30 / 45 / 60 minutes**. Movement intervals: **45 / 60 / 90 minutes**. The existing two-runner tray icon is unchanged. Vibration and a fixed-length custom tone are not supported.

## Build and test

Requires Visual Studio 2022 C++ tools, CMake and Python 3 (build-time icon generation only).

```powershell
cmake -S . -B build -G "Visual Studio 17 2022" -A x64
cmake --build build --config Release
ctest --test-dir build -C Release --output-on-failure
.\build\Release\WorkplaceWellnessReminder.exe
```

For quick notification testing, exit any existing tray instance and run:

```powershell
.\build\Release\WorkplaceWellnessReminder.exe --dev-test
```

Developer mode uses **30 seconds for water** and **60 seconds for movement**, without changing normal settings. You can also use the tray's preview options immediately. Check **Windows Settings → System → Notifications** if a notification is suppressed.

Running the EXE does **not** install it or configure startup. The scripts in `deploy/` are reference tools for explicitly authorised testing, **not** an enterprise installer. See [pilot instructions](deploy/README-PILOT.md). Never bypass SmartScreen or workplace security controls.

## Documentation

- [Project state and roadmap](docs/PROJECT_STATE.md) and [agent instructions](AGENTS.md)
- [Architecture](docs/ARCHITECTURE.md) and [development/testing](docs/DEVELOPMENT.md)
- [Product requirements](docs/PRD.md) and [design decisions](docs/DECISIONS.md)
- [Test evidence](docs/TEST_REPORT.md) and [security remediation](docs/SECURITY_REMEDIATION.md)
- [IT release checklist](docs/RELEASE_REVIEW.md) and [vulnerability reporting](SECURITY.md)

[Build CI](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/workflows/build.yml) · [Security CI](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/workflows/security.yml)

**Before any employee pilot:** IT-approved signing and managed deployment, protected release governance, and independent Windows 11/endpoint-security acceptance are still required. See [issue #2](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/issues/2) and [issue #3](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/issues/3).
