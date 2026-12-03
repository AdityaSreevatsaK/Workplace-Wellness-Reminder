# Workplace Wellness Reminder

A lightweight, offline-first **Windows 11** background utility for optional water and movement reminders.

> **Status: unsigned v0.3.7 engineering candidate.** Not approved for workplace deployment. The repository is public and contains no employer/client material.

## MVP behaviour

- Water reminder every **45 clock-aligned minutes** by default; movement reminder **on the hour**, independently of when the app launches.
- One tray icon and native Windows notifications, without a large application window.
- Adjustable water interval (30/45/60 minutes) and movement interval (45/60/90 minutes).
- Pause for 15 or 30 minutes, resume, disable either reminder, and preview both notifications.
- Distinct hydration and movement **messages** using the standard Windows notification information icon for reliability. The approved pixel-art running duo remains the **application/tray icon**.
- The approved **pixel-art man and woman running in matching shirts, ties and formal trousers** as the application icon (Explorer/tray). A compact 96-pixel palette source is embedded as 16/32/48/256-pixel icons using Python standard-library code at build time; the installed application requires no Python.
- Windows file metadata and a standard-user `asInvoker` manifest. **These do not sign or establish SmartScreen reputation.**
- Explicit developer-only short-interval mode for testing: water **30 seconds**, movement **60 seconds**. Normal preferences remain unchanged.
- Reminders are skipped when the session locks/disconnects, the device sleeps, or reminders are paused; no backlog on resume.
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
- `workplace-wellness-pilot-win-x64-unsigned`: executable plus `Install-CurrentUser.ps1`, `Uninstall-CurrentUser.ps1`, `Detect-CurrentUser.ps1`, `BUILD-INFO.txt`, and `README-PILOT.md`. The installer verifies file ownership/hash and attempts a success dialogue when interactive; it also includes safe upgrade rollback.

The pilot package is **not** a signed MSI/MSIX installer or an approved IT-managed release. Windows CI also runs a silent install/startup/uninstall test on an ephemeral runner. It cannot verify the graphical confirmation itself.

### Installation safety and startup (only after IT approval)

The current-user scripts **do not terminate processes solely by filename**. They require an installer ownership record and matching SHA-256, refuse unknown or modified files, and stage upgrades for rollback on failure. Upgrading a legacy installation created by the pre-v0.3.3 scripts needs a controlled migration because it lacks the ownership marker. A separate detection script is provided for IT evaluation.

[Engineering release review and remaining gates](docs/RELEASE_REVIEW.md)

### Installation confirmation and startup (only after IT approval)

**Double-clicking an extracted EXE runs it, but is not installation.** No confirmation is shown for a normal background launch. A successful per-user installation script now prints a verified confirmation and, in an interactive session, displays one confirmation dialogue. Start-up is registered for **next sign-in**, not automatically on install. Use `-Quiet` to suppress the dialogue in an IT-managed process.

For a running portable app, use **Status and diagnostics** in the tray to check the executable path, normal/test mode, enabled reminders, pause state and Windows notification availability.

### Installation (only after IT approval)

```powershell
.\deploy\Install-CurrentUser.ps1 -ExecutablePath .\build\Release\WorkplaceWellnessReminder.exe
.\deploy\Uninstall-CurrentUser.ps1
```

Scripts use the current user's profile and HKCU sign-in startup key. They are *reference helpers*, not signed, MSI/MSIX, or approved IT-managed deployment. The staged rollback does not guarantee recovery following abrupt power loss. The uninstaller refuses to delete a running or unrecognised application.


### Automated resource and negative-path checks

The Windows workflow tests that a missing installer source is rejected without leaving a startup entry. It also **attempts** a 90-second resource observation of the actual application process on the hosted Windows runner. If the runner cannot provide a usable interactive desktop, the result is explicitly labelled **NOT VERIFIED**. Any recorded working-set, private-memory and CPU values are CI-only diagnostics, not a production laptop or battery benchmark. The report is in the GitHub Actions job summary; no user activity is logged.

## Verification

