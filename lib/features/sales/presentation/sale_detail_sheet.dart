import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/units.dart';
import '../../../core/widgets/sheet_kit.dart';
import '../data/sale.dart';
import '../application/sale_providers.dart';

/// Read-only detail of a recorded sale: the items sold plus totals, payment
/// status, customer and note.
Future<void> showSaleDetailSheet(BuildContext context, Sale sale) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _SaleDetailSheet(sale: sale),
  );
}

class _SaleDetailSheet extends ConsumerWidget {
  final Sale sale;
  const _SaleDetailSheet({required this.sale});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(saleItemsProvider(sale.id!));
    final (chipBg, chipFg, chipText) = sale.isPaid
        ? (AppColors.cDCFCE7, AppColors.c15803D, tr('Paid'))
        : sale.isPartial
            ? (AppColors.cFEF9C3, AppColors.c92400E, tr('Partial'))
            : (AppColors.cFEE2E2, AppColors.cB91C1C, tr('Credit'));

    return SheetScaffold(
      title: sale.customerName ?? tr('Walk-in'),
      subtitle: Dates.pretty(sale.saleDate),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: chipBg, borderRadius: BorderRadius.circular(999)),
              child: Text(chipText,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: chipFg)),
            ),
          ),
          const SizedBox(height: 16),
          SheetLabel(tr('Items')),
          itemsAsync.when(
            data: (items) => Column(
              children: [
                for (final it in items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(it.productName, style: AppType.bodyStrong),
                              Text('${Money.qty(it.quantity)} ${Units.short(it.unit)} × ${Money.format(it.unitPrice)}',
                                  style: AppType.caption),
                            ],
                          ),
                        ),
                        Text(Money.format(it.lineTotal), style: AppType.bodyStrong),
                      ],
                    ),
                  ),
              ],
            ),
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
            ),
            error: (e, _) => Text('$e', style: AppType.caption),
          ),
          const Divider(height: 24),
          _row(tr('Total'), Money.format(sale.totalAmount), strong: true),
          _row(tr('Paid'), Money.format(sale.amountPaid)),
          if (sale.balance > 0)
            _row(tr('Balance'), Money.format(sale.balance), color: AppColors.danger),
          if (sale.customerPhone != null && sale.customerPhone!.isNotEmpty)
            _row(tr('Phone'), sale.customerPhone!),
          if (sale.note != null && sale.note!.isNotEmpty) ...[
            const SizedBox(height: 12),
            SheetLabel(tr('Note')),
            Text(sale.note!, style: AppType.body),
          ],
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool strong = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppType.caption),
          Text(value,
              style: (strong ? AppType.bodyStrong : AppType.body).copyWith(color: color)),
        ],
      ),
    );
  }
}
