import 'package:sqflite/sqflite.dart';
import '../../../core/db/tables.dart';
import '../../../core/utils/dates.dart';
import 'product.dart';
import 'product_batch.dart';

/// Outcome of [ProductRepository.delete]: a full removal, or a soft archive
/// when past sales prevented a hard delete.
enum ProductDeleteResult { deleted, archived }

class ProductRepository {
  final Database db;
  ProductRepository(this.db);

  Future<List<Product>> getAll({bool includeArchived = false}) async {
    final rows = await db.query(
      T.products,
      where: includeArchived ? null : 'is_archived = 0',
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<Product?> getById(int id) async {
    final rows = await db.query(
      T.products,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Product.fromMap(rows.first);
  }

  /// Inserts the product and, when it starts with stock, an initial batch that
  /// carries its opening cost/selling price.
  Future<int> insert(Product p) async {
    return db.transaction<int>((txn) async {
      final id = await txn.insert(T.products, p.toMap()..remove('id'));
      if (p.stockQuantity > 0) {
        await txn.insert(T.productBatches, {
          'product_id': id,
          'cost_price': p.costPrice,
          'selling_price': p.sellingPrice,
          'qty_received': p.stockQuantity,
          'qty_remaining': p.stockQuantity,
          'created_at': p.createdAt,
        });
      }
      return id;
    });
  }

  /// Updates the product row and reconciles its FIFO batches so an edited
  /// price and stock level actually stick — otherwise the next sale's FIFO
  /// sync would recompute both from the batches and revert the change. A stock
  /// increase adds a batch at the edited price; a decrease draws down FIFO.
  Future<void> update(Product p) async {
    await db.transaction((txn) async {
      await txn.update(
        T.products,
        p.toMap(),
        where: 'id = ?',
        whereArgs: [p.id],
      );

      // Reconcile batch quantity to the edited stock level.
      final totals = await txn.rawQuery(
        'SELECT COALESCE(SUM(qty_remaining), 0) AS s FROM ${T.productBatches} WHERE product_id = ?',
        [p.id],
      );
      final current = (totals.first['s'] as num).toDouble();
      final delta = p.stockQuantity - current;
      final now = Dates.nowIso();
      if (delta > 1e-9) {
        await txn.insert(T.productBatches, {
          'product_id': p.id,
          'cost_price': p.costPrice,
          'selling_price': p.sellingPrice,
          'qty_received': delta,
          'qty_remaining': delta,
          'created_at': now,
        });
        await txn.insert(T.stockMovements, {
          'product_id': p.id, 'change': delta, 'reason': 'adjustment',
          'reference_id': null, 'created_at': now,
        });
      } else if (delta < -1e-9) {
        await consumeFifo(txn, p.id!, -delta);
        await txn.insert(T.stockMovements, {
          'product_id': p.id, 'change': delta, 'reason': 'adjustment',
          'reference_id': null, 'created_at': now,
        });
      }

      // Mirror the edited price onto the oldest remaining batch, then resync
      // the denormalised stock/price from the batches.
      final oldest = await txn.query(
        T.productBatches,
        columns: ['id'],
        where: 'product_id = ? AND qty_remaining > 0',
        whereArgs: [p.id],
        orderBy: 'created_at ASC, id ASC',
        limit: 1,
      );
      if (oldest.isNotEmpty) {
        await txn.update(
          T.productBatches,
          {'cost_price': p.costPrice, 'selling_price': p.sellingPrice},
          where: 'id = ?',
          whereArgs: [oldest.first['id']],
        );
      }
      await syncProductFromBatches(txn, p.id!);
    });
  }

  Future<void> archive(int id) => db.update(
        T.products,
        {'is_archived': 1, 'updated_at': Dates.nowIso()},
        where: 'id = ?',
        whereArgs: [id],
      );

  /// Removes a product entirely. Its batches and stock movements cascade away.
  /// If the product is referenced by past sales (FK RESTRICT), a hard delete
  /// isn't possible, so it is archived instead. Returns which happened.
  Future<ProductDeleteResult> delete(int id) async {
    try {
      await db.delete(T.products, where: 'id = ?', whereArgs: [id]);
      return ProductDeleteResult.deleted;
    } on DatabaseException catch (_) {
      await archive(id);
      return ProductDeleteResult.archived;
    }
  }

  /// Adds a new batch (lot) at its own cost/selling price. Older batches keep
  /// their prices; the product row mirrors the oldest remaining batch so the
  /// sale screen defaults to the price of whatever is sold next.
  Future<void> restock(
    int productId, {
    required double qty,
    required double costPrice,
    required double sellingPrice,
  }) async {
    final now = Dates.nowIso();
    await db.transaction((txn) async {
      await txn.insert(T.productBatches, {
        'product_id': productId,
        'cost_price': costPrice,
        'selling_price': sellingPrice,
        'qty_received': qty,
        'qty_remaining': qty,
        'created_at': now,
      });
      await syncProductFromBatches(txn, productId);
      await txn.insert(T.stockMovements, {
        'product_id': productId,
        'change': qty,
        'reason': 'restock',
        'reference_id': null,
        'created_at': now,
      });
    });
  }

  Future<List<ProductBatch>> getBatches(int productId) async {
    final rows = await db.query(
      T.productBatches,
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'created_at ASC, id ASC',
    );
    return rows.map(ProductBatch.fromMap).toList();
  }

  Future<List<Map<String, Object?>>> getStockMovements(int productId) async {
    return db.query(
      T.stockMovements,
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'created_at DESC',
      limit: 50,
    );
  }

  /// Draws [qty] down from the oldest batches with remaining stock first
  /// (FIFO), skipping any that are already at zero, and returns the total cost
  /// of the goods consumed (COGS). Throws if there is not enough stock.
  ///
  /// Static so [SaleRepository] can run it inside its own sale transaction.
  static Future<double> consumeFifo(
    DatabaseExecutor txn,
    int productId,
    double qty,
  ) async {
    final batches = await txn.query(
      T.productBatches,
      where: 'product_id = ? AND qty_remaining > 0',
      whereArgs: [productId],
      orderBy: 'created_at ASC, id ASC',
    );

    double remaining = qty;
    double cogs = 0;
    for (final b in batches) {
      if (remaining <= 0) break;
      final available = (b['qty_remaining'] as num).toDouble();
      final take = remaining < available ? remaining : available;
      cogs += take * (b['cost_price'] as num).toDouble();
      await txn.update(
        T.productBatches,
        {'qty_remaining': available - take},
        where: 'id = ?',
        whereArgs: [b['id']],
      );
      remaining -= take;
    }

    if (remaining > 1e-9) {
      throw Exception('Not enough batch stock for product $productId');
    }
    return cogs;
  }

  /// Recomputes the product's denormalised stock and mirrors the oldest
  /// remaining batch's prices onto the product row. Prices are left untouched
  /// when no batch has stock left.
  static Future<void> syncProductFromBatches(
    DatabaseExecutor txn,
    int productId,
  ) async {
    final totals = await txn.rawQuery(
      'SELECT COALESCE(SUM(qty_remaining), 0) AS s FROM ${T.productBatches} WHERE product_id = ?',
      [productId],
    );
    final stock = (totals.first['s'] as num).toDouble();

    final oldest = await txn.query(
      T.productBatches,
      columns: ['cost_price', 'selling_price'],
      where: 'product_id = ? AND qty_remaining > 0',
      whereArgs: [productId],
      orderBy: 'created_at ASC, id ASC',
      limit: 1,
    );

    final values = <String, Object?>{
      'stock_quantity': stock,
      'updated_at': Dates.nowIso(),
    };
    if (oldest.isNotEmpty) {
      values['cost_price'] = oldest.first['cost_price'];
      values['selling_price'] = oldest.first['selling_price'];
    }
    await txn.update(
      T.products,
      values,
      where: 'id = ?',
      whereArgs: [productId],
    );
  }
}
