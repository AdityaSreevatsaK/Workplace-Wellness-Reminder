#ifndef UNICODE
#define UNICODE
#endif
#ifndef _UNICODE
#define _UNICODE
#endif
#ifndef WINVER
#define WINVER 0x0A00
#endif
#ifndef _WIN32_WINNT
#define _WIN32_WINNT 0x0A00
#endif

#include <windows.h>
#include <shellapi.h>
#include <shlobj.h>
#include <wtsapi32.h>
#include "ReminderScheduler.h"
#include "ClockAlignedSchedule.h"
#include "resource.h"

#include <algorithm>
#include <chrono>
#include <limits>
#include <cwchar>
#include <string>

namespace {

constexpr wchar_t kWindowClass[] = L"WorkplaceWellnessReminder.HiddenWindow";
constexpr wchar_t kRegistryPath[] = L"Software\\WorkplaceWellnessReminder";
constexpr UINT kTrayIconId = 1;
constexpr UINT_PTR kTimerId = 2;
constexpr UINT_PTR kTrayRecoveryTimerId = 3;
constexpr UINT kTrayRecoveryIntervalMs = 5000;
// At least two minutes for a slow shell to become ready at sign-in.
constexpr int kStartupTrayRetries = 24;
constexpr UINT kTrayMessage = WM_APP + 1;

constexpr UINT ID_WATER_ENABLE = 100;
constexpr UINT ID_MOVEMENT_ENABLE = 101;
constexpr UINT ID_SOUND_ENABLE = 102;
constexpr UINT ID_WATER_30 = 130;
constexpr UINT ID_WATER_45 = 145;
constexpr UINT ID_WATER_60 = 160;
constexpr UINT ID_MOVEMENT_45 = 245;
constexpr UINT ID_MOVEMENT_60 = 260;
constexpr UINT ID_MOVEMENT_90 = 290;
constexpr UINT ID_PAUSE_15 = 315;
constexpr UINT ID_PAUSE_30 = 330;
constexpr UINT ID_RESUME = 340;
constexpr UINT ID_TEST = 350;
constexpr UINT ID_PREVIEW_WATER = 351;
constexpr UINT ID_PREVIEW_MOVEMENT = 352;
constexpr UINT ID_STATUS = 353;
constexpr UINT ID_EXIT = 399;

enum class NotificationRequest { Sent, SessionInactive, WindowsRestricted, ShellRejected };
// The tray retains the approved application badge. Only the balloon icon varies.
enum class ReminderVisual { Standard, Water, Movement };

using wellness::Clock;
using wellness::ClockAlignedSchedule;
using wellness::LocalWallTime;
using wellness::ReminderKind;
using wellness::ReminderScheduler;
using wellness::Settings;

LocalWallTime CurrentLocalWallTime() {
    SYSTEMTIME time{};
    GetLocalTime(&time);
    return {static_cast<int>(time.wYear), static_cast<int>(time.wMonth),
            static_cast<int>(time.wDay), static_cast<int>(time.wHour),
            static_cast<int>(time.wMinute), static_cast<int>(time.wSecond),
            static_cast<int>(time.wMilliseconds)};
}

DWORD ReadDword(const wchar_t* name, DWORD fallback) {
    DWORD value = fallback;
    DWORD size = sizeof(value);
    const LSTATUS status = RegGetValueW(HKEY_CURRENT_USER, kRegistryPath, name,
                                        RRF_RT_REG_DWORD, nullptr, &value, &size);
    return status == ERROR_SUCCESS ? value : fallback;
}

Settings LoadSettings() {
    Settings settings;
    const DWORD water = ReadDword(L"WaterMinutes", 45);
    const DWORD movement = ReadDword(L"MovementMinutes", 60);
    if (water <= static_cast<DWORD>(std::numeric_limits<int>::max()) &&
        ReminderScheduler::IsValidInterval(static_cast<int>(water))) {
        settings.waterMinutes = static_cast<int>(water);
    }
    if (movement <= static_cast<DWORD>(std::numeric_limits<int>::max()) &&
        ReminderScheduler::IsValidInterval(static_cast<int>(movement))) {
        settings.movementMinutes = static_cast<int>(movement);
    }
    settings.waterEnabled = ReadDword(L"WaterEnabled", 1) != 0;
    settings.movementEnabled = ReadDword(L"MovementEnabled", 1) != 0;
    return settings;
}

bool SaveSettings(const Settings& settings, bool soundEnabled) {
    HKEY key = nullptr;
    if (RegCreateKeyExW(HKEY_CURRENT_USER, kRegistryPath, 0, nullptr, 0,
                        KEY_SET_VALUE, nullptr, &key, nullptr) != ERROR_SUCCESS) {
        return false;
    }
    const auto write = [key](const wchar_t* name, DWORD value) {
        return RegSetValueExW(key, name, 0, REG_DWORD,
            reinterpret_cast<const BYTE*>(&value), sizeof(value)) == ERROR_SUCCESS;
    };
    const bool ok = write(L"WaterMinutes", static_cast<DWORD>(settings.waterMinutes)) &&
                    write(L"MovementMinutes", static_cast<DWORD>(settings.movementMinutes)) &&
                    write(L"WaterEnabled", settings.waterEnabled ? 1U : 0U) &&
                    write(L"MovementEnabled", settings.movementEnabled ? 1U : 0U) &&
                    write(L"SoundEnabled", soundEnabled ? 1U : 0U);
    RegCloseKey(key);
    return ok;
}

class App {
public:
    explicit App(Settings settings, bool developerMode)
        : scheduler_(Clock::now(), settings, developerMode),
          wallClock_(CurrentLocalWallTime(), settings),
          developerMode_(developerMode),
          soundEnabled_(ReadDword(L"SoundEnabled", 1) != 0) {}
    void SetWindow(HWND hwnd) { hwnd_ = hwnd; }

