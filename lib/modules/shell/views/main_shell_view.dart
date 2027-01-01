import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../widgets/app_watermark.dart';
import '../../profile/views/profile_view.dart';
import '../../reminders/views/reminders_view.dart';
import '../../schedule/views/schedule_view.dart';
import '../../workout/views/workout_view.dart';
import '../bindings/main_shell_binding.dart';
import '../controllers/main_shell_controller.dart';
import 'shell_nav_bar.dart';

class MainShellView extends GetView<MainShellController> {
  const MainShellView({super.key});

  static const List<NavTab> _tabs = [
    (label: 'Reminders', icon: Icons.checklist_outlined, activeIcon: Icons.checklist),
    (label: 'Schedule', icon: Icons.wb_sunny_outlined, activeIcon: Icons.wb_sunny),
    (label: 'Workout', icon: Icons.fitness_center_outlined, activeIcon: Icons.fitness_center),
    (label: 'Settings', icon: Icons.settings_outlined, activeIcon: Icons.settings),
  ];

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<MainShellController>()) {
      MainShellBinding().dependencies();
    }

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // One for all tabs, so it stays in place while they slide.
          const RepaintBoundary(child: AppWatermark()),
          PageView(
            controller: controller.pageController,
            onPageChanged: controller.onPageChanged,
            children: const [
              _KeptTab(child: RemindersView()),
              _KeptTab(child: ScheduleView()),
              _KeptTab(child: WorkoutView()),
              _KeptTab(child: ProfileView()),
            ],
          ),
        ],
      ),
      bottomNavigationBar: Obx(
        () => ShellNavBar(
          tabs: _tabs,
          index: controller.currentIndex.value,
          onSelected: controller.changeTab,
        ),
      ),
    );
  }
}

/// Keeps a tab once it has been opened: the PageView would drop it, and with
/// it how far it was scrolled, as soon as it is off the screen.
class _KeptTab extends StatefulWidget {
  const _KeptTab({required this.child});

  final Widget child;

  @override
  State<_KeptTab> createState() => _KeptTabState();
}

class _KeptTabState extends State<_KeptTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RepaintBoundary(child: widget.child);
  }
}
