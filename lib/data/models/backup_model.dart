import 'dart:convert';
import 'dart:math' as math;

import '../../core/constants/app_constants.dart';
import 'reminder_model.dart';
import 'schedule_item_model.dart';
import 'workout_item_model.dart';

/// A backup that has been read and checked in full, so restoring it can't
/// stop half-way or leave data the app can't open.
///
/// The file is one JSON object with the app's storage keys at the top level,
/// plus [_app], [_format] and [_createdAt]. Backups from before those three
/// were added have the same layout and still work.
class BackupModel {
  BackupModel._({
    required this.values,
    required this.createdAt,
    required this.reminderCount,
    required this.scheduleCount,
    required this.workoutCount,
  });

  static const _app = 'app';
  static const _format = 'format';
  static const _createdAt = 'created_at';
  static const _currentFormat = 2;

  /// Storage key to value. Null means the backup had nothing there; a key
  /// that is missing is one the backup's app version didn't know yet.
  final Map<String, Object?> values;
  final DateTime? createdAt;
  final int reminderCount;
  final int scheduleCount;
  final int workoutCount;

  static String encode(Map<String, Object?> values, DateTime now) {
    return jsonEncode({
      _app: AppConstants.appName,
      _format: _currentFormat,
      _createdAt: now.toIso8601String(),
      ...values,
    });
  }

  /// Throws a [FormatException] with a message for the user when [text] isn't
  /// a backup this version can restore.
  factory BackupModel.parse(String text) {
    const notABackup =
        FormatException('This is not a ${AppConstants.appName} backup.');

    final Object? json;
    try {
      json = jsonDecode(text.replaceFirst('\uFEFF', '').trim());
    } on FormatException {
      throw notABackup;
    }
    if (json is! Map<String, dynamic>) throw notABackup;
    // The app can't be used without a name, so every backup has one.
    final name = json[StorageKeys.userName];
    if (name is! String || name.trim().isEmpty) throw notABackup;
    if (json[_app] != null && json[_app] != AppConstants.appName) {
      throw notABackup;
    }
    final format = json[_format];
    if (format is int && format > _currentFormat) {
      throw const FormatException(
        'This backup was made by a newer version of the app. Update the app first.',
      );
    }

    try {
      return BackupModel._read(json);
    } catch (_) {
      throw const FormatException('This backup is damaged and can\'t be restored.');
    }
  }

  factory BackupModel._read(Map<String, dynamic> json) {
    final values = <String, Object?>{};

    void copy<T>(String key) {
      if (json.containsKey(key)) values[key] = json[key] as T?;
    }

    copy<String>(StorageKeys.userName);
    copy<String>(StorageKeys.userEmail);
    copy<String>(StorageKeys.selectedThemeId);
    copy<String>(StorageKeys.themeMode);
    // In older backups the theme id also said light or dark; clearing the
    // mode lets it decide again.
    if (values.containsKey(StorageKeys.selectedThemeId)) {
      values.putIfAbsent(StorageKeys.themeMode, () => null);
    }
    for (final key in [StorageKeys.userWeightKg, StorageKeys.userHeightCm]) {
      if (json.containsKey(key)) values[key] = (json[key] as num?)?.toDouble();
    }

    /// Checks a stored list by building its models, and keeps the id counter
    /// above every id, so a new item never takes an existing one's.
    int list(String key, String nextIdKey, int Function(Map<String, dynamic>) id) {
      copy<String>(key);
      final raw = values[key] as String?;
      final ids = raw == null || raw.isEmpty
          ? const <int>[]
          : [
              for (final item in jsonDecode(raw) as List<dynamic>)
                id(item as Map<String, dynamic>),
            ];
      if (json.containsKey(key) || json.containsKey(nextIdKey)) {
        values[nextIdKey] = ids.fold<int>(json[nextIdKey] as int? ?? 0, math.max);
      }
      return ids.length;
    }

    void completions(String key) {
      copy<String>(key);
      final raw = values[key] as String?;
      if (raw == null || raw.isEmpty) return;
      for (final ids in (jsonDecode(raw) as Map<String, dynamic>).values) {
        for (final id in ids as List<dynamic>) {
          id as int;
        }
      }
    }

    final reminders = list(
      StorageKeys.reminders,
      StorageKeys.nextReminderId,
      (item) => ReminderModel.fromJson(item).id,
    );
    final schedule = list(
      StorageKeys.scheduleItems,
      StorageKeys.nextScheduleItemId,
      (item) => ScheduleItemModel.fromJson(item).id,
    );
    final workouts = list(
      StorageKeys.workoutItems,
      StorageKeys.nextWorkoutItemId,
      (item) => WorkoutItemModel.fromJson(item).id,
    );
    completions(StorageKeys.scheduleCompletions);
    completions(StorageKeys.workoutCompletions);

    return BackupModel._(
      values: values,
      createdAt: DateTime.tryParse(json[_createdAt] as String? ?? ''),
      reminderCount: reminders,
      scheduleCount: schedule,
      workoutCount: workouts,
    );
  }
}
