#pragma once

#include <chrono>
#include <optional>

namespace wellness {

using Clock = std::chrono::steady_clock;
using TimePoint = Clock::time_point;
using Milliseconds = std::chrono::milliseconds;

enum class ReminderKind { Water, Movement };

struct Settings {
    int waterMinutes = 45;
    int movementMinutes = 60;
    bool waterEnabled = true;
    bool movementEnabled = true;
};

struct DueReminders {
    bool water = false;
    bool movement = false;
};

// Pure, OS-independent reminder logic. Count only active-session time.
// Missed reminders are never queued or replayed after lock, sleep or pause.
class ReminderScheduler {
public:
    explicit ReminderScheduler(TimePoint now, Settings settings = {}, bool developerTestMode = false);

    DueReminders Advance(TimePoint now);
    void SetSessionActive(bool active, TimePoint now);
    void PauseFor(std::chrono::minutes duration, TimePoint now);
    void Resume(TimePoint now);
    void SetInterval(ReminderKind kind, int minutes, TimePoint now);
    void SetEnabled(ReminderKind kind, bool enabled, TimePoint now);

    Settings GetSettings() const;
    bool IsPaused() const { return paused_; }
    bool IsSessionActive() const { return sessionActive_; }
    std::optional<Milliseconds> NextWakeDelay(TimePoint now) const;

    static bool IsValidInterval(int minutes) { return minutes >= 5 && minutes <= 180; }

private:
    struct Reminder {
        int intervalMinutes;
        Milliseconds remaining;
        bool enabled;
    };

    static Milliseconds Interval(int minutes);
    static bool Update(Reminder& reminder, Milliseconds elapsed, Milliseconds period);
    Milliseconds EffectiveInterval(ReminderKind kind, int minutes) const;
    void RestartCountdowns();

    Reminder water_;
    Reminder movement_;
    TimePoint last_;
    TimePoint pausedUntil_{};
    bool sessionActive_ = true;
    bool paused_ = false;
    bool developerTestMode_ = false;
};

}  // namespace wellness
