import 'package:sqflite/sqflite.dart';
import '../../../core/db/tables.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../sales/data/sale.dart';
import 'credit.dart';
import 'credit_item.dart';

class CreditRepository {
  final Database db;
  CreditRepository(this.db);

  Future<List<Credit>> getAll({bool openOnly = false}) async {
    final rows = await db.query(
      T.credits,
      where: openOnly ? "status = 'open'" : null,
      orderBy: "status ASC, updated_at DESC",
    );
    return rows.map(Credit.fromMap).toList();
  }

  Future<List<CreditItem>> getItems(int creditId) async {
    final rows = await db.query(
      T.creditItems,
      where: 'credit_id = ?',
      whereArgs: [creditId],
    );
    return rows.map(CreditItem.fromMap).toList();
  }

  Future<int> addManual({
    required String customerName,
    String? phone,
    required double amount,
    String direction = 'given',
    String? note,
    List<SaleItemDraft> items = const [],
  }) {
    final now = Dates.nowIso();
    return db.transaction<int>((txn) async {
      final creditId = await txn.insert(T.credits, {
        'customer_name': customerName,
        'customer_phone': phone,
        'sale_id': null,
        'source': 'manual',
        'direction': direction,
        'original_amount': amount,
        'amount_paid': 0,
        'balance': amount,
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
          'unit': it.unit.name,
          'unit_price': it.unitPrice,
          'line_total': it.lineTotal,
        });
      }
      return creditId;
    });
  }

  Future<void> recordRepayment(int creditId, double amount) async {
    final now = Dates.nowIso();
    await db.transaction((txn) async {
      final rows = await txn.query(
        T.credits,
        where: 'id = ?',
        whereArgs: [creditId],
        limit: 1,
      );
      if (rows.isEmpty) throw Exception('Credit not found');
      final c = Credit.fromMap(rows.first);
      final newPaid = Money.round2(c.amountPaid + amount);
      final newBalance = Money.round2(c.originalAmount - newPaid);
      if (amount <= 0) throw Exception('Amount must be positive');
      if (newBalance < -0.001) throw Exception('Payment exceeds balance');

      await txn.insert(T.creditPayments, {
        'credit_id': creditId,
        'amount': amount,
        'payment_date': now,
      });
      await txn.update(
        T.credits,
        {
          'amount_paid': newPaid,
          'balance': newBalance < 0 ? 0 : newBalance,
          'status': newBalance <= 0.001 ? 'settled' : 'open',
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [creditId],
      );

      if (c.saleId != null) {
        await txn.rawUpdate(
          'UPDATE ${T.sales} SET amount_paid = total_amount - ?, balance = ?, '
          "payment_status = CASE WHEN ? <= 0.001 THEN 'paid' ELSE 'partial' END WHERE id = ?",
          [
            newBalance < 0 ? 0 : newBalance,
            newBalance < 0 ? 0 : newBalance,
            newBalance,
            c.saleId
          ],
        );
      }
    });
  }

  /// Money customers owe you (receivables).
  Future<double> totalOutstanding() async {
    final r = await db.rawQuery(
      "SELECT COALESCE(SUM(balance),0) AS s FROM ${T.credits} "
      "WHERE status='open' AND direction='given'",
    );
    return (r.first['s'] as num).toDouble();
  }

  /// Money you owe others (payables).
  Future<double> totalPayable() async {
    final r = await db.rawQuery(
      "SELECT COALESCE(SUM(balance),0) AS s FROM ${T.credits} "
      "WHERE status='open' AND direction='taken'",
    );
    return (r.first['s'] as num).toDouble();
  }
}
