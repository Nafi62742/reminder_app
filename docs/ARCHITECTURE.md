# Architecture

`reminder_app` (RemindLy) is an **offline-only** reminder app. There is no
backend, no Firebase, no accounts, and no network calls anywhere in `lib/`.
Every piece of data (profile, reminders, daily routine, workouts and their
completion history, theme) lives on-device in `shared_preferences`. After an
animated splash, the app opens to a name-capture screen on first launch and to
the main 4-tab shell on every launch after that.

State management, dependency injection, and routing all go through
[GetX](https://pub.dev/packages/get) (`package:get`).

## Layers

```
lib/
├── main.dart            # registers services, picks the route after the splash
├── app/
│   ├── routes/          # route names + GetPage table
│   └── theme/           # 16 colors, light + dark, and their controller
├── core/
│   ├── constants/       # SharedPreferences key names, app name
│   ├── services/        # StorageService, NotificationService, CalendarService
│   └── utils/           # date/time + schedule-time formatting
├── data/
│   ├── models/          # reminder, schedule item, workout item, backup
│   └── repositories/    # reminders, schedule, workouts
├── generated/           # asset path constants
├── modules/
│   ├── splash/          # animated start, continues the native launch screen
│   ├── onboarding/      # first-run name capture
│   ├── shell/           # bottom-nav shell hosting the 4 tabs
│   ├── reminders/       # tab 1: list, add/edit form, history
│   ├── schedule/        # tab 2: daily routine checklist, customize screen
│   ├── workout/         # tab 3: exercises, detail sheet, customize screen
│   ├── profile/         # tab 4 (Settings): stats, profile, backup/restore
│   ├── appearance/      # color and light/dark choice
│   └── alarm/           # full-screen page of a ringing reminder
└── widgets/             # shared widgets (TabHeader, ReminderTile, AppWatermark)
```

### `app/` — wiring

- `routes/app_routes.dart` + `routes/app_pages.dart` — the route names and the
  `GetPage` list. The four tabs are **not** routes; they are all inside `main`.

  | Route | Screen | Own binding |
  |---|---|---|
  | `onboarding` | Name capture | yes |
  | `main` | The 4-tab shell | yes |
  | `addReminder`, `editReminder` | Reminder form | yes |
  | `reminderHistory` | History | yes |
  | `alarmRinging` | Ringing alarm | yes |
  | `customizeSchedule`, `customizeWorkout` | Item editors | no |
  | `profileSettings`, `appearance`, `backupRestore` | Settings screens | no |

  Screens without a binding use controllers that `MainShellBinding` or `main()`
  already registered. The splash is the app's `home`, not a named route.
- `theme/app_theme.dart` — `AppTheme.themes` lists the 16 colors. Each feeds
  `ColorScheme.fromSeed` for a light and a dark `ThemeData`.
- `theme/app_theme_controller.dart` — holds the chosen color and the
  light/dark/system mode, which are stored separately. `ReminderApp` rebuilds
  when either changes. The default is Ocean in light mode.

### `core/` — cross-cutting services

- `services/storage_service.dart` — the **only** place that touches
  `SharedPreferences`. It exposes:
  - `userName` / `userEmail` / `userWeightKg` / `userHeightCm` — profile
    fields (only `userName` is required).
  - Reminders, schedule items and workout items — each one JSON array under a
    single key, plus an auto-incrementing id counter. A reminder's id doubles
    as its notification id, since `flutter_local_notifications` requires ints.
  - Schedule and workout completions — which items were checked off on a given
    day. All days are in one JSON map (`{"2026-07-20": [1,3,4], ...}`) per
    kind; the day's key comes from `DateTimeFormatter.dateKey`.
  - `selectedThemeId` / `themeMode`.
  - `exportBackup` / `restoreBackup` — all of the above at once. A failed
    restore puts the old values back.
- `services/notification_service.dart` — wraps `flutter_local_notifications` +
  `timezone`: one alarm per reminder, plus its Dismiss and Snooze buttons. See
  [notification_system.md](notification_system.md).
- `services/calendar_service.dart` — opens the phone's calendar app with a
  reminder filled in (`add_2_calendar`).
- `constants/app_constants.dart` — `StorageKeys` and `AppConstants.appName`.
- `utils/date_time_formatter.dart` — reminder display formatting, plus the
  `dateKey`/`startOfDay` helpers.
- `utils/schedule_time_formatter.dart` — converts between `TimeOfDay` and the
  minutes-since-midnight int a `ScheduleItemModel` persists.

`main()` registers the services, the repositories and `AppThemeController`
**before** `runApp`, so every module can reach them with `Get.find()`.

### `data/` — models + repositories

- `models/reminder_model.dart` — `ReminderModel { id, title, description?,
  dateTime?, isCompleted }`. `copyWith` takes `clearDescription` and
  `clearDateTime` flags: passing `null` alone keeps the existing value
  (`description ?? this.description`). `ScheduleItemModel.copyWith` has
  `clearTime` for the same reason.
- `models/schedule_item_model.dart` — `ScheduleItemModel { id, title,
  timeMinutes?, order }`. `order` is what drives display order.
- `models/workout_item_model.dart` — `WorkoutItemModel { id, title,
  instructions, durationMinutes, targetReps, sets, category, order }`, and the
  six built-in presets.
- `models/backup_model.dart` — reads and checks a whole backup before anything
  is written, and rejects a wrong, damaged or too new one with a message for
  the user. The file is one JSON object with the storage keys at the top level.
- `repositories/reminder_repository.dart` — `getAll/create/update/delete`.
  Every write re-serializes the full list. Fine at personal-app scale; not
  designed for large reminder counts.
- `repositories/schedule_repository.dart` — item CRUD, `reorder`, and the
  completion methods used by the Schedule tab, the Settings stats and the
  chart on the Reminders tab.
  - An item's `timeMinutes` is only used once for ordering, at creation, to
    pick its initial position (before the first item with a later or no time).
    After that, position is governed by the persisted `order`, which is
    re-sequenced after any add/delete/reorder (`_reindexed`).
- `repositories/workout_repository.dart` — the same for exercises. New ones go
  to the end. An empty list is filled with the presets when it is read, so
  deleting every exercise brings them back.

### `modules/` — features

- **`splash/`** — `SplashView` continues the phone's launch screen, plays for
  2.3 s, then slides the main screen up over itself (or goes to onboarding).
  A cold start from a ringing alarm skips it.
- **`onboarding/`** — validates a non-empty name, saves it, and navigates with
  `Get.offAllNamed(AppRoutes.main)`. It never re-appears once a name is saved.
- **`shell/`** — `MainShellView` is a `Scaffold` with a swipeable `PageView`
  and a custom bottom bar (`ShellNavBar`). A tab stays mounted once opened, so
  `onInit` doesn't run again on a switch.
  - `MainShellBinding` registers *every* tab's controller, and those of the two
    customize screens, up front with `Get.put`. A per-tab binding would never
    fire, as tabs aren't routes.
  - `MainShellController` reloads the data another tab could have changed when
    a tab is shown, after a tap or a swipe.
- **`reminders/`** — tab 1.
  - `RemindersController` shows the reminders that aren't completed and are
    undated or dated **today or later**, above a chart of routine completions
    in the last five months. Every load also reschedules the alarms of all
    pending reminders.
  - `ReminderFormController` serves both the add and edit routes; a
    `ReminderModel` in `Get.arguments` means edit. A date needs a time and the
    other way round, and a newly picked moment can't be in the past.
  - `ReminderHistoryController` shows every reminder that is completed or from
    before today, most recent first.
- **`schedule/`** — tab 2. `ScheduleController` shows the routine items and
  which are checked off *today*. `CustomizeScheduleController` (pushed screen)
  adds, edits, deletes and reorders the items.
- **`workout/`** — tab 3. `WorkoutController` shows the exercises, today's
  progress, and a detail sheet where reps and sets can be changed.
  `CustomizeWorkoutController` (pushed screen) edits the exercises and can
  reset them to the presets.
- **`profile/`** — tab 4, labelled **Settings**. `ProfileController` serves
  three screens: the tab with the completion stats (routine items only;
  reminders and workouts are *not* counted) and links, the profile fields, and
  backup & restore. After a restore it cancels the old alarms and reloads every
  tab and the theme.
- **`appearance/`** — the color and light/dark/system choice, used on Apply.
- **`alarm/`** — the page of a ringing reminder, with Dismiss and Snooze.

### `widgets/`

Widgets used by more than one module: `TabHeader` (the header of every tab),
`ReminderTile` (the row in the reminders list and its history), and
`AppWatermark` (the faint bell behind the splash and the tabs). The shell draws
one watermark behind all tabs, whose `Scaffold`s are transparent.

## Data flow at a glance

```
main()
  → StorageService → repositories → NotificationService → AppThemeController
  → load the splash logo
  → runApp(home: SplashView(nextRoute: userName == null ? onboarding : main))

Splash
  ├─ started by a tap on an alarm → main, with alarmRinging on top
  ├─ no name yet                  → onboarding → save name → main
  └─ otherwise                    → main

MainShellView (route `main`)
  ├─ Reminders
  │    ├─ tap +               → addReminder  → save() → back
  │    ├─ tap a reminder      → editReminder (arguments: ReminderModel) → save() → back
  │    ├─ checkbox            → repository.update + cancel/reschedule the alarm
  │    ├─ delete              → repository.delete + cancel the alarm
  │    ├─ calendar icon       → the phone's calendar app
  │    └─ history icon        → reminderHistory
  ├─ Schedule   — toggles today's completion; tune icon → customizeSchedule
  ├─ Workout    — toggles today's completion; tune icon → customizeWorkout
  └─ Settings   → profileSettings, appearance, customizeSchedule,
                  customizeWorkout, backupRestore
```

## Platform notes

Android and iOS are the real targets. On the others:

- `permission_handler` doesn't support macOS or Linux. The error is caught in
  `NotificationService.requestPermissions()`.
- `InitializationSettings` only has `android` and `iOS` settings. Elsewhere
  `initialize()` throws; `NotificationService.init()` catches and logs it, so
  the app starts, but notifications don't work.