    bool Start() {
        // Lock detection is required, not an optional best-effort feature.
        if (!WTSRegisterSessionNotification(hwnd_, NOTIFY_FOR_THIS_SESSION)) return false;
        sessionRegistered_ = true;
        // The shell may not be ready at sign-in. Retry from the message loop.
        if (!AddTrayIcon() && !StartTrayRecoveryTimer()) return false;
        return RearmTimer();
    }

    void Stop() {
        KillTimer(hwnd_, kTimerId);
        KillTimer(hwnd_, kTrayRecoveryTimerId);
        // Delete unconditionally: an icon can exist while trayAdded_ is false,
        // for example when the shell added it after NIM_ADD had timed out.
        NOTIFYICONDATAW nid{};
        nid.cbSize = sizeof(nid);
        nid.hWnd = hwnd_;
        nid.uID = kTrayIconId;
        Shell_NotifyIconW(NIM_DELETE, &nid);
        trayAdded_ = false;
        if (sessionRegistered_) {
            WTSUnRegisterSessionNotification(hwnd_);
            sessionRegistered_ = false;
        }
    }

    int ExitCode() const { return startupFailed_ ? 1 : 0; }

    void OnExplorerRestart() {
        trayAdded_ = false;
        RestoreTrayIcon();
    }

    void OnSessionEvent(WPARAM event) {
        // Reconnecting a remote session does not necessarily mean it is unlocked.
        switch (event) {
            case WTS_SESSION_LOCK: locked_ = true; break;
            case WTS_SESSION_UNLOCK: locked_ = false; break;
            case WTS_CONSOLE_DISCONNECT:
            case WTS_REMOTE_DISCONNECT: disconnected_ = true; break;
            case WTS_CONSOLE_CONNECT:
            case WTS_REMOTE_CONNECT: disconnected_ = false; break;
            default: return;
        }
        SyncActive();
    }

    void OnPowerEvent(WPARAM event) {
        if (event == PBT_APMSUSPEND) suspended_ = true;
        else if (event == PBT_APMRESUMEAUTOMATIC || event == PBT_APMRESUMESUSPEND)
            suspended_ = false;
        else return;
        SyncActive();
    }

