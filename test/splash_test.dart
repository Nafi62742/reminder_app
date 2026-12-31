import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:reminder_app/app/routes/app_routes.dart';
import 'package:reminder_app/app/theme/app_theme.dart';
import 'package:reminder_app/core/services/notification_service.dart';
import 'package:reminder_app/core/services/storage_service.dart';
import 'package:reminder_app/data/repositories/reminder_repository.dart';
import 'package:reminder_app/data/repositories/schedule_repository.dart';
import 'package:reminder_app/data/repositories/workout_repository.dart';
import 'package:reminder_app/modules/shell/views/main_shell_view.dart';
import 'package:reminder_app/modules/splash/views/splash_view.dart';
import 'package:reminder_app/modules/splash/widgets/splash_exit_route.dart';
import 'package:reminder_app/modules/splash/widgets/splash_painters.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late NotificationService notifications;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'user_name': 'Alex'});
    final storage = await StorageService().init();
    Get.put(storage);
    Get.put(ReminderRepository(storage));
    Get.put(ScheduleRepository(storage));
    Get.put(WorkoutRepository(storage));
    notifications = Get.put(NotificationService());
  });

  tearDown(Get.reset);

  Widget app({
    String nextRoute = AppRoutes.main,
    String theme = AppTheme.defaultThemeId,
  }) {
    return GetMaterialApp(
      theme: AppTheme.dataFor(theme, Brightness.light),
      home: SplashView(nextRoute: nextRoute),
      getPages: [
        GetPage(name: AppRoutes.main, page: () => const Text('Main')),
        GetPage(name: AppRoutes.onboarding, page: () => const Text('Welcome')),
        GetPage(
          name: AppRoutes.alarmRinging,
          page: () => Text('Alarm ${Get.arguments}'),
        ),
      ],
    );
  }

  testWidgets("starts as the phone's launch screen, then the logo lands",
      (tester) async {
    await tester.pumpWidget(app());
    Rect logo() => tester.getRect(find.byType(CircleAvatar));
    final screen = tester.getSize(find.byType(SplashView));
    expect(logo().width, closeTo(192, 0.1));
    expect(logo().center.dy, closeTo(screen.height / 2, 0.1));

    await tester.pump(const Duration(milliseconds: 1000));
    final landed = logo();
    expect(landed.width, lessThan(192));
    await tester.pump(const Duration(milliseconds: 1100));
    expect(logo(), landed);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the main screen slides up over the splash', (tester) async {
    await tester.pumpWidget(app());
    await tester.pump(SplashView.duration);
    await tester.pump();
    await tester.pump(SplashExitRoute.rise ~/ 2);
    expect(find.byType(SplashView), findsOneWidget);
    expect(tester.getTopLeft(find.byType(MainShellView)).dy, greaterThan(0));

    await tester.pumpAndSettle();
    expect(find.byType(SplashView), findsNothing);
    expect(tester.getTopLeft(find.byType(MainShellView)), Offset.zero);
    expect(Get.currentRoute, AppRoutes.main);
  });

  testWidgets('goes to onboarding on the first launch', (tester) async {
    await tester.pumpWidget(app(nextRoute: AppRoutes.onboarding));
    await tester.pump(SplashView.duration);
    await tester.pumpAndSettle();
    expect(find.text('Welcome'), findsOneWidget);
    expect(find.byType(SplashView), findsNothing);
  });

  testWidgets('a ringing alarm does not wait for the splash', (tester) async {
    notifications.launchedReminderId = 7;
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('Alarm 7'), findsOneWidget);
    expect(notifications.launchedReminderId, isNull);
    // The splash's timer doesn't take the alarm away later.
    await tester.pump(SplashView.duration);
    await tester.pumpAndSettle();
    expect(find.text('Alarm 7'), findsOneWidget);
  });

  testWidgets('an alarm opened during the splash stays', (tester) async {
    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 500));
    Get.toNamed(AppRoutes.alarmRinging, arguments: 7);
    await tester.pump();
    await tester.pump(SplashView.duration);
    await tester.pumpAndSettle();
    expect(find.text('Alarm 7'), findsOneWidget);

    Get.back();
    await tester.pumpAndSettle();
    expect(find.byType(MainShellView), findsOneWidget);
    expect(find.byType(SplashView, skipOffstage: false), findsNothing);
  });

  testWidgets('stands still with reduced motion', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(app());
    final logo = tester.getRect(find.byType(CircleAvatar));
    expect(logo.width, lessThan(192));
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.getRect(find.byType(CircleAvatar)), logo);
    await tester.pumpWidget(const SizedBox());
  });

  for (final (size, scale) in [
    (const Size(320, 640), 1.3),
    (const Size(360, 802), 1.0),
    (const Size(800, 1280), 1.0),
  ]) {
    testWidgets('fits $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 32, bottom: 24);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(app());
      await tester.pump(SplashView.motion);
      expect(tester.takeException(), isNull);
      final logo = tester.getRect(find.byType(CircleAvatar));
      final name = tester.getRect(find.text('RemindLy'));
      final tagline = tester.getRect(find.text('Your daily reminder companion'));
      expect(logo.bottom, lessThanOrEqualTo(name.top));
      expect(tagline.bottom, lessThanOrEqualTo(size.height - 24));
      await tester.pumpWidget(const SizedBox());
    });
  }

  test("the phone's launch screen has the first frame's blue", () {
    final blue = SplashColors.launch
        .toARGB32()
        .toRadixString(16)
        .substring(2)
        .toUpperCase();
    expect(File('pubspec.yaml').readAsStringSync(), contains('color: "#$blue"'));
    for (final values in ['values-v31', 'values-night-v31']) {
      final styles = File('android/app/src/main/res/$values/styles.xml')
          .readAsStringSync();
      expect(
        styles.toUpperCase(),
        contains('WINDOWSPLASHSCREENBACKGROUND">#$blue<'),
      );
    }
  });
}
