import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'features/backup/application/backup_worker.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load Gmail backup credentials (bundled asset). Tolerate a missing file so
  // the app still runs; the backup feature just reports credentials missing.
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {}

  // Register the once-a-day background backup task (Android / WorkManager).
  try {
    await initBackupWorker();
  } catch (e) {
    debugPrint('Failed to init backup worker: $e');
  }

  runApp(
    const ProviderScope(
      child: App(),
    ),
  );
}
