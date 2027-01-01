import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_theme_controller.dart';
import '../../../core/constants/app_constants.dart';
import '../../../widgets/tab_header.dart';
import '../../appearance/views/appearance_view.dart';
import '../../schedule/controllers/schedule_controller.dart';
import '../../workout/controllers/workout_controller.dart';
import '../controllers/profile_controller.dart';

class ProfileView extends GetView<ProfileController> {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final topPadding = MediaQuery.of(context).padding.top + 96.0;

    return Scaffold(
      // The shell's watermark shows through.
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Positioned.fill(
            child: ListView(
              padding: EdgeInsets.only(
                top: topPadding + 8,
                bottom: 24,
                left: 16,
                right: 16,
              ),
              children: [
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller.nameController,
                  builder: (context, nameValue, child) {
                    return ValueListenableBuilder<TextEditingValue>(
                      valueListenable: controller.emailController,
                      builder: (context, emailValue, child) {
                        final name = nameValue.text;
                        final email = emailValue.text;
                        final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
                        final colorScheme = theme.colorScheme;
                        
                        return Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => Get.toNamed('/profile/settings'),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 28,
                                    backgroundColor: colorScheme.primary.withValues(alpha: 0.12),
                                    child: Text(
                                      initial,
                                      style: TextStyle(
                                        color: colorScheme.primary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 20,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name.isNotEmpty ? name : 'Anonymous User',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: colorScheme.onSurface,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          email.isNotEmpty ? email : 'Tap to edit profile details',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  title: 'Your Progress',
                  child: Obx(
                    () => Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            label: 'Today',
                            value:
                                '${controller.todayCount.value}/${controller.totalItems.value}',
                            icon: Icons.today_rounded,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _StatCard(
                            label: 'This Week',
                            value: '${controller.weekCount.value}',
                            icon: Icons.date_range_rounded,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _StatCard(
                            label: 'This Month',
                            value: '${controller.monthCount.value}',
                            icon: Icons.trending_up_rounded,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const _SectionCard(
                  title: 'Appearance',
                  child: _AppearanceTile(),
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  title: 'Daily Routine',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
                      child: Icon(Icons.tune_rounded, color: theme.colorScheme.primary),
                    ),
                    title: const Text(
                      'Customize Daily Routine',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text('Add, edit, or reorder routine checklist items'),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                    onTap: () => Get.toNamed(AppRoutes.customizeSchedule)?.then((_) {
                      if (Get.isRegistered<ScheduleController>()) {
                        Get.find<ScheduleController>().reload();
                      }
                    }),
                  ),
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  title: 'Workouts',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: Colors.orange.withValues(alpha: 0.12),
                      child: const Icon(Icons.fitness_center_rounded, color: Colors.orange),
                    ),
                    title: const Text(
                      'Customize Workouts',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text('Add, edit, or customize reps & exercises'),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                    onTap: () => Get.toNamed(AppRoutes.customizeWorkout)?.then((_) {
                      if (Get.isRegistered<WorkoutController>()) {
                        Get.find<WorkoutController>().reload();
                      }
                    }),
                  ),
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  title: 'Data & Storage',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: Colors.teal.withValues(alpha: 0.12),
                      child: const Icon(Icons.backup_outlined, color: Colors.teal),
                    ),
                    title: const Text(
                      'Backup & Restore',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text('Save a copy of your data, or restore one'),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                    onTap: () => Get.toNamed(AppRoutes.backupRestore),
                  ),
                ),
                const SizedBox(height: 16),
                Obx(
                  () => _SectionCard(
                    title: null,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.info_outline),
                      title: const Text(AppConstants.appName),
                      subtitle: Text('Version ${controller.appVersion.value}'),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TabHeader(
              title: 'Settings',
              subtitle: 'Preferences & progress activity',
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Text(title!, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark 
            ? colorScheme.surfaceContainerHigh.withValues(alpha: 0.8) 
            : colorScheme.primaryContainer.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark 
              ? Colors.white.withValues(alpha: 0.05) 
              : colorScheme.primary.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: colorScheme.primary,
                    letterSpacing: -0.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                icon,
                size: 16,
                color: colorScheme.primary.withValues(alpha: 0.7),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _AppearanceTile extends StatelessWidget {
  const _AppearanceTile();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final theme = Get.find<AppThemeController>();
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        child: Icon(Icons.palette_outlined, color: color),
      ),
      title: const Text(
        'Theme & Color',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Obx(
        () => Text(
          '${AppearanceView.modeName(theme.themeMode.value)} · '
          '${theme.currentOption.label}',
        ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
      onTap: () => Get.toNamed(AppRoutes.appearance),
    );
  }
}
