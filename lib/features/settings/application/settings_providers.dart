import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/db/db_providers.dart';
import '../data/unit_settings_repository.dart';
import '../data/category_settings_repository.dart';

final unitSettingsRepositoryProvider =
    Provider<UnitSettingsRepository>((ref) {
  final db = ref.watch(databaseProvider).requireValue;
  return UnitSettingsRepository(db);
});

final categorySettingsRepositoryProvider =
    Provider<CategorySettingsRepository>((ref) {
  final db = ref.watch(databaseProvider).requireValue;
  return CategorySettingsRepository(db);
});

/// The shop's product categories. Widgets watch this so a category added in
/// the Settings screen shows up wherever a category can be picked.
final categoriesProvider =
    AsyncNotifierProvider<CategoriesNotifier, List<String>>(
        CategoriesNotifier.new);

class CategoriesNotifier extends AsyncNotifier<List<String>> {
  CategorySettingsRepository get _repo =>
      ref.read(categorySettingsRepositoryProvider);

  @override
  Future<List<String>> build() => _repo.list();

  Future<void> add(String category) async {
    state = AsyncData(await _repo.add(category));
  }

  Future<void> remove(String category) async {
    state = AsyncData(await _repo.remove(category));
  }
}

/// The shop's measurement units. Widgets watch this so a unit added in the
/// Settings screen shows up everywhere a unit can be picked.
final unitsProvider =
    AsyncNotifierProvider<UnitsNotifier, List<String>>(UnitsNotifier.new);

class UnitsNotifier extends AsyncNotifier<List<String>> {
  UnitSettingsRepository get _repo => ref.read(unitSettingsRepositoryProvider);

  @override
  Future<List<String>> build() => _repo.list();

  Future<void> add(String unit) async {
    final updated = await _repo.add(unit);
    state = AsyncData(updated);
  }

  Future<void> remove(String unit) async {
    final updated = await _repo.remove(unit);
    state = AsyncData(updated);
  }
}
