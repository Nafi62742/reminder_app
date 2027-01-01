import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';

import '../../../app/theme/app_theme_controller.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../data/models/backup_model.dart';
import '../../../data/repositories/schedule_repository.dart';
import '../../reminders/controllers/reminders_controller.dart';
import '../../schedule/controllers/customize_schedule_controller.dart';
import '../../schedule/controllers/schedule_controller.dart';
import '../../workout/controllers/customize_workout_controller.dart';
import '../../workout/controllers/workout_controller.dart';
import '../views/restore_confirm_dialog.dart';

class ProfileController extends GetxController {
  ProfileController(this._storage, this._scheduleRepository);

  final StorageService _storage;
  final ScheduleRepository _scheduleRepository;

  late final nameController = TextEditingController(text: _storage.userName ?? '');
  late final emailController = TextEditingController(text: _storage.userEmail ?? '');
  late final weightController =
      TextEditingController(text: _storage.userWeightKg?.toString() ?? '');
  late final heightController =
      TextEditingController(text: _storage.userHeightCm?.toString() ?? '');

  final appVersion = ''.obs;
  final totalItems = 0.obs;
  final todayCount = 0.obs;
  final weekCount = 0.obs;
  final monthCount = 0.obs;
  final isBackupBusy = false.obs;

  @override
  void onInit() {
    super.onInit();
    refreshStats();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    final info = await PackageInfo.fromPlatform();
    appVersion.value = '${info.version} (${info.buildNumber})';
  }

  void refreshStats() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = DateTime(today.year, today.month, today.day - (today.weekday - 1));
    final monthStart = DateTime(today.year, today.month, 1);

    totalItems.value = _scheduleRepository.getItems().length;
    todayCount.value = _scheduleRepository.completedCountFor(today);
    weekCount.value = _scheduleRepository.completedCountBetween(weekStart, today);
    monthCount.value = _scheduleRepository.completedCountBetween(monthStart, today);
  }

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    weightController.dispose();
    heightController.dispose();
    super.onClose();
  }

  Future<void> saveProfile() async {
    final name = nameController.text.trim();
    if (name.isEmpty) return;
    await _storage.setUserName(name);
    await _storage.setUserEmail(emailController.text.trim());
    await _storage.setUserWeightKg(double.tryParse(weightController.text.trim()));
    await _storage.setUserHeightCm(double.tryParse(heightController.text.trim()));
    Get.snackbar(
      'Saved',
      'Your profile has been updated',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  String _encodeBackup() =>
      BackupModel.encode(_storage.exportBackup(), DateTime.now());

  String _backupFileName() =>
      'remindly_backup_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.json';

  /// Runs one backup action at a time and says what went wrong, if anything.
  Future<void> _guard(String failed, Future<void> Function() action) async {
    if (isBackupBusy.value) return;
    isBackupBusy.value = true;
    try {
      await action();
    } on FormatException catch (e) {
      _notify(failed, e.message, error: true);
    } catch (e) {
      debugPrint('$failed: $e');
      _notify(failed, 'Something went wrong. Please try again.', error: true);
    } finally {
      isBackupBusy.value = false;
    }
  }

  void _notify(String title, String message, {bool error = false}) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: (error ? Colors.red : Colors.green).withValues(alpha: 0.1),
    );
  }

  /// Opens the phone's own dialog to choose where the file goes.
  Future<void> saveBackupToDevice() => _guard('Backup Failed', () async {
        final fileName = _backupFileName();
        final saved = await FilePicker.saveFile(
          dialogTitle: 'Save backup',
          fileName: fileName,
          mimeType: 'application/json',
          bytes: Uint8List.fromList(utf8.encode(_encodeBackup())),
        );
        if (saved != null) _notify('Backup Saved', fileName);
      });

  Future<void> shareBackup() => _guard('Backup Failed', () async {
        final cache = await getTemporaryDirectory();
        // A folder of its own, so older copies don't pile up in the cache.
        final folder = Directory('${cache.path}/shared_backup');
        if (await folder.exists()) await folder.delete(recursive: true);
        await folder.create(recursive: true);
        final file = File('${folder.path}/${_backupFileName()}');
        await file.writeAsString(_encodeBackup());
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path, mimeType: 'application/json')],
            // iPads need a place to anchor the share sheet.
            sharePositionOrigin: Rect.fromCenter(
              center: Get.size.center(Offset.zero),
              width: 2,
              height: 2,
            ),
          ),
        );
      });

  Future<void> copyBackupToClipboard() => _guard('Backup Failed', () async {
        await Clipboard.setData(ClipboardData(text: _encodeBackup()));
        _notify('Backup Copied', 'Paste it somewhere safe, such as a note.');
      });

  Future<void> restoreBackupFromFile() => _guard('Restore Failed', () async {
        final files = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['json'],
        );
        if (files.isEmpty) return;
        final bytes = await files.single.readAsBytes();
        await _confirmAndRestore(utf8.decode(bytes, allowMalformed: true));
      });

  Future<void> restoreBackupFromClipboard() => _guard('Restore Failed', () async {
        final data = await Clipboard.getData(Clipboard.kTextPlain);
        final text = data?.text ?? '';
        if (text.trim().isEmpty) {
          throw const FormatException('There is no text on the clipboard.');
        }
        await _confirmAndRestore(text);
      });

  Future<void> _confirmAndRestore(String text) async {
    final backup = BackupModel.parse(text);
    final confirmed = await Get.dialog<bool>(RestoreConfirmDialog(backup: backup));
    if (confirmed != true) return;

    final oldReminderIds = [
      for (final reminder in _storage.getReminders()) reminder['id'] as int,
    ];
    await _storage.restoreBackup(backup.values);
    await _cancelNotifications(oldReminderIds);
    _reloadEverything();
    _notify('Backup Restored', 'Your data is back as it was in the backup.');
  }

  /// Without this, reminders that aren't in the backup would still ring. The
  /// reminders tab then schedules the restored ones when it reloads.
  Future<void> _cancelNotifications(List<int> reminderIds) async {
    final notifications = Get.find<NotificationService>();
    for (final id in reminderIds) {
      try {
        await notifications.cancelReminder(id);
      } catch (e) {
        debugPrint('Could not cancel reminder $id: $e');
      }
    }
  }

  /// All tabs stay mounted, so each has to be told that its data changed.
  void _reloadEverything() {
    nameController.text = _storage.userName ?? '';
    emailController.text = _storage.userEmail ?? '';
    weightController.text = _storage.userWeightKg?.toString() ?? '';
    heightController.text = _storage.userHeightCm?.toString() ?? '';
    refreshStats();
    Get.find<RemindersController>().reload();
    Get.find<ScheduleController>().reload();
    Get.find<CustomizeScheduleController>().reload();
    Get.find<WorkoutController>().reload();
    Get.find<CustomizeWorkoutController>().reload();
    Get.find<AppThemeController>().reload();
  }
}
