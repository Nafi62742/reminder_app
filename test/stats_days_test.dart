import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:reminder_app/core/utils/date_time_formatter.dart';
import 'package:reminder_app/data/repositories/schedule_repository.dart';
import 'package:reminder_app/data/repositories/workout_repository.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Get.reset);

  test('goes through every day of a year once', () {
    final days = DateTimeFormatter.daysBetween(
      DateTime(2026, 1, 1),
      DateTime(2026, 12, 31),
    ).map(DateTimeFormatter.dateKey).toList();

    expect(days.length, 365);
    expect(days.toSet().length, 365);
    expect(days.first, '2026-01-01');
    expect(days.last, '2026-12-31');
  });

  // Stepping by 24 hours over a clock change leaves the time of day an hour
  // later; starting at 1:00 gives the same situation in every time zone.
  test('counts the last day also when the time of day is off', () async {
    await registerServices({});
    final start = DateTime(2026, 3, 28, 1);
    final end = DateTime(2026, 3, 31);

    final schedule = Get.find<ScheduleRepository>();
    await schedule.toggleCompletion(1, end);
    expect(schedule.completedCountBetween(start, end), 1);

    final workouts = Get.find<WorkoutRepository>();
    await workouts.toggleCompletion(1, end);
    expect(workouts.completedCountBetween(start, end), 1);
  });
}
