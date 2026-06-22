import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/expense.dart';
import '../data/expense_repository.dart';
import '../../../core/db/db_providers.dart';
import '../../../core/utils/dates.dart';
import '../../dashboard/application/dashboard_providers.dart';

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  final db = ref.watch(databaseProvider).requireValue;
  return ExpenseRepository(db);
});

class ExpensePeriodNotifier extends Notifier<(String, String)> {
  @override
  (String, String) build() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    return (Dates.startOfDayIso(start), Dates.endOfDayIso(now));
  }

  void setPeriod(String from, String to) {
    state = (from, to);
  }
}

final expensePeriodProvider =
    NotifierProvider<ExpensePeriodNotifier, (String, String)>(
  ExpensePeriodNotifier.new,
);

final expenseListProvider =
    AsyncNotifierProvider<ExpenseListNotifier, List<Expense>>(
  ExpenseListNotifier.new,
);

class ExpenseListNotifier extends AsyncNotifier<List<Expense>> {
  ExpenseRepository get _repo => ref.read(expenseRepositoryProvider);

  @override
  Future<List<Expense>> build() {
    final period = ref.watch(expensePeriodProvider);
    return _repo.getBetween(period.$1, period.$2);
  }

  Future<void> add(Expense e) async {
    await _repo.insert(e);
    _invalidateAll();
    await future;
  }

  Future<void> updateExpense(Expense e) async {
    await _repo.update(e);
    _invalidateAll();
    await future;
  }

  Future<void> delete(int id) async {
    await _repo.delete(id);
    _invalidateAll();
    await future;
  }

  void _invalidateAll() {
    ref.invalidateSelf();
    ref.invalidate(expenseTotalProvider);
    ref.invalidate(dashboardSummaryProvider);
  }
}

final expenseTotalProvider = FutureProvider<double>((ref) async {
  final period = ref.watch(expensePeriodProvider);
  final db = ref.watch(databaseProvider).requireValue;
  return ExpenseRepository(db).totalBetween(period.$1, period.$2);
});
