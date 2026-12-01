#include "ReminderScheduler.h"

#include <algorithm>
#include <stdexcept>

namespace wellness {

Milliseconds ReminderScheduler::Interval(int minutes) {
    if (!IsValidInterval(minutes)) {
        throw std::invalid_argument("Reminder interval must be between 5 and 180 minutes");
    }
    return std::chrono::duration_cast<Milliseconds>(std::chrono::minutes(minutes));
}

ReminderScheduler::ReminderScheduler(TimePoint now, Settings settings, bool developerTestMode)
    : water_{settings.waterMinutes, Interval(settings.waterMinutes), settings.waterEnabled},
      movement_{settings.movementMinutes, Interval(settings.movementMinutes), settings.movementEnabled},
      last_(now),
      developerTestMode_(developerTestMode) {
    RestartCountdowns();
}

Milliseconds ReminderScheduler::EffectiveInterval(ReminderKind kind, int minutes) const {
    if (developerTestMode_) {
        return kind == ReminderKind::Water ? Milliseconds(30000) : Milliseconds(60000);
    }
    return Interval(minutes);
}

bool ReminderScheduler::Update(Reminder& reminder, Milliseconds elapsed, Milliseconds period) {
    if (!reminder.enabled) return false;
    if (elapsed >= reminder.remaining) {
        // One reminder maximum, even after a delayed timer callback.
        reminder.remaining = period;
        return true;
    }
    reminder.remaining -= elapsed;
    return false;
}

DueReminders ReminderScheduler::Advance(TimePoint now) {
    if (now < last_) {
        last_ = now;
        return {};
    }
    if (paused_) {
        if (now < pausedUntil_) {
            last_ = now;
            return {};
        }
        paused_ = false;
        RestartCountdowns();
        last_ = now;
        return {};  // Ending a pause must not produce an immediate pop-up.
    }

    auto elapsed = std::chrono::duration_cast<Milliseconds>(now - last_);
    last_ = now;
    if (!sessionActive_) return {};

    return {Update(water_, elapsed, EffectiveInterval(ReminderKind::Water, water_.intervalMinutes)),
            Update(movement_, elapsed, EffectiveInterval(ReminderKind::Movement, movement_.intervalMinutes))};
}

void ReminderScheduler::RestartCountdowns() {
    water_.remaining = EffectiveInterval(ReminderKind::Water, water_.intervalMinutes);
    movement_.remaining = EffectiveInterval(ReminderKind::Movement, movement_.intervalMinutes);
}

void ReminderScheduler::SetSessionActive(bool active, TimePoint now) {
    Advance(now);
    sessionActive_ = active;
    last_ = now;
}

void ReminderScheduler::PauseFor(std::chrono::minutes duration, TimePoint now) {
    if (duration <= std::chrono::minutes::zero()) {
        throw std::invalid_argument("Pause duration must be positive");
    }
    Advance(now);
    paused_ = true;
    pausedUntil_ = now + duration;
    RestartCountdowns();
    last_ = now;
}

void ReminderScheduler::Resume(TimePoint now) {
    paused_ = false;
    RestartCountdowns();
    last_ = now;
}

void ReminderScheduler::SetInterval(ReminderKind kind, int minutes, TimePoint now) {
    Interval(minutes);  // Validate persisted employee preferences, even in developer mode.
    Advance(now);
    auto& reminder = kind == ReminderKind::Water ? water_ : movement_;
    reminder.intervalMinutes = minutes;
    reminder.remaining = EffectiveInterval(kind, minutes);
}

void ReminderScheduler::SetEnabled(ReminderKind kind, bool enabled, TimePoint now) {
    Advance(now);
    auto& reminder = kind == ReminderKind::Water ? water_ : movement_;
    reminder.enabled = enabled;
    reminder.remaining = EffectiveInterval(kind, reminder.intervalMinutes);
}

Settings ReminderScheduler::GetSettings() const {
    return {water_.intervalMinutes, movement_.intervalMinutes, water_.enabled, movement_.enabled};
}

std::optional<Milliseconds> ReminderScheduler::NextWakeDelay(TimePoint now) const {
    if (!sessionActive_) return std::nullopt;
    if (paused_) {
        if (now >= pausedUntil_) return Milliseconds(1);
        return std::max(Milliseconds(1),
                        std::chrono::duration_cast<Milliseconds>(pausedUntil_ - now));
    }

    std::optional<Milliseconds> next;
    if (water_.enabled) next = water_.remaining;
    if (movement_.enabled) {
        next = next ? std::min(*next, movement_.remaining) : movement_.remaining;
    }
    if (!next) return std::nullopt;

    auto elapsed = now >= last_ ? std::chrono::duration_cast<Milliseconds>(now - last_)
                                : Milliseconds::zero();
    return std::max(Milliseconds(1), *next - elapsed);
}

}  // namespace wellness
