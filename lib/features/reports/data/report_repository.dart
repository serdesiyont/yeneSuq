import 'package:sqflite/sqflite.dart';
import '../../../core/db/tables.dart';

class ReportRepository {
  final Database db;
  ReportRepository(this.db);

  Future<List<Map<String, Object?>>> bestSellers(
    String fromIso,
    String toIso, {
    int limit = 10,
  }) {
    return db.rawQuery('''
      SELECT si.product_id, si.product_name,
             SUM(si.quantity)    AS units_sold,
             SUM(si.line_total)  AS revenue
      FROM ${T.saleItems} si
      JOIN ${T.sales} s ON s.id = si.sale_id
      WHERE s.sale_date BETWEEN ? AND ?
      GROUP BY si.product_id
      ORDER BY revenue DESC
      LIMIT ?
    ''', [fromIso, toIso, limit]);
  }

  Future<List<Map<String, Object?>>> slowMovers(
    String fromIso,
    String toIso, {
    int limit = 20,
  }) {
    return db.rawQuery('''
      SELECT p.id, p.name,
             COALESCE(SUM(si.quantity), 0) AS units_sold
      FROM ${T.products} p
      LEFT JOIN ${T.saleItems} si ON si.product_id = p.id
      LEFT JOIN ${T.sales} s
             ON s.id = si.sale_id AND s.sale_date BETWEEN ? AND ?
      WHERE p.is_archived = 0
      GROUP BY p.id
      ORDER BY units_sold ASC, p.name ASC
      LIMIT ?
    ''', [fromIso, toIso, limit]);
  }

  Future<Map<String, Object?>> salesSummary(String fromIso, String toIso) async {
    final r = await db.rawQuery('''
      SELECT COUNT(*) AS sale_count,
             COALESCE(SUM(total_amount),0) AS revenue,
             COALESCE(AVG(total_amount),0) AS avg_sale
      FROM ${T.sales} WHERE sale_date BETWEEN ? AND ?
    ''', [fromIso, toIso]);
    return r.first;
  }

  Future<List<Map<String, Object?>>> expensesByCategory(
    String fromIso,
    String toIso,
  ) {
    return db.rawQuery('''
      SELECT COALESCE(category,'Uncategorised') AS category, SUM(amount) AS total
      FROM ${T.expenses} WHERE expense_date BETWEEN ? AND ?
      GROUP BY category ORDER BY total DESC
    ''', [fromIso, toIso]);
  }
}
