import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/sheet_kit.dart';
import '../data/expense.dart';
import '../application/expense_providers.dart';

const _cats = ['Rent', 'Utilities', 'Inventory', 'Staff', 'Supplies', 'Other'];
Map<String, Color> get _catColor => {
  'Rent': AppColors.c15803D, 'Utilities': AppColors.c16A34A, 'Inventory': AppColors.c22C55E,
  'Staff': AppColors.c4ADE80, 'Supplies': AppColors.c86EFAC, 'Other': AppColors.c9CA3AF,
};
const _catIcon = {
  'Rent': '🏠', 'Utilities': '⚡', 'Inventory': '📦', 'Staff': '👤', 'Supplies': '🗂️', 'Other': '📌',
};

Future<void> showAddExpenseSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _AddExpenseSheet(),
  );
}

class _ExpDraft {
  final categories = <String>{};
  final description = TextEditingController();
  final amount = TextEditingController();
  double get value => double.tryParse(amount.text) ?? 0;
  bool get valid => value > 0;
  String get title {
    final desc = description.text.trim();
    if (desc.isNotEmpty) return desc;
    return categories.isEmpty ? 'Expense' : _cats.where(categories.contains).first;
  }
  String? get categoryValue => categories.isEmpty ? null : _cats.where(categories.contains).join(', ');
  void dispose() {
    description.dispose();
    amount.dispose();
  }
}

class _AddExpenseSheet extends ConsumerStatefulWidget {
  const _AddExpenseSheet();

  @override
  ConsumerState<_AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends ConsumerState<_AddExpenseSheet> {
  final _items = <_ExpDraft>[_ExpDraft()];
  bool _saving = false;

  @override
  void dispose() {
    for (final it in _items) {
      it.dispose();
    }
    super.dispose();
  }

  double get _total => _items.fold(0, (s, it) => s + it.value);
  bool get _valid => _items.every((it) => it.valid);

  Future<void> _save() async {
    if (!_valid || _saving) return;
    setState(() => _saving = true);
    final notifier = ref.read(expenseListProvider.notifier);
    final now = Dates.nowIso();
    for (final it in _items) {
      await notifier.add(Expense(
        title: it.title,
        category: it.categoryValue,
        amount: it.value,
        expenseDate: now,
        createdAt: now,
      ));
    }
    if (!mounted) return;
    Navigator.pop(context);
    AppSnackBar.success(context, '${tr('Added')} ${_items.length} ${_items.length == 1 ? tr('expense') : tr('expenses')}');
  }

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: tr('Add Expenses'),
      subtitle: '${_items.length} ${_items.length == 1 ? tr('expense') : tr('expenses')} · ${_total > 0 ? Money.format(_total) : '—'}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < _items.length; i++) _card(i),
          const SizedBox(height: 12),
          InkWell(
            onTap: () => setState(() => _items.add(_ExpDraft())),
            borderRadius: BorderRadius.circular(AppRadii.card),
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: AppColors.cFCA5A5, width: 1.5, style: BorderStyle.solid),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, size: 18, color: AppColors.cEF4444),
                  SizedBox(width: 6),
                  Text(tr('Add Another Expense'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.cEF4444)),
                ],
              ),
            ),
          ),
          if (_total > 0) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cFEF2F2,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: AppColors.cFECACA),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(tr('TOTAL EXPENSES'),
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: AppColors.cB91C1C)),
                  ),
                  Text('−${Money.format(_total)}',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.cDC2626)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          SheetSaveButton(
            label: '${tr('Save')} ${_items.length} ${_items.length == 1 ? tr('Expense') : tr('Expenses')}',
            enabled: _valid,
            loading: _saving,
            onTap: _save,
          ),
        ],
      ),
    );
  }

  Widget _card(int i) {
    final it = _items[i];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 24, height: 24, alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.cFEE2E2, shape: BoxShape.circle),
                child: Text('${i + 1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.cEF4444)),
              ),
              const SizedBox(width: 8),
              Text('${tr('EXPENSE')} ${i + 1}', style: AppType.micro.copyWith(color: AppColors.textMuted)),
              const Spacer(),
              if (_items.length > 1)
                InkWell(
                  onTap: () => setState(() => _items.removeAt(i).dispose()),
                  child: Container(
                    width: 24, height: 24, alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppColors.cFEE2E2, shape: BoxShape.circle),
                    child: Icon(Icons.close, size: 14, color: AppColors.cEF4444),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SheetLabel(tr('Amount')),
          SheetField(controller: it.amount, hint: '0.00', number: true, suffix: ' ${Money.symbol}', activeBorder: AppColors.cFCA5A5, onChanged: (_) => setState(() {})),
          const SizedBox(height: 12),
          SheetLabel(tr('Category (tap one or more)')),
          GridView.count(
            crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6, crossAxisSpacing: 6, childAspectRatio: 2.6,
            children: [
              for (final c in _cats)
                _catPill(c, it.categories.contains(c), () => setState(() {
                  it.categories.contains(c) ? it.categories.remove(c) : it.categories.add(c);
                })),
            ],
          ),
          const SizedBox(height: 12),
          SheetLabel(tr('Description (optional)')),
          SheetField(controller: it.description, hint: tr('What was this expense for?'), onChanged: (_) => setState(() {})),
        ],
      ),
    );
  }

  Widget _catPill(String c, bool active, VoidCallback onTap) {
    final color = _catColor[c]!;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? color : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: active ? null : Border.all(color: AppColors.border),
        ),
        child: FittedBox(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_catIcon[c]!, style: const TextStyle(fontSize: 13)),
                const SizedBox(width: 4),
                Text(tr(c), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? Colors.white : AppColors.textMuted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