    void OnTimer(WPARAM timerId) {
        if (timerId == kTrayRecoveryTimerId) {
            KillTimer(hwnd_, kTrayRecoveryTimerId);
            RestoreTrayIcon();
            return;
        }
        if (timerId != kTimerId) return;
        const bool wasPaused = scheduler_.IsPaused();
        auto due = scheduler_.Advance(Clock::now());
        if (!developerMode_) {
            const auto wall = CurrentLocalWallTime();
            const auto settings = scheduler_.GetSettings();
            if (wasPaused && !scheduler_.IsPaused()) {
                wallClock_.SuppressCurrentSlot(wall, settings);
            }
            due = wallClock_.Poll(wall, settings,
                                  scheduler_.IsSessionActive() &&
                                  !scheduler_.IsPaused());
        }
        if (due.water && due.movement) {
            ShowNotification(L"Hydration and movement break",
                             L"Drink some water, then take a short walk or stretch.");
        } else if (due.water) {
            ShowNotification(L"Hydration reminder",
                             L"Please take a short water break.", ReminderVisual::Water);
        } else if (due.movement) {
            ShowNotification(L"Movement reminder",
                             L"Stand up, walk a little or stretch for 1-2 minutes.", ReminderVisual::Movement);
        }
        CheckReminderTimer();
    }

    void OnWallClockChanged() {
        if (!developerMode_) {
            wallClock_.SuppressCurrentSlot(CurrentLocalWallTime(),
                                           scheduler_.GetSettings());
        }
        CheckReminderTimer();
    }

    void OnTrayEvent(LPARAM event) {
        // With NOTIFYICON_VERSION_4 the notification action is LOWORD(lParam).
        const UINT action = LOWORD(static_cast<DWORD_PTR>(event));
        if (action == WM_CONTEXTMENU || action == WM_RBUTTONUP ||
            action == NIN_SELECT || action == WM_LBUTTONUP) {
            ShowMenu();
        }
    }

    void OnCommand(UINT command) {
        const auto now = Clock::now();
        const auto old = scheduler_.GetSettings();
        switch (command) {
            case ID_WATER_ENABLE:
                scheduler_.SetEnabled(ReminderKind::Water, !old.waterEnabled, now);
                break;
            case ID_MOVEMENT_ENABLE:
                scheduler_.SetEnabled(ReminderKind::Movement, !old.movementEnabled, now);
                break;
            case ID_SOUND_ENABLE:
                soundEnabled_ = !soundEnabled_;
                break;
            case ID_WATER_30: case ID_WATER_45: case ID_WATER_60:
                scheduler_.SetInterval(ReminderKind::Water,
                                       static_cast<int>(command - 100), now);
                break;
            case ID_MOVEMENT_45: case ID_MOVEMENT_60: case ID_MOVEMENT_90:
                scheduler_.SetInterval(ReminderKind::Movement,
                                       static_cast<int>(command - 200), now);
                break;
            case ID_PAUSE_15:
                scheduler_.PauseFor(std::chrono::minutes(15), now);
                break;
            case ID_PAUSE_30:
                scheduler_.PauseFor(std::chrono::minutes(30), now);
                break;
            case ID_RESUME:
                scheduler_.Resume(now);
                break;
            case ID_TEST:
                ReportTestResult(ShowNotification(
                    L"Wellness reminders are ready",
                    L"Notifications appear when Windows permits them."));
                return;
            case ID_PREVIEW_WATER:
                ReportTestResult(ShowNotification(
                    L"Hydration reminder",
                    L"Please take a short water break.", ReminderVisual::Water));
                return;
            case ID_PREVIEW_MOVEMENT:
                ReportTestResult(ShowNotification(
                    L"Movement reminder",
                    L"Stand up, walk a little or stretch for 1-2 minutes.", ReminderVisual::Movement));
                return;
            case ID_STATUS:
                ShowStatus();
                return;
            case ID_EXIT:
                DestroyWindow(hwnd_);
                return;
            default:
                return;
        }
        if (!developerMode_) {
            // No newly enabled interval should fire a stale same-minute slot.
            wallClock_.SuppressCurrentSlot(CurrentLocalWallTime(),
                                           scheduler_.GetSettings());
        }
        // Developer mode must leave the stored production preferences alone.
        if (!developerMode_ && command != ID_PAUSE_15 &&
            command != ID_PAUSE_30 && command != ID_RESUME) {
            if (!SaveSettings(scheduler_.GetSettings(), soundEnabled_)) {
                MessageBoxW(hwnd_,
                    L"Unable to save reminder preferences for the next sign-in.",
                    L"Workplace Wellness Reminder", MB_OK | MB_ICONWARNING);
            }
        }
        CheckReminderTimer();
    }

private:
    void FatalTimerError() {
        MessageBoxW(hwnd_,
            L"Windows could not create the reminder timer. The app will close "
            L"rather than appear active without working reminders.",
            L"Wellness Reminder", MB_OK | MB_ICONERROR);
        DestroyWindow(hwnd_);
    }

