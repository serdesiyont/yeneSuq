import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/metric_card.dart';
import '../../../core/animations/fade_slide_in.dart';
import '../../../core/animations/page_transitions.dart';
import '../../expenses/presentation/expense_screen.dart';
import '../application/report_providers.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bestSellersAsync = ref.watch(bestSellersProvider);
    final slowMoversAsync = ref.watch(slowMoversProvider);
    final salesSummaryAsync = ref.watch(salesSummaryProvider);
    final expensesByCategoryAsync = ref.watch(expensesByCategoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Reports', style: AppType.h1),
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long_outlined),
            color: AppColors.textBody,
            tooltip: 'Expenses',
            onPressed: () => Navigator.push(
              context,
              FadeThroughPageRoute(builder: (_) => const ExpenseScreen()),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              final now = DateTime.now();
              DateTime start;
              switch (value) {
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
              ref.read(reportPeriodProvider.notifier).setPeriod(
                start.toIso8601String(),
                now.toIso8601String(),
              );
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'week', child: Text('This Week')),
              const PopupMenuItem(value: 'month', child: Text('This Month')),
              const PopupMenuItem(value: 'year', child: Text('This Year')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FadeSlideIn(
            child: salesSummaryAsync.when(
              data: (summary) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sales Summary', style: AppType.h2),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: MetricCard(
                          label: 'Total Sales',
                          value: summary.saleCount,
                          icon: Icons.receipt,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: MetricCard(
                          label: 'Revenue',
                          value: summary.revenue,
                          money: true,
                          icon: Icons.attach_money,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  MetricCard(
                    label: 'Average Sale',
                    value: summary.avgSale,
                    money: true,
                    icon: Icons.analytics,
                  ),
                ],
              ),
              loading: () => const CircularProgressIndicator(),
              error: (e, _) => Text('Error: $e'),
            ),
          ),
          const SizedBox(height: 24),
          FadeSlideIn(
            delay: const Duration(milliseconds: 40),
            child: bestSellersAsync.when(
              data: (bestSellers) {
                if (bestSellers.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Best Sellers', style: AppType.h2),
                    const SizedBox(height: 12),
                    ...bestSellers.asMap().entries.map((e) {
                      final i = e.key;
                      final p = e.value;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.primaryContainer,
                            child: Text(
                              '${i + 1}',
                              style: AppType.bodyStrong.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          title: Text(p.productName, style: AppType.title),
                          subtitle: Text(
                            '${Money.qty(p.unitsSold)} sold',
                            style: AppType.caption,
                          ),
                          trailing: Text(
                            Money.format(p.revenue),
                            style: AppType.bodyStrong.copyWith(
                              fontFeatures: AppType.tabular,
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
              loading: () => const CircularProgressIndicator(),
              error: (e, _) => Text('Error: $e'),
            ),
          ),
          const SizedBox(height: 24),
          FadeSlideIn(
            delay: const Duration(milliseconds: 80),
            child: slowMoversAsync.when(
              data: (slowMovers) {
                if (slowMovers.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Slow / Not Selling', style: AppType.h2),
                    const SizedBox(height: 12),
                    ...slowMovers.take(5).map((p) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Icon(
                            Icons.warning_amber,
                            color: p.unitsSold == 0
                                ? AppColors.danger
                                : AppColors.warning,
                          ),
                          title: Text(p.productName, style: AppType.title),
                          trailing: Text(
                            '${Money.qty(p.unitsSold)} sold',
                            style: AppType.caption,
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
              loading: () => const CircularProgressIndicator(),
              error: (e, _) => Text('Error: $e'),
            ),
          ),
          const SizedBox(height: 24),
          FadeSlideIn(
            delay: const Duration(milliseconds: 120),
            child: expensesByCategoryAsync.when(
              data: (categories) {
                if (categories.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Expenses by Category', style: AppType.h2),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(16),
                      height: 200,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: PieChart(
                        PieChartData(
                          sections: categories.asMap().entries.map((e) {
                            final colors = [
                              AppColors.primary,
                              AppColors.accent,
                              AppColors.info,
                              AppColors.warning,
                              AppColors.danger,
                            ];
                            return PieChartSectionData(
                              value: e.value.total,
                              color: colors[e.key % colors.length],
                              title: e.value.category,
                              titleStyle: AppType.micro.copyWith(
                                color: Colors.white,
                              ),
                            );
                          }).toList(),
                          sectionsSpace: 2,
                          centerSpaceRadius: 40,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...categories.map((c) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(c.category, style: AppType.body),
                            Text(
                              Money.format(c.total),
                              style: AppType.bodyStrong.copyWith(
                                fontFeatures: AppType.tabular,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                );
              },
              loading: () => const CircularProgressIndicator(),
              error: (e, _) => Text('Error: $e'),
            ),
          ),
        ],
      ),
    );
  }
}
