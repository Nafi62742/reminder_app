import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../profile/controllers/profile_controller.dart';
import '../../reminders/controllers/reminders_controller.dart';
import '../../schedule/controllers/schedule_controller.dart';
import '../../workout/controllers/workout_controller.dart';

/// Owns the bottom-nav tab index and the [PageView] that makes the tabs
/// swipeable. A tab stays mounted once it has been opened, so switching tabs
/// never re-runs onInit — [_show] instead reloads whichever tab's data
/// another tab could have just changed, whether the page changed by a tap
/// on the nav bar or a swipe.
class MainShellController extends GetxController {
  final currentIndex = 0.obs;
  final pageController = PageController();

  static const int remindersTab = 0;
  static const int scheduleTab = 1;
  static const int workoutTab = 2;
  static const int profileTab = 3;

  /// The tab a tap is on its way to.
  int? _target;

  /// Goes to a tapped tab. The bar shows it at once, and the tabs the page
  /// slides past on the way are neither highlighted nor reloaded.
  void changeTab(int index) {
    if (index == currentIndex.value) return;
    _target = index;
    _show(index);
    if (WidgetsBinding.instance.platformDispatcher.accessibilityFeatures
        .disableAnimations) {
      pageController.jumpToPage(index);
      _target = null;
      return;
    }
    pageController
        .animateToPage(
          index,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() {
      // Another tab was tapped on the way.
      if (_target != index) return;
      _target = null;
      // A finger may have stopped it half-way.
      if (!pageController.hasClients) return;
      final page = pageController.page?.round() ?? index;
      if (page != currentIndex.value) _show(page);
    });
  }

  void onPageChanged(int index) {
    if (_target == null) _show(index);
  }

  void _show(int index) {
    currentIndex.value = index;
    switch (index) {
      case remindersTab:
        Get.find<RemindersController>().loadMonthlyStats();
      case scheduleTab:
        Get.find<ScheduleController>().reload();
      case workoutTab:
        Get.find<WorkoutController>().reload();
      case profileTab:
        Get.find<ProfileController>().refreshStats();
    }
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
