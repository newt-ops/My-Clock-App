<div align="center">
  <img src="assets/images/app_logo.png" alt="My Clock Logo" width="96" height="96" />
  <h1>My Clock</h1>
  <p>
    <strong>An Android-first Flutter clock &amp; focus app with an anti-snooze typing challenge, organized timer presets, productivity analytics, and an Apple-inspired glass UI.</strong>
  </p>
  <p>
    <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white" alt="Android" />
    <img src="https://img.shields.io/badge/Version-1.0.3-FF9F0A" alt="Version 1.0.3" />
    <img src="https://img.shields.io/badge/License-MIT-blue" alt="MIT License" />
  </p>
</div>

---

## Why My Clock?

Standard clock apps are easy to dismiss half-asleep with a single tap or endless 5-minute snoozes, and rarely help you organize focus blocks or measure how you spend your time. **My Clock** pairs native Android alarm reliability with an intentional, calm Apple-inspired UI:

1. **No-Snooze Typing Challenge Alarms** — The only way to silence a ringing alarm is to type out your custom wake-up phrase shown as a pulsing, faded hint.
2. **Organized Focus Timers & Circular Countdown** — Group and reorder presets by category (`Study`, `Work`, `Focus`, `Break`, or custom), or launch a quick custom duration with a smooth custom-painted circular ring.
3. **Time Usage & Wake-Up Analytics** — Track daily focus goals, streaks, Day/Week/Month bar charts, category breakdowns, and alarm dismissal consistency.

---

## Features

### Alarms & Anti-Snooze Challenge
- **Zero snooze button** on the ringing screen — forces conscious wake-up before stopping the alarm.
- **Blurred Typing Challenge Modal** with a pulsing faded phrase hint inside the input field, disabled paste/selection handles, case-insensitive trimmed matching, attempt counter, heavy haptic feedback, and horizontal shake on wrong submissions.
- **Custom Alarm Settings** — Minimum 8-character wake-up phrase (with quick preset chips), weekday/daily/one-shot repeat picker, curated bundled alarm tones (`Radar`, `Chimes`, `Sunrise`, `Beacon`) + device default ringtone, live tone auditioning, vibration toggle, and optional 25-second gradual volume fade-in.
- **Native Android OS Reliability** — Hybrid Kotlin + Flutter engine using `AlarmManager.setAlarmClock`, a dedicated `AlarmForegroundService` (`WakeLock`, `USAGE_ALARM` audio, `fullScreenIntent` over lock screen), and `AlarmBootReceiver` to reschedule automatically after reboot, time changes, timezone changes, or app updates.

### Focus Timer & Presets
- **Category-Grouped & Reorderable Presets** — Filter by category, swipe to delete (with destructive confirmation dialog), drag-and-drop to reorder, and customize color tags.
- **Quick Custom Timer** — Spin up a one-off focus session via `CupertinoTimerPicker` without cluttering your saved presets.
- **Wall-Clock Accurate Countdown** — Uses persisted `endAtMs` timestamps and reconciles on app resume so timers stay exact even if backgrounded, paired with an ongoing native Android chronometer countdown notification (`TimerForegroundService`).

### Focus & Wake-Up Analytics
- **Daily Goal Ring & Streak Counter** — Tracks consecutive days with 10+ minutes of focus.
- **Interactive Charts (`fl_chart`)** — Day / Week / Month bar chart of focus minutes and a category breakdown donut chart.
- **Wake-Up Consistency Card** — Logs dismissed alarms, average wake-up time, and average typing attempts.

### Apple-Inspired UI & Performance
- **Adaptive Light & Dark Themes** — Follows system brightness or manual override, with a **Glass Blur Effects** toggle in Settings for budget GPUs.
- **Floating Glass Tab Bar with Hold-to-Scrub** — Press-and-hold (`220ms`) lifts the active pill with haptic feedback and tracks finger movement smoothly across tabs (`ValueNotifier`-isolated rebuilds so the `BackdropFilter` never re-blurs during scrub).
- **Reusable Component Kit** — Custom `AppleGlassHeader`, `GlassCard`, `GlassPillButton`, `AppleToast`, `AppleDialog` (with danger/destructive confirmations), `ShimmerSkeleton`, and spring animations.

