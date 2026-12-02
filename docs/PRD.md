# Product requirements: Workplace Wellness Reminder

**Version:** 0.3.3 engineering hardening candidate. **Status:** no organisational deployment authorised; final user-device and IT reviews outstanding.

## Purpose

Help employees remember to drink water and move periodically without a dedicated application window. IT-managed distribution is an intended route, not an approved one.

## Requirements agreed

- Windows 11 x64 first; macOS deferred.
- Launch on user sign-in after approved installation, and run only in the interactive session.
- Default reminders after 45 active minutes for water, 60 for movement.
- System tray controls: 30/45/60-minute water intervals; 45/60/90-minute movement intervals; enable/disable; pause 15/30 minutes; resume; preview both reminder types; test and exit.
- Developer-only command-line test mode with 30-second water and 60-second movement timers; no persistent preference changes.
- Concise, actionable notification content and small generic hydration and movement icons; no company branding or altered company logos.
- Stop countdowns on session lock/disconnect/sleep; continue remaining active interval on unlock/reconnect/wake without a backlog.
- Suppress notifications during presentations, full-screen, Windows Do Not Disturb or other OS-restricted states.
- Use native notifications with no forced top-right positioning, network services, employee monitoring, analytics, AI or cloud storage.
- Preferences local to current user. No elevation or background system service.

## Non-functional requirements

1. Idle processing event-driven. Measure CPU, RAM, disk size, wake-ups, startup and battery usage on Windows 11 before approval.
2. No user identifiable metrics or behavioural monitoring.
3. Automated core scheduling tests and Windows native build/test workflow.
4. Document software signing, endpoint security, install, uninstall and controlled rollback for IT review.
5. Respect notification accessibility and notification policy.

## Acceptance criteria (currently unverified on target device)

- Reminders appear at configured active intervals when Windows permits them.
- No notifications on locked or sleeping laptops or bursts after unlock.
- Preference controls persist; pause and restart behave as documented.
- Single process, reliable start, tray resilience after Explorer restart, clean uninstall.
- A full workday stability and resource-measurement exercise demonstrates acceptable footprint, with actual figures recorded.
- Voluntary pilot only after relevant IT and information-security approvals.

## Deferred

macOS; advanced working-hour schedules; updates; central management; calendar integration; company-logo animation/personification; bypassing presentation controls; tracking employee behaviour; leaderboard; employee data store; organisation-wide deployment.
