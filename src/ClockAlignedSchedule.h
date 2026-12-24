#pragma once

#include "ReminderScheduler.h"

#include <chrono>
#include <cstdint>
#include <optional>

namespace wellness {

// Local wall-clock time supplied by the host OS. Pure scheduler is easy to
// test with simulated clock changes; it does not inspect the system clock.
struct LocalWallTime {
    int year;
    int month;
    int day;
    int hour;
    int minute;
    int second;
    int millisecond;
};

// Normal-mode reminders are anchored to local midnight, not application
// start time. This avoids drifting hour boundaries after a reboot/relaunch.
// Dev-test mode remains the existing 30s/60s monotonic scheduler.
class ClockAlignedSchedule {
public:
    ClockAlignedSchedule(LocalWallTime now, const Settings& settings);

    // Record the current time-slot after launch, unlock, pause/resume or
    // settings changes. Never replay an earlier boundary as a backlog.
    // After a large clock rollback, slots seen on the old clock are forgotten
    // so reminders resume at the next boundary of the new local time.
    void SuppressCurrentSlot(LocalWallTime now, const Settings& settings);

    // A boundary is eligible only during the first 10 seconds of its minute.
    // Even when 'allowed' is false, the slot is consumed to avoid replay.
    DueReminders Poll(LocalWallTime now, const Settings& settings, bool allowed);

    // Maximum one coarse clock check per minute, never tight polling.
    static std::optional<Milliseconds> NextWakeDelay(
        LocalWallTime now, const Settings& settings);

private:
    static std::int64_t SlotKey(LocalWallTime now, int intervalMinutes);
    // False for a one-hour DST fallback or a small clock correction.
    bool IsLargeRollback(LocalWallTime now) const;
    std::int64_t latestMinute_ = 0;  // Latest local time seen on this clock.
    std::int64_t lastWaterSlot_ = 0;
    std::int64_t lastMovementSlot_ = 0;
};

}  // namespace wellness
