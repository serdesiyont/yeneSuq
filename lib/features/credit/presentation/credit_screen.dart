import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/units.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/period_filter.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/skeletons.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/animations/fade_slide_in.dart';
import '../data/credit.dart';
import '../data/credit_item.dart';
import '../application/credit_providers.dart';
import 'manual_credit_form.dart';
import 'manage_credit_sheet.dart';

Color get _owedGreen => AppColors.c15803D;
Color get _oweOrange => AppColors.c9A3412;

String _initials(String s) {
  final parts = s.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  final buf = parts.take(2).map((p) => p[0].toUpperCase()).join();
  return buf;
}

class CreditScreen extends ConsumerStatefulWidget {
  const CreditScreen({super.key});

  @override
  ConsumerState<CreditScreen> createState() => _CreditScreenState();
}

class _CreditScreenState extends ConsumerState<CreditScreen> {
  // 'given' = owed to you, 'taken' = you owe
  String _subTab = 'given';
  PeriodFilter _period = PeriodFilter.all;

  @override
  Widget build(BuildContext context) {
    final creditsAsync = ref.watch(creditListProvider);
    final outstanding = ref.watch(totalOutstandingProvider).value ?? 0;
    final payable = ref.watch(totalPayableProvider).value ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Credit'), style: AppType.h1),
        actions: [
          PeriodFilterButton(
            value: _period,
            onChanged: (p) => setState(() => _period = p),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    label: tr('Given'),
                    value: outstanding,
                    sub: tr('outstanding'),
                    bg: AppColors.cF0FDF4,
                    border: AppColors.cBBF7D0,
                    labelColor: _owedGreen,
                    valueColor: AppColors.c166534,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryCard(
                    label: tr('Taken'),
                    value: payable,
      
                    sub: tr('outstanding'),
                    bg: AppColors.cFFF7ED,
                    border: AppColors.cFED7AA,
                    labelColor: AppColors.cC2410C,
                    valueColor: _oweOrange,
                  ),
                ),
              ],
            ),
          ),
          // Sub-tab toggle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surface2,
                borderRadius: BorderRadius.circular(AppRadii.control),
              ),
              child: Row(
                children: [
                  _subToggle(tr('Owed to you'), 'given'),
                  _subToggle(tr('You owe'), 'taken'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: creditsAsync.when(
                data: (credits) {
                  final list = credits
                      .where((c) => c.direction == _subTab && _period.matches(c.createdAt))
                      .toList();
                  if (list.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 60),
                        EmptyState(
                          icon: Icons.account_balance_wallet_outlined,
                          title: tr('No credit records'),
                          hint: _subTab == 'given'
                              ? tr('No one owes you right now')
                              : tr('You don\'t owe anyone right now'),
                          actionLabel: tr('Add Credit'),
                          onAction: () => _addManualCredit(context),
                        ),
                      ],
                    );
                  }

                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: list.length,
                    itemBuilder: (context, i) {
                      final credit = list[i];
                      return FadeSlideIn(
                        delay: Duration(milliseconds: 40 * i),
                        child: _CreditCard(
                          credit: credit,
                          onManage: () => showManageCreditSheet(context, credit),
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

  Widget _subToggle(String label, String value) {
    final active = _subTab == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _subTab = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: active
                ? [const BoxShadow(color: Color(0x14000000), blurRadius: 4, offset: Offset(0, 1))]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: active ? AppColors.primary : AppColors.textMuted,
            ),
          ),
        ),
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

}

class _CreditCard extends ConsumerWidget {
  final Credit credit;
  final VoidCallback onManage;

  const _CreditCard({required this.credit, required this.onManage});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGiven = credit.isGiven;
    final accent = isGiven ? _owedGreen : _oweOrange;
    final avatarBg = isGiven ? AppColors.cD1FAE5 : AppColors.cFEF3C7;
    final avatarFg = isGiven ? _owedGreen : AppColors.cB45309;
    final items = ref.watch(creditItemsProvider(credit.id!)).value ?? const [];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: avatarBg, shape: BoxShape.circle),
                child: Text(_initials(credit.customerName),
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: avatarFg)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(credit.customerName, style: AppType.title),
                    if (credit.note != null && credit.note!.isNotEmpty)
                      Text(credit.note!, style: AppType.caption)
                    else if (credit.customerPhone != null)
                      Text(credit.customerPhone!, style: AppType.caption),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                Money.format(credit.balance),
                style: AppType.h2.copyWith(color: accent, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              credit.isOpen ? StatusChip.open() : StatusChip.settled(),
              Text('${tr('of')} ${Money.format(credit.originalAmount)}', style: AppType.caption),
            ],
          ),
          const SizedBox(height: 10),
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
          Text('${tr('Paid')} ${Money.format(credit.amountPaid)}', style: AppType.caption),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...items.map((it) => _ItemRow(item: it)),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: TonalButton(
              label: tr('Manage credit'),
              onPressed: onManage,
            ),
          ),
        ],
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

class _SummaryCard extends StatelessWidget {
  final String label;
  final double value;
  final String sub;
  final Color bg;
  final Color border;
  final Color labelColor;
  final Color valueColor;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.sub,
    required this.bg,
    required this.border,
    required this.labelColor,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: labelColor)),
          const SizedBox(height: 6),
          Text(
            Money.format(value),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: valueColor,
              fontFeatures: AppType.tabular,
            ),
          ),
          const SizedBox(height: 2),
          Text(sub, style: TextStyle(fontSize: 12, color: labelColor.withValues(alpha: 0.8))),
        ],
      ),
    );
  }
}
