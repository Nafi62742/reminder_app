import 'dart:convert';

import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';

/// Thin wrapper around [SharedPreferences] — the single source of local
/// persistence for this offline-only app.
class StorageService extends GetxService {
  late final SharedPreferences _prefs;

  Future<StorageService> init() async {
    _prefs = await SharedPreferences.getInstance();
    return this;
  }

  String? get userName => _prefs.getString(StorageKeys.userName);

  Future<void> setUserName(String name) {
    return _prefs.setString(StorageKeys.userName, name);
  }

  String? get userEmail => _prefs.getString(StorageKeys.userEmail);

  Future<void> setUserEmail(String email) {
    return _prefs.setString(StorageKeys.userEmail, email);
  }

  double? get userWeightKg => _prefs.getDouble(StorageKeys.userWeightKg);

  Future<void> setUserWeightKg(double? weightKg) {
    if (weightKg == null) return _prefs.remove(StorageKeys.userWeightKg);
    return _prefs.setDouble(StorageKeys.userWeightKg, weightKg);
  }

  double? get userHeightCm => _prefs.getDouble(StorageKeys.userHeightCm);

  Future<void> setUserHeightCm(double? heightCm) {
    if (heightCm == null) return _prefs.remove(StorageKeys.userHeightCm);
    return _prefs.setDouble(StorageKeys.userHeightCm, heightCm);
  }

  List<Map<String, dynamic>> getReminders() {
    final raw = _prefs.getString(StorageKeys.reminders);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.cast<Map<String, dynamic>>();
  }

  Future<void> saveReminders(List<Map<String, dynamic>> reminders) {
    return _prefs.setString(StorageKeys.reminders, jsonEncode(reminders));
  }

  int nextReminderId() {
    final next = (_prefs.getInt(StorageKeys.nextReminderId) ?? 0) + 1;
    _prefs.setInt(StorageKeys.nextReminderId, next);
    return next;
  }

  List<Map<String, dynamic>> getScheduleItems() {
    final raw = _prefs.getString(StorageKeys.scheduleItems);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.cast<Map<String, dynamic>>();
  }

  Future<void> saveScheduleItems(List<Map<String, dynamic>> items) {
    return _prefs.setString(StorageKeys.scheduleItems, jsonEncode(items));
  }

  int nextScheduleItemId() {
    final next = (_prefs.getInt(StorageKeys.nextScheduleItemId) ?? 0) + 1;
    _prefs.setInt(StorageKeys.nextScheduleItemId, next);
    return next;
  }

