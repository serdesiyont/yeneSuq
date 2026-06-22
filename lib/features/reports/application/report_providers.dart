import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/db/db_providers.dart';
import '../../../core/utils/dates.dart';
import '../data/report_repository.dart';

class ProductPerf {
  final int productId;
  final String productName;
  final double unitsSold;
  final double revenue;

  const ProductPerf({
    required this.productId,
    required this.productName,
    required this.unitsSold,
    required this.revenue,
  });

  factory ProductPerf.fromMap(Map<String, Object?> m) => ProductPerf(
        productId: m['product_id'] as int,
        productName: m['product_name'] as String,
        unitsSold: (m['units_sold'] as num).toDouble(),
        revenue: (m['revenue'] as num).toDouble(),
      );
}

class SlowMover {
  final int productId;
  final String productName;
  final double unitsSold;

  const SlowMover({
    required this.productId,
    required this.productName,
    required this.unitsSold,
  });

  factory SlowMover.fromMap(Map<String, Object?> m) => SlowMover(
        productId: m['id'] as int,
        productName: m['name'] as String,
        unitsSold: (m['units_sold'] as num).toDouble(),
      );
}

class SalesSummary {
  final int saleCount;
  final double revenue;
  final double avgSale;

  const SalesSummary({
    required this.saleCount,
    required this.revenue,
    required this.avgSale,
  });

  factory SalesSummary.fromMap(Map<String, Object?> m) => SalesSummary(
        saleCount: m['sale_count'] as int,
        revenue: (m['revenue'] as num).toDouble(),
        avgSale: (m['avg_sale'] as num).toDouble(),
      );
}

class ExpenseByCategory {
  final String category;
  final double total;

  const ExpenseByCategory({
    required this.category,
    required this.total,
  });

  factory ExpenseByCategory.fromMap(Map<String, Object?> m) =>
      ExpenseByCategory(
        category: m['category'] as String,
        total: (m['total'] as num).toDouble(),
      );
}

class ReportPeriodNotifier extends Notifier<(String, String)> {
  @override
  (String, String) build() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    return (Dates.startOfDayIso(start), now.toIso8601String());
  }

  void setPeriod(String from, String to) {
    state = (from, to);
  }
}

final reportPeriodProvider =
    NotifierProvider<ReportPeriodNotifier, (String, String)>(
  ReportPeriodNotifier.new,
);

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  final db = ref.watch(databaseProvider).requireValue;
  return ReportRepository(db);
});

final bestSellersProvider = FutureProvider<List<ProductPerf>>((ref) async {
  final period = ref.watch(reportPeriodProvider);
  final repo = ref.watch(reportRepositoryProvider);
  final rows = await repo.bestSellers(period.$1, period.$2);
  return rows.map(ProductPerf.fromMap).toList();
});

final slowMoversProvider = FutureProvider<List<SlowMover>>((ref) async {
  final period = ref.watch(reportPeriodProvider);
  final repo = ref.watch(reportRepositoryProvider);
  final rows = await repo.slowMovers(period.$1, period.$2);
  return rows.map(SlowMover.fromMap).toList();
});

final salesSummaryProvider = FutureProvider<SalesSummary>((ref) async {
  final period = ref.watch(reportPeriodProvider);
  final repo = ref.watch(reportRepositoryProvider);
  final row = await repo.salesSummary(period.$1, period.$2);
  return SalesSummary.fromMap(row);
});

final expensesByCategoryProvider =
    FutureProvider<List<ExpenseByCategory>>((ref) async {
  final period = ref.watch(reportPeriodProvider);
  final repo = ref.watch(reportRepositoryProvider);
  final rows = await repo.expensesByCategory(period.$1, period.$2);
  return rows.map(ExpenseByCategory.fromMap).toList();
});
