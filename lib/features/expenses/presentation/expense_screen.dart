import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/period_filter.dart';
import '../../../core/widgets/skeletons.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/animations/fade_slide_in.dart';
import '../data/expense.dart';
import '../application/expense_providers.dart';
import 'add_expense_sheet.dart';

// Category decoration (ShopTrack palette). Unknown categories fall back.
Map<String, Color> get _catColor => {
  'Rent': AppColors.c15803D,
  'Utilities': AppColors.c16A34A,
  'Inventory': AppColors.c22C55E,
  'Staff': AppColors.c4ADE80,
  'Supplies': AppColors.c86EFAC,
  'Other': AppColors.c9CA3AF,
};
const _catIcon = {
  'Rent': '🏠', 'Utilities': '⚡', 'Inventory': '📦',
  'Staff': '👤', 'Supplies': '🗂️', 'Other': '📌',
};
Color _colorFor(String? c) => _catColor[c] ?? AppColors.primary;
String _iconFor(String? c) => _catIcon[c] ?? '📌';

/// An expense may carry several comma-separated categories.
List<String> _splitCats(String? c) =>
    (c ?? '').split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

class ExpenseScreen extends ConsumerStatefulWidget {
  const ExpenseScreen({super.key});

  @override
  ConsumerState<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends ConsumerState<ExpenseScreen> {
  String _catFilter = 'All';
  // Matches expensePeriodProvider's default (this month).
  PeriodFilter _period = PeriodFilter.month;

  @override
  Widget build(BuildContext context) {
    final expensesAsync = ref.watch(expenseListProvider);
    final totalAsync = ref.watch(expenseTotalProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Expenses'), style: AppType.h1),
        actions: [
          PeriodFilterButton(
            value: _period,
            onChanged: (p) {
              setState(() => _period = p);
              ref.read(expensePeriodProvider.notifier).setPeriod(
                    Dates.startOfDayIso(p.start ?? DateTime(2000)),
                    Dates.endOfDayIso(DateTime.now()),
                  );
            },
          ),
        ],
      ),
      body: expensesAsync.when(
        data: (expenses) {
          final cats = <String>[
            'All',
            ...{for (final e in expenses) ..._splitCats(e.category)}
          ];
          final filtered = _catFilter == 'All'
              ? expenses
              : expenses.where((e) => _splitCats(e.category).contains(_catFilter)).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Total card
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tr('Total Expenses'), style: AppType.caption),
                            const SizedBox(height: 4),
                            totalAsync.when(
                              data: (total) => Text(
                                Money.format(total),
                                style: AppType.balance.copyWith(
                                  fontSize: 28,
                                  fontFeatures: AppType.tabular,
                                ),
                              ),
                              loading: () => const SkeletonBox(width: 120, height: 28),
                              error: (e, _) => Text('—', style: AppType.balance),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.cFEF2F2,
                          borderRadius: BorderRadius.circular(AppRadii.control),
                        ),
                        child: Icon(Icons.account_balance_wallet_outlined,
                            color: AppColors.cEF4444, size: 22),
                      ),
                    ],
                  ),
                ),
              ),
              // Category filter chips
              if (cats.length > 1)
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    itemCount: cats.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final c = cats[i];
                      final label = c == 'All' ? tr('All') : '${_iconFor(c)} ${tr(c)}';
                      return _CatChip(
                        label: label,
                        active: _catFilter == c,
                        onTap: () => setState(() => _catFilter = c),
                      );
                    },
                  ),
                ),
              Expanded(
                child: filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: tr('No expenses'),
                        hint: tr('Track your business expenses here'),
                        actionLabel: tr('Add Expense'),
                        onAction: () => showAddExpenseSheet(context),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) {
                          final expense = filtered[i];
                          return FadeSlideIn(
                            delay: Duration(milliseconds: 40 * i),
                            child: _ExpenseCard(
                              expense: expense,
                              onDelete: () => _deleteExpense(expense),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
        loading: () => const ListSkeleton(),
        error: (e, _) => ErrorState(
          message: '$e',
          onRetry: () => ref.invalidate(expenseListProvider),
        ),
      ),
    );
  }

  Future<void> _deleteExpense(Expense expense) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Delete Expense')),
        content: Text(tr('Are you sure you want to delete this expense?')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Delete')),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref.read(expenseListProvider.notifier).delete(expense.id!);
    }
  }
}

class _CatChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _CatChip({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? AppColors.primary : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _ExpenseCard extends StatelessWidget {
  final Expense expense;
  final VoidCallback onDelete;

  const _ExpenseCard({required this.expense, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final cats = _splitCats(expense.category);
    final color = _colorFor(cats.isEmpty ? null : cats.first);
    return Dismissible(
      key: ValueKey(expense.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.danger,
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.card),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadii.control),
              ),
              child: Text(_iconFor(cats.isEmpty ? null : cats.first), style: const TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(expense.title,
                      style: AppType.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final c in cats)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _colorFor(c).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(tr(c),
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _colorFor(c))),
                        ),
                      Text(Dates.pretty(expense.expenseDate), style: AppType.caption),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '−${Money.format(expense.amount)}',
              style: AppType.bodyStrong.copyWith(
                color: AppColors.cEF4444,
                fontWeight: FontWeight.w800,
                fontFeatures: AppType.tabular,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
