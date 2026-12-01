import 'package:sqflite/sqflite.dart';
import '../../../core/db/tables.dart';

/// Stores the shop's identity and first-run state in the `app_settings`
/// key/value table. Written once by the onboarding flow, then read on launch.
class ShopSettingsRepository {
  final Database db;
  ShopSettingsRepository(this.db);

  static const _kStoreName = 'store_name';
  static const _kOnboarded = 'onboarded';
  static const _kThemeMode = 'theme_mode';
  static const _kLocale = 'locale';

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

  Future<bool> isOnboarded() async => (await _get(_kOnboarded)) == '1';
  Future<void> setOnboarded() => _set(_kOnboarded, '1');

  Future<String> storeName() async => (await _get(_kStoreName)) ?? 'My Shop';
  Future<void> setStoreName(String name) => _set(_kStoreName, name);

  /// 'dark' or 'light'; defaults to light.
  Future<bool> isDarkMode() async => (await _get(_kThemeMode)) == 'dark';
  Future<void> setDarkMode(bool dark) => _set(_kThemeMode, dark ? 'dark' : 'light');

  /// 'am' or 'en'; defaults to English.
  Future<bool> isAmharic() async => (await _get(_kLocale)) == 'am';
  Future<void> setAmharic(bool am) => _set(_kLocale, am ? 'am' : 'en');
}
