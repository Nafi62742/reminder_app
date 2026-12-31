import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../app/routes/app_routes.dart';
import '../../data/models/reminder_model.dart';
import '../../data/repositories/reminder_repository.dart';
import '../../modules/reminders/controllers/reminders_controller.dart';

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse notificationResponse) {
  // Action buttons have showsUserInterface: true, so they launch the app
  // and trigger onDidReceiveNotificationResponse in the main isolate.
}

/// Schedules and cancels local notifications for reminders. All scheduling
/// is strictly on-device using Android's AlarmManager (alarmClock mode)
/// and iOS's UserNotifications framework — zero network or cloud dependency.
class NotificationService extends GetxService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String channelId = 'reminders_alarm_channel_v3';
  static const String channelName = 'Reminders Alarms';
  static const String channelDescription = 'Alarms and alerts for scheduled reminders';

  /// Stores reminderId if the app cold-started from an alarm notification tap or full-screen intent.
  int? launchedReminderId;

  static final AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
    channelId,
    channelName,
    channelDescription: channelDescription,
    importance: Importance.max,
    priority: Priority.max,
    largeIcon: const DrawableResourceAndroidBitmap('ic_notification_large'),
    playSound: true,
    sound: const UriAndroidNotificationSound('content://settings/system/alarm_alert'),
    audioAttributesUsage: AudioAttributesUsage.alarm,
    category: AndroidNotificationCategory.alarm,
    fullScreenIntent: true,
    additionalFlags: Int32List.fromList(<int>[4]), // insistent (loop sound until interacted)
    enableVibration: true,
    vibrationPattern: Int64List.fromList(<int>[0, 1000, 500, 1000]),
    actions: const <AndroidNotificationAction>[
      AndroidNotificationAction(
        'dismiss_action',
        'Dismiss',
        showsUserInterface: true,
      ),
      AndroidNotificationAction(
        'snooze_action',
        'Snooze',
        showsUserInterface: true,
      ),
    ],
  );

  static const DarwinNotificationDetails _darwinDetails =
      DarwinNotificationDetails(
    presentAlert: true,
    presentBadge: true,
    presentSound: true,
    sound: 'default',
    interruptionLevel: InterruptionLevel.timeSensitive,
  );

  Future<NotificationService> init() async {
    try {
      tz_data.initializeTimeZones();
      _setLocalTimeZone();

      const androidInit = AndroidInitializationSettings('ic_notification');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      try {
        await _plugin.initialize(
          settings: const InitializationSettings(
            android: androidInit,
            iOS: darwinInit,
          ),
          onDidReceiveNotificationResponse: _onNotificationResponse,
          onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
        );
      } catch (e) {
        debugPrint('ic_notification init failed ($e), falling back to @mipmap/ic_launcher');
        await _plugin.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),
            iOS: darwinInit,
          ),
          onDidReceiveNotificationResponse: _onNotificationResponse,
          onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
        );
      }

      // Explicitly configure and create the Android channel
      await _configureAndroidChannels();

      // Check if cold start was triggered by notification
      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails != null && launchDetails.didNotificationLaunchApp) {
        final response = launchDetails.notificationResponse;
        final reminderId = int.tryParse(response?.payload ?? '');
        // Dismiss and Snooze are done right away; only a tap on the alarm
        // itself opens the ringing screen.
        if (reminderId != null &&
            !await handleAction(reminderId, response?.actionId)) {
          launchedReminderId = reminderId;
        }
      }
    } catch (e) {
      debugPrint('NotificationService init error: $e');
    }

    // Request permissions asynchronously after startup so main() / runApp() is never blocked
    Future.delayed(const Duration(milliseconds: 500), requestPermissions);

    return this;
  }

  /// Explicitly creates the high-importance alarm channel and removes older channels
  /// so that Android (especially Samsung / Xiaomi) doesn't reuse lower-importance cached channels.
  Future<void> _configureAndroidChannels() async {
    try {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin == null) return;

      // Delete deprecated channel IDs if they exist
      await androidPlugin.deleteNotificationChannel(
        channelId: 'reminders_alarm_channel',
      );
      await androidPlugin.deleteNotificationChannel(
        channelId: 'reminders_alarm_channel_v2',
      );

      // Create new max-importance channel
      final alarmChannel = AndroidNotificationChannel(
        channelId,
        channelName,
        description: channelDescription,
        importance: Importance.max,
        playSound: true,
        sound: const UriAndroidNotificationSound('content://settings/system/alarm_alert'),
        audioAttributesUsage: AudioAttributesUsage.alarm,
        enableVibration: true,
        vibrationPattern: Int64List.fromList(<int>[0, 1000, 500, 1000]),
      );
      await androidPlugin.createNotificationChannel(alarmChannel);
    } catch (e) {
      debugPrint('Error configuring notification channels: $e');
    }
  }

  Future<void> _onNotificationResponse(NotificationResponse details) async {
    final reminderId = int.tryParse(details.payload ?? '');
    if (reminderId == null) return;
    if (await handleAction(reminderId, details.actionId)) return;
    // Notification tapped or full-screen intent triggered -> show alarm ringing screen
    Get.toNamed(AppRoutes.alarmRinging, arguments: reminderId);
  }

  /// Does what the notification's Dismiss or Snooze button says. Returns
  /// false when [actionId] is neither, as for a tap on the notification.
  Future<bool> handleAction(int reminderId, String? actionId) async {
    if (actionId != 'dismiss_action' && actionId != 'snooze_action') {
      return false;
    }
    await cancelReminder(reminderId);
    final repo = Get.find<ReminderRepository>();
    final reminder = repo.getAll().firstWhereOrNull((r) => r.id == reminderId);
    if (reminder == null) return true;
    if (actionId == 'snooze_action') {
      await snoozeReminder(reminder);
      return true;
    }
    await repo.update(reminder.copyWith(isCompleted: true));
    // Not there yet when the button started the app.
    if (Get.isRegistered<RemindersController>()) {
      Get.find<RemindersController>().reload();
    }
    return true;
  }

  // The `timezone` package defaults tz.local to UTC unless told otherwise.
  // Without a native timezone-lookup plugin, approximate the device's zone
  // from its current UTC offset.
  void _setLocalTimeZone() {
    final offset = DateTime.now().timeZoneOffset;
    final sign = offset.isNegative ? '+' : '-';
    final hours = offset.abs().inHours;
    final name = hours == 0 ? 'UTC' : 'Etc/GMT$sign$hours';
    if (tz.timeZoneDatabase.locations.containsKey(name)) {
      tz.setLocalLocation(tz.getLocation(name));
    } else {
      tz.setLocalLocation(tz.UTC);
    }
  }

  Future<void> requestPermissions() async {
    try {
      await Permission.notification.request();
    } catch (_) {}

    try {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.requestNotificationsPermission();
        await androidPlugin.requestExactAlarmsPermission();
      }
    } catch (_) {}

    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (_) {}

    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (_) {}
  }

  /// Schedules a reminder offline backed by Android's AlarmManager (alarmClock mode)
  /// or iOS's local notification engine.
  Future<void> scheduleReminder(ReminderModel reminder) async {
    await cancelReminder(reminder.id);
    if (reminder.dateTime == null ||
        reminder.isCompleted ||
        reminder.dateTime!.isBefore(DateTime.now())) {
      return;
    }

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final canScheduleExact = androidPlugin == null ||
        (await androidPlugin.canScheduleExactNotifications() ?? true);

    // AndroidScheduleMode.alarmClock uses AlarmManager.setAlarmClock() —
    // the highest priority Android wake-up mechanism that ignores Doze mode.
    final primaryMode = canScheduleExact
        ? AndroidScheduleMode.alarmClock
        : AndroidScheduleMode.inexactAllowWhileIdle;

    final targetDateTime = tz.TZDateTime.from(reminder.dateTime!, tz.local);

    try {
      await _plugin.zonedSchedule(
        id: reminder.id,
        title: reminder.title,
        body: reminder.description,
        scheduledDate: targetDateTime,
        notificationDetails: NotificationDetails(
          android: _androidDetails,
          iOS: _darwinDetails,
        ),
        androidScheduleMode: primaryMode,
        payload: reminder.id.toString(),
      );
    } catch (e) {
      debugPrint('Primary alarmClock schedule failed ($e), falling back to exactAllowWhileIdle');
      try {
        await _plugin.zonedSchedule(
          id: reminder.id,
          title: reminder.title,
          body: reminder.description,
          scheduledDate: targetDateTime,
          notificationDetails: NotificationDetails(
            android: _androidDetails,
            iOS: _darwinDetails,
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          payload: reminder.id.toString(),
        );
      } catch (fallbackError) {
        debugPrint('Fallback exact schedule also failed ($fallbackError), scheduling inexact');
        await _plugin.zonedSchedule(
          id: reminder.id,
          title: reminder.title,
          body: reminder.description,
          scheduledDate: targetDateTime,
          notificationDetails: NotificationDetails(
            android: _androidDetails,
            iOS: _darwinDetails,
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: reminder.id.toString(),
        );
      }
    }
  }

  Future<void> snoozeReminder(ReminderModel reminder) async {
    final snoozeTime = DateTime.now().add(const Duration(minutes: 5));
    final snoozedReminder = reminder.copyWith(dateTime: snoozeTime);

    // 1. Persist the snoozed time
    final repo = Get.find<ReminderRepository>();
    await repo.update(snoozedReminder);

    // 2. Schedule the alarm for new time
    await scheduleReminder(snoozedReminder);

    // 3. Refresh controller to update UI
    if (Get.isRegistered<RemindersController>()) {
      Get.find<RemindersController>().onInit();
    }
  }

  Future<void> cancelReminder(int id) async {
    await _plugin.cancel(id: id);
  }
}
