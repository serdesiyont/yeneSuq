import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/product.dart';
import '../data/product_repository.dart';
import '../../../core/db/db_providers.dart';

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  final dbAsync = ref.watch(databaseProvider);
  final db = dbAsync.requireValue;
  return ProductRepository(db);
});

final productListProvider =
    AsyncNotifierProvider<ProductListNotifier, List<Product>>(
  ProductListNotifier.new,
);

class ProductListNotifier extends AsyncNotifier<List<Product>> {
  ProductRepository get _repo => ref.read(productRepositoryProvider);

  @override
  Future<List<Product>> build() => _repo.getAll();

  Future<void> add(Product p) async {
    await _repo.insert(p);
    ref.invalidateSelf();
    await future;
  }

  Future<void> updateProduct(Product p) async {
    await _repo.update(p);
    ref.invalidateSelf();
    await future;
  }

  Future<void> archive(int id) async {
    await _repo.archive(id);
    ref.invalidateSelf();
    await future;
  }

  Future<ProductDeleteResult> delete(int id) async {
    final result = await _repo.delete(id);
    ref.invalidateSelf();
    await future;
    return result;
  }

  Future<void> restock(
    int productId, {
    required double qty,
    required double costPrice,
    required double sellingPrice,
  }) async {
    await _repo.restock(
      productId,
      qty: qty,
      costPrice: costPrice,
      sellingPrice: sellingPrice,
    );
    ref.invalidateSelf();
    await future;
  }
}

final lowStockProductsProvider = Provider<List<Product>>((ref) {
  final asyncValue = ref.watch(productListProvider);
  final products = asyncValue.value ?? const [];
  return products
      .where((p) => p.stockQuantity <= p.lowStockThreshold && !p.isArchived)
      .toList();
});

final lowStockCountProvider = Provider<int>(
  (ref) => ref.watch(lowStockProductsProvider).length,
);
