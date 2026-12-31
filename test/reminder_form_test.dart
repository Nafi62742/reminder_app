import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:reminder_app/core/services/notification_service.dart';
import 'package:reminder_app/data/models/reminder_model.dart';
import 'package:reminder_app/data/repositories/reminder_repository.dart';
import 'package:reminder_app/modules/reminders/controllers/reminder_form_controller.dart';
import 'package:reminder_app/modules/reminders/views/reminder_form_view.dart';

import 'helpers.dart';

void main() {
  late ReminderFormController form;

  Future<void> open(WidgetTester tester, {ReminderModel? editing}) async {
    await registerServices({});
    await tester.pumpWidget(GetMaterialApp(
      home: const SizedBox(),
      getPages: [
        GetPage(
          name: '/form',
          page: () => const ReminderFormView(),
          binding: BindingsBuilder(() {
            Get.put(ReminderFormController(
              Get.find<ReminderRepository>(),
              Get.find<NotificationService>(),
            ));
          }),
        ),
      ],
    ));
    Get.toNamed('/form', arguments: editing);
    await tester.pumpAndSettle();
    form = Get.find<ReminderFormController>();
  }

  List<ReminderModel> saved() => Get.find<ReminderRepository>().getAll();
  final tomorrow = DateTime.now().add(const Duration(days: 1));

  tearDown(Get.reset);

  testWidgets('half a date is not dropped silently', (tester) async {
    await open(tester);
    form.titleController.text = 'Pills';
    form.selectedDate.value = tomorrow;
    await form.save();
    expect(form.errorText.value, contains('Pick a time'));
    form
      ..selectedDate.value = null
      ..selectedTime.value = const TimeOfDay(hour: 9, minute: 0);
    await form.save();
    expect(form.errorText.value, contains('Pick a date'));
    expect(saved(), isEmpty);

    form.selectedDate.value = tomorrow;
    await form.save();
    await tester.pumpAndSettle();
    expect(saved().single.dateTime!.hour, 9);
  });

  testWidgets('a time that has passed is refused', (tester) async {
    await open(tester);
    form
      ..titleController.text = 'Pills'
      ..selectedDate.value = DateTime(2020)
      ..selectedTime.value = const TimeOfDay(hour: 9, minute: 0);
    await form.save();
    expect(form.errorText.value, contains('already passed'));
    expect(saved(), isEmpty);
  });

  testWidgets('an old reminder opens the date picker and can be saved',
      (tester) async {
    await open(
      tester,
      editing: ReminderModel(
        id: 1,
        title: 'Old',
        dateTime: DateTime(2019, 5, 4, 9, 0, 12),
      ),
    );
    await tester.tap(find.text('May 4, 2019'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await form.save();
    await tester.pumpAndSettle();
    expect(form.errorText.value, isNull);
  });

  testWidgets('Add to Calendar sends the reminder', (tester) async {
    MethodCall? call;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('add_2_calendar'),
      (c) async {
        call = c;
        return true;
      },
    );
    await open(tester);
    form
      ..titleController.text = 'Pills'
      ..selectedDate.value = DateTime(tomorrow.year, tomorrow.month, tomorrow.day)
      ..selectedTime.value = const TimeOfDay(hour: 21, minute: 30);
    await form.addToCalendar();
    final start = DateTime.fromMillisecondsSinceEpoch(
      call!.arguments['startDate'] as int,
    );
    expect(call!.arguments['title'], 'Pills');
    expect((start.day, start.hour, start.minute), (tomorrow.day, 21, 30));
    expect(
      (call!.arguments['endDate'] as int) - (call!.arguments['startDate'] as int),
      const Duration(minutes: 30).inMilliseconds,
    );
  });

  test('the manifest lets the app see the calendar app', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    final queries = manifest.substring(manifest.indexOf('<queries>'));
    expect(queries, contains('android.intent.action.INSERT'));
    expect(queries, contains('vnd.android.cursor.item/event'));
  });
}
