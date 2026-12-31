import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'app/theme/app_theme.dart';
import 'app/theme/app_theme_controller.dart';
import 'core/constants/app_constants.dart';
import 'core/services/notification_service.dart';
import 'core/services/storage_service.dart';
import 'data/repositories/reminder_repository.dart';
import 'data/repositories/schedule_repository.dart';
import 'data/repositories/workout_repository.dart';
import 'modules/shell/bindings/main_shell_binding.dart';
import 'modules/splash/views/splash_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storageService = await Get.putAsync(() => StorageService().init());
  Get.put(ReminderRepository(storageService));
  Get.put(ScheduleRepository(storageService));
  Get.put(WorkoutRepository(storageService));

  await Get.putAsync(() => NotificationService().init());
  Get.put(AppThemeController(storageService));

  await SplashView.loadLogo();

  final nextRoute = storageService.userName == null
      ? AppRoutes.onboarding
      : AppRoutes.main;

  runApp(ReminderApp(nextRoute: nextRoute));
}

class ReminderApp extends StatelessWidget {
  const ReminderApp({super.key, required this.nextRoute});

  final String nextRoute;

  @override
  Widget build(BuildContext context) {
    final theme = Get.find<AppThemeController>();
    return Obx(() {
      final color = theme.selectedThemeId.value;
      return GetMaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dataFor(color, Brightness.light),
        darkTheme: AppTheme.dataFor(color, Brightness.dark),
        themeMode: theme.themeMode.value,
        initialBinding: MainShellBinding(),
        home: SplashView(nextRoute: nextRoute),
        getPages: AppPages.pages,
      );
    });
  }
}
