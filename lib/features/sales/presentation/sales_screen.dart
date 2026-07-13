import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/period_filter.dart';
import '../../../core/widgets/skeletons.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/animations/fade_slide_in.dart';
import '../data/sale.dart';
import '../application/sale_providers.dart';
import 'sale_detail_sheet.dart';

String _initials(String s) {
  final parts = s.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  return parts.take(2).map((p) => p[0].toUpperCase()).join();
}

/// Read-only list of recorded sales, styled like the ShopTrack Sales tab.
/// Surfaces the existing `salesListProvider` (recent sales) — no new data.
class SalesScreen extends ConsumerStatefulWidget {
  const SalesScreen({super.key});

  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
  PeriodFilter _period = PeriodFilter.all;

  @override
  Widget build(BuildContext context) {
    final salesAsync = ref.watch(salesListProvider);
    final todayStart = Dates.startOfDayIso(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: Text('Sales', style: AppType.h1),
        actions: [
          PeriodFilterButton(
            value: _period,
            onChanged: (p) => setState(() => _period = p),
          ),
        ],
      ),
      body: salesAsync.when(
        data: (allSales) {
          final sales = allSales.where((s) => _period.matches(s.saleDate)).toList();
          final today = sales.where((s) => s.saleDate.compareTo(todayStart) >= 0);
          final todayTotal = today.fold<double>(0, (a, s) => a + s.totalAmount);
          final todayCount = today.length;
          final sorted = [...sales]..sort((a, b) => b.saleDate.compareTo(a.saleDate));

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(salesListProvider),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: "Today's Revenue",
                        value: Money.format(todayTotal),
                        icon: Icons.shopping_bag_outlined,
                        bg: AppColors.cFEF9C3,
                        border: AppColors.cFDE68A,
                        labelColor: AppColors.c92400E,
                        valueColor: AppColors.c78350F,
                        iconColor: AppColors.cB45309,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        label: "Today's Orders",
                        value: '$todayCount',
                        icon: Icons.receipt_long_outlined,
                        bg: AppColors.surface,
                        border: AppColors.border,
                        labelColor: AppColors.textMuted,
                        valueColor: AppColors.textStrong,
                        iconColor: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text('ALL TRANSACTIONS',
                    style: AppType.micro.copyWith(color: AppColors.textMuted)),
                const SizedBox(height: 8),
                if (sorted.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 60),
                    child: EmptyState(
                      icon: Icons.shopping_cart_outlined,
                      title: 'No sales yet',
                      hint: 'Recorded sales will appear here',
                    ),
                  )
                else
                  for (int i = 0; i < sorted.length; i++)
                    FadeSlideIn(
                      delay: Duration(milliseconds: 30 * i),
                      child: _SaleRow(sale: sorted[i]),
                    ),
              ],
            ),
          );
        },
        loading: () => const ListSkeleton(),
        error: (e, _) => ErrorState(
          message: '$e',
          onRetry: () => ref.invalidate(salesListProvider),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color bg, border, labelColor, valueColor, iconColor;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.bg,
    required this.border,
    required this.labelColor,
    required this.valueColor,
    required this.iconColor,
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
          Row(
            children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: labelColor)),
              ),
              Icon(icon, size: 16, color: iconColor),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: valueColor,
              fontFeatures: AppType.tabular,
            ),
          ),
        ],
      ),
    );
  }
}

class _SaleRow extends ConsumerWidget {
  final Sale sale;
  const _SaleRow({required this.sale});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(saleItemsProvider(sale.id!)).value ?? const [];
    // Show what was sold (first product, "…" when there's more) instead of the
    // customer. Falls back to the customer/Walk-in while items are still loading.
    final title = items.isEmpty
        ? (sale.customerName ?? 'Walk-in')
        : items.length == 1
            ? items.first.productName
            : '${items.first.productName} …';
    final (chipBg, chipFg, chipText) = sale.isPaid
        ? (AppColors.cDCFCE7, AppColors.c15803D, 'Paid')
        : sale.isPartial
            ? (AppColors.cFEF9C3, AppColors.c92400E, 'Partial')
            : (AppColors.cFEE2E2, AppColors.cB91C1C, 'Credit');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: InkWell(
          onTap: () => showSaleDetailSheet(context, sale),
          borderRadius: BorderRadius.circular(AppRadii.card),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: AppColors.cDCFCE7, shape: BoxShape.circle),
                  child: Text(_initials(title),
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.c15803D)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: AppType.bodyStrong.copyWith(fontWeight: FontWeight.w700),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: chipBg, borderRadius: BorderRadius.circular(999)),
                            child: Text(chipText,
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: chipFg)),
                          ),
                          const SizedBox(width: 8),
                          Text(Dates.pretty(sale.saleDate), style: AppType.caption),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  Money.format(sale.totalAmount),
                  style: AppType.bodyStrong.copyWith(
                    color: AppColors.c15803D,
                    fontWeight: FontWeight.w800,
                    fontFeatures: AppType.tabular,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
