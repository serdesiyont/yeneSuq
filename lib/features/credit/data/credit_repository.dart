import 'package:sqflite/sqflite.dart';
import '../../../core/db/tables.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../sales/data/sale.dart';
import 'credit.dart';
import 'credit_item.dart';

/// One entry in a credit's event log: a payment, or a lent/borrowed addition.
typedef CreditEvent = ({double amount, String date, String kind, String? note});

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

  /// Names are typed by hand, so all person lookups match trimmed and
  /// case-insensitively.
  static const _nameMatch = 'TRIM(LOWER(customer_name)) = TRIM(LOWER(?))';

  /// Full event history for a person's credit (payments, lent, borrowed),
  /// newest first — across all their credit records both directions.
  Future<List<CreditEvent>> getHistory(String customerName) async {
    final rows = await db.rawQuery(
      'SELECT p.amount, p.payment_date, p.kind, p.note '
      'FROM ${T.creditPayments} p '
      'JOIN ${T.credits} c ON c.id = p.credit_id '
      'WHERE TRIM(LOWER(c.customer_name)) = TRIM(LOWER(?)) '
      'ORDER BY p.payment_date DESC, p.id DESC',
      [customerName],
    );
    return [
      for (final r in rows)
        (
          amount: (r['amount'] as num).toDouble(),
          date: r['payment_date'] as String,
          kind: (r['kind'] as String?) ?? 'payment',
          note: r['note'] as String?,
        )
    ];
  }

  /// Records manual credit for a person. Nets against their open balance the
  /// other way first — giving 3000 to someone you owe 2000 leaves them owing
  /// 1000, not two unrelated debts. Only the remainder (if any) becomes a
  /// new credit record.
  Future<void> addManual({
    required String customerName,
    String? phone,
    required double amount,
    String direction = 'given',
    String? note,
    List<SaleItemDraft> items = const [],
  }) async {
    if (amount <= 0) throw Exception('Amount must be positive');
    final remaining = await _netOpposite(
      customerName: customerName,
      direction: direction,
      amount: amount,
      note: note,
    );
    if (remaining <= 0.001) return;
    final now = Dates.nowIso();
    await db.transaction((txn) async {
      final creditId = await txn.insert(T.credits, {
        'customer_name': customerName,
        'customer_phone': phone,
        'sale_id': null,
        'source': 'manual',
        'direction': direction,
        'original_amount': remaining,
        'amount_paid': 0,
        'balance': remaining,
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
      await txn.insert(T.creditPayments, {
        'credit_id': creditId,
        'amount': remaining,
        'payment_date': now,
        'kind': direction == 'given' ? 'lent' : 'borrowed',
        'note': note,
      });
    });
  }

  /// Nets [amount] against the person's open credits in the opposite
  /// direction (paying them down, logged as lent/borrowed events) and
  /// returns what's left over to record in [direction].
  Future<double> _netOpposite({
    required String customerName,
    required String direction,
    required double amount,
    String? note,
  }) async {
    final opposite = direction == 'given' ? 'taken' : 'given';
    final kind = direction == 'given' ? 'lent' : 'borrowed';
    var remaining = amount;
    final oppOpen = await db.query(
      T.credits,
      where: "$_nameMatch AND direction = ? AND status = 'open'",
      whereArgs: [customerName, opposite],
      orderBy: 'updated_at ASC',
    );
    for (final row in oppOpen) {
      if (remaining <= 0.001) break;
      final c = Credit.fromMap(row);
      final offset = remaining < c.balance ? remaining : c.balance;
      await db.transaction(
        (txn) => _reduceBalance(txn, c.id!, offset, kind: kind, note: note),
      );
      remaining = Money.round2(remaining - offset);
    }
    return remaining;
  }

  Future<void> recordRepayment(int creditId, double amount, {String? note}) async {
    if (amount <= 0) throw Exception('Amount must be positive');
    await db.transaction(
      (txn) => _reduceBalance(txn, creditId, amount, kind: 'payment', note: note),
    );
  }

  /// Pays [amount] down off a credit's balance, logging it as a [kind] event
  /// ('payment', or 'lent'/'borrowed' when the reduction comes from netting),
  /// and keeps any linked sale's paid/balance in step.
  Future<void> _reduceBalance(
    Transaction txn,
    int creditId,
    double amount, {
    required String kind,
    String? note,
  }) async {
    final now = Dates.nowIso();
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
    if (newBalance < -0.001) throw Exception('Payment exceeds balance');

    await txn.insert(T.creditPayments, {
      'credit_id': creditId,
      'amount': amount,
      'payment_date': now,
      'kind': kind,
      'note': note,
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
  }

  /// Grows [amount] onto a person's running credit in [direction], first
  /// netting it against any open balance the other way — lending 500 to
  /// someone you borrowed 300 from leaves them owing you 200, not two
  /// unrelated debts. What's left reopens/creates a credit in [direction].
  Future<void> addForPerson({
    required String customerName,
    String? phone,
    required double amount,
    required String direction,
    String? note,
  }) async {
    if (amount <= 0) throw Exception('Amount must be positive');
    final kind = direction == 'given' ? 'lent' : 'borrowed';
    final remaining = await _netOpposite(
      customerName: customerName,
      direction: direction,
      amount: amount,
      note: note,
    );
    if (remaining <= 0.001) return;

    final open = await db.query(
      T.credits,
      where: "$_nameMatch AND direction = ? AND status = 'open'",
      whereArgs: [customerName, direction],
      orderBy: 'updated_at DESC',
      limit: 1,
    );
    if (open.isEmpty) {
      await addManual(
        customerName: customerName,
        phone: phone,
        amount: remaining,
        direction: direction,
        note: note,
      );
      return;
    }
    final now = Dates.nowIso();
    final c = Credit.fromMap(open.first);
    await db.transaction((txn) async {
      await txn.update(
        T.credits,
        {
          'original_amount': Money.round2(c.originalAmount + remaining),
          'balance': Money.round2(c.balance + remaining),
          'status': 'open',
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [c.id],
      );
      await txn.insert(T.creditPayments, {
        'credit_id': c.id,
        'amount': remaining,
        'payment_date': now,
        'kind': kind,
        'note': note,
      });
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
