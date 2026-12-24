#include "ClockAlignedSchedule.h"

#include <chrono>
#include <cstdlib>
#include <iostream>

using wellness::ClockAlignedSchedule;
using wellness::LocalWallTime;
using wellness::Settings;
using namespace std::chrono_literals;

#define CHECK(condition) do { if (!(condition)) { \
    std::cerr << "FAILED line " << __LINE__ << ": " << #condition << "\n"; \
    std::exit(1); \
} } while (false)

constexpr LocalWallTime At(int hour, int minute, int second = 0,
                           int millisecond = 0, int day = 3) {
    return {2026, 12, day, hour, minute, second, millisecond};
}

int main() {
    const Settings defaults{};
    // App launches at 20:52: clock-aligned water and movement share 21:00.
    ClockAlignedSchedule both(At(20, 52), defaults);
    CHECK(ClockAlignedSchedule::NextWakeDelay(At(20, 59, 59, 500),
                                             defaults).value() == 575ms);
    CHECK(!both.Poll(At(20, 59, 59), defaults, true).water);
    auto due = both.Poll(At(21, 0, 0, 100), defaults, true);
    CHECK(due.water && due.movement);
    CHECK(!both.Poll(At(21, 0, 2), defaults, true).water);
    CHECK(!both.Poll(At(21, 0, 2), defaults, true).movement);
    CHECK(!both.Poll(At(21, 0, 11), defaults, true).water);

    // 45-minute schedule remains anchored to midnight, not last launch.
    ClockAlignedSchedule water(At(9, 12), defaults);
    CHECK(water.Poll(At(9, 45, 0, 70), defaults, true).water);
    CHECK(!water.Poll(At(10, 0), defaults, true).water);
    CHECK(water.Poll(At(10, 30, 0, 60), defaults, true).water);
    CHECK(water.Poll(At(11, 15, 0, 80), defaults, true).water);

    // Starting within an existing slot must not generate a catch-up reminder.
    ClockAlignedSchedule atBoundary(At(21, 0, 1), defaults);
    CHECK(!atBoundary.Poll(At(21, 0, 3), defaults, true).water);
    CHECK(!atBoundary.Poll(At(21, 0, 3), defaults, true).movement);
    CHECK(atBoundary.Poll(At(22, 0, 0, 80), defaults, true).movement);

    // DND, lock and pause consume the boundary; there is no backlog.
    ClockAlignedSchedule blocked(At(20, 58), defaults);
    CHECK(!blocked.Poll(At(21, 0, 0, 100), defaults, false).water);
    CHECK(!blocked.Poll(At(21, 0, 1), defaults, true).water);
    CHECK(blocked.Poll(At(21, 45, 0, 100), defaults, true).water);

    // Unlock/resume while the clock is on a boundary must not pop a reminder.
    ClockAlignedSchedule resume(At(20, 55), defaults);
    resume.SuppressCurrentSlot(At(21, 0, 1), defaults);
    CHECK(!resume.Poll(At(21, 0, 3), defaults, true).movement);
    CHECK(resume.Poll(At(22, 0, 0, 60), defaults, true).movement);

    // Repeated clock hour after DST fallback does not duplicate delivered slot.
    ClockAlignedSchedule dst(At(0, 58), defaults);
    CHECK(dst.Poll(At(1, 0), defaults, true).movement);
    CHECK(!dst.Poll(At(1, 0, 5), defaults, true).movement);
    CHECK(!dst.Poll(At(0, 0), defaults, true).movement);
    CHECK(dst.Poll(At(2, 0), defaults, true).movement);

    // The same fallback across a year end is still one hour, not a large rollback.
    ClockAlignedSchedule yearEnd({2026, 12, 31, 22, 58, 0, 0}, defaults);
    CHECK(yearEnd.Poll({2026, 12, 31, 23, 0, 0, 0}, defaults, true).movement);
    CHECK(yearEnd.Poll({2027, 1, 1, 0, 0, 0, 0}, defaults, true).movement);
    CHECK(!yearEnd.Poll({2026, 12, 31, 23, 0, 0, 0}, defaults, true).movement);
    CHECK(!yearEnd.Poll({2027, 1, 1, 0, 0, 0, 0}, defaults, true).movement);
    CHECK(yearEnd.Poll({2027, 1, 1, 1, 0, 0, 0}, defaults, true).movement);

    // Large same-day rollback (time-zone travel): resume at the next new
    // boundary, without firing the slot in progress.
    ClockAlignedSchedule travel(At(17, 58), defaults);
    CHECK(travel.Poll(At(18, 0), defaults, true).movement);
    travel.SuppressCurrentSlot(At(4, 0, 1), defaults);
    CHECK(!travel.Poll(At(4, 0, 2), defaults, true).movement);
    CHECK(travel.Poll(At(4, 30), defaults, true).water);
    CHECK(travel.Poll(At(5, 0), defaults, true).movement);

    // Clock corrected from three days ahead, noticed only by the next poll.
    ClockAlignedSchedule corrected(At(18, 0, 0, 0, 6), defaults);
    due = corrected.Poll(At(18, 0, 5), defaults, true);
    CHECK(!due.water && !due.movement);
    CHECK(corrected.Poll(At(18, 45), defaults, true).water);
    CHECK(corrected.Poll(At(19, 0), defaults, true).movement);

    // Cross midnight, clock still fires at midnight when app remains open.
    ClockAlignedSchedule midnight(At(23, 50), defaults);
    due = midnight.Poll(At(0, 0, 0, 80, 4), defaults, true);
    CHECK(due.water && due.movement);

    // Disabling reminders removes their timers. 90-minute intervals align.
    Settings disabled{45, 60, false, false};
    CHECK(!ClockAlignedSchedule::NextWakeDelay(At(20, 11), disabled));
    Settings ninety{45, 90, false, true};
    ClockAlignedSchedule ninetySchedule(At(8, 42), ninety);
    CHECK(!ninetySchedule.Poll(At(8, 59), ninety, true).movement);
    CHECK(ninetySchedule.Poll(At(9, 0, 0, 40), ninety, true).movement);
    CHECK(ninetySchedule.Poll(At(10, 30, 0, 40), ninety, true).movement);

    // Wake delay stays low-cost and returns positive values across the day.
    CHECK(ClockAlignedSchedule::NextWakeDelay(At(20, 12), defaults).value() <= 60s);
    CHECK(ClockAlignedSchedule::NextWakeDelay(At(20, 12), defaults).value() > 0ms);
    std::cout << "Clock-aligned reminder tests passed.\n";
}
