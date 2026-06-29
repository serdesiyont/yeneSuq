import 'package:sqflite/sqflite.dart';
import '../../../core/db/tables.dart';
import 'backup_config.dart';

/// Reads/writes user-configurable backup settings in the `app_settings` table.
/// Recipients are seeded from the `.env` default on first run, then editable
/// in the Settings screen.
class BackupSettingsRepository {
  final Database db;
  BackupSettingsRepository(this.db);

  static const _kRecipients = 'backup_recipients';
  static const _kEnabled = 'backup_enabled';

  Future<String?> _get(String key) async {
    final rows = await db.query(
      T.appSettings,
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> _set(String key, String value) async {
    await db.insert(
      T.appSettings,
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Effective recipient list: the saved value if present, otherwise the
  /// `.env` default. Returns an empty list when neither is configured.
  Future<List<String>> recipients(BackupConfig config) async {
    final saved = await _get(_kRecipients);
    if (saved != null) return BackupConfig.parseRecipients(saved);
    return config.defaultRecipients;
  }

  Future<void> setRecipients(List<String> emails) =>
      _set(_kRecipients, emails.join(', '));

  Future<bool> isEnabled() async => (await _get(_kEnabled)) != '0';

  Future<void> setEnabled(bool enabled) =>
      _set(_kEnabled, enabled ? '1' : '0');
}
