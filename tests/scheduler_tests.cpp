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
    std::cout << "All reminder scheduler tests passed.\n";
    return 0;
}
