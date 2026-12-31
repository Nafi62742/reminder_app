import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:reminder_app/app/theme/app_theme.dart';
import 'package:reminder_app/app/theme/app_theme_controller.dart';
import 'package:reminder_app/core/services/notification_service.dart';
import 'package:reminder_app/core/services/storage_service.dart';
import 'package:reminder_app/data/models/backup_model.dart';
import 'package:reminder_app/data/models/reminder_model.dart';
import 'package:reminder_app/data/repositories/reminder_repository.dart';
import 'package:reminder_app/data/repositories/schedule_repository.dart';
import 'package:reminder_app/data/repositories/workout_repository.dart';
import 'package:reminder_app/modules/profile/views/backup_restore_view.dart';
import 'package:reminder_app/modules/reminders/controllers/reminders_controller.dart';
import 'package:reminder_app/modules/schedule/controllers/schedule_controller.dart';
import 'package:reminder_app/modules/shell/bindings/main_shell_binding.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeNotifications extends NotificationService {
  final cancelled = <int>[];
  final scheduled = <int>[];

  @override
  Future<void> cancelReminder(int id) async => cancelled.add(id);

  @override
  Future<void> scheduleReminder(ReminderModel reminder) async =>
      scheduled.add(reminder.id);
}

String _reminders(List<int> ids) => jsonEncode([
      for (final id in ids)
        {
          'id': id,
          'title': 'Reminder $id',
          'dateTime': '2999-01-01T09:00:00.000',
          'isCompleted': false,
        },
    ]);

