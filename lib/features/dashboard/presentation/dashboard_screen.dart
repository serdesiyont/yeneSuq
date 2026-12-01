import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/metric_card.dart';
import '../../../core/widgets/skeletons.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/animations/fade_slide_in.dart';
import '../../../core/animations/page_transitions.dart';
import '../../credit/application/credit_providers.dart';
import '../../credit/presentation/credit_screen.dart';
import '../../products/application/product_providers.dart';
import '../../products/data/product.dart';
import '../../products/presentation/product_list_screen.dart';
import '../../reports/presentation/reports_screen.dart';
import '../../sales/application/sale_providers.dart';
import '../../sales/data/sale.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../onboarding/application/onboarding_providers.dart';
import '../application/dashboard_providers.dart';
import '../data/dashboard_summary.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final openCredits = ref.watch(openCreditCountProvider);
    final storeName = ref.watch(storeNameProvider).value ?? tr('My Shop');
    final recentSales = ref.watch(salesListProvider).value ?? const <Sale>[];
    final lowStock = ref.watch(lowStockProductsProvider);
    final amharic = ref.watch(localeAmharicProvider);

    return Scaffold(
      appBar: AppBar(
        title: SvgPicture.asset(
          'assets/judiah_logo.svg',
          height: 32,
          semanticsLabel: 'yeneSuq',
        ),
        titleSpacing: 16,
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart_outlined),
            color: AppColors.textBody,
            tooltip: tr('Reports'),
            onPressed: () => _openReports(context),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            color: AppColors.textBody,
            tooltip: tr('Settings'),
            onPressed: () => _openSettings(context),
          ),
          // ponytail: emoji flags; degrades to letters if platform font lacks
          // regional-indicator glyphs. Draw an SVG flag if that matters.
          IconButton(
            icon: Text(amharic ? '🇬🇧' : '🇪🇹',
                style: const TextStyle(fontSize: 20)),
            tooltip: amharic ? tr('Switch to English') : tr('Switch to Amharic'),
            onPressed: () => ref
                .read(localeAmharicProvider.notifier)
                .setAmharic(!amharic),
          ),
        ],
      ),
      body: summaryAsync.when(
        data: (summary) {
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(dashboardSummaryProvider),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                FadeSlideIn(
                  child: _HeroCard(
                    summary: summary,
                    storeName: storeName,
                    onEditName: () => _editStoreName(context, ref, storeName),
                  ),
                ),
                const SizedBox(height: 12),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 40),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: MetricCard(
                            label: tr('Owed (credit)'),
                            value: summary.outstanding,
                            money: true,
                            valueColor: AppColors.danger,
                            sublabel:
                                openCredits == 1
                                    ? tr('1 customer')
                                    : '$openCredits ${tr('customers')}',
                            linkArrow: true,
                            onTap: () => _openCredit(context),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: MetricCard(
                            label: tr('Low stock'),
                            valueText:
                                summary.lowStockCount == 1
                                    ? tr('1 item')
                                    : '${summary.lowStockCount} ${tr('items')}',
                            valueColor:
                                summary.lowStockCount > 0
                                    ? AppColors.warning
                                    : AppColors.textStrong,
                            sublabel: tr('needs restock'),
                            linkArrow: true,
                            onTap: () => _openProducts(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 120),
                  child: _WeeklyChart(days: summary.last7Days),
                ),
                if (recentSales.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 160),
                    child: _RecentSales(sales: recentSales.take(3).toList()),
                  ),
                ],
                if (lowStock.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 200),
                    child: _LowStockAlert(products: lowStock),
                  ),
                ],
                const SizedBox(height: 24),
              ],
            ),
          );
        },
        loading: () => const DashboardSkeleton(),
        error: (e, _) => ErrorState(
          message: '$e',
          onRetry: () => ref.invalidate(dashboardSummaryProvider),
        ),
      ),
    );
  }

  void _openCredit(BuildContext context) => Navigator.push(
    context,
    FadeThroughPageRoute(builder: (_) => const CreditScreen()),
  );

  void _openProducts(BuildContext context) => Navigator.push(
    context,
    FadeThroughPageRoute(builder: (_) => const ProductListScreen()),
  );

  void _openReports(BuildContext context) => Navigator.push(
    context,
    FadeThroughPageRoute(builder: (_) => const ReportsScreen()),
  );

  void _openSettings(BuildContext context) => Navigator.push(
    context,
    FadeThroughPageRoute(builder: (_) => const SettingsScreen()),
  );

  Future<void> _editStoreName(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final controller = TextEditingController(text: current);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Store name')),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(hintText: tr('My Shop')),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: Text(tr('Save')),
          ),
        ],
      ),
    );
    final trimmed = name?.trim();
    if (trimmed == null || trimmed.isEmpty || trimmed == current) return;
    await ref.read(shopSettingsRepositoryProvider).setStoreName(trimmed);
    ref.invalidate(storeNameProvider);
  }

}

