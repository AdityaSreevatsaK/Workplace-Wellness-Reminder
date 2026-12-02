# Workplace Wellness Reminder

A lightweight, offline-first **Windows 11** background utility for optional water and movement reminders.

> **Status: unsigned v0.3.2 engineering prototype.** Not approved for workplace deployment. The repository is public and contains no employer/client material.

## MVP behaviour

- Water reminder every **45 active minutes** by default; movement reminder every **60 active minutes**.
- One tray icon and native Windows notifications, without a large application window.
- Adjustable water interval (30/45/60 minutes) and movement interval (45/60/90 minutes).
- Pause for 15 or 30 minutes, resume, disable either reminder, and preview both notifications.
- Distinct hydration and movement **messages** using the standard Windows notification information icon for reliability. The approved pixel-art running duo remains the **application/tray icon**.
- The approved **pixel-art man and woman running in matching shirts, ties and formal trousers** as the application icon (Explorer/tray). A compact 96-pixel palette source is embedded as 16/32/48/256-pixel icons using Python standard-library code at build time; the installed application requires no Python.
- Windows file metadata and a standard-user `asInvoker` manifest. **These do not sign or establish SmartScreen reputation.**
- Explicit developer-only short-interval mode for testing: water **30 seconds**, movement **60 seconds**. Normal preferences remain unchanged.
- Countdown stops when the session locks/disconnects or the computer sleeps. No backlog on resume.
- Honour Windows notification state, Do Not Disturb and presentation/full-screen activity.
- Automatic sign-in startup only after approved per-user installation.
- Local HKCU preferences. **No network, telemetry, tracking, AI, cloud backend or administrator requirement.**

## Engineering approach

Native C++17, a hidden Win32 message window, a system-tray icon and an event-driven Windows timer. Portable reminder logic is tested independently of Windows.

### Windows build (Visual Studio 2022 C++ tools)

A Python 3 interpreter is used **only while building** to convert the approved pixel-art source in `assets/pixel-runners.palette.b64` into `wellness.ico`. No additional image library or Python runtime is needed by the executable. This source is a reduced, palette-optimised icon rendition of the approved image.

```powershell
cmake -S . -B build -G "Visual Studio 17 2022" -A x64
cmake --build build --config Release
ctest --test-dir build -C Release --output-on-failure
# build\Release\WorkplaceWellnessReminder.exe
```

Run directly to test, then right-click the tray icon, which may be behind **Show hidden icons**. Choose **Test notification**, **Preview hydration reminder**, **Preview movement reminder**, or **Status and diagnostics**. If Windows reports a restricted state or the notification request fails, an explicit user-invoked test explains the reason. Successful API submission does not guarantee a visible Windows banner. Notification appearance and per-reminder icon rendering depend on Windows settings and enterprise policy.

### Verify 45/60-minute logic without waiting

The scheduler is covered by simulated-clock tests, run in seconds via `ctest`. To check actual Windows notification timing quickly, launch the **v0.3.2** executable on an approved Windows 11 test machine in developer mode:

```powershell
# Exit any existing tray instance first: the app permits only one instance.
.\WorkplaceWellnessReminder.exe --dev-test
```

The tray menu and tooltip will visibly display **TEST MODE: water 30s, movement 60s**. Launching test mode whilst another instance is already running displays an explicit explanation; exit the existing tray app first. Test mode overrides timer periods only in memory, does not change the saved 45/60-minute defaults, and disables interval selection while active. Water and movement enable/disable choices remain available. Quit via the tray menu to end the test. Launch the same executable normally, without arguments, to restore regular intervals. Do **not** deploy with `--dev-test`.

No automatic start-up is configured merely by launching an extracted executable. The per-user install script below registers sign-in startup only when explicitly run.

A GitHub Actions workflow builds the Windows x64 executable and portable Linux tests. It uploads two **unsigned** artefacts: (1) a portable executable and (2) an optional **pilot installation package** containing the executable, current-user install/uninstall scripts and a short guide. It does not deploy software.

### Which artefact to download?

- `workplace-wellness-win-x64-unsigned`: portable executable only, no installation or installation confirmation.
- `workplace-wellness-pilot-win-x64-unsigned`: executable plus `Install-CurrentUser.ps1`, `Uninstall-CurrentUser.ps1`, and `README-PILOT.md`. The installer prints a success confirmation and, in an interactive session, shows a dialogue.

