import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../i18n/strings.dart';

/// A time-window filter shared by the Products, Sales and Credit screens —
/// mirrors the Today/Week/Month/Year menu on the Expenses screen but filters
/// the already-loaded list client-side (by an ISO date string) instead of
/// re-querying, so no new repository/provider is needed.
enum PeriodFilter { all, today, week, month, year }

extension PeriodFilterX on PeriodFilter {
  String get label => switch (this) {
        PeriodFilter.all => tr('All time'),
        PeriodFilter.today => tr('Today'),
        PeriodFilter.week => tr('This Week'),
        PeriodFilter.month => tr('This Month'),
        PeriodFilter.year => tr('This Year'),
      };

  /// Window start, or null for [PeriodFilter.all].
  DateTime? get start {
    final now = DateTime.now();
    return switch (this) {
      PeriodFilter.all => null,
      PeriodFilter.today => DateTime(now.year, now.month, now.day),
      PeriodFilter.week => now.subtract(const Duration(days: 7)),
      PeriodFilter.month => DateTime(now.year, now.month, 1),
      PeriodFilter.year => DateTime(now.year, 1, 1),
    };
  }

  /// Whether an ISO-8601 timestamp falls inside this window.
  bool matches(String iso) {
    final s = start;
    if (s == null) return true;
    return DateTime.parse(iso).isAfter(s);
  }
}

class PeriodFilterButton extends StatelessWidget {
  final PeriodFilter value;
  final ValueChanged<PeriodFilter> onChanged;
  const PeriodFilterButton({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<PeriodFilter>(
      initialValue: value,
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final p in PeriodFilter.values)
          PopupMenuItem(value: p, child: Text(p.label)),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.filter_list, size: 18, color: AppColors.textBody),
            const SizedBox(width: 4),
            Text(value.label, style: AppType.label.copyWith(color: AppColors.textBody)),
          ],
        ),
      ),
    );
  }
}
