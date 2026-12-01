import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:judah/core/db/database_helper.dart';
import 'package:judah/core/db/demo_seed.dart';
import 'package:judah/features/reports/data/report_repository.dart';
import 'package:judah/core/utils/dates.dart';

void main() {
  sqfliteFfiInit();

  test('demo seed fills every screen with consistent data', () async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: false,
        onCreate: (db, _) async {
          for (final stmt in DatabaseHelper.ddl) {
            await db.execute(stmt);
          }
        },
      ),
    );

    await seedDemoData(db);

    Future<int> count(String table) async =>
        (await db.rawQuery('SELECT COUNT(*) AS c FROM $table')).first['c'] as int;

    expect(await count('products'), greaterThan(20));
    expect(await count('sales'), greaterThan(200));
    expect(await count('sale_items'), greaterThan(300));
    expect(await count('expenses'), greaterThan(20));
    expect(await count('credits'), greaterThan(10));
    expect(await count('credit_payments'), greaterThan(10));

    // Stock must equal what the FIFO batches say is left, or product screens
    // and the batch history disagree.
    final mismatched = await db.rawQuery('''
      SELECT p.id FROM products p
      JOIN (SELECT product_id, SUM(qty_remaining) AS r FROM product_batches GROUP BY product_id) b
        ON b.product_id = p.id
      WHERE ABS(p.stock_quantity - b.r) > 0.001
    ''');
    expect(mismatched, isEmpty);

    // Nothing may have sold more than the opening batch received.
    final oversold = await db.rawQuery(
      'SELECT id FROM product_batches WHERE qty_remaining < 0 OR qty_remaining > qty_received',
    );
    expect(oversold, isEmpty);

    // Today has trading, so the dashboard tiles are not all zero.
    final now = DateTime.now();
    final today = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM sales WHERE sale_date BETWEEN ? AND ?',
      [Dates.startOfDayIso(now), now.toIso8601String()],
    );
    expect(today.first['c'], greaterThan(0));

    // And the reports screen has a profitable period to render.
    final overview = await ReportRepository(db).overview(
      Dates.startOfDayIso(now.subtract(const Duration(days: 30))),
      now.toIso8601String(),
    );
    expect((overview['revenue'] as num) > (overview['cogs'] as num), isTrue);

    expect(
      (await db.query('app_settings', where: "key = 'store_name'")).first['value'],
      'Ahavah',
    );
  });
}
