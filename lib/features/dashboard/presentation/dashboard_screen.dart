import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/metric_card.dart';
import '../../../core/widgets/skeletons.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/animations/fade_slide_in.dart';
import '../../../core/animations/page_transitions.dart';
import '../../credit/application/credit_providers.dart';
import '../../credit/presentation/credit_screen.dart';
import '../../products/presentation/product_list_screen.dart';
import '../../reports/presentation/reports_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../application/dashboard_providers.dart';
import '../data/dashboard_summary.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final openCredits = ref.watch(openCreditCountProvider);

    return Scaffold(
      appBar: AppBar(
        title: SvgPicture.asset(
          'assets/judiah_logo.svg',
          height: 32,
          semanticsLabel: 'Judiah',
        ),
        titleSpacing: 16,
        actions: [
          
          IconButton(
            icon: const Icon(Icons.bar_chart_outlined),
            color: AppColors.textBody,
            tooltip: 'Reports',
            onPressed: () => _openReports(context),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            color: AppColors.textBody,
            tooltip: 'Settings',
            onPressed: () => _openSettings(context),
          ),
          // NotificationBell(onTap: () => _openProducts(context)),
          // const SizedBox(width: 4),
        ],
      ),
      body: summaryAsync.when(
        data: (summary) {
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(dashboardSummaryProvider),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                FadeSlideIn(child: _HeroCard(summary: summary)),
                const SizedBox(height: 12),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 40),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: MetricCard(
                            label: 'Owed (credit)',
                            value: summary.outstanding,
                            money: true,
                            valueColor: AppColors.danger,
                            sublabel:
                                openCredits == 1
                                    ? '1 customer'
                                    : '$openCredits customers',
                            linkArrow: true,
                            onTap: () => _openCredit(context),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: MetricCard(
                            label: 'Low stock',
                            valueText:
                                summary.lowStockCount == 1
                                    ? '1 item'
                                    : '${summary.lowStockCount} items',
                            valueColor:
                                summary.lowStockCount > 0
                                    ? AppColors.warning
                                    : AppColors.textStrong,
                            sublabel: 'needs restock',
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

}

/// Gradient headline card — the signature element from the Figma Samples design.
class _HeroCard extends StatelessWidget {
  final DashboardSummary summary;
  const _HeroCard({required this.summary});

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
              Text(
                'Today',
                style: AppType.bodyStrong.copyWith(color: Colors.white),
              ),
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
            'Sales today',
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
                  label: 'Cash in',
                  value: Money.format(summary.cashToday),
                  color: AppColors.heroPos,
                ),
                const _HeroDivider(),
                _HeroStat(
                  label: 'Profit',
                  value: Money.format(summary.profitToday),
                  color: profitPositive
                      ? AppColors.heroPos
                      : AppColors.heroNeg,
                ),
                const _HeroDivider(),
                _HeroStat(
                  label: 'Owed',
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

class _WeeklyChart extends StatelessWidget {
  final List<DaySales> days;
  const _WeeklyChart({required this.days});

  @override
  Widget build(BuildContext context) {
    final maxVal = days.fold<double>(0, (m, d) => d.total > m ? d.total : m);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Last 7 days', style: AppType.h2),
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
