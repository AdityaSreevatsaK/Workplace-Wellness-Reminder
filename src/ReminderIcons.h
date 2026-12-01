#pragma once

#include <windows.h>
#include "ReminderScheduler.h"

namespace wellness {

// Two tiny in-memory icons. No image files, framework, network or brand assets.
// Returned HICON must be released with DestroyIcon.
HICON CreateReminderIcon(ReminderKind kind);

}  // namespace wellness
