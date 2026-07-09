import 'package:sqflite/sqflite.dart';
import '../../../core/db/tables.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../products/data/product_repository.dart';
import 'sale.dart';

class SaleRepository {
  final Database db;
  SaleRepository(this.db);

  Future<int> recordSale({
    required List<SaleItemDraft> items,
    required double amountPaid,
    required PaymentStatus status,
    String? customerName,
    String? customerPhone,
    String? note,
  }) async {
    final now = Dates.nowIso();
    final total = items.fold<double>(0, (s, it) => s + it.lineTotal);
    final balance = Money.round2(total - amountPaid);

    return db.transaction<int>((txn) async {
      for (final it in items) {
        final row = await txn.query(
          T.products,
          columns: ['stock_quantity'],
          where: 'id = ?',
          whereArgs: [it.product.id],
          limit: 1,
        );
        final stock = (row.first['stock_quantity'] as num).toDouble();
        if (it.quantity > stock) {
          throw Exception(
            'Not enough stock for ${it.product.name} '
            '(have ${Money.qty(stock)}, need ${Money.qty(it.quantity)})',
          );
        }
      }

      final saleId = await txn.insert(T.sales, {
        'sale_date': now,
        'total_amount': total,
        'amount_paid': amountPaid,
        'balance': balance,
        'payment_status': status.name,
        'customer_name': customerName,
        'customer_phone': customerPhone,
        'note': note,
        'created_at': now,
      });

      for (final it in items) {
        // Draw the sold units from the oldest batches first (FIFO) and capture
        // what those specific goods cost, so profit = revenue − actual COGS.
        final cogs = await ProductRepository.consumeFifo(
          txn,
          it.product.id!,
          it.quantity,
        );
        await txn.insert(T.saleItems, {
          'sale_id': saleId,
          'product_id': it.product.id,
          'product_name': it.product.name,
          'quantity': it.quantity,
          'unit': it.unit,
          'unit_price': it.unitPrice,
          'line_total': it.lineTotal,
          'cogs': cogs,
        });
        await ProductRepository.syncProductFromBatches(txn, it.product.id!);
        await txn.insert(T.stockMovements, {
          'product_id': it.product.id,
          'change': -it.quantity,
          'reason': 'sale',
          'reference_id': saleId,
          'created_at': now,
        });
      }

      if (status != PaymentStatus.paid && balance > 0) {
        final creditId = await txn.insert(T.credits, {
          'customer_name': customerName ?? 'Walk-in',
          'customer_phone': customerPhone,
          'sale_id': saleId,
          'source': 'sale',
          'direction': 'given',
          'original_amount': total,
          'amount_paid': amountPaid,
          'balance': balance,
          'status': 'open',
          'note': note,
          'created_at': now,
          'updated_at': now,
        });
        for (final it in items) {
          await txn.insert(T.creditItems, {
            'credit_id': creditId,
            'product_id': it.product.id,
            'product_name': it.product.name,
            'quantity': it.quantity,
            'unit': it.unit,
            'unit_price': it.unitPrice,
            'line_total': it.lineTotal,
          });
        }
      }
      return saleId;
    });
  }

  Future<List<Sale>> getRecent({int limit = 50}) async {
    final rows = await db.query(
      T.sales,
      orderBy: 'sale_date DESC',
      limit: limit,
    );
    return rows.map(Sale.fromMap).toList();
  }

  Future<List<SaleItem>> getSaleItems(int saleId) async {
    final rows = await db.query(
      T.saleItems,
      where: 'sale_id = ?',
      whereArgs: [saleId],
    );
    return rows.map(SaleItem.fromMap).toList();
  }
}