/// Gradient headline card — the signature element from the Figma Samples design.
class _HeroCard extends StatelessWidget {
  final DashboardSummary summary;
  final String storeName;
  final VoidCallback onEditName;
  const _HeroCard({
    required this.summary,
    required this.storeName,
    required this.onEditName,
  });

  @override
  Widget build(BuildContext context) {
    final profitPositive = summary.profitToday >= 0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.hero),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0, 0.45, 1],
          colors: [AppColors.heroStart, AppColors.heroMid, AppColors.heroEnd],
        ),
        boxShadow: AppShadows.raised,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: InkWell(
                  onTap: onEditName,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.storefront, size: 16, color: Colors.white),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          storeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.bodyStrong.copyWith(color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.edit_outlined,
                        size: 14,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Text(
                  Dates.pretty(Dates.nowIso()),
                  style: AppType.caption.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            tr('Sales today'),
            style: AppType.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            Money.format(summary.salesToday),
            style: AppType.balance.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.only(top: 16),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Colors.white24)),
            ),
            child: Row(
              children: [
                _HeroStat(
                  label: tr('Cash in'),
                  value: Money.format(summary.cashToday),
                  color: AppColors.heroPos,
                ),
                const _HeroDivider(),
                _HeroStat(
                  label: tr('Profit'),
                  value: Money.format(summary.profitToday),
                  color: profitPositive
                      ? AppColors.heroPos
                      : AppColors.heroNeg,
                ),
                const _HeroDivider(),
                _HeroStat(
                  label: tr('Owed'),
                  value: Money.format(summary.outstanding),
                  color: AppColors.heroAccent,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _HeroStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: AppType.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppType.bodyStrong.copyWith(
              color: color,
              fontFeatures: AppType.tabular,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _HeroDivider extends StatelessWidget {
  const _HeroDivider();
  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 34, color: Colors.white24);
}

String _initials(String s) {
  final parts = s.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  return parts.take(2).map((p) => p[0].toUpperCase()).join();
}

class _RecentSales extends StatelessWidget {
  final List<Sale> sales;
  const _RecentSales({required this.sales});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('Recent Sales'), style: AppType.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          for (final s in sales) Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: AppColors.cDCFCE7, shape: BoxShape.circle),
                  child: Text(_initials(s.customerName ?? tr('Walk-in')),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.c15803D)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.customerName ?? tr('Walk-in'),
                          style: AppType.bodyStrong, maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(Dates.pretty(s.saleDate), style: AppType.caption),
                    ],
                  ),
                ),
                Text(
                  Money.format(s.totalAmount),
                  style: AppType.bodyStrong.copyWith(
                    color: AppColors.c15803D,
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppType.tabular,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LowStockAlert extends StatelessWidget {
  final List<Product> products;
  const _LowStockAlert({required this.products});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cFEF9C3,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: AppColors.cFDE68A),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, size: 20, color: AppColors.cB45309),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Low Stock Alert'),
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.c92400E)),
                const SizedBox(height: 2),
                Text(
                  products.map((p) => p.name).join(' · '),
                  style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.cA16207),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyChart extends StatelessWidget {
  final List<DaySales> days;
  const _WeeklyChart({required this.days});

  @override
  Widget build(BuildContext context) {
    final maxVal = days.fold<double>(0, (m, d) => d.total > m ? d.total : m);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('Last 7 days'), style: AppType.h2),
        const SizedBox(height: 16),
        SizedBox(
          height: 120,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxVal <= 0 ? 1 : maxVal * 1.2,
              barTouchData: BarTouchData(enabled: false),
              barGroups:
                  days.asMap().entries.map((e) {
                    final ratio = maxVal <= 0 ? 0.0 : e.value.total / maxVal;
                    return BarChartGroupData(
                      x: e.key,
                      barRods: [
                        BarChartRodData(
                          toY: e.value.total,
                          color: Color.lerp(
                            AppColors.primaryContainer,
                            AppColors.primary,
                            ratio,
                          ),
                          width: 22,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: maxVal <= 0 ? 1 : maxVal * 1.2,
                            color: AppColors.surface2,
                          ),
                        ),
                      ],
                    );
                  }).toList(),
              titlesData: const FlTitlesData(show: false),
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
            ),
          ),
        ),
      ],
    );
  }
}