    void RestoreTrayIcon() {
        if (startupFailed_) return;  // The error box is open; the app is closing.
        if (AddTrayIcon()) {
            KillTimer(hwnd_, kTrayRecoveryTimerId);
            return;
        }
        if (!trayEverAdded_ && ++startupTrayRetries_ >= kStartupTrayRetries) {
            FatalStartupError();
            return;
        }
        // Explorer may broadcast TaskbarCreated before the tray is ready.
        // Retry only on a failure, and stop instead of silently losing the UI.
        if (!StartTrayRecoveryTimer()) FatalTimerError();
    }

    bool StartTrayRecoveryTimer() {
        return SetTimer(hwnd_, kTrayRecoveryTimerId, kTrayRecoveryIntervalMs,
                        nullptr) != 0;
    }

    void FatalStartupError() {
        startupFailed_ = true;
        KillTimer(hwnd_, kTrayRecoveryTimerId);
        MessageBoxW(nullptr,
            L"Unable to initialise the notification area. "
            L"The application will exit without sending reminders.",
            L"Workplace Wellness Reminder", MB_OK | MB_ICONERROR);
        DestroyWindow(hwnd_);
    }

    void CheckReminderTimer() {
        if (!RearmTimer()) FatalTimerError();
    }

    bool AddTrayIcon() {
        NOTIFYICONDATAW nid{};
        nid.cbSize = sizeof(nid);
        nid.hWnd = hwnd_;
        nid.uID = kTrayIconId;
        nid.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP;
        nid.uCallbackMessage = kTrayMessage;
        const HICON appIcon = LoadIconW(GetModuleHandleW(nullptr),
                                        MAKEINTRESOURCEW(IDI_WELLNESS_APP));
        nid.hIcon = appIcon ? appIcon : LoadIconW(nullptr, IDI_INFORMATION);
        if (!lstrcpynW(nid.szTip,
                        developerMode_ ? L"Wellness Reminder [TEST MODE: 30s / 60s]"
                                       : L"Workplace Wellness Reminder",
                        static_cast<int>(ARRAYSIZE(nid.szTip)))) {
            return false;
        }
        // NIM_ADD fails if the icon already exists: Windows also broadcasts
        // TaskbarCreated on primary display DPI changes, and a timed-out add can
        // still succeed. Updating the existing icon then restores it.
        if (!Shell_NotifyIconW(NIM_ADD, &nid) &&
            !Shell_NotifyIconW(NIM_MODIFY, &nid)) {
            return false;
        }
        trayAdded_ = true;
        trayEverAdded_ = true;
        nid.uVersion = NOTIFYICON_VERSION_4;
        Shell_NotifyIconW(NIM_SETVERSION, &nid);
        return true;
    }

    // A successful request does not prove Windows displayed a banner.
    NotificationRequest ShowNotification(const wchar_t* title, const wchar_t* message,
                                         ReminderVisual visual = ReminderVisual::Standard) {
        if (!trayAdded_ || locked_ || disconnected_ || suspended_ ||
            scheduler_.IsPaused() || !scheduler_.IsSessionActive()) {
            return NotificationRequest::SessionInactive;
        }

        QUERY_USER_NOTIFICATION_STATE state = QUNS_NOT_PRESENT;
        if (FAILED(SHQueryUserNotificationState(&state)) ||
            state != QUNS_ACCEPTS_NOTIFICATIONS) {
            return NotificationRequest::WindowsRestricted;
        }

        NOTIFYICONDATAW nid{};
        nid.cbSize = sizeof(nid);
        nid.hWnd = hwnd_;
        nid.uID = kTrayIconId;
        nid.uFlags = NIF_INFO;
        // NIIF_USER + hBalloonIcon changes ONLY the notification icon. The
        // original two-runner identity stays in the tray and EXE resources.
        // Resource icons returned by LoadIconW are shared, process-lifetime
        // handles and must not be destroyed. Windows still controls whether
        // the visual is shown as requested.
        // Let Windows decide whether to play its configured notification
        // sound. Never call PlaySound/Beep, which bypasses per-app sound and
        // Do Not Disturb policy. The user can opt out from the tray.
        const DWORD silentFlag = soundEnabled_ ? 0U : NIIF_NOSOUND;
        nid.dwInfoFlags = NIIF_INFO | silentFlag | NIIF_RESPECT_QUIET_TIME;
        if (visual != ReminderVisual::Standard) {
            const WORD iconId = visual == ReminderVisual::Water
                ? IDI_WELLNESS_WATER : IDI_WELLNESS_MOVEMENT;
            nid.hBalloonIcon = LoadIconW(GetModuleHandleW(nullptr),
                                         MAKEINTRESOURCEW(iconId));
            if (nid.hBalloonIcon) {
                nid.dwInfoFlags = NIIF_USER | NIIF_LARGE_ICON |
                                  silentFlag | NIIF_RESPECT_QUIET_TIME;
            }
        }
        if (!lstrcpynW(nid.szInfoTitle, title, static_cast<int>(ARRAYSIZE(nid.szInfoTitle))) ||
            !lstrcpynW(nid.szInfo, message, static_cast<int>(ARRAYSIZE(nid.szInfo)))) {
            return NotificationRequest::ShellRejected;
        }
        if (Shell_NotifyIconW(NIM_MODIFY, &nid)) return NotificationRequest::Sent;
        // Some Windows notification hosts reject a custom balloon icon.
        // Retain the previously working stock icon as a safe fallback.
        if (nid.hBalloonIcon) {
            nid.hBalloonIcon = nullptr;
            nid.dwInfoFlags = NIIF_INFO | silentFlag | NIIF_RESPECT_QUIET_TIME;
            if (Shell_NotifyIconW(NIM_MODIFY, &nid)) return NotificationRequest::Sent;
        }
        return NotificationRequest::ShellRejected;
    }

