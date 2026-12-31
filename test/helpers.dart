import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:reminder_app/app/theme/app_theme_controller.dart';
import 'package:reminder_app/core/services/notification_service.dart';
import 'package:reminder_app/core/services/storage_service.dart';
import 'package:reminder_app/data/models/reminder_model.dart';
import 'package:reminder_app/data/repositories/reminder_repository.dart';
import 'package:reminder_app/data/repositories/schedule_repository.dart';
import 'package:reminder_app/data/repositories/workout_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SilentNotifications extends NotificationService {
  @override
  Future<void> cancelReminder(int id) async {}

  @override
  Future<void> scheduleReminder(ReminderModel reminder) async {}
}

/// Registers what main() does, with [values] stored on the phone.
Future<StorageService> registerServices(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues({'user_name': 'Alex', ...values});
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/package_info'),
    (_) async => {
      'appName': 'RemindLy',
      'packageName': 'p',
      'version': '1',
      'buildNumber': '1',
    },
  );
  final storage = Get.put(await StorageService().init());
  Get.put(ReminderRepository(storage));
  Get.put(ScheduleRepository(storage));
  Get.put(WorkoutRepository(storage));
  Get.put<NotificationService>(SilentNotifications());
  Get.put(AppThemeController(storage));
  return storage;
}
