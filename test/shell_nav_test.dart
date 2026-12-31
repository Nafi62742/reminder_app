import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:reminder_app/modules/shell/bindings/main_shell_binding.dart';
import 'package:reminder_app/modules/shell/controllers/main_shell_controller.dart';
import 'package:reminder_app/modules/shell/views/main_shell_view.dart';

import 'helpers.dart';

void main() {
  late List<int> shown;

  Future<MainShellController> open(WidgetTester tester) async {
    await registerServices({});
    await tester.pumpWidget(GetMaterialApp(
      initialBinding: MainShellBinding(),
      home: const MainShellView(),
    ));
    await tester.pumpAndSettle();
    final controller = Get.find<MainShellController>();
    shown = [];
    controller.currentIndex.listen(shown.add);
    return controller;
  }

  Finder tab(String label) => find.bySemanticsLabel(label);
  double highlight(WidgetTester tester) =>
      tester.getCenter(find.byKey(const ValueKey('nav-highlight'))).dx;

  tearDown(Get.reset);

  testWidgets('a tap goes straight to the tab, not through the others',
      (tester) async {
    final controller = await open(tester);
    final first = highlight(tester);
    await tester.tap(tab('Settings').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(highlight(tester), greaterThan(first));
    await tester.pumpAndSettle();
    expect(shown, [3]);
    expect(controller.pageController.page, 3);
    expect(highlight(tester), closeTo(700, 1));
  });

  testWidgets('a second tap on the way wins', (tester) async {
    final controller = await open(tester);
    await tester.tap(tab('Settings').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(tab('Schedule').last);
    await tester.pumpAndSettle();
    expect(shown, [3, 1]);
    expect(controller.pageController.page, 1);
  });

  testWidgets('a swipe moves the highlight too', (tester) async {
    final controller = await open(tester);
    await tester.fling(find.byType(PageView), const Offset(-500, 0), 1500);
    await tester.pumpAndSettle();
    expect(controller.currentIndex.value, 1);
    // And still after a tap.
    await tester.tap(tab('Workout').last);
    await tester.pumpAndSettle();
    await tester.fling(find.byType(PageView), const Offset(500, 0), 1500);
    await tester.pumpAndSettle();
    expect(controller.currentIndex.value, 1);
  });

  testWidgets('with reduced motion it just switches', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final controller = await open(tester);
    await tester.tap(tab('Settings').last);
    await tester.pump();
    expect(controller.pageController.page, 3);
    expect(shown, [3]);
    await tester.pumpAndSettle();
  });
}
