#include "ClockAlignedSchedule.h"

#include <algorithm>
#include <cstdint>

namespace wellness {
namespace {

constexpr auto kOneDayMs = std::int64_t{24} * 60 * 60 * 1000;
constexpr auto kOneMinuteMs = std::int64_t{60} * 1000;
constexpr int kBoundaryGraceMs = 10000;

std::int64_t MillisecondsAfterMidnight(LocalWallTime now) {
    return ((static_cast<std::int64_t>(now.hour) * 60 + now.minute) * 60 +
            now.second) * 1000 + now.millisecond;
}

bool IsFreshBoundary(LocalWallTime now, int intervalMinutes) {
    return (now.hour * 60 + now.minute) % intervalMinutes == 0 &&
           now.second * 1000 + now.millisecond <= kBoundaryGraceMs;
}

}  // namespace

std::int64_t ClockAlignedSchedule::SlotKey(LocalWallTime now, int intervalMinutes) {
    // Date and slot combine into a monotonic wall-clock key. Clock rollback
    // does not re-trigger already observed slots (including DST fallback).
    const std::int64_t date = ((static_cast<std::int64_t>(now.year) * 13 +
                                now.month) * 32 + now.day);
    const int minutes = now.hour * 60 + now.minute;
    return date * 1440 + (minutes / intervalMinutes) * intervalMinutes;
}

ClockAlignedSchedule::ClockAlignedSchedule(LocalWallTime now, const Settings& settings) {
    SuppressCurrentSlot(now, settings);
}

void ClockAlignedSchedule::SuppressCurrentSlot(
    LocalWallTime now, const Settings& settings) {
    lastWaterSlot_ = std::max(lastWaterSlot_, SlotKey(now, settings.waterMinutes));
    lastMovementSlot_ =
        std::max(lastMovementSlot_, SlotKey(now, settings.movementMinutes));
}

DueReminders ClockAlignedSchedule::Poll(
    LocalWallTime now, const Settings& settings, bool allowed) {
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
