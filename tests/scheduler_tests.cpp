#include "ReminderScheduler.h"

#include <chrono>
#include <cstdlib>
#include <iostream>
#include <stdexcept>

using namespace std::chrono_literals;
using wellness::Clock;
using wellness::ReminderKind;
using wellness::ReminderScheduler;
using wellness::Settings;

#define CHECK(condition) do { if (!(condition)) { \
    std::cerr << "FAILED at " << __FILE__ << ":" << __LINE__ \
              << ": " << #condition << "\n"; std::exit(1); \
} } while (false)

int main() {
    const auto start = Clock::time_point{};
    {
        ReminderScheduler s(start);
        CHECK(!s.Advance(start + 44min).water);
        auto due = s.Advance(start + 45min);
        CHECK(due.water && !due.movement);
        due = s.Advance(start + 60min);
        CHECK(!due.water && due.movement);
        due = s.Advance(start + 90min);
        CHECK(due.water && !due.movement);
    }
    {
        ReminderScheduler s(start);
        s.SetSessionActive(false, start + 20min);
        CHECK(!s.NextWakeDelay(start + 120min).has_value());
        CHECK(!s.Advance(start + 120min).water);
        s.SetSessionActive(true, start + 120min);
        CHECK(!s.Advance(start + 144min).water);
        CHECK(s.Advance(start + 145min).water);
    }
    {
        ReminderScheduler s(start);
        s.PauseFor(30min, start + 10min);
        CHECK(!s.Advance(start + 35min).water);
        CHECK(!s.Advance(start + 40min).water);
        CHECK(!s.Advance(start + 84min).water);
        CHECK(s.Advance(start + 85min).water);
    }
    {
        ReminderScheduler s(start);
        s.PauseFor(30min, start + 10min);
        s.Resume(start + 12min);
        CHECK(!s.IsPaused());
        CHECK(s.Advance(start + 57min).water);
    }
    {
        ReminderScheduler s(start);
        s.SetInterval(ReminderKind::Water, 30, start + 10min);
        CHECK(!s.Advance(start + 39min).water);
        CHECK(s.Advance(start + 40min).water);
        s.SetEnabled(ReminderKind::Movement, false, start + 40min);
        auto due = s.Advance(start + 200min);
        CHECK(!due.movement && due.water);
        CHECK(!s.Advance(start + 200min + 1ms).water);
    }
    {
        ReminderScheduler s(start, Settings{45, 60, false, false});
        CHECK(!s.NextWakeDelay(start).has_value());
        CHECK(!s.Advance(start + 180min).water);
        CHECK(!s.Advance(start + 180min).movement);
        s.SetEnabled(ReminderKind::Water, true, start + 180min);
        CHECK(s.NextWakeDelay(start + 180min).value() == 45min);
        CHECK(s.Advance(start + 225min).water);
    }
    {
        ReminderScheduler s(start, Settings{45, 60, true, true});
        bool threw = false;
        try { s.SetInterval(ReminderKind::Water, 0, start); }
        catch (const std::invalid_argument&) { threw = true; }
        CHECK(threw);
    }
    {
        ReminderScheduler s(start, Settings{5, 5, true, true});
        auto due = s.Advance(start + 5min);
        CHECK(due.water && due.movement);
        CHECK(!s.Advance(start + 5min).water);
    }
    // Accelerated developer mode, simulated in-process with no real waiting.
    {
        ReminderScheduler s(start, Settings{}, true);
        CHECK(s.GetSettings().waterMinutes == 45);
        CHECK(s.GetSettings().movementMinutes == 60);
        CHECK(s.NextWakeDelay(start).value() == 30s);
        CHECK(!s.Advance(start + 29999ms).water);
        auto due = s.Advance(start + 30s);
        CHECK(due.water && !due.movement);
        CHECK(s.NextWakeDelay(start + 30s).value() == 30s);
        due = s.Advance(start + 60s);
        CHECK(due.water && due.movement);
        CHECK(!s.Advance(start + 60s + 1ms).water);
        s.SetSessionActive(false, start + 65s);
        CHECK(!s.NextWakeDelay(start + 100min).has_value());
        CHECK(!s.Advance(start + 100min).water);
        s.SetSessionActive(true, start + 100min);
        CHECK(!s.Advance(start + 100min + 24s).water);
        CHECK(s.Advance(start + 100min + 25s).water);
    }
    {
        ReminderScheduler s(start, Settings{}, true);
        s.PauseFor(1min, start + 10s);
        CHECK(!s.Advance(start + 1min).water);
        CHECK(!s.Advance(start + 70s).water);
        CHECK(!s.Advance(start + 99s).water);
        CHECK(s.Advance(start + 100s).water);
        s.SetInterval(ReminderKind::Water, 60, start + 100s);
        CHECK(s.GetSettings().waterMinutes == 60);
        CHECK(s.NextWakeDelay(start + 100s).value() == 30s);
        s.SetEnabled(ReminderKind::Movement, false, start + 100s);
        CHECK(!s.Advance(start + 160s).movement);
    }
    // A delayed wake callback must not flood the notification area.
    {
        ReminderScheduler s(start, Settings{45, 60, true, true});
        auto due = s.Advance(start + 48h);
        CHECK(due.water && due.movement);
        CHECK(!s.Advance(start + 48h + 1ms).water);
        CHECK(!s.Advance(start + 48h + 1ms).movement);
        CHECK(s.NextWakeDelay(start + 48h + 1ms).has_value());
        CHECK(s.NextWakeDelay(start + 48h + 1ms).value() <= 45min);
    }
    // No notifications are due while the session is inactive or paused.
    {
        ReminderScheduler s(start, Settings{5, 5, true, true});
        s.SetSessionActive(false, start + 4min);
        CHECK(!s.Advance(start + 7h).water);
        s.SetSessionActive(true, start + 7h);
        CHECK(!s.Advance(start + 7h + 59s).water);
        auto due = s.Advance(start + 7h + 1min);
        CHECK(due.water && due.movement);
        s.PauseFor(15min, start + 7h + 2min);
        CHECK(!s.Advance(start + 7h + 16min).water);
        CHECK(!s.Advance(start + 7h + 17min).water);
        CHECK(s.Advance(start + 7h + 22min).water);
    }
    // Interval changes and enable/disable restore a complete fresh countdown.
    {
        ReminderScheduler s(start, Settings{30, 45, true, true});
        CHECK(!s.Advance(start + 20min).water);
        s.SetEnabled(ReminderKind::Water, false, start + 20min);
        CHECK(!s.Advance(start + 100min).water);
        s.SetEnabled(ReminderKind::Water, true, start + 100min);
        CHECK(!s.Advance(start + 129min).water);
        CHECK(s.Advance(start + 130min).water);
        s.SetInterval(ReminderKind::Movement, 90, start + 130min);
        CHECK(!s.Advance(start + 219min).movement);
        CHECK(s.Advance(start + 220min).movement);
    }
    std::cout << "All reminder scheduler tests passed.\n";
    return 0;
}
