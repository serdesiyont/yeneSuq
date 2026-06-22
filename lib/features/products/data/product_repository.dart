import 'package:sqflite/sqflite.dart';
import '../../../core/db/tables.dart';
import '../../../core/utils/dates.dart';
import 'product.dart';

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

  Future<int> insert(Product p) => db.insert(T.products, p.toMap()..remove('id'));

  Future<void> update(Product p) => db.update(
        T.products,
        p.toMap(),
        where: 'id = ?',
        whereArgs: [p.id],
      );

  Future<void> archive(int id) => db.update(
        T.products,
        {'is_archived': 1, 'updated_at': Dates.nowIso()},
        where: 'id = ?',
        whereArgs: [id],
      );

  Future<void> restock(int productId, int qty) async {
    await db.transaction((txn) async {
      await txn.rawUpdate(
        'UPDATE ${T.products} SET stock_quantity = stock_quantity + ?, updated_at = ? WHERE id = ?',
        [qty, Dates.nowIso(), productId],
      );
      await txn.insert(T.stockMovements, {
        'product_id': productId,
        'change': qty,
        'reason': 'restock',
        'reference_id': null,
        'created_at': Dates.nowIso(),
      });
    });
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
}
