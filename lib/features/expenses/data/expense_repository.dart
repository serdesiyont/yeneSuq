import 'package:sqflite/sqflite.dart';
import '../../../core/db/tables.dart';
import 'expense.dart';

class ExpenseRepository {
  final Database db;
  ExpenseRepository(this.db);

  Future<List<Expense>> getBetween(String fromIso, String toIso) async {
    final rows = await db.query(
      T.expenses,
      where: 'expense_date BETWEEN ? AND ?',
      whereArgs: [fromIso, toIso],
      orderBy: 'expense_date DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<int> insert(Expense e) => db.insert(T.expenses, e.toMap()..remove('id'));

  Future<void> update(Expense e) => db.update(
        T.expenses,
        e.toMap(),
        where: 'id = ?',
        whereArgs: [e.id],
      );

  Future<void> delete(int id) => db.delete(
        T.expenses,
        where: 'id = ?',
        whereArgs: [id],
      );

  Future<double> totalBetween(String fromIso, String toIso) async {
    final r = await db.rawQuery(
      'SELECT COALESCE(SUM(amount),0) AS s FROM ${T.expenses} WHERE expense_date BETWEEN ? AND ?',
      [fromIso, toIso],
    );
    return (r.first['s'] as num).toDouble();
  }
}
