# Notification system

Every reminder with a date rings as a local alarm. Scheduling and ringing
happen entirely on the phone: there is no push service and no network.

| Part | File |
|---|---|
| Scheduling, permissions, buttons | `lib/core/services/notification_service.dart` |
| Ringing screen | `lib/modules/alarm/` |
| Cold start from an alarm | `lib/modules/splash/views/splash_view.dart` |
| Receivers and permissions | `android/app/src/main/AndroidManifest.xml` |

## Scheduling

`scheduleReminder` first cancels the reminder's old alarm, then schedules a new
one unless the reminder has no date, is completed, or is in the past. The
reminder's id is both the notification id and its payload.

On Android it tries these modes in order:

1. `alarmClock`, the most reliable one, which also rings in Doze. If exact
   alarms aren't allowed, it starts with `inexactAllowWhileIdle` instead, and
   the alarm may ring late.
2. `exactAllowWhileIdle`, if that fails.
3. `inexactAllowWhileIdle`, if that fails too.

Alarms are scheduled when a reminder is saved, un-completed or snoozed, and
`RemindersController` reschedules all pending ones each time it loads its list.
After a restart of the phone or an app update, the plugin's
`ScheduledNotificationBootReceiver` puts them back without the app being
opened.

### Time zone

No plugin reads the phone's time zone. `_setLocalTimeZone` picks a fixed
`Etc/GMT±N` zone from the current UTC offset, in whole hours. A reminder still
rings at the right moment, because `TZDateTime.from` keeps the instant. For
repeating notifications this would not be enough: they need the real zone.

## How it rings

- **Android:** channel `reminders_alarm_channel_v3`, at maximum importance,
  with the phone's alarm sound and volume. The sound repeats until the user
  reacts (`additionalFlags: [4]`, Android's `FLAG_INSISTENT`), and a
  full-screen intent can open the app over the lock screen.
- **iOS:** a time-sensitive notification with the default sound. It doesn't
  repeat and has no Dismiss or Snooze buttons; a tap opens the ringing screen.

Android remembers a channel's settings by its id. To change the sound or
importance, use a **new id** and delete the old one in
`_configureAndroidChannels`, as was done for the first two versions.

## Dismiss, Snooze, and taps

| Action | Result |
|---|---|
| Dismiss | Cancels the alarm and marks the reminder completed, which moves it to History |
| Snooze | Moves the reminder to 5 minutes from now, saves that, and schedules it again |
| Tap, or full-screen intent | Opens `AppRoutes.alarmRinging`, which has the same two buttons |

Snoozing changes the reminder's stored date; the original time isn't kept.

Both notification buttons open the app (`showsUserInterface: true`), so they
are handled in the main isolate and `notificationTapBackground` does nothing.

- **App running:** `_onNotificationResponse` handles the button, or opens the
  ringing screen.
- **App started by the notification:** `init()` handles a button right away.
  For a tap it sets `launchedReminderId`, and `SplashView` then skips its
  animation and opens the ringing screen on top of the main one.

## Permissions

`init()` asks half a second after it finishes, so startup isn't held up.

- **Android:** notifications (`POST_NOTIFICATIONS`) and exact alarms
  (`SCHEDULE_EXACT_ALARM`, `USE_EXACT_ALARM`). The manifest also declares
  `USE_FULL_SCREEN_INTENT`, `RECEIVE_BOOT_COMPLETED`, `WAKE_LOCK` and
  `VIBRATE`.
- **iOS:** alert, badge and sound.

## Release builds

`android/app/proguard-rules.pro` keeps the plugin's and Gson's classes. Without
those rules the boot receiver crashes in release builds. The notification icons
are listed in `res/raw/keep.xml`, so they are not removed as unused.

## Tests

`test/notification_action_test.dart` covers Dismiss, Snooze, a tap, and a
deleted reminder; `test/splash_test.dart` covers starting from an alarm.
Whether an alarm really rings has to be checked on a phone.
