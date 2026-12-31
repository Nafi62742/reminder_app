import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:reminder_app/core/services/notification_service.dart';
import 'package:reminder_app/core/services/storage_service.dart';
import 'package:reminder_app/data/models/reminder_model.dart';
import 'package:reminder_app/data/repositories/reminder_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeNotifications extends NotificationService {
  final cancelled = <int>[];
  final scheduled = <ReminderModel>[];

  @override
  Future<void> cancelReminder(int id) async => cancelled.add(id);

  @override
  Future<void> scheduleReminder(ReminderModel reminder) async =>
      scheduled.add(reminder);
}

/// As when a button starts the closed app: no tab controllers yet.
void main() {
  late ReminderRepository repository;
  late _FakeNotifications notifications;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'reminders': jsonEncode([
        {'id': 7, 'title': 'Pills', 'dateTime': '2026-01-01T09:00:00.000'},
      ]),
    });
    repository = Get.put(ReminderRepository(await StorageService().init()));
    notifications = _FakeNotifications();
  });

  tearDown(Get.reset);

  test('Dismiss completes the reminder', () async {
    expect(await notifications.handleAction(7, 'dismiss_action'), isTrue);
    expect(notifications.cancelled, [7]);
    expect(repository.getAll().single.isCompleted, isTrue);
  });

  test('Snooze rings again in five minutes', () async {
    expect(await notifications.handleAction(7, 'snooze_action'), isTrue);
    final next = notifications.scheduled.single.dateTime!;
    expect(next.difference(DateTime.now()).inSeconds, closeTo(300, 5));
    expect(repository.getAll().single.dateTime, next);
    expect(repository.getAll().single.isCompleted, isFalse);
  });

  test('a tap is left for the ringing screen', () async {
    expect(await notifications.handleAction(7, null), isFalse);
    expect(notifications.cancelled, isEmpty);
    expect(repository.getAll().single.isCompleted, isFalse);
  });

  test('a deleted reminder is no problem', () async {
    expect(await notifications.handleAction(99, 'dismiss_action'), isTrue);
  });
}
