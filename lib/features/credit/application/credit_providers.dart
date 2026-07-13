import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/credit.dart';
import '../data/credit_item.dart';
import '../data/credit_repository.dart';
import '../../../core/db/db_providers.dart';
import '../../sales/data/sale.dart';
import '../../sales/application/sale_providers.dart';
import '../../dashboard/application/dashboard_providers.dart';

final creditRepositoryProvider = Provider<CreditRepository>((ref) {
  final db = ref.watch(databaseProvider).requireValue;
  return CreditRepository(db);
});

final creditListProvider =
    AsyncNotifierProvider<CreditListNotifier, List<Credit>>(
  CreditListNotifier.new,
);

class CreditListNotifier extends AsyncNotifier<List<Credit>> {
  CreditRepository get _repo => ref.read(creditRepositoryProvider);

  @override
  Future<List<Credit>> build() => _repo.getAll();

  Future<void> addManual({
    required String customerName,
    String? phone,
    required double amount,
    String direction = 'given',
    String? note,
    List<SaleItemDraft> items = const [],
  }) async {
    await _repo.addManual(
      customerName: customerName,
      phone: phone,
      amount: amount,
      direction: direction,
      note: note,
      items: items,
    );
    _invalidateAll();
  }

  Future<void> recordRepayment(int creditId, double amount, {String? note}) async {
    await _repo.recordRepayment(creditId, amount, note: note);
    _invalidateAll();
  }

  /// Adds more credit for a person in [direction] ('given' / 'taken'), netting
  /// against their open balance the other way, then growing/starting one.
  Future<void> addForPerson({
    required String customerName,
    String? phone,
    required double amount,
    required String direction,
    String? note,
  }) async {
    await _repo.addForPerson(
      customerName: customerName,
      phone: phone,
      amount: amount,
      direction: direction,
      note: note,
    );
    _invalidateAll();
  }

  void _invalidateAll() {
    ref.invalidateSelf();
    ref.invalidate(salesListProvider);
    ref.invalidate(totalOutstandingProvider);
    ref.invalidate(totalPayableProvider);
    ref.invalidate(dashboardSummaryProvider);
  }
}

final totalOutstandingProvider = FutureProvider<double>((ref) async {
  final db = ref.watch(databaseProvider).requireValue;
  return CreditRepository(db).totalOutstanding();
});

final totalPayableProvider = FutureProvider<double>((ref) async {
  final db = ref.watch(databaseProvider).requireValue;
  return CreditRepository(db).totalPayable();
});

/// Credit event history for a person — payments, lent and borrowed entries
/// across all their credit records (newest first).
final creditHistoryProvider =
    FutureProvider.family<List<CreditEvent>, String>((ref, customerName) {
  ref.watch(creditListProvider);
  final db = ref.watch(databaseProvider).requireValue;
  return CreditRepository(db).getHistory(customerName);
});

/// Product lines attached to a credit (empty when none).
final creditItemsProvider =
    FutureProvider.family<List<CreditItem>, int>((ref, creditId) async {
  ref.watch(creditListProvider);
  final db = ref.watch(databaseProvider).requireValue;
  return CreditRepository(db).getItems(creditId);
});

/// Number of customers who owe you an open (unsettled) balance.
final openCreditCountProvider = Provider<int>((ref) {
  final credits = ref.watch(creditListProvider).value ?? const [];
  return credits.where((c) => c.isOpen && c.isGiven).length;
});