---

## Tech Stack

| Layer | Technology |
| --- | --- |
| UI & Navigation | Flutter, Cupertino + Material adaptive theming, custom `CustomPainter` |
| State Management | `flutter_riverpod` (`Notifier`, `AsyncNotifier`, `FutureProvider`) |
| Local Persistence | `sqflite` (SQLite) + native `SharedPreferences` alarm mirror for boot rescheduling |
| Charts | `fl_chart` |
| Timezone & Formatting | `timezone`, `flutter_timezone`, `intl` |
| Native Android Layer | Kotlin (`AlarmManager`, `ForegroundService`, `BroadcastReceiver`, `MediaPlayer`, `MethodChannel` / `EventChannel`) |

---

## Project Structure

```text
android/app/src/main/kotlin/com/aymen/myclock/app/
├── MainActivity.kt               # MethodChannel/EventChannel bridge, permissions, lock-screen flags
├── AlarmScheduler.kt             # Exact AlarmManager.setAlarmClock & timer end scheduling
├── AlarmStorage.kt               # SharedPreferences JSON mirror for boot/timezone rescheduling
├── AlarmReceiver.kt              # Broadcast receiver launching alarm/timer foreground services
├── AlarmBootReceiver.kt          # Reschedules alarms on BOOT_COMPLETED / TIME_CHANGED / TIMEZONE_CHANGED
├── AlarmForegroundService.kt     # WakeLock, fullScreenIntent notification, looping audio & vibration
├── TimerForegroundService.kt     # Ongoing countdown chronometer notification & completion chime
└── TonePlayerHelper.kt           # Bundled raw WAV & system ringtone playback with fade-in

lib/
├── core/
│   ├── services/                 # DatabaseService (SQLite) & NativeAlarmBridge
│   ├── theme/                    # AppColors & AppTheme (Light / Dark tokens)
│   └── widgets/                  # AppleCard & shared exports
├── features/
│   ├── alarms/                   # AlarmsScreen, AlarmEditorSheet, AlarmRingingScreen, TypingChallengeModal
│   ├── timer/                    # TimerScreen, PresetEditorSheet, CircularTimerPainter, TimerProvider
│   ├── analytics/                # AnalyticsScreen, AnalyticsProvider, AlarmLogModel
│   └── settings/                 # SettingsSheet & SettingsProvider
├── shared/
│   ├── models/                   # TabItem
│   └── widgets/                  # FloatingTabBar, FloatingTabScaffold, AppleGlassHeader, GlassCard,
│                                 # AppleToast, AppleDialog, ShimmerSkeleton, AppleAnimations
└── main.dart                     # App root, lifecycle reconciliation, and native event listener
```

---

## Getting Started

### Prerequisites
- Flutter SDK `3.x` (Dart `^3.11.4`)
- Android SDK (API 24+ minSdk, targetSdk latest)

### Setup & Run

```bash
git clone https://github.com/newt-ops/My-Clock-App.git
cd My-Clock-App
flutter pub get
flutter test
flutter run
```

To build a release APK:

```bash
flutter build apk --release
```

---

## Android Permissions & Notes

My Clock declares the following permissions in `android/app/src/main/AndroidManifest.xml`:
- `POST_NOTIFICATIONS` — Required on Android 13+ for ringing alerts and timer notifications.
- `USE_EXACT_ALARM` / `SCHEDULE_EXACT_ALARM` — Fires alarms at the exact scheduled minute even in Doze mode.
- `USE_FULL_SCREEN_INTENT` — Displays the ringing UI over the lock screen.
- `RECEIVE_BOOT_COMPLETED`, `WAKE_LOCK`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_SPECIAL_USE`, `VIBRATE` — Keeps alarms reliable across reboots and background states.
- `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` — Optional exemption prompt in Settings for aggressive OEM battery savers.

> **Note:** On Android, manually force-stopping an app from System Settings cancels scheduled alarms until the app is reopened.

---

## License

Licensed under the [MIT License](LICENSE).
