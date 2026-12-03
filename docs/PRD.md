# Product requirements

**Product:** Workplace Wellness Reminder. **Status:** unsigned v0.3.8 engineering prototype, not approved for organisation-wide deployment.

## Purpose and scope

An unobtrusive, lightweight, offline Windows 11 x64 per-user tray utility prompting employees to drink water and move regularly. Participation is voluntary. No employee tracking, employer/client branding, cloud, account, network API, admin rights or privileged service.

## Agreed behaviour

- **Normal mode:** water defaults to every 45 minutes from local midnight; movement defaults to every 60 minutes on each clock hour. Choices: water 30/45/60; movement 45/60/90 minutes. Installation and process launch times do not move these boundaries.
- **Developer mode:** `--dev-test` water 30 seconds and movement 60 seconds; no production preference changes.
- Separate approved water-glass/droplet and stretching-worker notification artwork; approved two-runner app/tray icon unchanged. One combined message if both due simultaneously.
- Tray options: enable/disable both types independently, choose intervals, pause 15/30 minutes, resume, preview both notifications, toggle Windows-managed sound and inspect status/exit.
- Windows notification quiet/presentation/Do Not Disturb policy always wins. No notifications during lock/disconnect/suspend, no replay of missed intervals, and no direct audio or vibration output. Windows chooses the notification sound duration.
- Settings persisted only to `HKCU\Software\WorkplaceWellnessReminder`; explicit sign-in startup belongs only to optional per-user reference installation.
- Run only while the signed-in user's session is active, with near-zero idle CPU overhead and minimal local resources.

## Engineering and release acceptance

Automated Linux/Windows C++ tests, static analysis, sanitisers, icon/resource checks, installer/rollback safety and unsigned artefact/provenance checks must pass on the reviewed commit. Real Windows 11 devices must verify startup, sound/DND, notification appearance, lock/sleep/RDP, Explorer recovery, accessibility, network absence and full-day footprint.

**Release blockers:** independently verified publisher/signing identity, protected build/release governance, managed enterprise installer instead of the race-prone PowerShell reference helpers, endpoint protection review and independent human acceptance. CI success does **not** approve rollout.

## Out of scope

macOS, custom audio that bypasses Windows policies, vibration, real-time clock guarantees, automatic self-update, remote control, central employee analytics, calendar integration, company identity and unattended organisation-wide distribution.
