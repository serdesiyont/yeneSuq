import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/db/db_providers.dart';
import '../../../core/utils/dates.dart';
import '../../products/application/product_providers.dart';
import '../../products/data/product.dart';
import '../../sales/application/sale_providers.dart';
import '../../sales/data/sale.dart';
import '../../expenses/application/expense_providers.dart';
import '../../expenses/data/expense.dart';
import '../../backup/application/backup_providers.dart';
import '../data/shop_settings_repository.dart';

final shopSettingsRepositoryProvider = Provider<ShopSettingsRepository>((ref) {
  final db = ref.watch(databaseProvider).requireValue;
  return ShopSettingsRepository(db);
});

/// Whether the shop has finished onboarding — gates the app on launch.
/// Existing installs (that already hold products from before onboarding
/// existed) are treated as onboarded so they aren't sent through it again.
final onboardedProvider = FutureProvider<bool>((ref) async {
  final settings = ref.watch(shopSettingsRepositoryProvider);
  if (await settings.isOnboarded()) return true;
  final products = await ref.watch(productRepositoryProvider).getAll(includeArchived: true);
  return products.isNotEmpty;
});

/// The shop's name, shown in the header and dashboard hero.
final storeNameProvider = FutureProvider<String>((ref) {
  return ref.watch(shopSettingsRepositoryProvider).storeName();
});

/// The app's light/dark theme, persisted in app_settings. The App widget
/// mirrors this into [AppColors.brightness] before building.
final themeModeProvider =
    NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    _load();
    return ThemeMode.light;
  }

  Future<void> _load() async {
    final db = await ref.read(databaseProvider.future);
    if (await ShopSettingsRepository(db).isDarkMode()) state = ThemeMode.dark;
  }

  Future<void> setDark(bool dark) async {
    state = dark ? ThemeMode.dark : ThemeMode.light;
    final db = await ref.read(databaseProvider.future);
    await ShopSettingsRepository(db).setDarkMode(dark);
  }
}

/// Whether the UI is shown in Amharic. Persisted in app_settings; the App
/// widget mirrors this into [L10n.amharic] before building so [tr] resolves.
final localeAmharicProvider =
    NotifierProvider<LocaleController, bool>(LocaleController.new);

class LocaleController extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return false;
  }

  Future<void> _load() async {
    final db = await ref.read(databaseProvider.future);
    if (await ShopSettingsRepository(db).isAmharic()) state = true;
  }

  Future<void> setAmharic(bool am) async {
    state = am;
    final db = await ref.read(databaseProvider.future);
    await ShopSettingsRepository(db).setAmharic(am);
  }
}

// ── Data the onboarding flow collects ──────────────────────────
class OnboardSaleItem {
  final String productName;
  final int qty;
  final double unitPrice;
  const OnboardSaleItem(this.productName, this.qty, this.unitPrice);
}

class OnboardExpenseItem {
  final List<String> categories;
  final double amount;
  const OnboardExpenseItem(this.categories, this.amount);
}

class OnboardData {
  final String storeName;
  final List<OnboardSaleItem> sales;
  final List<OnboardExpenseItem> expenses;
  final String email;
  final bool backup;
  const OnboardData({
    required this.storeName,
    required this.sales,
    required this.expenses,
    required this.email,
    required this.backup,
  });
}

/// Persists everything the user entered during onboarding, using the same
/// repositories the rest of the app writes through, then flips the onboarded
/// flag so the next launch (and the current rebuild) lands on the home shell.
Future<void> completeOnboarding(WidgetRef ref, OnboardData data) async {
  final now = Dates.nowIso();

  // Opening-day sales: each becomes a real product (stock = qty) that is then
  // sold in full, so it shows up in today's sales and profit like any sale.
  final productRepo = ref.read(productRepositoryProvider);
  final saleRepo = ref.read(saleRepositoryProvider);
  for (final s in data.sales) {
    final id = await productRepo.insert(Product(
      name: s.productName,
      costPrice: s.unitPrice,
      sellingPrice: s.unitPrice,
      stockQuantity: s.qty.toDouble(),
      createdAt: now,
      updatedAt: now,
    ));
    final product = await productRepo.getById(id);
    if (product == null) continue;
    final total = s.unitPrice * s.qty;
    await saleRepo.recordSale(
      items: [SaleItemDraft(product, s.qty.toDouble(), s.unitPrice)],
      amountPaid: total,
      status: PaymentStatus.paid,
      customerName: 'Opening Day',
    );
  }

  // Opening-day expenses.
  final expenseRepo = ref.read(expenseRepositoryProvider);
  for (final e in data.expenses) {
    final label = e.categories.isEmpty ? 'Opening day expense' : e.categories.join(', ');
    await expenseRepo.insert(Expense(
      title: label,
      category: e.categories.isEmpty ? null : e.categories.first,
      amount: e.amount,
      expenseDate: now,
      createdAt: now,
    ));
  }

  // Cloud backup preference.
  final backupRepo = ref.read(backupSettingsRepoProvider);
  await backupRepo.setEnabled(data.backup);
  if (data.backup && data.email.trim().isNotEmpty) {
    await backupRepo.setRecipients([data.email.trim()]);
  }

  final settings = ref.read(shopSettingsRepositoryProvider);
  await settings.setStoreName(data.storeName);
  await settings.setOnboarded();

  ref.invalidate(onboardedProvider);
  ref.invalidate(storeNameProvider);
}
