# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
flutter pub get                 # install dependencies
flutter analyze                 # static analysis / lint (flutter_lints rules, see analysis_options.yaml)
flutter test                    # run all tests
flutter test test/widget_test.dart --plain-name "saves the entered name locally"  # run a single test
flutter run -d <device-id>      # run on a device/simulator (flutter devices to list)
flutter build apk               # debug APK
flutter build apk --release     # release APK (build/app/outputs/flutter-apk/)
```

See `docs/ARCHITECTURE.md` for the app's layer structure, `docs/notification_system.md` for how alarms work, and `docs/DEPLOYMENT.md` for build/release details.

## Architecture

This is an **offline-only** app — there is no backend, no Firebase, no network calls anywhere in `lib/`. All persistence is local via `shared_preferences`. Do not reintroduce cloud/auth dependencies (a commented-out Firebase block was deliberately removed from `pubspec.yaml`).

State management, DI, and routing all go through **GetX** (`package:get`), not Provider/Riverpod/Bloc. Features live under `lib/modules/<feature>/` with a `controllers/` + `views/` split. Only `onboarding/`, `shell/`, `reminders/` and `alarm/` also have `bindings/`; the controllers of the other features are registered by `MainShellBinding` (see below).

The app is a **bottom-nav shell with 4 tabs** (Reminders, Schedule, Workout, Settings), not a stack of independent routes — see `lib/modules/shell/`.

- `lib/app/` — app-wide wiring: `routes/app_routes.dart` (route name constants) + `routes/app_pages.dart` (the `GetPage` list mapping each route to its view and `Binding`), and `theme/app_theme.dart` (Material 3, 16 colors, each in light + dark). The 4 tabs are not routes: they all live inside `main`. Everything else is pushed on top of it — the reminder form and history, the two customize screens, appearance, profile settings, backup/restore and the ringing alarm. The splash is `home`, not a named route.
- `lib/core/services/` — `StorageService` is the single source of truth for local persistence (wraps `SharedPreferences`: name/email/weight/height, reminders, schedule and workout items, their per-day completions, and the theme); `NotificationService` wraps `flutter_local_notifications` + `timezone` for scheduling reminder alarms and handling their Dismiss/Snooze buttons. Both are registered in `main()` via `Get.putAsync` *before* `runApp`, as are the three repositories and `AppThemeController`, so they're available everywhere via `Get.find()`. `CalendarService` (static) opens the phone's calendar app with a reminder filled in.
- `lib/data/` — `ReminderModel` + `ReminderRepository`, and `ScheduleItemModel` + `ScheduleRepository` (daily-routine item definitions, drag-reorder, and per-day completion tracking), and `WorkoutItemModel` + `WorkoutRepository` (the same for exercises, with built-in presets that are written the first time only, so a list the user emptied stays empty). `ReminderModel` and `ScheduleItemModel`'s `copyWith` need an explicit `clear*` flag to null out an optional field — passing `field: null` alone falls back to the *existing* value (`field ?? this.field`), it doesn't clear it.
- `lib/modules/onboarding/` — first-run name capture. `main.dart` checks `StorageService.userName` at startup and only routes here if no name is saved yet; once saved, every later launch goes straight to `AppRoutes.main`.
- `lib/modules/splash/` — `SplashView`, the animated start (2.3 s, then the main screen slides up over it via `SplashExitRoute`). Its first frame must match the native launch screen: after changing the logo or `SplashColors.launch`, update `flutter_native_splash` in `pubspec.yaml`, then run `python3 tool/make_splash_logo.py` and `dart run flutter_native_splash:create`. A cold start from a ringing alarm skips it.
- `lib/modules/shell/` — `MainShellBinding` is the one binding that matters most: the 4 tabs are pages of a swipeable `PageView` that stay mounted once opened (`_KeptTab`), not routes, so every tab's controller must be registered eagerly with `Get.put` here — a per-tab binding would never fire. It also registers the two customize controllers. Since `onInit` doesn't run again on a tab switch, `MainShellController._show` reloads the data another tab could have just changed, after a tap as well as a swipe.
- `lib/modules/reminders/` — tab 1: active reminders (not completed, and undated or dated today or later) + a chart of routine completions over the last 5 months + add/edit form + a pushed history route (`AppRoutes.reminderHistory`) with everything completed or from before today. Reschedules all pending reminders' notifications every time it loads, on top of the plugin's own boot receiver (declared in `AndroidManifest.xml`).
- `lib/modules/alarm/` — the full-screen ringing page (`AppRoutes.alarmRinging`, with the reminder id as argument), with Dismiss (completes the reminder) and Snooze (moves it 5 minutes from now).
- `lib/modules/schedule/` — tab 2 (`ScheduleController`/`ScheduleView`, today's checklist) and a pushed customize screen (`CustomizeScheduleController`/`CustomizeScheduleView`, add/edit/delete/reorder the item definitions), both reading the same `ScheduleRepository`.
- `lib/modules/workout/` — tab 3 (`WorkoutController`/`WorkoutView`, today's exercises, with a detail sheet for instructions, reps and sets) and its pushed customize screen, both reading the same `WorkoutRepository`.
- `lib/modules/profile/` — tab 4, labelled **Settings**: completion stats (today/week/month — sourced from `ScheduleRepository` only; reminders and workouts aren't counted) and links to the profile fields, appearance, both customize screens, and backup/restore. `ProfileController` serves this tab plus the profile and backup screens.
- **Backup & restore** (`lib/data/models/backup_model.dart`, `ProfileController`) — one JSON file with the storage keys at the top level. `BackupModel.parse` checks all of it before anything is written. When you add a storage key, add it to `StorageService.exportBackup` *and* `BackupModel._read`, and reload its controller in `ProfileController._reloadEverything`.
- **Theme** (`lib/app/theme/`, `lib/modules/appearance/`) — the color (`ThemeOption`, in `AppTheme.themes`) and light/dark/system are separate choices, stored under `selected_theme_id` and `theme_mode`. `ReminderApp` rebuilds from `AppThemeController`; don't call `Get.changeTheme`, which would override it.
- `lib/widgets/` — shared widgets used across modules (`ReminderTile`, used by the reminders list and its history screen, `TabHeader`, the gradient header of every tab, and `AppWatermark`, the faint bell behind the splash and the tabs). The shell draws one watermark behind all tabs, so each tab's `Scaffold` must keep its transparent background.

### Gotchas

- **Timezone handling**: there's no native timezone-detection plugin. `NotificationService` approximates the device's local zone from `DateTime.now().timeZoneOffset` (whole hours only, no daylight saving). Reminders still ring at the right moment, also in half-hour zones, because `TZDateTime.from` keeps the instant. It would go wrong for *repeating* notifications (`matchDateTimeComponents`), which repeat by the zone's wall clock; the app has none today.
- **`permission_handler` only supports Android/iOS/web/Windows** — not macOS/Linux. `NotificationService.requestPermissions()` catches the resulting error, so it is harmless there.
- **`flutter_local_notifications` requires per-platform init settings** — only `android` and `iOS` are set. On another target `initialize()` throws; `init()` catches and logs it, so the app starts but notifications don't work. Add that platform's settings if you need them there.
- **A schedule item's `timeMinutes` only affects its initial position** — after creation, list order is driven entirely by the persisted `order` field (settable via drag-to-reorder on the customize screen), independent of time.