  Map<String, List<int>> _allCompletions() {
    final raw = _prefs.getString(StorageKeys.scheduleCompletions);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (key, value) => MapEntry(key, (value as List<dynamic>).cast<int>()),
    );
  }

  Set<int> getCompletions(String dateKey) {
    return (_allCompletions()[dateKey] ?? const <int>[]).toSet();
  }

  Future<void> saveCompletions(String dateKey, Set<int> itemIds) {
    final all = _allCompletions();
    all[dateKey] = itemIds.toList();
    return _prefs.setString(StorageKeys.scheduleCompletions, jsonEncode(all));
  }

  /// False until a list was saved for the first time; an empty list counts.
  bool get hasWorkoutItems =>
      _prefs.getString(StorageKeys.workoutItems)?.isNotEmpty ?? false;

  List<Map<String, dynamic>> getWorkoutItems() {
    final raw = _prefs.getString(StorageKeys.workoutItems);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.cast<Map<String, dynamic>>();
  }

  Future<void> saveWorkoutItems(List<Map<String, dynamic>> items) {
    return _prefs.setString(StorageKeys.workoutItems, jsonEncode(items));
  }

  /// Makes sure [nextWorkoutItemId] never gives out [id] again.
  Future<void> reserveWorkoutItemId(int id) async {
    if (id <= (_prefs.getInt(StorageKeys.nextWorkoutItemId) ?? 0)) return;
    await _prefs.setInt(StorageKeys.nextWorkoutItemId, id);
  }

  int nextWorkoutItemId() {
    var next = _prefs.getInt(StorageKeys.nextWorkoutItemId) ?? 0;
    for (final item in getWorkoutItems()) {
      final id = item['id'] as int? ?? 0;
      if (id > next) next = id;
    }
    next += 1;
    _prefs.setInt(StorageKeys.nextWorkoutItemId, next);
    return next;
  }

  Map<String, List<int>> _allWorkoutCompletions() {
    final raw = _prefs.getString(StorageKeys.workoutCompletions);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (key, value) => MapEntry(key, (value as List<dynamic>).cast<int>()),
    );
  }

  Set<int> getWorkoutCompletions(String dateKey) {
    return (_allWorkoutCompletions()[dateKey] ?? const <int>[]).toSet();
  }

  Future<void> saveWorkoutCompletions(String dateKey, Set<int> itemIds) {
    final all = _allWorkoutCompletions();
    all[dateKey] = itemIds.toList();
    return _prefs.setString(StorageKeys.workoutCompletions, jsonEncode(all));
  }

  String? get selectedThemeId => _prefs.getString(StorageKeys.selectedThemeId);

  Future<void> setSelectedThemeId(String id) {
    return _prefs.setString(StorageKeys.selectedThemeId, id);
  }

  /// A `ThemeMode` name, or null when it was never chosen.
  String? get themeMode => _prefs.getString(StorageKeys.themeMode);

  Future<void> setThemeMode(String name) {
    return _prefs.setString(StorageKeys.themeMode, name);
  }

  Map<String, Object?> exportBackup() {
    return {
      StorageKeys.userName: _prefs.getString(StorageKeys.userName),
      StorageKeys.userEmail: _prefs.getString(StorageKeys.userEmail),
      StorageKeys.userWeightKg: _prefs.getDouble(StorageKeys.userWeightKg),
      StorageKeys.userHeightCm: _prefs.getDouble(StorageKeys.userHeightCm),
      StorageKeys.reminders: _prefs.getString(StorageKeys.reminders),
      StorageKeys.nextReminderId: _prefs.getInt(StorageKeys.nextReminderId),
      StorageKeys.scheduleItems: _prefs.getString(StorageKeys.scheduleItems),
      StorageKeys.nextScheduleItemId: _prefs.getInt(StorageKeys.nextScheduleItemId),
      StorageKeys.scheduleCompletions: _prefs.getString(StorageKeys.scheduleCompletions),
      StorageKeys.workoutItems: _prefs.getString(StorageKeys.workoutItems),
      StorageKeys.nextWorkoutItemId: _prefs.getInt(StorageKeys.nextWorkoutItemId),
      StorageKeys.workoutCompletions: _prefs.getString(StorageKeys.workoutCompletions),
      StorageKeys.selectedThemeId: _prefs.getString(StorageKeys.selectedThemeId),
      StorageKeys.themeMode: _prefs.getString(StorageKeys.themeMode),
    };
  }

  /// Replaces the stored data with [values], as checked by `BackupModel`: a
  /// null removes that value, and keys that aren't there stay as they are.
  /// If a write fails, everything goes back to what it was.
  Future<void> restoreBackup(Map<String, Object?> values) async {
    final before = exportBackup();
    try {
      await _writeAll(values);
    } catch (_) {
      await _writeAll({for (final key in values.keys) key: before[key]});
      rethrow;
    }
  }

  Future<void> _writeAll(Map<String, Object?> values) async {
    for (final MapEntry(:key, :value) in values.entries) {
      final saved = await switch (value) {
        null => _prefs.remove(key),
        final String v => _prefs.setString(key, v),
        final int v => _prefs.setInt(key, v),
        final double v => _prefs.setDouble(key, v),
        _ => throw ArgumentError.value(value, key),
      };
      if (!saved) throw StateError('Could not save $key');
    }
  }
}
