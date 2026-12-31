import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/services/storage_service.dart';
import 'app_theme.dart';

/// The chosen color and light/dark mode, which are independent of each other.
/// Registered as a permanent singleton in main() before the first frame, so
/// the app never flashes the wrong theme; `ReminderApp` rebuilds on a change.
class AppThemeController extends GetxController {
  AppThemeController(this._storage);

  final StorageService _storage;

  late final selectedThemeId = _storedColor.obs;
  late final themeMode = _storedMode.obs;

  String get _storedColor => AppTheme.optionFor(
        _storage.selectedThemeId ?? AppTheme.defaultThemeId,
      ).id;
  ThemeMode get _storedMode =>
      AppTheme.modeFor(_storage.themeMode, _storage.selectedThemeId);

  ThemeOption get currentOption => AppTheme.optionFor(selectedThemeId.value);

  Future<void> apply({required String colorId, required ThemeMode mode}) async {
    selectedThemeId.value = colorId;
    themeMode.value = mode;
    await _storage.setSelectedThemeId(colorId);
    await _storage.setThemeMode(mode.name);
  }

  /// Shows the stored theme, after a restore may have changed it.
  void reload() {
    selectedThemeId.value = _storedColor;
    themeMode.value = _storedMode;
  }
}
