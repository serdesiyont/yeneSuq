import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:judah/core/db/database_helper.dart';
import 'package:judah/features/credit/data/credit_repository.dart';

void main() {
  sqfliteFfiInit();

  Future<CreditRepository> repo() async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        // A fresh in-memory db per test; the factory caches by path otherwise.
        singleInstance: false,
        onCreate: (db, _) async {
          for (final stmt in DatabaseHelper.ddl) {
            await db.execute(stmt);
          }
        },
      ),
    );
    return CreditRepository(db);
  }

  test('lent 500 then borrowed 300 nets to 200 owed to you', () async {
    final r = await repo();
    await r.addForPerson(customerName: 'Abel', amount: 500, direction: 'given');
    await r.addForPerson(
        customerName: 'Abel', amount: 300, direction: 'taken', note: 'cash');

    expect(await r.totalOutstanding(), 200);
    expect(await r.totalPayable(), 0);

    // History keeps both events, with the note on the borrow.
    final history = await r.getHistory('Abel');
    expect(history.map((e) => e.kind).toList(), ['borrowed', 'lent']);
    expect(history.first.note, 'cash');
  });

  test('Add Credit form path nets too: gave 3000, took 2000 → owe 1000', () async {
    final r = await repo();
    await r.addManual(customerName: 'Dawit', amount: 3000, direction: 'given');
    // Different casing/whitespace still matches the same person.
    await r.addManual(customerName: ' dawit ', amount: 2000, direction: 'taken');

    expect(await r.totalOutstanding(), 1000);
    expect(await r.totalPayable(), 0);
  });

  test('borrow beyond what they owe flips the remainder to payable', () async {
    final r = await repo();
    await r.addForPerson(customerName: 'Bekele', amount: 200, direction: 'given');
    await r.addForPerson(customerName: 'Bekele', amount: 500, direction: 'taken');

    expect(await r.totalOutstanding(), 0);
    expect(await r.totalPayable(), 300);
  });

  test('repayment still settles and logs a payment event', () async {
    final r = await repo();
    await r.addForPerson(customerName: 'Chala', amount: 100, direction: 'given');
    final credit = (await r.getAll(openOnly: true)).single;
    await r.recordRepayment(credit.id!, 100);

    expect(await r.totalOutstanding(), 0);
    expect((await r.getHistory('Chala')).first.kind, 'payment');
  });
}
