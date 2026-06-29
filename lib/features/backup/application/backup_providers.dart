import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/db_providers.dart';
import '../data/backup_config.dart';
import '../data/backup_settings_repository.dart';
import '../data/send_log_repository.dart';

final backupConfigProvider = Provider<BackupConfig>((ref) {
  return BackupConfig.fromEnv();
});

final backupSettingsRepoProvider = Provider<BackupSettingsRepository>((ref) {
  final db = ref.watch(databaseProvider).requireValue;
  return BackupSettingsRepository(db);
});

final sendLogRepoProvider = Provider<SendLogRepository>((ref) {
  final db = ref.watch(databaseProvider).requireValue;
  return SendLogRepository(db);
});

/// Snapshot of everything the Settings screen displays.
class BackupStatus {
  final List<String> recipients;
  final bool enabled;
  final bool usingEnvDefault;
  final bool hasCredentials;
  final SendLogEntry? lastDaily;
  final SendLogEntry? lastWeekly;

  const BackupStatus({
    required this.recipients,
    required this.enabled,
    required this.usingEnvDefault,
    required this.hasCredentials,
    this.lastDaily,
    this.lastWeekly,
  });
}

final backupStatusProvider = FutureProvider<BackupStatus>((ref) async {
  final config = ref.watch(backupConfigProvider);
  final settings = ref.watch(backupSettingsRepoProvider);
  final log = ref.watch(sendLogRepoProvider);

  final recipients = await settings.recipients(config);
  return BackupStatus(
    recipients: recipients,
    enabled: await settings.isEnabled(),
    // Heuristic: if the effective list equals the env default, we're on defaults.
    usingEnvDefault: recipients.join(',') == config.defaultRecipients.join(','),
    hasCredentials: config.hasCredentials,
    lastDaily: await log.latest(SendLogRepository.kindDaily),
    lastWeekly: await log.latest(SendLogRepository.kindWeekly),
  );
});
