import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/sheet_kit.dart';
import '../data/credit.dart';
import '../application/credit_providers.dart';

/// Actions available on a person's credit: record a payment against this
/// balance, or add more credit either way (both under the same person).
enum _CreditAction { payment, addGiven, addTaken }

/// Manage a person's credit — the ShopTrack-style sheet replacing the old
/// payment-only flow. Lets a single person accumulate credit both ways
/// (they owe you / you owe them) and record payments. Opens full screen
/// and can be dragged down to dismiss.
Future<void> showManageCreditSheet(BuildContext context, Credit credit) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 1.0,
      minChildSize: 0.4,
      maxChildSize: 1.0,
      builder: (_, scrollController) =>
          _ManageCreditSheet(credit: credit, scrollController: scrollController),
    ),
  );
}

class _ManageCreditSheet extends ConsumerStatefulWidget {
  final Credit credit;
  final ScrollController scrollController;
  const _ManageCreditSheet({required this.credit, required this.scrollController});

  @override
  ConsumerState<_ManageCreditSheet> createState() => _ManageCreditSheetState();
}

class _ManageCreditSheetState extends ConsumerState<_ManageCreditSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late _CreditAction _action;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Default to recording a payment when there's a balance to pay down.
    _action = widget.credit.balance > 0 ? _CreditAction.payment : _CreditAction.addGiven;
    _syncPrefill();
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _syncPrefill() {
    _amount.text = _action == _CreditAction.payment && widget.credit.balance > 0
        ? Money.qty(widget.credit.balance)
        : '';
  }

  void _select(_CreditAction a) => setState(() {
        _action = a;
        _syncPrefill();
      });

  double get _value => double.tryParse(_amount.text) ?? 0;
  bool get _valid => _value > 0;

  Future<void> _save() async {
    if (!_valid || _saving) return;
    setState(() => _saving = true);
    final c = widget.credit;
    final notifier = ref.read(creditListProvider.notifier);
    final note = _note.text.trim().isEmpty ? null : _note.text.trim();
    try {
      switch (_action) {
        case _CreditAction.payment:
          await notifier.recordRepayment(c.id!, _value, note: note);
        case _CreditAction.addGiven:
          await notifier.addForPerson(
              customerName: c.customerName, phone: c.customerPhone, amount: _value, direction: 'given', note: note);
        case _CreditAction.addTaken:
          await notifier.addForPerson(
              customerName: c.customerName, phone: c.customerPhone, amount: _value, direction: 'taken', note: note);
      }
      if (!mounted) return;
      Navigator.pop(context);
      AppSnackBar.success(context, _action == _CreditAction.payment ? tr('Payment recorded') : tr('Credit added'));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppSnackBar.error(context, tr('Could not save'));
    }
  }

  /// Net position for this person across both directions:
  /// positive = they owe you, negative = you owe them.
  double get _netBalance {
    final credits = ref.watch(creditListProvider).value ?? const [];
    var net = 0.0;
    for (final c in credits) {
      if (c.customerName != widget.credit.customerName || !c.isOpen) continue;
      net += c.isGiven ? c.balance : -c.balance;
    }
    return Money.round2(net);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.credit;
    final net = _netBalance;
    final balanceLine = net > 0
        ? '${c.customerName} ${tr('owes you')} ${Money.format(net)}'
        : net < 0
            ? '${tr('You owe')} ${c.customerName} ${Money.format(-net)}'
            : tr('Settled up');
    final saveLabel = switch (_action) {
      _CreditAction.payment => tr('Record Payment'),
      _CreditAction.addGiven => tr('Add — they owe you'),
      _CreditAction.addTaken => tr('Add — you owe them'),
    };

    return SheetScaffold(
      title: c.customerName,
      subtitle: balanceLine,
      scrollController: widget.scrollController,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _actionCell(_CreditAction.payment, tr('Payment'), Icons.payments_outlined, enabled: c.balance > 0),
              const SizedBox(width: 8),
              _actionCell(_CreditAction.addGiven, tr('Lent'), Icons.call_made),
              const SizedBox(width: 8),
              _actionCell(_CreditAction.addTaken, tr('Borrowed'), Icons.call_received),
            ],
          ),
          const SizedBox(height: 16),
          SheetField(controller: _amount, hint: '0.00', number: true, suffix: ' ${Money.symbol}', onChanged: (_) => setState(() {})),
          const SizedBox(height: 12),
          SheetLabel(tr('Note (optional)')),
          SheetField(controller: _note, hint: tr('e.g. what it was for…')),
          const SizedBox(height: 16),
          SheetSaveButton(label: saveLabel, enabled: _valid, loading: _saving, onTap: _save),
          const SizedBox(height: 20),
          _history(),
        ],
      ),
    );
  }

  Widget _actionCell(_CreditAction action, String label, IconData icon, {bool enabled = true}) {
    final active = _action == action;
    return Expanded(
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: InkWell(
          onTap: enabled ? () => _select(action) : null,
          borderRadius: BorderRadius.circular(AppRadii.control),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: active ? AppColors.primaryContainer : AppColors.surface2,
              borderRadius: BorderRadius.circular(AppRadii.control),
              border: Border.all(color: active ? AppColors.primary : AppColors.border, width: active ? 1.5 : 1),
            ),
            child: Column(
              children: [
                Icon(icon, size: 22, color: active ? AppColors.primary : AppColors.textMuted),
                const SizedBox(height: 6),
                Text(label, style: AppType.micro.copyWith(color: active ? AppColors.primary : AppColors.textBody)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _history() {
    final events = ref.watch(creditHistoryProvider(widget.credit.customerName)).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetLabel(tr('History')),
        if (events.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(tr('No activity yet'), style: AppType.caption),
          )
        else
          for (final e in events)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    switch (e.kind) {
                      'lent' => Icons.call_made,
                      'borrowed' => Icons.call_received,
                      _ => Icons.check_circle,
                    },
                    size: 16,
                    color: switch (e.kind) {
                      'lent' => AppColors.c15803D,
                      'borrowed' => AppColors.cB45309,
                      _ => AppColors.success,
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          switch (e.kind) {
                            'lent' => tr('Lent'),
                            'borrowed' => tr('Borrowed'),
                            _ => tr('Payment'),
                          },
                          style: AppType.body,
                        ),
                        if (e.note != null && e.note!.isNotEmpty)
                          Text(e.note!, style: AppType.caption),
                      ],
                    ),
                  ),
                  Text(Dates.pretty(e.date), style: AppType.caption),
                  const SizedBox(width: 12),
                  Text(Money.format(e.amount), style: AppType.bodyStrong),
                ],
              ),
            ),
      ],
    );
  }
}
