import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../data/models/backup_model.dart';

/// Shows what is in a backup and asks before it replaces the current data.
/// Pops with true to restore.
class RestoreConfirmDialog extends StatelessWidget {
  const RestoreConfirmDialog({super.key, required this.backup});

  final BackupModel backup;

  @override
  Widget build(BuildContext context) {
    final createdAt = backup.createdAt;
    return AlertDialog(
      title: const Text('Restore this backup?'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (createdAt != null)
            Text('Made on ${DateFormat('MMM d, yyyy, h:mm a').format(createdAt)}'),
          const SizedBox(height: 8),
          Text('Reminders: ${backup.reminderCount}'),
          Text('Schedule items: ${backup.scheduleCount}'),
          Text('Workouts: ${backup.workoutCount}'),
          const SizedBox(height: 16),
          const Text(
            'It replaces everything in the app now, and this can\'t be undone.',
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Restore'),
        ),
      ],
    );
  }
}
