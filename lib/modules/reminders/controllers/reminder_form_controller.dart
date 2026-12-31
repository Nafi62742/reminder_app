import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/calendar_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../data/models/reminder_model.dart';
import '../../../data/repositories/reminder_repository.dart';

class ReminderFormController extends GetxController {
  ReminderFormController(this._repository, this._notifications);

  final ReminderRepository _repository;
  final NotificationService _notifications;

  ReminderModel? _editing;
  bool get isEditing => _editing != null;

  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final selectedDate = Rxn<DateTime>();
  final selectedTime = Rxn<TimeOfDay>();
  final errorText = RxnString();

  @override
  void onInit() {
    super.onInit();
    final arg = Get.arguments;
    if (arg is ReminderModel) {
      _editing = arg;
      titleController.text = arg.title;
      descriptionController.text = arg.description ?? '';
      if (arg.dateTime != null) {
        selectedDate.value = DateTime(
          arg.dateTime!.year,
          arg.dateTime!.month,
          arg.dateTime!.day,
        );
        selectedTime.value = TimeOfDay.fromDateTime(arg.dateTime!);
      }
    }
  }

  @override
  void onClose() {
    titleController.dispose();
    descriptionController.dispose();
    super.onClose();
  }

  Future<void> pickDate(BuildContext context) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = selectedDate.value ?? today;
    final last = DateTime(now.year + 10, 12, 31);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      // The picker needs the date it starts on to be one it offers.
      firstDate: current.isBefore(today) ? current : today,
      lastDate: current.isAfter(last) ? current : last,
    );
    if (picked == null) return;
    selectedDate.value = picked;
    errorText.value = null;
  }

  Future<void> pickTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: selectedTime.value ?? TimeOfDay.now(),
    );
    if (picked == null) return;
    selectedTime.value = picked;
    errorText.value = null;
  }

  void clearDate() => selectedDate.value = null;
  void clearTime() => selectedTime.value = null;

  Future<void> save() async {
    final title = titleController.text.trim();
    if (title.isEmpty) {
      errorText.value = 'Please enter a title';
      return;
    }

    DateTime? dateTime;
    final date = selectedDate.value;
    final time = selectedTime.value;
    // Half a date would be lost without a word, and never ring.
    if ((date == null) != (time == null)) {
      errorText.value = date == null
          ? 'Pick a date too, or clear the time'
          : 'Pick a time too, or clear the date';
      return;
    }
    if (date != null && time != null) {
      dateTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
      // An old reminder can still be edited without moving it.
      final before = _editing?.dateTime;
      final moved = before == null ||
          dateTime !=
              DateTime(before.year, before.month, before.day, before.hour, before.minute);
      if (moved && dateTime.isBefore(DateTime.now())) {
        errorText.value = 'That time has already passed. Pick a later one';
        return;
      }
    }
    errorText.value = null;

    final description = descriptionController.text.trim();

    if (isEditing) {
      final updated = _editing!.copyWith(
        title: title,
        description: description.isEmpty ? null : description,
        clearDescription: description.isEmpty,
        dateTime: dateTime,
        clearDateTime: dateTime == null,
      );
      await _repository.update(updated);
      if (dateTime != null) {
        await _notifications.scheduleReminder(updated);
      } else {
        await _notifications.cancelReminder(updated.id);
      }
    } else {
      final created = await _repository.create(
        title: title,
        description: description.isEmpty ? null : description,
        dateTime: dateTime,
      );
      if (dateTime != null) {
        await _notifications.scheduleReminder(created);
      }
    }
    Get.back();
  }

  Future<void> addToCalendar() async {
    final title = titleController.text.trim();
    if (title.isEmpty) {
      errorText.value = 'Please enter a title first';
      return;
    }
    DateTime? dateTime;
    final date = selectedDate.value;
    final time = selectedTime.value;
    if (date != null && time != null) {
      dateTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    } else if (date != null) {
      dateTime = DateTime(date.year, date.month, date.day, 9, 0);
    }

    if (dateTime == null) {
      errorText.value = 'Please pick a date first';
      return;
    }

    errorText.value = null;
    final dummy = ReminderModel(
      id: _editing?.id ?? DateTime.now().millisecondsSinceEpoch % 100000,
      title: title,
      description: descriptionController.text.trim().isEmpty
          ? null
          : descriptionController.text.trim(),
      dateTime: dateTime,
    );

    final success = await CalendarService.addReminderToCalendar(dummy);
    if (!success) {
      Get.snackbar(
        'Calendar',
        'Could not open device calendar.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}
