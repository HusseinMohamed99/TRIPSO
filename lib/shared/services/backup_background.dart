import 'package:flutter/foundation.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/backup_service.dart';
import 'package:workmanager/workmanager.dart';

const String tripsoDriveBackupTask = 'tripso-drive-backup';

@pragma('vm:entry-point')
void tripsoBackupCallbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    if (taskName != tripsoDriveBackupTask &&
        taskName != Workmanager.iOSBackgroundTask) {
      return true;
    }
    await CacheHelper.init();
    return BackupService.instance.backupToDriveInBackground();
  });
}

class BackupBackground {
  BackupBackground._();

  static Future<void> initialize() async {
    if (kIsWeb) return;
    try {
      await Workmanager().initialize(tripsoBackupCallbackDispatcher);
      await Workmanager().registerPeriodicTask(
        'tripso-drive-backup-periodic',
        tripsoDriveBackupTask,
        frequency: const Duration(hours: 24),
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(minutes: 15),
      );
    } catch (error) {
      debugPrint('Tripso background backup unavailable: $error');
    }
  }

  static Future<void> scheduleRetry() async {
    if (kIsWeb || !BackupService.instance.driveConnected) return;
    try {
      await Workmanager().registerOneOffTask(
        'tripso-drive-backup-retry',
        tripsoDriveBackupTask,
        initialDelay: const Duration(minutes: 5),
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingWorkPolicy.replace,
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(minutes: 15),
      );
    } catch (error) {
      debugPrint('Tripso background backup retry unavailable: $error');
    }
  }
}