    // Only explicit user-initiated tests can display diagnostic dialogues.
    void ReportTestResult(NotificationRequest result) {
        const wchar_t* reason = nullptr;
        switch (result) {
            case NotificationRequest::Sent:
                return;
            case NotificationRequest::SessionInactive:
                reason = L"Reminders are paused, the session is inactive, or the tray icon "
                         L"is unavailable. Resume reminders and unlock the laptop.";
                break;
            case NotificationRequest::WindowsRestricted:
                reason = L"Windows currently reports a restricted notification state. "
                         L"Check Do Not Disturb, full-screen/presentation mode and "
                         L"Settings > System > Notifications.";
                break;
            case NotificationRequest::ShellRejected:
                reason = L"Windows rejected the notification request. Exit and restart "
                         L"the application, then inspect Status and diagnostics.";
                break;
        }
        MessageBoxW(hwnd_, reason, L"Notification test could not run",
                    MB_OK | MB_ICONINFORMATION);
    }

    void ShowStatus() {
        wchar_t executable[MAX_PATH]{};
        if (!GetModuleFileNameW(nullptr, executable, MAX_PATH)) {
            if (!lstrcpynW(executable, L"(executable path unavailable)", MAX_PATH)) {
                executable[0] = L'\0';
            }
        }
        QUERY_USER_NOTIFICATION_STATE state = QUNS_NOT_PRESENT;
        const HRESULT hr = SHQueryUserNotificationState(&state);
        const wchar_t* osState = L"Unknown (Windows query failed)";
        if (SUCCEEDED(hr)) {
            switch (state) {
                case QUNS_ACCEPTS_NOTIFICATIONS:
                    osState = L"Allows requests (banner not guaranteed)"; break;
                case QUNS_NOT_PRESENT:
                    osState = L"Session locked or user not present"; break;
                case QUNS_BUSY:
                case QUNS_RUNNING_D3D_FULL_SCREEN:
                case QUNS_PRESENTATION_MODE:
                    osState = L"Busy, full-screen or presentation mode"; break;
                case QUNS_QUIET_TIME:
                    osState = L"Windows quiet time"; break;
                case QUNS_APP:
                    osState = L"Application notification restrictions"; break;
                default:
                    osState = L"Other Windows notification state"; break;
            }
        }
        const auto settings = scheduler_.GetSettings();
        const wchar_t* mode = developerMode_ ? L"Developer (30/60 seconds)"
                                            : L"Clock-aligned (local time)";
        wchar_t details[1024]{};
        swprintf_s(details, ARRAYSIZE(details),
                   L"Mode: %ls\nWater: %d minutes (%ls)\n"
                   L"Movement: %d minutes (%ls)\nSound: %ls (Windows controlled)\n"
                   L"Paused: %ls\nSession: %ls\nWindows notifications: %ls\n\n"
                   L"Executable: %ls\n\n"
                   L"Launching an .exe is not installation. "
                   L"Installation registers sign-in startup separately.",
                   mode,
                   settings.waterMinutes, settings.waterEnabled ? L"on" : L"off",
                   settings.movementMinutes, settings.movementEnabled ? L"on" : L"off",
                   soundEnabled_ ? L"on" : L"off",
                   scheduler_.IsPaused() ? L"yes" : L"no",
                   scheduler_.IsSessionActive() ? L"active" : L"inactive",
                   osState, executable);
        MessageBoxW(hwnd_, details, L"Wellness Reminder: Status",
                    MB_OK | MB_ICONINFORMATION);
    }