void main() {
  late StorageService storage;

  Future<void> start(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    storage = await StorageService().init();
  }

  Matcher failsWith(String part) => throwsA(
        isA<FormatException>().having((e) => e.message, 'message', contains(part)),
      );

  group('BackupModel', () {
    test('everything comes back the same', () async {
      await start({
        'user_name': 'Alex',
        'user_weight_kg': 70.5,
        'reminders': _reminders([1, 2]),
        'next_reminder_id': 2,
        'schedule_items': '[{"id":1,"title":"Wake up","order":0}]',
        'next_schedule_item_id': 1,
        'schedule_completions': '{"2026-12-31":[1]}',
        'selected_theme_id': 'midnight',
      });
      final before = storage.exportBackup();
      final now = DateTime(2026, 12, 31, 16, 40);
      final backup = BackupModel.parse(BackupModel.encode(before, now));
      expect(backup.createdAt, now);
      expect(backup.reminderCount, 2);
      expect(backup.scheduleCount, 1);

      // Another phone, with a value the backup doesn't have.
      await start({'user_name': 'Sam', 'user_email': 'sam@example.com'});
      await storage.restoreBackup(backup.values);
      expect(storage.userEmail, isNull);
      expect(storage.userWeightKg, 70.5);
      expect(storage.getReminders(), hasLength(2));
      expect(storage.getCompletions('2026-12-31'), {1});
      expect(storage.selectedThemeId, 'midnight');
    });

    test('reads a backup from before dates and versions were added', () {
      final backup = BackupModel.parse(
        jsonEncode({'user_name': 'Alex', 'reminders': _reminders([4])}),
      );
      expect(backup.createdAt, isNull);
      expect(backup.reminderCount, 1);
      // Keys it doesn't know are left alone, not cleared.
      expect(backup.values.containsKey('workout_items'), isFalse);
    });

    test('a new reminder never takes a restored one\'s id', () async {
      await start({'user_name': 'Alex'});
      final backup = BackupModel.parse(jsonEncode({
        'user_name': 'Alex',
        'reminders': _reminders([9]),
        'next_reminder_id': 3,
      }));
      await storage.restoreBackup(backup.values);
      expect(storage.nextReminderId(), 10);
    });

    test('refuses anything else, with a reason', () {
      for (final text in ['', 'hello', '[]', '{}', '{"user_name":null}']) {
        expect(() => BackupModel.parse(text), failsWith('not a RemindLy backup'));
      }
      expect(
        () => BackupModel.parse('{"user_name":"A","app":"VaultBook"}'),
        failsWith('not a RemindLy backup'),
      );
      expect(
        () => BackupModel.parse('{"user_name":"A","format":99}'),
        failsWith('newer version'),
      );
      for (final bad in [
        {'reminders': 'not json'},
        {'reminders': '[{"title":"no id"}]'},
        {'reminders': 5},
        {'schedule_completions': '{"2026-12-31":["x"]}'},
        {'user_weight_kg': 'heavy'},
      ]) {
        expect(
          () => BackupModel.parse(jsonEncode({'user_name': 'A', ...bad})),
          failsWith('damaged'),
          reason: '$bad',
        );
      }
    });
  });

  group('restoring from the clipboard', () {
    late _FakeNotifications notifications;
    var clipboard = '';

    Future<void> open(WidgetTester tester) async {
      await start({
        'user_name': 'Sam',
        'reminders': _reminders([1, 2]),
        'next_reminder_id': 2,
      });
      Get.put(storage);
      Get.put(ReminderRepository(storage));
      Get.put(ScheduleRepository(storage));
      Get.put(WorkoutRepository(storage));
      notifications = _FakeNotifications();
      Get.put<NotificationService>(notifications);
      Get.put(AppThemeController(storage));
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        return call.method == 'Clipboard.getData' ? {'text': clipboard} : null;
      });
      messenger.setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/package_info'),
        (_) async => {
          'appName': 'RemindLy',
          'packageName': 'p',
          'version': '1',
          'buildNumber': '1',
        },
      );
      addTearDown(() {
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
        Get.reset();
      });
      await tester.pumpWidget(GetMaterialApp(
        theme: AppTheme.dataFor('ocean', Brightness.light),
        initialBinding: MainShellBinding(),
        home: const BackupRestoreView(),
      ));
      await tester.pumpAndSettle();
      notifications.cancelled.clear();
      notifications.scheduled.clear();
      await tester.ensureVisible(find.text('From Copied Text'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('From Copied Text'));
      await tester.pumpAndSettle();
    }

    final backup = BackupModel.encode({
      'user_name': 'Alex',
      'reminders': _reminders([7]),
      'schedule_items': '[{"id":1,"title":"Wake up","order":0}]',
      'selected_theme_id': 'midnight',
    }, DateTime(2026, 12, 31));

    testWidgets('updates every tab, the theme and the alarms', (tester) async {
      clipboard = backup;
      await open(tester);
      expect(find.text('Restore this backup?'), findsOneWidget);
      expect(find.text('Reminders: 1'), findsOneWidget);
      expect(storage.userName, 'Sam');

      await tester.tap(find.widgetWithText(TextButton, 'Restore'));
      await tester.pumpAndSettle();
      expect(storage.userName, 'Alex');
      expect(notifications.cancelled, [1, 2]);
      expect(notifications.scheduled, [7]);
      expect(Get.find<RemindersController>().reminders.single.id, 7);
      expect(Get.find<ScheduleController>().items.single.title, 'Wake up');
      expect(Get.find<AppThemeController>().selectedThemeId.value, 'midnight');
      // An older backup's Midnight was the dark theme.
      expect(Get.find<AppThemeController>().themeMode.value, ThemeMode.dark);
      // Lets the message at the bottom go away.
      await tester.pumpAndSettle(const Duration(seconds: 4));
    });

    testWidgets('cancel changes nothing', (tester) async {
      clipboard = backup;
      await open(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(storage.userName, 'Sam');
      expect(notifications.cancelled, isEmpty);
    });

    testWidgets('a wrong text is refused before asking', (tester) async {
      clipboard = '{}';
      await open(tester);
      expect(find.text('Restore this backup?'), findsNothing);
      expect(storage.userName, 'Sam');
      await tester.pumpAndSettle(const Duration(seconds: 4));
    });
  });
}
