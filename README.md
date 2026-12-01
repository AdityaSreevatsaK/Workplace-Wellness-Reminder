# Workplace Wellness Reminder

A lightweight, offline-first **Windows 11** background utility for optional water and movement reminders.

> **Status: unsigned MVP prototype.** Not approved for workplace deployment. The repository is public and contains no employer/client material.

## MVP behaviour

- Water reminder every **45 active minutes** by default; movement reminder every **60 active minutes**.
- One tray icon and native Windows notifications, without a large application window.
- Adjustable water interval (30/45/60 minutes) and movement interval (45/60/90 minutes).
- Pause for 15 or 30 minutes, resume, disable either reminder, and test notifications.
- Countdown stops when the session locks/disconnects or the computer sleeps. No backlog on resume.
- Honour Windows notification state, Do Not Disturb and presentation/full-screen activity.
- Automatic sign-in startup only after approved per-user installation.
- Local HKCU preferences. **No network, telemetry, tracking, AI, cloud backend or administrator requirement.**

## Engineering approach

Native C++17, a hidden Win32 message window, a system-tray icon and an event-driven Windows timer. Portable reminder logic is tested independently of Windows.

### Windows build (Visual Studio 2022 C++ tools)

```powershell
cmake -S . -B build -G "Visual Studio 17 2022" -A x64
cmake --build build --config Release
ctest --test-dir build -C Release --output-on-failure
# build\Release\WorkplaceWellnessReminder.exe
```

Run directly to test, then right-click the tray icon, which may be behind **Show hidden icons**. Choose **Test notification**. Notification appearance depends on Windows settings and enterprise policy.

A GitHub Actions workflow builds the Windows x64 executable and portable Linux tests and uploads an **unsigned** Windows artefact. It does not deploy software.

### Installation (only after IT approval)

```powershell
.\deploy\Install-CurrentUser.ps1 -ExecutablePath .\build\Release\WorkplaceWellnessReminder.exe
.\deploy\Uninstall-CurrentUser.ps1
```

Scripts use the current user's profile and HKCU sign-in startup key. They are reference helpers, **not** an IT-managed deployment mechanism, signed installer or atomic updater.

## Verification

The portable C++ core passes unit tests with GCC and Clang/ASan/UBSan in the development environment. **Windows native compilation, notification UX, installation, accessibility, sleep/lock behaviour, actual CPU and RAM use, binary size and battery impact still need target-device verification.**

Suggested engineering targets, not measured facts: near-zero idle CPU and ideally under 10 MiB private working set. A local process-only sampler is in `deploy/Measure-Resources.ps1`.

## Documentation

- [Product requirements](docs/PRD.md)
- [Architecture and decisions](docs/DECISIONS.md)
- [Test and verification status](docs/TEST_REPORT.md)
- [IT security review checklist](docs/IT_REVIEW.md)
- [Agent guidance](AGENTS.md)

**Boundaries:** macOS, automatic updates, presentation-mode overrides, employee tracking, backend services and organisation-wide deployment are outside v0.1. Only approved, non-confidential observations should be used in career evidence. No user data or employee measures should be committed to this repository.
