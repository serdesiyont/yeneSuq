import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/units.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/skeletons.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/animations/fade_slide_in.dart';
import '../../../core/animations/animated_count.dart';
import '../data/credit.dart';
import '../data/credit_item.dart';
import '../application/credit_providers.dart';
import 'manual_credit_form.dart';
import 'repayment_sheet.dart';

class CreditScreen extends ConsumerStatefulWidget {
  const CreditScreen({super.key});

  @override
  ConsumerState<CreditScreen> createState() => _CreditScreenState();
}

class _CreditScreenState extends ConsumerState<CreditScreen> {
  @override
  Widget build(BuildContext context) {
    final creditsAsync = ref.watch(creditListProvider);
    final outstanding = ref.watch(totalOutstandingProvider).value ?? 0;
    final payable = ref.watch(totalPayableProvider).value ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text('Credit', style: AppType.h1),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            color: AppColors.primary,
            tooltip: 'Add credit',
            onPressed: () => _addManualCredit(context),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: _BalanceBox(
                    label: 'Owed to you',
                    value: outstanding,
                    color: AppColors.danger,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _BalanceBox(
                    label: 'You owe',
                    value: payable,
                    color: AppColors.warning,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: creditsAsync.when(
                data: (credits) {
                  if (credits.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 80),
                        EmptyState(
                          icon: Icons.account_balance_wallet_outlined,
                          title: 'No credit records',
                          hint: 'All customers have paid in full',
                          actionLabel: 'Add Credit',
                          onAction: () => _addManualCredit(context),
                        ),
                      ],
                    );
                  }

                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: credits.length,
                    itemBuilder: (context, i) {
                      final credit = credits[i];
                      return FadeSlideIn(
                        delay: Duration(milliseconds: 40 * i),
                        child: _CreditTile(
                          credit: credit,
                          onRecordPayment: () =>
                              _recordPayment(context, credit),
                        ),
                      );
                    },
                  );
                },
                loading: () => const ListSkeleton(),
                error: (e, _) => ErrorState(
                  message: '$e',
                  onRetry: _refresh,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _refresh() async {
    ref.invalidate(creditListProvider);
    ref.invalidate(totalOutstandingProvider);
    ref.invalidate(totalPayableProvider);
    await ref.read(creditListProvider.future);
  }

  void _addManualCredit(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ManualCreditForm()),
    );
  }

  void _recordPayment(BuildContext context, Credit credit) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => RepaymentSheet(
        credit: credit,
        onSubmit: (amount) async {
          try {
            await ref
                .read(creditListProvider.notifier)
                .recordRepayment(credit.id!, amount);
            if (mounted) {
              Navigator.pop(context);
              AppSnackBar.success(context, 'Payment recorded');
            }
          } catch (e) {
            if (mounted) AppSnackBar.error(context, 'Could not record payment');
          }
        },
      ),
    );
  }
}

class _CreditTile extends ConsumerWidget {
  final Credit credit;
  final VoidCallback onRecordPayment;

  const _CreditTile({
    required this.credit,
    required this.onRecordPayment,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGiven = credit.isGiven;
    final accent = isGiven ? AppColors.danger : AppColors.warning;
    final balanceLabel = isGiven
        ? 'Owes you ${Money.format(credit.balance)}'
        : 'You owe ${Money.format(credit.balance)}';
    final items = ref.watch(creditItemsProvider(credit.id!)).value ?? const [];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isGiven ? Icons.call_made : Icons.call_received,
                            size: 14,
                            color: accent,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isGiven ? 'Given' : 'Taken',
                            style: AppType.micro.copyWith(color: accent),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(credit.customerName, style: AppType.title),
                      if (credit.customerPhone != null)
                        Text(credit.customerPhone!, style: AppType.caption),
                    ],
                  ),
                ),
                credit.isOpen ? StatusChip.open() : StatusChip.settled(),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  balanceLabel,
                  style: AppType.bodyStrong.copyWith(color: accent),
                ),
                Text(
                  'of ${Money.format(credit.originalAmount)}',
                  style: AppType.caption,
                ),
              ],
            ),
            const SizedBox(height: 8),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: credit.progress),
              duration: const Duration(milliseconds: 500),
              builder: (context, value, child) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: value,
                    backgroundColor: AppColors.surface2,
                    color: AppColors.success,
                    minHeight: 8,
                  ),
                );
              },
            ),
            const SizedBox(height: 4),
            Text(
              'Paid ${Money.format(credit.amountPaid)}',
              style: AppType.caption,
            ),
            if (items.isNotEmpty) ...[
              const SizedBox(height: 10),
              ...items.map((it) => _ItemRow(item: it)),
            ],
            if (credit.isOpen) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: TonalButton(
                  label: 'Record Payment',
                  onPressed: onRecordPayment,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  final CreditItem item;
  const _ItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              '${item.productName} · ${Money.qty(item.quantity)} ${Units.short(item.unit)}',
              style: AppType.caption,
            ),
          ),
          Text(Money.format(item.lineTotal), style: AppType.caption),
        ],
      ),
    );
  }
}

class _BalanceBox extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _BalanceBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppType.caption),
          const SizedBox(height: 4),
          AnimatedCount(
            value: value,
            money: true,
            style: AppType.h2.copyWith(
              color: color,
              fontFeatures: AppType.tabular,
            ),
          ),
        ],
      ),
    );
  }
}
