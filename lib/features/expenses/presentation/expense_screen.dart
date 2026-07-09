import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/skeletons.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/animations/fade_slide_in.dart';
import '../data/expense.dart';
import '../application/expense_providers.dart';
import 'expense_form.dart';

class ExpenseScreen extends ConsumerStatefulWidget {
  const ExpenseScreen({super.key});

  @override
  ConsumerState<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends ConsumerState<ExpenseScreen> {
  @override
  Widget build(BuildContext context) {
    final expensesAsync = ref.watch(expenseListProvider);
    final totalAsync = ref.watch(expenseTotalProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Expenses', style: AppType.h1),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            color: AppColors.primary,
            tooltip: 'Add expense',
            onPressed: () => _addExpense(context),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              final now = DateTime.now();
              DateTime start;
              switch (value) {
                case 'today':
                  start = DateTime(now.year, now.month, now.day);
                  break;
                case 'week':
                  start = now.subtract(const Duration(days: 7));
                  break;
                case 'month':
                  start = DateTime(now.year, now.month, 1);
                  break;
                case 'year':
                  start = DateTime(now.year, 1, 1);
                  break;
                default:
                  return;
              }
              ref.read(expensePeriodProvider.notifier).setPeriod(
                Dates.startOfDayIso(start),
                Dates.endOfDayIso(now),
              );
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'today', child: Text('Today')),
              const PopupMenuItem(value: 'week', child: Text('This Week')),
              const PopupMenuItem(value: 'month', child: Text('This Month')),
              const PopupMenuItem(value: 'year', child: Text('This Year')),
            ],
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: totalAsync.when(
              data: (total) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total Expenses', style: AppType.caption),
                  const SizedBox(height: 4),
                  Text(
                    Money.format(total),
                    style: AppType.balance.copyWith(
                      color: AppColors.danger,
                      fontFeatures: AppType.tabular,
                    ),
                  ),
                ],
              ),
              loading: () => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('Total Expenses', style: AppType.caption),
                  SizedBox(height: 8),
                  SkeletonBox(width: 140, height: 30),
                ],
              ),
              error: (e, _) => const Text('—', style: AppType.balance),
            ),
          ),
          Expanded(
            child: expensesAsync.when(
              data: (expenses) {
                if (expenses.isEmpty) {
                  return EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No expenses',
                    hint: 'Track your business expenses here',
                    actionLabel: 'Add Expense',
                    onAction: () => _addExpense(context),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: expenses.length,
                  itemBuilder: (context, i) {
                    final expense = expenses[i];
                    return FadeSlideIn(
                      delay: Duration(milliseconds: 40 * i),
                      child: _ExpenseTile(
                        expense: expense,
                        onDelete: () => _deleteExpense(expense),
                      ),
                    );
                  },
                );
              },
              loading: () => const ListSkeleton(),
              error: (e, _) => ErrorState(
                message: '$e',
                onRetry: () => ref.invalidate(expenseListProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _addExpense(BuildContext context, [Expense? expense]) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExpenseForm(expense: expense),
      ),
    );
  }

  Future<void> _deleteExpense(Expense expense) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Expense'),
        content: const Text('Are you sure you want to delete this expense?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref.read(expenseListProvider.notifier).delete(expense.id!);
    }
  }
}

class _ExpenseTile extends StatelessWidget {
  final Expense expense;
  final VoidCallback onDelete;

  const _ExpenseTile({
    required this.expense,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(expense.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppColors.danger,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.dangerBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  color: AppColors.danger,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(expense.title, style: AppType.bodyStrong),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (expense.category != null) expense.category!,
                        Dates.pretty(expense.expenseDate),
                      ].join(' · '),
                      style: AppType.caption,
                    ),
                    if (expense.note != null && expense.note!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(expense.note!, style: AppType.caption),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                Money.format(expense.amount),
                style: AppType.bodyStrong.copyWith(
                  color: AppColors.danger,
                  fontFeatures: AppType.tabular,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
