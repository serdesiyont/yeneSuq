import 'package:sqflite/sqflite.dart';
import '../../../core/db/tables.dart';
import '../../../core/utils/units.dart';

/// Stores the shop's measurement units (units, kg, cm, cm2 …) in the
/// `app_settings` key/value table as a newline-separated list. Seeded from
/// [Units.defaults] on first run, then editable in the Settings screen.
class UnitSettingsRepository {
  final Database db;
  UnitSettingsRepository(this.db);

  static const _key = 'custom_units';

  Future<List<String>> list() async {
    final rows = await db.query(
      T.appSettings,
      where: 'key = ?',
      whereArgs: [_key],
      limit: 1,
    );
    if (rows.isEmpty) return List.of(Units.defaults);
    final raw = (rows.first['value'] as String?) ?? '';
    final parsed = raw
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    // The base unit is always available even if it was somehow dropped.
    if (!parsed.contains(Units.base)) parsed.insert(0, Units.base);
    return parsed.isEmpty ? List.of(Units.defaults) : parsed;
  }

  Future<void> _save(List<String> units) async {
    await db.insert(
      T.appSettings,
      {'key': _key, 'value': units.join('\n')},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Adds [unit] if not already present (case-insensitive). Returns the new list.
  Future<List<String>> add(String unit) async {
    final u = unit.trim();
    final units = await list();
    if (u.isEmpty ||
        units.any((e) => e.toLowerCase() == u.toLowerCase())) {
      return units;
    }
    final updated = [...units, u];
    await _save(updated);
    return updated;
  }

  /// Removes [unit] unless it is the base unit. Returns the new list.
  Future<List<String>> remove(String unit) async {
    if (unit == Units.base) return list();
    final units = await list();
    final updated = units.where((e) => e != unit).toList();
    await _save(updated);
    return updated;
  }
}
