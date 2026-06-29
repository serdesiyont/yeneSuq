import 'package:sqflite/sqflite.dart';
import '../../../core/db/tables.dart';
import '../../../core/utils/dates.dart';

class SendLogEntry {
  final String kind;
  final String periodKey;
  final String sentAt;

  const SendLogEntry({
    required this.kind,
    required this.periodKey,
    required this.sentAt,
  });
}

/// Tracks which periods (daily summaries / weekly backups) have been
/// successfully emailed, so the worker never double-sends and can back-fill
/// days that were missed while the phone was offline.
class SendLogRepository {
  final Database db;
  SendLogRepository(this.db);

  static const kindDaily = 'daily';
  static const kindWeekly = 'weekly';

  Future<bool> isSent(String kind, String periodKey) async {
    final rows = await db.query(
      T.sendLog,
      where: 'kind = ? AND period_key = ?',
      whereArgs: [kind, periodKey],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> markSent(
    String kind,
    String periodKey,
    List<String> recipients,
  ) async {
    await db.insert(
      T.sendLog,
      {
        'kind': kind,
        'period_key': periodKey,
        'sent_at': Dates.nowIso(),
        'recipients': recipients.join(', '),
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Most recent `period_key` recorded for a kind, or null if never sent.
  Future<String?> lastPeriod(String kind) async {
    final rows = await db.rawQuery(
      'SELECT period_key FROM ${T.sendLog} WHERE kind = ? '
      'ORDER BY period_key DESC LIMIT 1',
      [kind],
    );
    return rows.isEmpty ? null : rows.first['period_key'] as String;
  }

  Future<SendLogEntry?> latest(String kind) async {
    final rows = await db.query(
      T.sendLog,
      where: 'kind = ?',
      whereArgs: [kind],
      orderBy: 'sent_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    return SendLogEntry(
      kind: r['kind'] as String,
      periodKey: r['period_key'] as String,
      sentAt: r['sent_at'] as String,
    );
  }
}
