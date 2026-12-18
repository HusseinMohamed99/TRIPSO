import 'package:flutter/material.dart';
import 'package:tripso/shared/components/show_toast.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/backup_background.dart';
import 'package:tripso/shared/services/backup_service.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});
  static const String routeName = 'Backup';

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on BackupException catch (error) {
      if (!mounted) return;
      final key = switch (error.code) {
        'drive_not_configured' => 'backup_drive_not_configured',
        'drive_reconnect' => 'backup_drive_reconnect',
        'unsupported' => 'backup_unsupported',
        _ => 'backup_invalid',
      };
      showToast(text: context.tr(key), state: ToastStates.error);
    } catch (_) {
      if (mounted) {
        showToast(text: context.tr('backup_failed'), state: ToastStates.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmRestore(TripsoBackup backup) async {
    final currentUid = CacheHelper.sharedPreferences.getString('uId');
    final mismatch =
        backup.firebaseUid != null &&
        currentUid != null &&
        backup.firebaseUid != currentUid;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.tr('backup_restore_title')),
        content: Text(
          '${context.tr('backup_restore_body')}\n\n'
          '${backup.exportedAt.toLocal()} • ${backup.itemCount}'
          '${backup.skippedJournalPhotos > 0 ? '\n\n${context.tr('backup_photos_skipped', {'n': '${backup.skippedJournalPhotos}'})}' : ''}'
          '${mismatch ? '\n\n${context.tr('backup_owner_mismatch')}' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.tr('backup_restore')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await BackupService.instance.restore(backup);
    if (mounted) {
      showToast(
        text: context.tr('backup_restored'),
        state: ToastStates.success,
      );
    }
  }

  Widget _action({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(child: Icon(icon)),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: _busy ? null : onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = BackupService.instance;
    final last = service.lastDriveBackupAt;
    final driveDoneText = context.tr('backup_drive_done');
    final driveEmptyText = context.tr('backup_drive_empty');
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('backup_title'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            context.tr('backup_intro'),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('backup_includes', {
              'mb':
                  '${BackupService.maxJournalPhotosTotalBytes ~/ (1024 * 1024)}',
            }),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          _action(
            icon: Icons.ios_share_outlined,
            title: context.tr('backup_export_file'),
            subtitle: context.tr('backup_export_file_subtitle'),
            onTap: () => _run(() async {
              await service.shareBackupFile();
            }),
          ),
          const SizedBox(height: 12),
          _action(
            icon: Icons.file_open_outlined,
            title: context.tr('backup_import_file'),
            subtitle: context.tr('backup_import_file_subtitle'),
            onTap: () => _run(() async {
              final backup = await service.pickBackupFile();
              if (backup == null || !mounted) return;
              await _confirmRestore(backup);
            }),
          ),
          const SizedBox(height: 24),
          Text(
            context.tr('backup_drive_title'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            !service.driveConfigured
                ? context.tr('backup_drive_not_configured')
                : last == null
                ? context.tr('backup_drive_never')
                : '${context.tr('backup_drive_last')} ${last.toLocal()}',
          ),
          const SizedBox(height: 12),
          _action(
            icon: Icons.cloud_upload_outlined,
            title: context.tr('backup_drive_now'),
            subtitle: context.tr('backup_drive_subtitle'),
            onTap: () => _run(() async {
              await service.backupToDrive();
              await BackupBackground.scheduleRetry();
              if (!mounted) return;
              showToast(text: driveDoneText, state: ToastStates.success);
            }),
          ),
          const SizedBox(height: 12),
          _action(
            icon: Icons.cloud_download_outlined,
            title: context.tr('backup_drive_restore'),
            subtitle: context.tr('backup_drive_restore_subtitle'),
            onTap: () => _run(() async {
              final backup = await service.downloadDriveBackup();
              if (backup == null) {
                if (!mounted) return;
                showToast(text: driveEmptyText, state: ToastStates.warning);
              } else {
                if (!mounted) return;
                await _confirmRestore(backup);
              }
            }),
          ),
          if (_busy) ...[
            const SizedBox(height: 24),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }
}
