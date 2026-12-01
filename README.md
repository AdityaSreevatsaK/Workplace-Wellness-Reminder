# Workplace Wellness Reminder

A lightweight, offline-first **Windows 11** background utility for optional water and movement reminders.

> **Status: unsigned v0.3 engineering prototype.** Not approved for workplace deployment. The repository is public and contains no employer/client material.

## MVP behaviour

- Water reminder every **45 active minutes** by default; movement reminder every **60 active minutes**.
- One tray icon and native Windows notifications, without a large application window.
- Adjustable water interval (30/45/60 minutes) and movement interval (45/60/90 minutes).
- Pause for 15 or 30 minutes, resume, disable either reminder, and preview both notifications.
- Distinct lightweight in-memory water-glass and walking-person notification icons.
- A dedicated two-runner application icon (Explorer/tray) embedded in the Windows executable, created deterministically at build time from Python standard-library code; the installed application requires no Python.
- Windows file metadata and a standard-user `asInvoker` manifest. **These do not sign or establish SmartScreen reputation.**
- Explicit developer-only short-interval mode for testing: water **30 seconds**, movement **60 seconds**. Normal preferences remain unchanged.
- Countdown stops when the session locks/disconnects or the computer sleeps. No backlog on resume.
- Honour Windows notification state, Do Not Disturb and presentation/full-screen activity.
- Automatic sign-in startup only after approved per-user installation.
- Local HKCU preferences. **No network, telemetry, tracking, AI, cloud backend or administrator requirement.**

## Engineering approach

Native C++17, a hidden Win32 message window, a system-tray icon and an event-driven Windows timer. Portable reminder logic is tested independently of Windows.

### Windows build (Visual Studio 2022 C++ tools)

A Python 3 interpreter is used **only while building** to generate `wellness.ico`. There is no Python, external image library or full desktop framework in the executable.

```powershell
cmake -S . -B build -G "Visual Studio 17 2022" -A x64
cmake --build build --config Release
ctest --test-dir build -C Release --output-on-failure
# build\Release\WorkplaceWellnessReminder.exe
```

Run directly to test, then right-click the tray icon, which may be behind **Show hidden icons**. Choose **Test notification**, **Preview hydration reminder**, or **Preview movement reminder**. Notification appearance and per-reminder icon rendering depend on Windows settings and enterprise policy.

### Verify 45/60-minute logic without waiting

The scheduler is covered by simulated-clock tests, run in seconds via `ctest`. To check actual Windows notification timing quickly, launch the **v0.2** executable on an approved Windows 11 test machine in developer mode:

```powershell
# Exit any existing tray instance first: the app permits only one instance.
.\WorkplaceWellnessReminder.exe --dev-test
```

The tray menu and tooltip will visibly display **TEST MODE: water 30s, movement 60s**. Test mode overrides timer periods only in memory, does not change the saved 45/60-minute defaults, and disables interval selection while active. Water and movement enable/disable choices remain available. Quit via the tray menu to end the test. Launch the same executable normally, without arguments, to restore regular intervals. Do **not** deploy with `--dev-test`.

No automatic start-up is configured merely by launching an extracted executable. The per-user install script below registers sign-in startup only when explicitly run.

A GitHub Actions workflow builds the Windows x64 executable and portable Linux tests and uploads an **unsigned** Windows artefact. It does not deploy software.

### Installation (only after IT approval)

```powershell
.\deploy\Install-CurrentUser.ps1 -ExecutablePath .\build\Release\WorkplaceWellnessReminder.exe
.\deploy\Uninstall-CurrentUser.ps1
```

Scripts use the current user's profile and HKCU sign-in startup key. They are reference helpers, **not** an IT-managed deployment mechanism, signed installer or atomic updater.

## Verification

The portable C++ core passes unit tests with GCC and Clang/ASan/UBSan in the development environment. **Linux and Windows x64 CI builds and scheduler tests passed for v0.2 ([run #46717350284](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46717350284)). v0.3 CI/resource-validation results must be checked on its own workflow run.** Initial user screenshots showed the app running at 1.7 MB and 0% CPU at capture, and a test banner after Do Not Disturb was disabled. These are single observations, not sustained resource measurements. v0.2 reminder-icon appearance, timed notifications, installation, accessibility, sleep/lock handling and battery impact still need target-device verification.

Suggested engineering targets, not measured facts: near-zero idle CPU and ideally under 10 MiB private working set. A local process-only sampler is in `deploy/Measure-Resources.ps1`.

## Documentation

- [Product requirements](docs/PRD.md)
- [Architecture and decisions](docs/DECISIONS.md)
- [Test and verification status](docs/TEST_REPORT.md)
- [IT security review checklist](docs/IT_REVIEW.md)
- [v0.3 engineering change plan and verification gates](docs/V0.3_ENGINEERING_PLAN.md)
- [Proposed IT/security release note](docs/IT_SECURITY_RELEASE_NOTE.md)
- [Agent guidance](AGENTS.md)

**Boundaries:** macOS, automatic updates, presentation-mode overrides, employee tracking, backend services, company-specific branding and organisation-wide deployment are outside v0.3. Only approved, non-confidential observations should be used in career evidence. No user data or employee measures should be committed to this repository.

### Publisher trust and SmartScreen

The binary distributed by public CI is **unsigned** and may trigger a SmartScreen warning. Embedded version information, the icon, and an `asInvoker` manifest **do not** make it a trusted or approved application. Do not bypass security restrictions on managed laptops. Signing credentials, final packaging, endpoint controls and organisational rollout belong to an authorised IT release process. See [IT/security release note](docs/IT_SECURITY_RELEASE_NOTE.md).
