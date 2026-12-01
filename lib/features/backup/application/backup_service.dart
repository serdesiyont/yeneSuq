import 'package:sqflite/sqflite.dart';

import '../data/backup_config.dart';
import '../data/backup_settings_repository.dart';
import '../data/gmail_client.dart';
import '../data/send_log_repository.dart';
import '../data/summary_builder.dart';
import '../data/table_exporter.dart';

class BackupRunResult {
  final List<String> dailySent;
  final bool weeklySent;
  final bool skipped;
  final String? error;

  const BackupRunResult({
    this.dailySent = const [],
    this.weeklySent = false,
    this.skipped = false,
    this.error,
  });

  @override
  String toString() => skipped
      ? 'skipped'
      : error != null
          ? 'error: $error'
          : 'daily=${dailySent.join(",")} weekly=$weeklySent';
}

/// Decides which daily summaries and weekly backups are still owed, sends the
/// pending ones, and records each success so nothing is sent twice. Anything
/// that fails (e.g. no connectivity) is simply left unrecorded and retried on
/// the next run — that is the fault tolerance.
///
/// Pure with respect to UI: usable from the main isolate (manual/debug) and
/// from the WorkManager background isolate alike.
class BackupService {
  final Database db;
  final BackupConfig config;

  late final BackupSettingsRepository _settings = BackupSettingsRepository(db);
  late final SendLogRepository _log = SendLogRepository(db);

  BackupService(this.db, this.config);

  /// Max number of missed daily summaries to back-fill in a single run, so a
  /// long offline stretch doesn't unleash a flood of emails at once.
  static const _maxBackfillDays = 7;

  Future<BackupRunResult> run({GmailClient? client}) async {
    if (!config.hasCredentials) {
      return const BackupRunResult(skipped: true, error: 'missing Gmail credentials');
    }
    if (!await _settings.isEnabled()) {
      return const BackupRunResult(skipped: true, error: 'backup disabled');
    }
    final recipients = await _settings.recipients(config);
    if (recipients.isEmpty) {
      return const BackupRunResult(skipped: true, error: 'no recipients');
    }

    final gmail = client ?? GmailClient(config);
    final dailySent = <String>[];
    var weeklySent = false;
    try {
      // ---- Daily summaries (with offline back-fill) ----
      for (final dayKey in await _pendingDailyKeys()) {
        final html = await SummaryBuilder(db).buildHtml(dayKey);
        await gmail.send(
          to: recipients,
          subject: 'yeneSuq daily summary - $dayKey',
          htmlBody: html,
        );
        await _log.markSent(SendLogRepository.kindDaily, dayKey, recipients);
        dailySent.add(dayKey);
      }

      // ---- Weekly full-DB backup ----
      final weekKey = isoWeekKey(DateTime.now());
      if (!await _log.isSent(SendLogRepository.kindWeekly, weekKey)) {
        final attachments = await TableExporter(db).buildBackup();
        await gmail.send(
          to: recipients,
          subject: 'yeneSuq full backup - $weekKey',
          htmlBody: _weeklyBody(weekKey, attachments.length),
          attachments: attachments,
        );
        await _log.markSent(SendLogRepository.kindWeekly, weekKey, recipients);
        weeklySent = true;
      }
    } on Object catch (e) {
      // Likely offline / auth issue. Whatever sent already is recorded;
      // the rest stays pending for the next run.
      return BackupRunResult(
        dailySent: dailySent,
        weeklySent: weeklySent,
        error: e.toString(),
      );
    } finally {
      if (client == null) gmail.close();
    }

    return BackupRunResult(dailySent: dailySent, weeklySent: weeklySent);
  }

  String _weeklyBody(String weekKey, int fileCount) => '''
<div style="font-family:-apple-system,Segoe UI,Roboto,sans-serif;color:#1a1a1a">
  <h2 style="margin:0 0 6px">yeneSuq — full database backup</h2>
  <p style="color:#555">Week $weekKey. $fileCount files attached: the raw
  <code>judah.db</code> SQLite file plus one CSV per table.</p>
  <p style="color:#999;font-size:12px">To restore: reinstall yeneSuq, then replace
  its <code>judah.db</code> with the attached file.</p>
</div>''';

  /// Days that are due but not yet recorded as sent. We summarise completed
  /// days only (up to yesterday) and back-fill at most [_maxBackfillDays].
  Future<List<String>> _pendingDailyKeys() async {
    final yesterday = _dateOnly(DateTime.now().subtract(const Duration(days: 1)));
    final last = await _log.lastPeriod(SendLogRepository.kindDaily);

    if (last == null) {
      return [dayKey(yesterday)]; // first run: just send yesterday.
    }

    final lastDate = _dateOnly(DateTime.parse(last));
    final keys = <String>[];
    var cursor = lastDate.add(const Duration(days: 1));
    while (!cursor.isAfter(yesterday)) {
      keys.add(dayKey(cursor));
      cursor = cursor.add(const Duration(days: 1));
    }
    // Keep only the most recent N to avoid a flood after a long outage.
    if (keys.length > _maxBackfillDays) {
      return keys.sublist(keys.length - _maxBackfillDays);
    }
    return keys;
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// ISO-8601 week key like `2026-W26`.
  static String isoWeekKey(DateTime date) {
    final d = _dateOnly(date);
    // Thursday of the current week determines the ISO year.
    final thursday = d.add(Duration(days: 3 - ((d.weekday + 6) % 7)));
    final firstThursday = DateTime(thursday.year, 1, 4);
    final firstWeekThursday = firstThursday.add(
      Duration(days: 3 - ((firstThursday.weekday + 6) % 7)),
    );
    final week = 1 + thursday.difference(firstWeekThursday).inDays ~/ 7;
    return '${thursday.year}-W${week.toString().padLeft(2, '0')}';
  }
}
