import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/sale.dart';
import '../data/sale_repository.dart';
import '../../products/data/product.dart';
import '../../products/application/product_providers.dart';
import '../../../core/db/db_providers.dart';
import '../../credit/application/credit_providers.dart';
import '../../dashboard/application/dashboard_providers.dart';

final saleRepositoryProvider = Provider<SaleRepository>((ref) {
  final db = ref.watch(databaseProvider).requireValue;
  return SaleRepository(db);
});

final cartProvider = NotifierProvider<CartNotifier, List<SaleItemDraft>>(
  CartNotifier.new,
);

class CartNotifier extends Notifier<List<SaleItemDraft>> {
  @override
  List<SaleItemDraft> build() => [];

  void addItem(Product product, double qty) {
    final existing = state.indexWhere((i) => i.product.id == product.id);
    if (existing >= 0) {
      final updated = List<SaleItemDraft>.from(state);
      updated[existing] = updated[existing].copyWith(
        quantity: updated[existing].quantity + qty,
      );
      state = updated;
    } else {
      state = [
        ...state,
        SaleItemDraft(product, qty, product.sellingPrice, unit: product.unit),
      ];
    }
  }

  /// Replaces the full configuration of a cart line (qty / unit / price mode).
  void updateLine(
    int index, {
    required double quantity,
    required String unit,
    required double priceInput,
    required bool forAll,
  }) {
    if (quantity <= 0) {
      removeItem(index);
      return;
    }
    final updated = List<SaleItemDraft>.from(state);
    updated[index] = updated[index].copyWith(
      quantity: quantity,
      unit: unit,
      priceInput: priceInput,
      forAll: forAll,
    );
    state = updated;
  }

  void removeItem(int index) {
    final updated = List<SaleItemDraft>.from(state);
    updated.removeAt(index);
    state = updated;
  }

  /// Replaces the whole cart in one shot (used by the record-sale sheet).
  void setAll(List<SaleItemDraft> items) => state = List.of(items);

  void clear() => state = [];
}

final cartTotalProvider = Provider<double>(
  (ref) => ref.watch(cartProvider).fold(0.0, (s, it) => s + it.lineTotal),
);

/// The line items of one sale (products, qty, price) — used by the sales list
/// (first product name) and the sale-detail sheet.
final saleItemsProvider =
    FutureProvider.family<List<SaleItem>, int>((ref, saleId) {
  ref.watch(salesListProvider);
  return ref.watch(saleRepositoryProvider).getSaleItems(saleId);
});

final salesListProvider = AsyncNotifierProvider<SalesListNotifier, List<Sale>>(
  SalesListNotifier.new,
);

class SalesListNotifier extends AsyncNotifier<List<Sale>> {
  SaleRepository get _repo => ref.read(saleRepositoryProvider);

  @override
  Future<List<Sale>> build() => _repo.getRecent();

  Future<int> submit({
    required double amountPaid,
    required PaymentStatus status,
    String? customerName,
    String? customerPhone,
    String? note,
  }) async {
    final items = ref.read(cartProvider);
    final saleId = await _repo.recordSale(
      items: items,
      amountPaid: amountPaid,
      status: status,
      customerName: customerName,
      customerPhone: customerPhone,
      note: note,
    );

    ref.read(cartProvider.notifier).clear();
    ref.invalidateSelf();
    ref.invalidate(productListProvider);
    ref.invalidate(creditListProvider);
    ref.invalidate(totalOutstandingProvider);
    ref.invalidate(totalPayableProvider);
    ref.invalidate(dashboardSummaryProvider);

    return saleId;
  }
}
