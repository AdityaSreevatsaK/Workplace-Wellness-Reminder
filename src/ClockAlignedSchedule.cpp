#include "ClockAlignedSchedule.h"

#include <algorithm>
#include <cstdint>

namespace wellness {
namespace {

constexpr auto kOneDayMs = std::int64_t{24} * 60 * 60 * 1000;
constexpr auto kOneMinuteMs = std::int64_t{60} * 1000;
constexpr int kBoundaryGraceMs = 10000;
// Above a one-hour DST fallback plus a small clock correction, and below the
// 90-minute offset between neighbouring time zones such as India and the UAE.
constexpr std::int64_t kLargeRollbackMinutes = 75;

std::int64_t MillisecondsAfterMidnight(LocalWallTime now) {
    return ((static_cast<std::int64_t>(now.hour) * 60 + now.minute) * 60 +
            now.second) * 1000 + now.millisecond;
}

// Contiguous day number in the proleptic Gregorian calendar, so differences
// remain exact across month and year ends. Years are counted from March.
std::int64_t DayNumber(LocalWallTime now) {
    const std::int64_t year =
        static_cast<std::int64_t>(now.year) - (now.month <= 2 ? 1 : 0);
    const std::int64_t monthsSinceMarch = (now.month + 9) % 12;
    return year * 365 + year / 4 - year / 100 + year / 400 +
           (monthsSinceMarch * 153 + 2) / 5 + now.day;
}

std::int64_t MinuteOfDay(LocalWallTime now) {
    return static_cast<std::int64_t>(now.hour) * 60 + now.minute;
}

std::int64_t MinuteKey(LocalWallTime now) {
    return DayNumber(now) * 1440 + MinuteOfDay(now);
}

bool IsFreshBoundary(LocalWallTime now, int intervalMinutes) {
    return (now.hour * 60 + now.minute) % intervalMinutes == 0 &&
           now.second * 1000 + now.millisecond <= kBoundaryGraceMs;
}

}  // namespace

std::int64_t ClockAlignedSchedule::SlotKey(LocalWallTime now, int intervalMinutes) {
    // Date and slot combine into a wall-clock key that increases with local
    // time, so a slot already observed is recognised after a small rollback.
    const std::int64_t minutes = MinuteOfDay(now);
    return DayNumber(now) * 1440 + (minutes / intervalMinutes) * intervalMinutes;
}

bool ClockAlignedSchedule::IsLargeRollback(LocalWallTime now) const {
    return latestMinute_ - MinuteKey(now) > kLargeRollbackMinutes;
}

ClockAlignedSchedule::ClockAlignedSchedule(LocalWallTime now, const Settings& settings) {
    SuppressCurrentSlot(now, settings);
}

void ClockAlignedSchedule::SuppressCurrentSlot(
    LocalWallTime now, const Settings& settings) {
    if (IsLargeRollback(now)) {
        // Slots recorded on the old clock would otherwise silence reminders
        // until local time caught up with them.
        latestMinute_ = 0;
        lastWaterSlot_ = 0;
        lastMovementSlot_ = 0;
    }
    latestMinute_ = std::max(latestMinute_, MinuteKey(now));
    lastWaterSlot_ = std::max(lastWaterSlot_, SlotKey(now, settings.waterMinutes));
    lastMovementSlot_ =
        std::max(lastMovementSlot_, SlotKey(now, settings.movementMinutes));
}

DueReminders ClockAlignedSchedule::Poll(
    LocalWallTime now, const Settings& settings, bool allowed) {
    // Detected here as well as on WM_TIMECHANGE, which may not arrive when the
    // clock changes during sleep. The slot in progress is never fired late.
    if (IsLargeRollback(now)) SuppressCurrentSlot(now, settings);
    latestMinute_ = std::max(latestMinute_, MinuteKey(now));

    DueReminders due{};
    const auto check = [now, allowed](int interval, bool enabled,
                                     std::int64_t& lastSlot) {
        if (!IsFreshBoundary(now, interval)) return false;
        const auto key = SlotKey(now, interval);
        if (key <= lastSlot) return false;
        lastSlot = key;
        return allowed && enabled;
    };
    due.water = check(settings.waterMinutes, settings.waterEnabled, lastWaterSlot_);
    due.movement = check(settings.movementMinutes, settings.movementEnabled,
                         lastMovementSlot_);
    return due;
}

std::optional<Milliseconds> ClockAlignedSchedule::NextWakeDelay(
    LocalWallTime now, const Settings& settings) {
    const auto afterMidnight = MillisecondsAfterMidnight(now);
    std::optional<std::int64_t> next;
    const auto consider = [&](int intervalMinutes, bool enabled) {
        if (!enabled) return;
        const auto period = static_cast<std::int64_t>(intervalMinutes) * kOneMinuteMs;
        const auto msUntilBoundary = period - (afterMidnight % period);
        next = next ? std::min(*next, msUntilBoundary) : msUntilBoundary;
    };
    consider(settings.waterMinutes, settings.waterEnabled);
    consider(settings.movementMinutes, settings.movementEnabled);
    if (!next) return std::nullopt;
    // Resample at most once per minute, so time-zone/DST adjustments and
    // manual clock changes do not leave a long stale Windows timer.
    return Milliseconds(std::clamp(*next + 75, std::int64_t{1},
                                   std::min(kOneMinuteMs, kOneDayMs)));
}

}  // namespace wellness
