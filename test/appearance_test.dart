import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:reminder_app/app/routes/app_routes.dart';
import 'package:reminder_app/app/theme/app_theme.dart';
import 'package:reminder_app/app/theme/app_theme_controller.dart';
import 'package:reminder_app/main.dart';
import 'package:reminder_app/modules/appearance/views/appearance_view.dart';
import 'package:reminder_app/modules/splash/views/splash_view.dart';

import 'helpers.dart';

void main() {
  tearDown(Get.reset);

  test('an older version\'s theme looks the same', () {
    expect(AppTheme.modeFor(null, 'midnight'), ThemeMode.dark);
    expect(AppTheme.modeFor(null, 'sunset'), ThemeMode.light);
    expect(AppTheme.modeFor(null, null), ThemeMode.light);
    expect(AppTheme.modeFor('light', 'midnight'), ThemeMode.light);
  });

  test('every color is one of a kind and readable in both modes', () {
    expect(AppTheme.themes.map((t) => t.id).toSet(), hasLength(AppTheme.themes.length));
    double contrast(Color a, Color b) {
      final (x, y) = (a.computeLuminance(), b.computeLuminance());
      return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
    }

    for (final option in AppTheme.themes) {
      for (final brightness in Brightness.values) {
        final theme = AppTheme.dataFor(option.id, brightness);
        final colors = theme.colorScheme;
        final reason = '${option.id} ${brightness.name}';
        final header = theme.extension<HeaderColor>()!.start;
        expect(contrast(Colors.white, header), greaterThan(4.5), reason: reason);
        expect(contrast(colors.onPrimary, colors.primary), greaterThan(4.5), reason: reason);
        expect(contrast(colors.primary, colors.surface), greaterThan(4.5), reason: reason);
      }
    }
  });

  Future<void> open(WidgetTester tester, [Size size = const Size(400, 850)]) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ReminderApp(nextRoute: AppRoutes.main));
    await tester.pump(SplashView.duration);
    await tester.pumpAndSettle();
    Get.toNamed(AppRoutes.appearance);
    await tester.pumpAndSettle();
  }

  ThemeData shown(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(AppBar)));

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('light/dark and color change separately, on Apply',
      (tester) async {
    final storage = await registerServices({'selected_theme_id': 'forest'});
    await open(tester);
    final light = shown(tester).colorScheme;
    expect(light.brightness, Brightness.light);

    await tap(tester, find.text('Dark'));
    expect(shown(tester).colorScheme, light, reason: 'only previewed so far');
    await tap(tester, find.text('Apply'));
    expect(find.byType(AppearanceView), findsNothing);
    expect(storage.themeMode, 'dark');
    expect(storage.selectedThemeId, 'forest');
    expect(Get.currentRoute, AppRoutes.main);

    Get.toNamed(AppRoutes.appearance);
    await tester.pumpAndSettle();
    expect(shown(tester).brightness, Brightness.dark);
    await tap(tester, find.text('Violet'));
    await tap(tester, find.text('Apply'));
    expect(storage.themeMode, 'dark');
    expect(storage.selectedThemeId, 'violet');
  });

  testWidgets('leaving with a choice not applied asks first', (tester) async {
    final storage = await registerServices({});
    await open(tester);
    await tap(tester, find.text('Rose'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Leave without applying?'), findsOneWidget);
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.byType(AppearanceView), findsNothing);
    expect(storage.selectedThemeId, isNull);
  });

  testWidgets('Same as phone follows the phone', (tester) async {
    await registerServices({'theme_mode': 'system'});
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await open(tester);
    expect(Get.find<AppThemeController>().themeMode.value, ThemeMode.system);
    expect(shown(tester).brightness, Brightness.dark);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await registerServices({});
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await open(tester, const Size(320, 600));
    expect(tester.takeException(), isNull);
  });
}
