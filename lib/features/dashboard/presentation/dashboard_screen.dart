import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/metric_card.dart';
import '../../../core/widgets/notification_bell.dart';
import '../../../core/animations/fade_slide_in.dart';
import '../../../core/animations/page_transitions.dart';
import '../../credit/application/credit_providers.dart';
import '../../credit/presentation/credit_screen.dart';
import '../../products/presentation/product_list_screen.dart';
import '../../reports/presentation/reports_screen.dart';
import '../../backup/presentation/backup_settings_screen.dart';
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
            tooltip: 'Automated backup',
            onPressed: () => _openBackupSettings(context),
          ),
          NotificationBell(onTap: () => _openProducts(context)),
          const SizedBox(width: 4),
        ],
      ),
      body: summaryAsync.when(
        data: (summary) {
          final pctReceived =
              summary.salesToday > 0
                  ? ((summary.cashToday / summary.salesToday) * 100).round()
                  : 0;

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(dashboardSummaryProvider),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Today', style: AppType.h2),
                const SizedBox(height: 12),
                FadeSlideIn(
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: MetricCard(
                            label: 'Sales',
                            value: summary.salesToday,
                            money: true,
                            sublabel: 'on track',
                            sublabelIcon: Icons.trending_up,
                            sublabelColor: AppColors.success,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: MetricCard(
                            label: 'Cash received',
                            value: summary.cashToday,
                            money: true,
                            sublabel: '$pctReceived% of sales',
                          ),
                        ),
                      ],
                    ),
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
                const SizedBox(height: 12),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 80),
                  child: _ProfitPill(profit: summary.profitToday),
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
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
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

  void _openBackupSettings(BuildContext context) => Navigator.push(
    context,
    FadeThroughPageRoute(builder: (_) => const BackupSettingsScreen()),
  );
}

class _ProfitPill extends StatelessWidget {
  final double profit;
  const _ProfitPill({required this.profit});

  @override
  Widget build(BuildContext context) {
    final positive = profit >= 0;
    final color = positive ? AppColors.success : AppColors.danger;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Profit · today', style: AppType.bodyStrong),
          Row(
            children: [
              Text(
                Money.format(profit),
                style: AppType.title.copyWith(
                  color: color,
                  fontFeatures: AppType.tabular,
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                positive ? Icons.trending_up : Icons.trending_down,
                size: 18,
                color: color,
              ),
            ],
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
