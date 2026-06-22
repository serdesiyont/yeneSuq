class DaySales {
  final String date;
  final double total;

  const DaySales({required this.date, required this.total});
}

class DashboardSummary {
  final double salesToday;
  final double cashToday;
  final double expensesToday;
  final double outstanding;
  final double profitToday;
  final int lowStockCount;
  final List<DaySales> last7Days;

  const DashboardSummary({
    required this.salesToday,
    required this.cashToday,
    required this.expensesToday,
    required this.outstanding,
    required this.profitToday,
    required this.lowStockCount,
    required this.last7Days,
  });
}