    void SyncActive() {
        scheduler_.SetSessionActive(!locked_ && !disconnected_ && !suspended_,
                                    Clock::now());
        if (!developerMode_) {
            wallClock_.SuppressCurrentSlot(CurrentLocalWallTime(),
                                           scheduler_.GetSettings());
        }
        CheckReminderTimer();
    }

    bool RearmTimer() {
        KillTimer(hwnd_, kTimerId);
        std::optional<wellness::Milliseconds> wait;
        if (developerMode_ || scheduler_.IsPaused()) {
            wait = scheduler_.NextWakeDelay(Clock::now());
        } else if (scheduler_.IsSessionActive()) {
            wait = ClockAlignedSchedule::NextWakeDelay(CurrentLocalWallTime(),
                                                       scheduler_.GetSettings());
        }
        if (!wait) return true;
        const auto maximum = static_cast<wellness::Milliseconds::rep>(
            std::numeric_limits<UINT>::max());
        const UINT ms = static_cast<UINT>(std::clamp(
            wait->count(), wellness::Milliseconds::rep(1), maximum));
        return SetTimer(hwnd_, kTimerId, ms, nullptr) != 0;
    }

    void ShowMenu() {
        HMENU menu = CreatePopupMenu();
        if (!menu) return;
        HMENU waterMenu = CreatePopupMenu();
        HMENU moveMenu = CreatePopupMenu();
        if (!waterMenu || !moveMenu) {
            if (waterMenu) DestroyMenu(waterMenu);
            if (moveMenu) DestroyMenu(moveMenu);
            DestroyMenu(menu);
            return;
        }
        const Settings s = scheduler_.GetSettings();
        auto add = [](HMENU target, UINT flags, UINT_PTR id, const wchar_t* label) {
            AppendMenuW(target, flags, id, label);
        };
        add(waterMenu, MF_STRING | (s.waterMinutes == 30 ? MF_CHECKED : 0),
            ID_WATER_30, L"Every 30 minutes");
        add(waterMenu, MF_STRING | (s.waterMinutes == 45 ? MF_CHECKED : 0),
            ID_WATER_45, L"Every 45 minutes");
        add(waterMenu, MF_STRING | (s.waterMinutes == 60 ? MF_CHECKED : 0),
            ID_WATER_60, L"Every 60 minutes");
        add(moveMenu, MF_STRING | (s.movementMinutes == 45 ? MF_CHECKED : 0),
            ID_MOVEMENT_45, L"Every 45 minutes");
        add(moveMenu, MF_STRING | (s.movementMinutes == 60 ? MF_CHECKED : 0),
            ID_MOVEMENT_60, L"Every 60 minutes");
        add(moveMenu, MF_STRING | (s.movementMinutes == 90 ? MF_CHECKED : 0),
            ID_MOVEMENT_90, L"Every 90 minutes");

        if (developerMode_) {
            add(menu, MF_STRING | MF_GRAYED, 0, L"TEST MODE: water 30s, movement 60s");
            add(menu, MF_SEPARATOR, 0, nullptr);
        }
        add(menu, MF_STRING | (s.waterEnabled ? MF_CHECKED : 0),
            ID_WATER_ENABLE, L"Water reminders");
        add(menu, MF_POPUP | (developerMode_ ? MF_GRAYED : 0),
            reinterpret_cast<UINT_PTR>(waterMenu), L"Water interval");
        add(menu, MF_STRING | (s.movementEnabled ? MF_CHECKED : 0),
            ID_MOVEMENT_ENABLE, L"Movement reminders");
        add(menu, MF_POPUP | (developerMode_ ? MF_GRAYED : 0),
            reinterpret_cast<UINT_PTR>(moveMenu), L"Movement interval");
        add(menu, MF_STRING | (soundEnabled_ ? MF_CHECKED : 0),
            ID_SOUND_ENABLE, L"Notification sound (Windows controlled)");
        add(menu, MF_SEPARATOR, 0, nullptr);
        add(menu, MF_STRING, ID_PAUSE_15, L"Pause for 15 minutes");
        add(menu, MF_STRING, ID_PAUSE_30, L"Pause for 30 minutes");
        if (scheduler_.IsPaused()) add(menu, MF_STRING, ID_RESUME, L"Resume reminders");
        add(menu, MF_SEPARATOR, 0, nullptr);
        add(menu, MF_STRING, ID_TEST, L"Test notification");
        add(menu, MF_STRING, ID_PREVIEW_WATER, L"Preview hydration reminder");
        add(menu, MF_STRING, ID_PREVIEW_MOVEMENT, L"Preview movement reminder");
        add(menu, MF_STRING, ID_STATUS, L"Status and diagnostics");
        add(menu, MF_STRING, ID_EXIT, L"Exit");

        POINT position{};
        GetCursorPos(&position);
        SetForegroundWindow(hwnd_);
        // Return the selection directly instead of accepting spoofable WM_COMMAND.
        const UINT command = TrackPopupMenu(
            menu, TPM_RIGHTBUTTON | TPM_BOTTOMALIGN | TPM_LEFTALIGN |
                      TPM_RETURNCMD | TPM_NONOTIFY,
            position.x, position.y, 0, hwnd_, nullptr);
        PostMessageW(hwnd_, WM_NULL, 0, 0);
        DestroyMenu(menu);
        if (command != 0) OnCommand(command);
    }

