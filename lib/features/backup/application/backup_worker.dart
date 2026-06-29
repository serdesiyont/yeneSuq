import 'package:flutter/widgets.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:workmanager/workmanager.dart';

import '../../../core/db/database_helper.dart';
import '../data/backup_config.dart';
import 'backup_service.dart';

const _taskName = 'judah-backup';
const _uniqueName = 'judah-backup-periodic';

/// Background entry point. Must be a top-level function with this pragma so the
/// Flutter engine can find it in the WorkManager isolate.
@pragma('vm:entry-point')
void backupCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      await dotenv.load(fileName: '.env');
    } catch (_) {
      // No .env bundled -> credentials missing; run() handles that gracefully.
    }
    try {
      final db = await DatabaseHelper.instance.database;
      final result = await BackupService(db, BackupConfig.fromEnv()).run();
      debugPrint('[judah-backup] $result');
      // Returning true marks the task done. Even on a send error we return
      // true: the period stays unrecorded, so the next scheduled run retries.
      return true;
    } catch (e) {
      debugPrint('[judah-backup] fatal: $e');
      return false; // let WorkManager retry per its backoff policy.
    }
  });
}

/// Initialises WorkManager and registers the once-a-day task. Safe to call on
/// every app launch — [ExistingWorkPolicy.keep] avoids re-queuing duplicates.
Future<void> initBackupWorker() async {
  await Workmanager().initialize(backupCallbackDispatcher);
  await Workmanager().registerPeriodicTask(
    _uniqueName,
    _taskName,
    frequency: const Duration(hours: 24),
    initialDelay: const Duration(minutes: 15),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    // Only run when the phone actually has connectivity.
    constraints: Constraints(networkType: NetworkType.connected),
  );
}
