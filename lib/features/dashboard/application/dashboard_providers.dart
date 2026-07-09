import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/db/db_providers.dart';
import '../../../core/db/tables.dart';
import '../../../core/utils/dates.dart';
import '../../expenses/data/expense_repository.dart';
import '../../credit/data/credit_repository.dart';
import '../../products/application/product_providers.dart';
import '../data/dashboard_summary.dart';

final dashboardSummaryProvider = FutureProvider<DashboardSummary>((ref) async {
  final db = ref.watch(databaseProvider).requireValue;
  final today = DateTime.now();
  final startIso = Dates.startOfDayIso(today);
  final endIso = today.toIso8601String();

  final salesToday = (await db.rawQuery(
    'SELECT COALESCE(SUM(total_amount),0) AS s FROM ${T.sales} WHERE sale_date BETWEEN ? AND ?',
    [startIso, endIso],
  )).first['s'] as num;

  final cashToday = (await db.rawQuery(
    'SELECT COALESCE(SUM(amount_paid),0) AS s FROM ${T.sales} WHERE sale_date BETWEEN ? AND ?',
    [startIso, endIso],
  )).first['s'] as num;

  // Cost of goods sold today, from the FIFO batches the sales drew down.
  final cogsToday = (await db.rawQuery(
    'SELECT COALESCE(SUM(si.cogs),0) AS s FROM ${T.saleItems} si '
    'JOIN ${T.sales} s ON s.id = si.sale_id '
    'WHERE s.sale_date BETWEEN ? AND ?',
    [startIso, endIso],
  )).first['s'] as num;

  final expensesToday = await ExpenseRepository(db).totalBetween(startIso, endIso);
  final outstanding = await CreditRepository(db).totalOutstanding();
  final lowStock = ref.watch(lowStockCountProvider);

  final sevenDaysAgo = today.subtract(const Duration(days: 6));
  final sevenDaysAgoStart = Dates.startOfDayIso(sevenDaysAgo);

  final trendRows = await db.rawQuery('''
    SELECT date(sale_date) AS d, COALESCE(SUM(total_amount),0) AS total
    FROM ${T.sales}
    WHERE sale_date >= ?
    GROUP BY date(sale_date)
    ORDER BY d ASC
  ''', [sevenDaysAgoStart]);

  final trendMap = <String, double>{};
  for (final row in trendRows) {
    trendMap[row['d'] as String] = (row['total'] as num).toDouble();
  }

  final last7Days = <DaySales>[];
  for (int i = 6; i >= 0; i--) {
    final date = today.subtract(Duration(days: i));
    final dateStr = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    last7Days.add(DaySales(
      date: dateStr,
      total: trendMap[dateStr] ?? 0,
    ));
  }

  return DashboardSummary(
    salesToday: salesToday.toDouble(),
    cashToday: cashToday.toDouble(),
    expensesToday: expensesToday,
    outstanding: outstanding,
    profitToday: salesToday.toDouble() - cogsToday.toDouble() - expensesToday,
    lowStockCount: lowStock,
    last7Days: last7Days,
  );
});