    HWND hwnd_ = nullptr;
    ReminderScheduler scheduler_;
    ClockAlignedSchedule wallClock_;
    bool developerMode_ = false;
    bool soundEnabled_ = true;
    bool trayAdded_ = false;
    bool trayEverAdded_ = false;
    int startupTrayRetries_ = 0;
    bool startupFailed_ = false;
    bool sessionRegistered_ = false;
    bool locked_ = false;
    bool disconnected_ = false;
    bool suspended_ = false;
};

// The locked file is released on process exit or crash. A malicious process
// with the SAME user rights could still cause denial of service; it is not a
// security boundary against an already compromised user session.
HANDLE AcquireInstanceLock() {
    PWSTR base = nullptr;
    if (FAILED(SHGetKnownFolderPath(FOLDERID_LocalAppData, 0, nullptr, &base))) {
        return INVALID_HANDLE_VALUE;
    }
    std::wstring directory(base);
    CoTaskMemFree(base);
    if (directory.empty()) return INVALID_HANDLE_VALUE;
    directory += L"\\WorkplaceWellnessReminder";
    if (!CreateDirectoryW(directory.c_str(), nullptr) &&
        GetLastError() != ERROR_ALREADY_EXISTS) {
        return INVALID_HANDLE_VALUE;
    }
    const DWORD attributes = GetFileAttributesW(directory.c_str());
    if (attributes == INVALID_FILE_ATTRIBUTES ||
        !(attributes & FILE_ATTRIBUTE_DIRECTORY) ||
        (attributes & FILE_ATTRIBUTE_REPARSE_POINT)) {
        return INVALID_HANDLE_VALUE;
    }
    const std::wstring path = directory + L"\\instance.lock";
    HANDLE lock = CreateFileW(path.c_str(), GENERIC_READ | GENERIC_WRITE,
                              0, nullptr, OPEN_ALWAYS,
                              FILE_ATTRIBUTE_NORMAL | FILE_FLAG_OPEN_REPARSE_POINT,
                              nullptr);
    if (lock == INVALID_HANDLE_VALUE) return lock;
    BY_HANDLE_FILE_INFORMATION info{};
    if (!GetFileInformationByHandle(lock, &info) ||
        (info.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT)) {
        CloseHandle(lock);
        return INVALID_HANDLE_VALUE;
    }
    return lock;
}

App* g_app = nullptr;
UINT g_taskbarCreated = 0;

LRESULT CALLBACK WindowProc(HWND hwnd, UINT message, WPARAM wparam, LPARAM lparam) {
    if (g_taskbarCreated != 0 && message == g_taskbarCreated && g_app) {
        g_app->OnExplorerRestart();
        return 0;
    }
    switch (message) {
        case WM_TIMER:
            if (g_app) g_app->OnTimer(wparam);
            return 0;
        case WM_WTSSESSION_CHANGE:
            if (g_app) g_app->OnSessionEvent(wparam);
            return 0;
        case WM_POWERBROADCAST:
            if (g_app) g_app->OnPowerEvent(wparam);
            return TRUE;
        case WM_TIMECHANGE:
            if (g_app) g_app->OnWallClockChanged();
            return 0;
        case kTrayMessage:
            if (g_app) g_app->OnTrayEvent(lparam);
            return 0;
        case WM_DESTROY:
            if (g_app) g_app->Stop();
            PostQuitMessage(g_app ? g_app->ExitCode() : 0);
            return 0;
        default:
            return DefWindowProcW(hwnd, message, wparam, lparam);
    }
}

}  // namespace