The pilot package is **not** a signed MSI/MSIX installer or an approved IT-managed release. Windows CI also runs a silent install/startup/uninstall test on an ephemeral runner. It cannot verify the graphical confirmation itself.

### Installation confirmation and startup (only after IT approval)

**Double-clicking an extracted EXE runs it, but is not installation.** No confirmation is shown for a normal background launch. A successful per-user installation script now prints a verified confirmation and, in an interactive session, displays one confirmation dialogue. Start-up is registered for **next sign-in**, not automatically on install. Use `-Quiet` to suppress the dialogue in an IT-managed process.

For a running portable app, use **Status and diagnostics** in the tray to check the executable path, normal/test mode, enabled reminders, pause state and Windows notification availability.

### Installation (only after IT approval)

```powershell
.\deploy\Install-CurrentUser.ps1 -ExecutablePath .\build\Release\WorkplaceWellnessReminder.exe
.\deploy\Uninstall-CurrentUser.ps1
```

Scripts use the current user's profile and HKCU sign-in startup key. They are reference helpers, **not** an IT-managed deployment mechanism, signed installer or atomic updater.


### Automated resource and negative-path checks

The Windows workflow tests that a missing installer source is rejected without leaving a startup entry. It also **attempts** a 25-second resource observation of the actual application process on the hosted Windows runner. If the runner cannot provide a usable interactive desktop, the result is explicitly labelled **NOT VERIFIED**. Any recorded working-set, private-memory and CPU values are CI-only diagnostics, not a production laptop or battery benchmark. The report is in the GitHub Actions job summary; no user activity is logged.

## Verification

The portable C++ core passes unit tests with GCC and Clang/ASan/UBSan in the development environment. **Linux and Windows x64 CI builds and scheduler tests passed for v0.2 ([run #46717350284](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46717350284)). v0.3 [Windows/Linux CI passed](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46724275530); v0.3.1 [Linux/Windows CI passed](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46729578060); v0.3.2 [Windows/Linux CI passed](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46731623594).** Initial user screenshots showed the app running at 1.7 MB and 0% CPU at capture, and a test banner after Do Not Disturb was disabled. These are single observations, not sustained resource measurements. v0.2 reminder-icon appearance, timed notifications, installation, accessibility, sleep/lock handling and battery impact still need target-device verification.

Suggested engineering targets, not measured facts: near-zero idle CPU and ideally under 10 MiB private working set. A local process-only sampler is in `deploy/Measure-Resources.ps1`.

## Documentation

- [Product requirements](docs/PRD.md)
- [Architecture and decisions](docs/DECISIONS.md)
- [Test and verification status](docs/TEST_REPORT.md)
- [IT security review checklist](docs/IT_REVIEW.md)
- [v0.3 engineering change plan and verification gates](docs/V0.3_ENGINEERING_PLAN.md)
- [Proposed IT/security release note](docs/IT_SECURITY_RELEASE_NOTE.md)
- [Agent guidance](AGENTS.md)

**Boundaries:** macOS, automatic updates, presentation-mode overrides, employee tracking, backend services, company-specific branding and organisation-wide deployment are outside v0.3.2. Only approved, non-confidential observations should be used in career evidence. No user data or employee measures should be committed to this repository.

### Publisher trust and SmartScreen

The binary distributed by public CI is **unsigned** and may trigger a SmartScreen warning. Embedded version information, the icon, and an `asInvoker` manifest **do not** make it a trusted or approved application. Do not bypass security restrictions on managed laptops. Signing credentials, final packaging, endpoint controls and organisational rollout belong to an authorised IT release process. See [IT/security release note](docs/IT_SECURITY_RELEASE_NOTE.md).

### Pixel-art icon provenance

The current application identity was selected from artwork generated during the design discussion and explicitly approved by the product owner. Both runners wear formal trousers, shirts and ties. The source file is intentionally stored as a small palette sprite rather than a full-resolution screenshot, for a lean and deterministic binary. The previous procedural SVG is removed, and `tests/test_icon_asset.py` verifies the approved palette sprite's checksum. This is an icon-only update, not a redesign of the water/movement notification contents.
