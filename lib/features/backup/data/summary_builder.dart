import 'package:sqflite/sqflite.dart';
import '../../../core/db/tables.dart';
import '../../../core/utils/money.dart';

/// Builds the daily summary email: the given day's activity plus all-time
/// cumulative totals. Profit mirrors the dashboard's definition
/// (revenue - expenses) so the numbers agree with what the user sees in-app.
class SummaryBuilder {
  final Database db;
  SummaryBuilder(this.db);

  Future<num> _scalar(String sql, List<Object?> args) async {
    final r = await db.rawQuery(sql, args);
    final v = r.first.values.first;
    return (v as num?) ?? 0;
  }

  /// [dayKey] is `yyyy-MM-dd`. Returns an HTML email body.
  Future<String> buildHtml(String dayKey) async {
    // --- Day activity -------------------------------------------------------
    final daySales = await _scalar(
      'SELECT COALESCE(SUM(total_amount),0) FROM ${T.sales} WHERE date(sale_date)=?',
      [dayKey],
    );
    final dayCount = await _scalar(
      'SELECT COUNT(*) FROM ${T.sales} WHERE date(sale_date)=?',
      [dayKey],
    );
    final dayCash = await _scalar(
      'SELECT COALESCE(SUM(amount_paid),0) FROM ${T.sales} WHERE date(sale_date)=?',
      [dayKey],
    );
    final dayExpenses = await _scalar(
      'SELECT COALESCE(SUM(amount),0) FROM ${T.expenses} WHERE date(expense_date)=?',
      [dayKey],
    );
    final dayCreditGiven = await _scalar(
      "SELECT COALESCE(SUM(original_amount),0) FROM ${T.credits} "
      "WHERE date(created_at)=? AND direction='given'",
      [dayKey],
    );
    final dayCreditCollected = await _scalar(
      "SELECT COALESCE(SUM(amount),0) FROM ${T.creditPayments} "
      "WHERE date(payment_date)=? AND kind='payment'",
      [dayKey],
    );
    final dayProfit = daySales - dayExpenses;

    // --- All-time totals ----------------------------------------------------
    final allSales = await _scalar(
      'SELECT COALESCE(SUM(total_amount),0) FROM ${T.sales}',
      [],
    );
    final allCash = await _scalar(
      'SELECT COALESCE(SUM(amount_paid),0) FROM ${T.sales}',
      [],
    );
    final allExpenses = await _scalar(
      'SELECT COALESCE(SUM(amount),0) FROM ${T.expenses}',
      [],
    );
    final receivable = await _scalar(
      "SELECT COALESCE(SUM(balance),0) FROM ${T.credits} "
      "WHERE status='open' AND direction='given'",
      [],
    );
    final payable = await _scalar(
      "SELECT COALESCE(SUM(balance),0) FROM ${T.credits} "
      "WHERE status='open' AND direction='taken'",
      [],
    );
    final productCount = await _scalar(
      'SELECT COUNT(*) FROM ${T.products} WHERE is_archived=0',
      [],
    );
    final lowStock = await _scalar(
      'SELECT COUNT(*) FROM ${T.products} '
      'WHERE is_archived=0 AND stock_quantity <= low_stock_threshold',
      [],
    );

    String row(String label, String value) =>
        '<tr><td style="padding:6px 14px 6px 0;color:#555">$label</td>'
        '<td style="padding:6px 0;text-align:right;font-weight:600">$value</td></tr>';

    final dayTable = [
      row('Sales', '${Money.format(daySales)}  (${dayCount.toInt()})'),
      row('Cash received', Money.format(dayCash)),
      row('Expenses', Money.format(dayExpenses)),
      row('Profit', Money.format(dayProfit)),
      row('New credit given', Money.format(dayCreditGiven)),
      row('Credit collected', Money.format(dayCreditCollected)),
    ].join();

    final allTable = [
      row('Total sales', Money.format(allSales)),
      row('Total cash received', Money.format(allCash)),
      row('Total expenses', Money.format(allExpenses)),
      row('Outstanding (owed to you)', Money.format(receivable)),
      row('Payable (you owe)', Money.format(payable)),
      row('Active products', productCount.toInt().toString()),
      row('Low-stock items', lowStock.toInt().toString()),
    ].join();

    return '''
<div style="font-family:-apple-system,Segoe UI,Roboto,sans-serif;color:#1a1a1a;max-width:520px">
  <h2 style="margin:0 0 4px">yeneSuq — daily summary</h2>
  <p style="margin:0 0 18px;color:#777">Activity for $dayKey</p>
  <h3 style="margin:0 0 6px;font-size:15px">That day</h3>
  <table style="border-collapse:collapse;width:100%;margin-bottom:22px">$dayTable</table>
  <h3 style="margin:0 0 6px;font-size:15px">All-time totals</h3>
  <table style="border-collapse:collapse;width:100%">$allTable</table>
  <p style="margin:24px 0 0;color:#999;font-size:12px">
    Automated by yeneSuq. The full database backup is sent weekly.
  </p>
</div>''';
  }
}
