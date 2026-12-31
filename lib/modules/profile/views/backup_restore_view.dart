import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/profile_controller.dart';

class BackupRestoreView extends GetView<ProfileController> {
  const BackupRestoreView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Backup & Restore'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        children: [
          // Informative Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.shield_outlined,
                  color: colorScheme.primary,
                  size: 26,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '100% Offline & Private',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'A backup holds everything in the app: reminders, routines, workouts, history, profile and theme. Keep it private, as the file is not encrypted.',
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Export Section
          const _SectionHeader(
            title: 'Back Up',
            subtitle: 'Keep a copy outside the app, as uninstalling deletes your data',
            icon: Icons.upload_rounded,
          ),
          const SizedBox(height: 8),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _BackupTile(
                  icon: Icons.save_alt_rounded,
                  color: colorScheme.primary,
                  title: 'Save to Phone',
                  subtitle: 'Choose a folder for the backup file',
                  onTap: controller.saveBackupToDevice,
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                _BackupTile(
                  icon: Icons.share_rounded,
                  color: colorScheme.primary,
                  title: 'Share',
                  subtitle: 'Send the file to another app or device',
                  onTap: controller.shareBackup,
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                _BackupTile(
                  icon: Icons.copy_all_rounded,
                  color: colorScheme.primary,
                  title: 'Copy as Text',
                  subtitle: 'Copy the backup to paste anywhere',
                  onTap: controller.copyBackupToClipboard,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Import Section
          const _SectionHeader(
            title: 'Restore',
            subtitle: 'Replaces what is in the app now. You are asked first.',
            icon: Icons.download_rounded,
          ),
          const SizedBox(height: 8),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _BackupTile(
                  icon: Icons.upload_file_rounded,
                  color: Colors.teal,
                  title: 'From File',
                  subtitle: 'Choose a remindly_backup .json file',
                  onTap: controller.restoreBackupFromFile,
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                _BackupTile(
                  icon: Icons.paste_rounded,
                  color: Colors.teal,
                  title: 'From Copied Text',
                  subtitle: 'Use the backup text on the clipboard',
                  onTap: controller.restoreBackupFromClipboard,
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
        ],
      ),
    );
  }
}

class _BackupTile extends GetView<ProfileController> {
  const _BackupTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => ListTile(
        enabled: !controller.isBackupBusy.value,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
        onTap: onTap,
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
