# Architecture

**Scope:** a native C++17 per-user Windows 11 reminder utility, no server, account, runtime Python or employee data store. Preferences are HKCU DWORDs; the app also creates a small, empty per-user instance-lock file.

## Runtime

~~~text
Signed-in Windows session
    |
    +--> WinMain: safe DLL search, exclusive per-user file lock
    +--> Hidden Win32 window, tray icon and message loop
             |
             +--> Windows session/power/time-change notifications
             +--> ClockAlignedSchedule (normal: local-midnight boundaries)
             +--> ReminderScheduler (developer test: monotonic 30s/60s)
             +--> SHQueryUserNotificationState (system policy check)
             +--> Shell_NotifyIconW (water/stretch icons; OS-managed sound)
             +--> HKCU\Software\WorkplaceWellnessReminder (user preferences)
~~~

No service, privileged operation, outbound network client, background polling loop or user-activity telemetry. Normal mode performs bounded timer checks (at most once per minute between scheduled boundaries); OS notification timing remains best effort.

When the OS allows a reminder, it uses a stock information icon or the embedded approved 96px water/stretch resources. Coincident water and movement reminders result in one standard combined notification. Windows owns volume, notification presentation, sound selection and Do Not Disturb behaviour; the app never generates independent audio or haptics.

## Files and trust

- `src/WindowsApp.cpp` owns Win32 messaging, menus, notification policy and local settings.
- `src/ClockAlignedSchedule.*` computes clock-aligned production slots, including midnight and time-change handling. No catch-up notifications on start/unlock/pause.
- `src/ReminderScheduler.*` owns monotonic developer timing and pause/session state; core logic is OS independent.
- `assets/` has the approved drawings as compact palette/alpha data and the `asInvoker` manifest. Build-time Python generates embedded ICO resources; no runtime image IO.
- `deploy/` scripts are current-user reference helpers with hash/ownership checks and best-effort rollback. **Not a trusted enterprise installer.**
- `tests/windows/` contains test-only Windows scripts; `tools/` contains development helpers.
- CI checks and attests unsigned artefacts. Provenance is traceability, not code signing or security certification.

## Relevant threats and explicit limits

There is no inbound web API or privileged service, reducing the remote attack surface. Same-user malicious processes can still manipulate user-writable paths or attempt denial of service. PowerShell reparse checks cannot eliminate time-of-check/time-of-use races. Executable security mitigations, static analysis, CI and hashed files are useful controls, not proof of absence of vulnerabilities.

For specific residual risks and required signing/IT controls, see [security remediation](SECURITY_REMEDIATION.md) and [release review](RELEASE_REVIEW.md).
