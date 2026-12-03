# Architecture decisions

These decisions describe the **current implementation**. Older alternatives and superseded decisions remain available in Git history.

### ADR-001: Native C++17 Win32

A hidden message window, tray icon and one-shot Windows timers provide a small standard-user executable. Linux-compatible scheduling logic lives in `src/ReminderScheduler.*` (developer mode) and `src/ClockAlignedSchedule.*` (normal mode). Electron/WinUI or a service would add unnecessary runtime/deployment overhead at MVP scale.

### ADR-002: Offline and private

No network/client/server, cloud, account, tracking, analytics, elevated process or logging of employee behaviour. Store only user preferences in HKCU. System notifications are the UI; no forced placement or presentation-mode override.

### ADR-003: Clock-aligned production timing (supersedes active countdown)

Normal scheduling anchors intervals to local midnight: water 45-minute and movement 60-minute defaults, with choices as documented in [PRD.md](PRD.md). Missed slots are not queued. Previously implemented **active-time** production countdowns were superseded by the owner's clock-time requirement in v0.3.7. The monotonic scheduler remains the basis of developer test mode.

### ADR-004: Distinct developer mode

The optional `--dev-test` argument replaces intervals in memory only (30s water, 60s movement), retaining persisted normal settings. It must never be registered for automatic sign-in startup.

### ADR-005: Native Windows notification policy

Use `Shell_NotifyIconW` with `SHQueryUserNotificationState`, session/power checks and `NIIF_RESPECT_QUIET_TIME`. Only Windows may play notification sounds, with `NIIF_NOSOUND` when the user has disabled sound. A fixed custom tone and cross-device haptics are not supported by this API.

### ADR-006: Owner-approved pixel-art assets

Embed the two-runner app/tray icon and separate water/stretching notification icons through deterministic build-time Python standard-library conversion of compact palette sources in `assets/`. Keep the EXE independent of external image files/Python.

### ADR-007: Standard-user identity, not publisher trust

Embed version metadata and one `asInvoker` manifest. Enable compiler/linker mitigation flags (CFG/ASLR/NX), safe DLL search and a file-based per-user instance lock. Resource metadata does not establish a verified publisher: signing and endpoint trust remain external gates.

### ADR-008: Reference installation only

Per-user PowerShell helpers validate hashes/ownership, refuse unknown/reparse-point paths, preserve other processes/registry data and attempt rollback. Their same-user race limitations remain. Real workplace deployment requires a trusted IT-managed package and independently verified Authenticode signing.

### ADR-009: Verification and provenance

Windows/Linux CI, CodeQL, PSScriptAnalyzer, sanitiser tests, simulated clock tests and protected unsigned artefact provenance are engineering checks, **not** independent certification or employee permission. Preserve clean-VM and real-device acceptance requirements.

### ADR-010: Documentation and test isolation

`README.md` remains a concise current entry point. Canonical architecture, product requirements, developer testing, test results and release decisions live in `docs/`. Windows test-only PowerShell scripts live in `tests/windows/`, not the deployable `deploy/` folder.
