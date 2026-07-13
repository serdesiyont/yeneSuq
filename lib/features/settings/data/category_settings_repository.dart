import 'package:sqflite/sqflite.dart';
import '../../../core/db/tables.dart';

/// Stores the shop's product categories in the `app_settings` key/value table
/// as a newline-separated list. Seeded from [defaults] on first run, then
/// editable in the Settings screen. `'None'` is a UI-only choice (stored as a
/// null category) and never lives in this list.
class CategorySettingsRepository {
  final Database db;
  CategorySettingsRepository(this.db);

  static const _key = 'custom_categories';
  static const defaults = <String>[
    'Beverages', 'Ingredients', 'Supplies', 'Food', 'Equipment', 'Other',
  ];

  Future<List<String>> list() async {
    final rows = await db.query(
      T.appSettings,
      where: 'key = ?',
      whereArgs: [_key],
      limit: 1,
    );
    if (rows.isEmpty) return List.of(defaults);
    final raw = (rows.first['value'] as String?) ?? '';
    final parsed = raw
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    return parsed.isEmpty ? List.of(defaults) : parsed;
  }

  Future<void> _save(List<String> categories) async {
    await db.insert(
      T.appSettings,
      {'key': _key, 'value': categories.join('\n')},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Adds [category] if not already present (case-insensitive). Returns the new list.
  Future<List<String>> add(String category) async {
    final c = category.trim();
    final categories = await list();
    if (c.isEmpty || categories.any((e) => e.toLowerCase() == c.toLowerCase())) {
      return categories;
    }
    final updated = [...categories, c];
    await _save(updated);
    return updated;
  }

  /// Removes [category]. Returns the new list.
  Future<List<String>> remove(String category) async {
    final categories = await list();
    final updated = categories.where((e) => e != category).toList();
    await _save(updated);
    return updated;
  }
}