int WINAPI WinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE,
                   _In_ LPSTR, _In_ int) {
    // No app-local DLLs are loaded. Restrict subsequent basename-only loads.
    if (!SetDefaultDllDirectories(LOAD_LIBRARY_SEARCH_SYSTEM32)) {
        MessageBoxW(nullptr, L"Windows could not restrict DLL search paths.",
                    L"Workplace Wellness Reminder", MB_OK | MB_ICONERROR);
        return 1;
    }
    HANDLE instanceLock = AcquireInstanceLock();
    if (instanceLock == INVALID_HANDLE_VALUE) {
        const DWORD error = GetLastError();
        if (error != ERROR_SHARING_VIOLATION) {
            MessageBoxW(nullptr, L"Unable to acquire the per-user instance lock.",
                        L"Workplace Wellness Reminder", MB_OK | MB_ICONERROR);
            return 1;
        }
        if (wcsstr(GetCommandLineW(), L"--dev-test") != nullptr) {
            MessageBoxW(nullptr,
                L"Wellness Reminder is already running. Exit the existing tray "
                L"instance, then launch --dev-test again.",
                L"Already running", MB_OK | MB_ICONINFORMATION);
        }
        return 0;
    }

    g_taskbarCreated = RegisterWindowMessageW(L"TaskbarCreated");
    WNDCLASSEXW klass{};
    klass.cbSize = sizeof(klass);
    klass.lpfnWndProc = WindowProc;
    klass.hInstance = instance;
    klass.lpszClassName = kWindowClass;
    if (!RegisterClassExW(&klass)) {
        CloseHandle(instanceLock);
        return 1;
    }

    int argumentCount = 0;
    LPWSTR* arguments = CommandLineToArgvW(GetCommandLineW(), &argumentCount);
    if (!arguments) {
        CloseHandle(instanceLock);
        return 1;
    }
    const bool developerMode = argumentCount == 2 &&
                               lstrcmpW(arguments[1], L"--dev-test") == 0;
    const bool validArguments = argumentCount == 1 || developerMode;
    LocalFree(arguments);
    if (!validArguments) {
        MessageBoxW(nullptr, L"Unsupported argument. Use --dev-test for short-interval testing.",
                    L"Workplace Wellness Reminder", MB_OK | MB_ICONWARNING);
        CloseHandle(instanceLock);
        return 2;
    }

    App app(LoadSettings(), developerMode);
    g_app = &app;
    HWND hwnd = CreateWindowExW(0, kWindowClass, L"Workplace Wellness Reminder",
                                WS_OVERLAPPED, 0, 0, 0, 0, nullptr, nullptr, instance, nullptr);
    if (!hwnd) {
        g_app = nullptr;
        CloseHandle(instanceLock);
        return 1;
    }
    app.SetWindow(hwnd);
    if (!app.Start()) {
        MessageBoxW(nullptr, L"Unable to initialise the notification area or lock detection."
                    L" The application will exit without sending reminders.",
                    L"Workplace Wellness Reminder", MB_OK | MB_ICONERROR);
        DestroyWindow(hwnd);
        g_app = nullptr;
        CloseHandle(instanceLock);
        return 1;
    }

    MSG message{};
    while (GetMessageW(&message, nullptr, 0, 0) > 0) {
        TranslateMessage(&message);
        DispatchMessageW(&message);
    }
    g_app = nullptr;
    CloseHandle(instanceLock);
    return static_cast<int>(message.wParam);
}
