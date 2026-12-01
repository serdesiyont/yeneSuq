import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../core/animations/fade_slide_in.dart';
import '../../../core/animations/page_transitions.dart';
import '../../expenses/presentation/expense_screen.dart';
import '../application/report_providers.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overviewAsync = ref.watch(reportOverviewProvider);
    final inventoryAsync = ref.watch(inventorySnapshotProvider);
    final bestSellersAsync = ref.watch(bestSellersProvider);
    final slowMoversAsync = ref.watch(slowMoversProvider);
    final expensesByCategoryAsync = ref.watch(expensesByCategoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Reports'), style: AppType.h1),
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long_outlined),
            color: AppColors.textBody,
            tooltip: tr('Expenses'),
            onPressed: () => Navigator.push(
              context,
              FadeThroughPageRoute(builder: (_) => const ExpenseScreen()),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              final now = DateTime.now();
              final start = switch (value) {
                'today' => DateTime(now.year, now.month, now.day),
                'week' => now.subtract(const Duration(days: 7)),
                'month' => DateTime(now.year, now.month, 1),
                'year' => DateTime(now.year, 1, 1),
                _ => DateTime(now.year, now.month, 1),
              };
              ref.read(reportPeriodProvider.notifier).setPeriod(
                    Dates.startOfDayIso(start),
                    Dates.endOfDayIso(now),
                  );
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'today', child: Text(tr('Today'))),
              PopupMenuItem(value: 'week', child: Text(tr('This Week'))),
              PopupMenuItem(value: 'month', child: Text(tr('This Month'))),
              PopupMenuItem(value: 'year', child: Text(tr('This Year'))),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── P&L overview ──
          FadeSlideIn(
            child: overviewAsync.when(
              data: (o) => _Section(
                title: tr('Overview'),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: _Kpi(tr('Revenue'), Money.format(o.revenue), AppColors.primary)),
                        const SizedBox(width: 12),
                        Expanded(child: _Kpi(tr('Gross profit'), Money.format(o.grossProfit),
                            o.grossProfit >= 0 ? AppColors.success : AppColors.danger)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _Kpi(tr('Expenses'), Money.format(o.expenses), AppColors.danger)),
                        const SizedBox(width: 12),
                        Expanded(child: _Kpi(
                          tr('Net profit'),
                          Money.format(o.netProfit),
                          o.netProfit >= 0 ? AppColors.success : AppColors.danger,
                          sub: '${o.margin.toStringAsFixed(o.margin.abs() >= 10 ? 0 : 1)}% ${tr('margin')}',
                        )),
                      ],
                    ),
                  ],
                ),
              ),
              loading: () => const _Loading(),
              error: (e, _) => _ErrorLine(e),
            ),
          ),
          const SizedBox(height: 24),
          // ── Sales activity ──
          FadeSlideIn(
            delay: const Duration(milliseconds: 40),
            child: overviewAsync.when(
              data: (o) => _Section(
                title: tr('Sales activity'),
                child: _Panel(
                  child: Row(
                    children: [
                      _MiniStat(tr('Sales'), '${o.saleCount}'),
                      _MiniStat(tr('Items sold'), Money.qty(o.itemsSold)),
                      _MiniStat(tr('Avg sale'), Money.format(o.avgSale)),
                      _MiniStat(tr('Owed'), Money.format(o.receivables),
                          color: o.receivables > 0 ? AppColors.danger : null),
                    ],
                  ),
                ),
              ),
              loading: () => const _Loading(),
              error: (e, _) => _ErrorLine(e),
            ),
          ),
          const SizedBox(height: 24),
          // ── Inventory ──
          FadeSlideIn(
            delay: const Duration(milliseconds: 80),
            child: inventoryAsync.when(
              data: (inv) => _Section(
                title: tr('Inventory'),
                child: _Panel(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tr('Stock value (at cost)'), style: AppType.caption),
                            const SizedBox(height: 4),
                            Text(Money.format(inv.stockValue),
                                style: AppType.balance.copyWith(fontSize: 26, fontFeatures: AppType.tabular)),
                            const SizedBox(height: 4),
                            Text('${inv.productCount} ${inv.productCount == 1 ? tr('product') : tr('products')}',
                                style: AppType.caption),
                          ],
                        ),
                      ),
                      if (inv.lowStock > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.warningBg,
                            borderRadius: BorderRadius.circular(AppRadii.control),
                          ),
                          child: Column(
                            children: [
                              Text('${inv.lowStock}',
                                  style: AppType.h2.copyWith(color: AppColors.warning, fontWeight: FontWeight.w800)),
                              Text(tr('low stock'), style: AppType.micro.copyWith(color: AppColors.warning)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              loading: () => const _Loading(),
              error: (e, _) => _ErrorLine(e),
            ),
          ),
          const SizedBox(height: 24),
          // ── Best sellers ──
          FadeSlideIn(
            delay: const Duration(milliseconds: 120),
            child: bestSellersAsync.when(
              data: (rows) {
                if (rows.isEmpty) return const SizedBox.shrink();
                return _Section(
                  title: tr('Best sellers'),
                  child: _Panel(
                    child: Column(
                      children: [
                        for (int i = 0; i < rows.length; i++) ...[
                          if (i > 0) Divider(height: 20, color: AppColors.border),
                          Row(
                            children: [
                              Container(
                                width: 26, height: 26, alignment: Alignment.center,
                                decoration: BoxDecoration(color: AppColors.primaryContainer, shape: BoxShape.circle),
                                child: Text('${i + 1}',
                                    style: AppType.micro.copyWith(color: AppColors.primary)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(rows[i].productName, style: AppType.bodyStrong,
                                        maxLines: 1, overflow: TextOverflow.ellipsis),
                                    Text('${Money.qty(rows[i].unitsSold)} ${tr('sold')}', style: AppType.caption),
                                  ],
                                ),
                              ),
                              Text(Money.format(rows[i].revenue),
                                  style: AppType.bodyStrong.copyWith(
                                      color: AppColors.success, fontFeatures: AppType.tabular)),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
              loading: () => const _Loading(),
              error: (e, _) => _ErrorLine(e),
            ),
          ),
          const SizedBox(height: 24),
          // ── Slow / not selling ──
          FadeSlideIn(
            delay: const Duration(milliseconds: 160),
            child: slowMoversAsync.when(
              data: (rows) {
                final slow = rows.take(5).toList();
                if (slow.isEmpty) return const SizedBox.shrink();
                return _Section(
                  title: tr('Slow / not selling'),
                  child: _Panel(
                    child: Column(
                      children: [
                        for (final p in slow)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              children: [
                                Icon(Icons.warning_amber_rounded, size: 18,
                                    color: p.unitsSold == 0 ? AppColors.danger : AppColors.warning),
                                const SizedBox(width: 10),
                                Expanded(child: Text(p.productName, style: AppType.body,
                                    maxLines: 1, overflow: TextOverflow.ellipsis)),
                                Text('${Money.qty(p.unitsSold)} ${tr('sold')}', style: AppType.caption),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
              loading: () => const _Loading(),
              error: (e, _) => _ErrorLine(e),
            ),
          ),
          const SizedBox(height: 24),
          // ── Expenses by category ──
          FadeSlideIn(
            delay: const Duration(milliseconds: 200),
            child: expensesByCategoryAsync.when(
              data: (cats) {
                if (cats.isEmpty) return const SizedBox.shrink();
                final total = cats.fold<double>(0, (a, c) => a + c.total);
                return _Section(
                  title: tr('Expenses by category'),
                  child: _Panel(
                    child: Column(
                      children: [
                        SizedBox(
                          height: 170,
                          child: PieChart(
                            PieChartData(
                              sections: [
                                for (int i = 0; i < cats.length; i++)
                                  PieChartSectionData(
                                    value: cats[i].total,
                                    color: _sliceColors[i % _sliceColors.length],
                                    title: total <= 0 ? '' : '${(cats[i].total / total * 100).round()}%',
                                    radius: 54,
                                    titleStyle: AppType.micro.copyWith(color: Colors.white),
                                  ),
                              ],
                              sectionsSpace: 2,
                              centerSpaceRadius: 36,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (int i = 0; i < cats.length; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Container(width: 10, height: 10,
                                    decoration: BoxDecoration(
                                        color: _sliceColors[i % _sliceColors.length], shape: BoxShape.circle)),
                                const SizedBox(width: 8),
                                Expanded(child: Text(tr(cats[i].category), style: AppType.body)),
                                Text(Money.format(cats[i].total),
                                    style: AppType.bodyStrong.copyWith(fontFeatures: AppType.tabular)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
              loading: () => const _Loading(),
              error: (e, _) => _ErrorLine(e),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

List<Color> get _sliceColors => [
      AppColors.primary,
      AppColors.accent,
      AppColors.info,
      AppColors.warning,
      AppColors.danger,
      AppColors.primaryBright,
    ];

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppType.h2),
        const SizedBox(height: 12),
        child,
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  final Widget child;
  const _Panel({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _Kpi extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;
  final String? sub;
  const _Kpi(this.label, this.value, this.accent, {this.sub});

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
          Row(
            children: [
              Container(width: 8, height: 8,
                  decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Expanded(child: Text(label, style: AppType.caption,
                  maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
          ),
          const SizedBox(height: 8),
          Text(value,
              style: AppType.bodyStrong.copyWith(
                  fontSize: 19, color: accent, fontFeatures: AppType.tabular),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          if (sub != null) ...[
            const SizedBox(height: 2),
            Text(sub!, style: AppType.micro.copyWith(color: AppColors.textMuted)),
          ],
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;
  const _MiniStat(this.label, this.value, {this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: AppType.bodyStrong.copyWith(
                  color: color ?? AppColors.textStrong, fontFeatures: AppType.tabular),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(label, style: AppType.micro.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
}

class _ErrorLine extends StatelessWidget {
  final Object error;
  const _ErrorLine(this.error);
  @override
  Widget build(BuildContext context) =>
      Text('${tr('Error')}: $error', style: AppType.caption.copyWith(color: AppColors.danger));
}