The portable C++ core passes unit tests with GCC and Clang/ASan/UBSan in the development environment. **Linux and Windows x64 CI builds and scheduler tests passed for v0.2 ([run #46717350284](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46717350284)). v0.3 [Windows/Linux CI passed](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46724275530); v0.3.1 [Linux/Windows CI passed](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46729578060); v0.3.2 [Windows/Linux CI passed](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46731623594). v0.3.3 [Windows/Linux hardening CI passed](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46823934667), including static analysis, sanitiser checks and safe upgrade/rollback.** Initial user screenshots showed the app running at 1.7 MB and 0% CPU at capture, and a test banner after Do Not Disturb was disabled. These are single observations, not sustained resource measurements. Notification and accelerated-mode smoke tests were confirmed by the owner on Windows 11. Sign-in, installation dialog, accessibility, sleep/lock and battery behaviour still need target-device verification.

Suggested engineering targets, not measured facts: near-zero idle CPU and ideally under 10 MiB private working set. A local process-only sampler is in `deploy/Measure-Resources.ps1`.

## Documentation

- [Product requirements](docs/PRD.md)
- [Architecture and decisions](docs/DECISIONS.md)
- [Test and verification status](docs/TEST_REPORT.md)
- [IT security review checklist](docs/IT_REVIEW.md)
- [Engineering candidate and IT review brief](docs/RELEASE_REVIEW.md)
- [v0.3 engineering change plan and verification gates](docs/V0.3_ENGINEERING_PLAN.md)
- [Proposed IT/security release note](docs/IT_SECURITY_RELEASE_NOTE.md)
- [Agent guidance](AGENTS.md)

**Boundaries:** macOS, automatic updates, presentation-mode overrides, employee tracking, backend services, company-specific branding and organisation-wide deployment remain outside the v0.3.3 candidate. Only approved, non-confidential observations should be used in career evidence. No user data or employee measures should be committed to this repository.

### Publisher trust and SmartScreen

The binary distributed by public CI is **unsigned** and may trigger a SmartScreen warning. Embedded version information, the icon, and an `asInvoker` manifest **do not** make it a trusted or approved application. Do not bypass security restrictions on managed laptops. Signing credentials, final packaging, endpoint controls and organisational rollout belong to an authorised IT release process. See [IT/security release note](docs/IT_SECURITY_RELEASE_NOTE.md).

### Pixel-art icon provenance

The current application identity was selected from artwork generated during the design discussion and explicitly approved by the product owner. Both runners wear formal trousers, shirts and ties. The source file is intentionally stored as a small palette sprite rather than a full-resolution screenshot, for a lean and deterministic binary. The previous procedural SVG is removed, and `tests/test_icon_asset.py` verifies the approved palette sprite's checksum. This is an icon-only update, not a redesign of the water/movement notification contents.

### v0.3.3 verified CI resource snapshot

An ephemeral Windows Server 2022 runner held the native process for **92.5 seconds**, sampling it 45 times. Private bytes averaged **1.491 MiB** (maximum **1.547 MiB**), working set maximum **7.945 MiB**, sampled CPU maximum **0%**, and handle count **142 to 142**. These figures do **not** establish day-long stability, laptop battery consumption, real sign-in or Windows 11 UX. See [test record](docs/TEST_REPORT.md).

### v0.3.4 security and resilience changes

The 0.3.4 engineering candidate makes installer rollback and uninstallation less destructive, adds the optional `-ExpectedSha256` install parameter for an **independently verified** checksum, rejects reparse-point source/install paths, and preserves unknown registry preferences. The app detects failed Windows reminder timer creation rather than silently stopping, and retries tray-icon registration after a transient Explorer restart. The Windows build enables CFG, DEP and ASLR; GitHub Actions are pinned to immutable revisions. PR builds **do not upload prototype binaries**.

**0.3.4 CI and Windows desktop verification must be checked independently.** These changes do not create code signing, publisher identity or organisational deployment approval. See [security audit](docs/SECURITY_AUDIT_2026-12-02.md).

### v0.3.4 automated verification

The v0.3.4 hardening changes passed [Windows/Linux CI run 46825315320](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46825315320): source tests, Clang sanitizers, MSVC static analysis, executable CFG/ASLR/DEP flags, negative install/hash checks, safe rollback, preservation of unknown data, and resource observation. Hosted Windows CI saw **45 samples over 92.5 seconds**, average private memory **1.542 MiB** (maximum **1.598 MiB**) and maximum working set **8.129 MiB**. These are not full-day laptop measurements.

The older artefact upload action emitted a Node.js 20 deprecation warning. The workflow now pins the Node.js 24-based `actions/upload-artifact` v7.0.2; verify its own follow-up CI run before relying on the final package.

### v0.3.5: Implementing the independent security assessment

The [security remediation tracker](docs/SECURITY_REMEDIATION.md) records fixes and remaining release blockers from the independent deep-research assessment of v0.3.4.

- Native C++ keeps the existing notification schedule and artwork, switches to an exclusive per-user file lock (not the historical named mutex), ignores externally posted `WM_COMMAND` actions, and restricts DLL search paths to Windows System32.
- Reference PowerShell helpers refuse detectable reparse points in ancestor paths; an optional **IT-approved signer certificate thumbprint** can reject untrusted executables. This does **not** resolve same-user filesystem races or make unsigned scripts trustworthy.
- Windows-native ASan smoke/regression tests, CodeQL C++ analysis, PSScriptAnalyzer, unsigned-package rejection, CODEOWNERS and SHA-pinned provenance attestation are included as automated/security controls. The results of the first 0.3.5 CI run must be reviewed before acceptance.
- **Workplace distribution remains blocked** without IT-authorised signing, a managed deployment mechanism, branch/release protections, independent signed-package review, and clean Windows 11 device/VM acceptance.

[Security remediation tracker](docs/SECURITY_REMEDIATION.md) · [IT release review](docs/RELEASE_REVIEW.md)

### Reminder-specific notification illustrations (v0.3.6)

The owner-approved **latest existing** pixel-art illustrations are now built into the Windows executable as separate `32px` and larger ICO resources. The artwork is **not newly generated**: the two supplied transparent images were cropped/resized to compact palette/alpha snapshots for native icons, with no network image loading or added runtime dependencies.

- **Water:** the blue glass and droplet, on automatic hydration reminders and **Preview water reminder** in the tray menu.
- **Movement:** the office worker stretching with one arm overhead, on automatic movement reminders and **Preview movement reminder**.
- **Combined reminders:** retain one combined notification with the standard information icon, rather than duplicating alerts.
- **Application/tray identity:** the original approved two-runner artwork remains unchanged.

Windows supports a distinct custom balloon icon using `NIIF_USER` and `NOTIFYICONDATAW.hBalloonIcon`. The app falls back to `NIIF_INFO` when the resource is unavailable or Windows rejects the request. **Windows 10/11 notification surfaces may choose their own presentation**, so automated tests verify the embedded resources and notification wiring, not the actual appearance of a toast. Please use the existing tray-menu preview controls to verify the two images on an interactive Windows 11 desktop, with notifications permitted by OS settings.

Source artwork is held in `assets/pixel-water.palette.b64` and `assets/pixel-stretch.palette.b64` and compiled into the EXE by `tools/generate_reminder_icons.py`. No image files are required alongside the application at runtime.

## v0.3.7: Clock-aligned reminders and Windows-managed notification sound

**Normal mode is anchored to Windows local time, not when the app started or was installed.** With the defaults, movement reminders occur at **9:00 pm, 10:00 pm, 11:00 pm** and so on. The 45-minute water schedule is anchored to midnight, for example **8:15 pm, 9:00 pm, 9:45 pm and 10:30 pm**. User-selected 30/60/90-minute intervals also align to local midnight. Actual display is best-effort, subject to Windows timers and notification settings.

If both reminders coincide, the app sends **one combined notification**. It does not notify immediately on launch, and missed reminders are never delivered after sleep, lock, pause or quiet time. A time-zone or manually changed clock is handled with the Windows time-change message and a low-frequency recheck.

**Sound:** enabled by default for Windows-managed notifications. Untick **Notification sound (Windows controlled)** in the tray menu to silence this app. Windows controls the per-app sound preference, volume, Do Not Disturb, presentation restrictions and actual sound duration. The app does not call PlaySound or emit a beep independently. An exact pleasant 0.5–1-second monotone cannot be guaranteed through the existing lightweight notification API. **Vibration is not implemented:** ordinary Windows 11 desktop hardware/notifications do not offer dependable cross-device haptics.

**Developer testing remains unchanged:** launch with the --dev-test option for water after 30 seconds and movement after 60 seconds. These test intervals do not alter saved normal schedules.

The previously approved reminder images and two-runner application icon are unchanged. Interactive Windows 11 testing remains necessary to hear and verify sounds. The executable is still an unsigned prototype and is not approved for workplace rollout.
