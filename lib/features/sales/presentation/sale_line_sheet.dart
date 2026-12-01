import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/units.dart';
import '../../settings/application/settings_providers.dart';
import '../data/sale.dart';

/// Bottom sheet to configure a product line: quantity, unit (units / kg / cm …),
/// and a price that is either per-item or a flat total ("for all").
/// Returns the edited [SaleItemDraft], or null if cancelled.
Future<SaleItemDraft?> showSaleLineSheet(
  BuildContext context,
  SaleItemDraft draft,
) {
  return showModalBottomSheet<SaleItemDraft>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _SaleLineSheet(draft: draft),
  );
}

class _SaleLineSheet extends ConsumerStatefulWidget {
  final SaleItemDraft draft;
  const _SaleLineSheet({required this.draft});

  @override
  ConsumerState<_SaleLineSheet> createState() => _SaleLineSheetState();
}

class _SaleLineSheetState extends ConsumerState<_SaleLineSheet> {
  late final TextEditingController _qtyController;
  late final TextEditingController _priceController;
  late String _unit;
  late bool _forAll;

  @override
  void initState() {
    super.initState();
    _qtyController =
        TextEditingController(text: Money.qty(widget.draft.quantity));
    _priceController =
        TextEditingController(text: widget.draft.priceInput.toStringAsFixed(2));
    _unit = widget.draft.unit;
    _forAll = widget.draft.forAll;
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  double get _qty => double.tryParse(_qtyController.text) ?? 0;
  double get _price => double.tryParse(_priceController.text) ?? 0;
  double get _lineTotal => _forAll ? _price : _price * _qty;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 32,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(widget.draft.product.name, style: AppType.h1),
          const SizedBox(height: 20),

          // Quantity
          Text(tr('Quantity'), style: AppType.caption),
          const SizedBox(height: 8),
          TextField(
            controller: _qtyController,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            style: AppType.title,
            decoration: const InputDecoration(hintText: '0'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),

          // Unit selector (from the shop's configured units)
          Text(tr('Unit'), style: AppType.caption),
          const SizedBox(height: 8),
          _UnitSelector(
            value: _unit,
            onChanged: (v) => setState(() => _unit = v),
          ),
          const SizedBox(height: 20),

          // Price mode + price
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(tr('Selling price'), style: AppType.caption),
              _Toggle<bool>(
                value: _forAll,
                options: {
                  false: tr('Per item'),
                  true: tr('For all'),
                },
                onChanged: (v) => setState(() => _forAll = v),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _priceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: AppType.balance.copyWith(fontFeatures: AppType.tabular),
            textAlign: TextAlign.right,
            decoration: InputDecoration(
              prefixText: '${Money.symbol} ',
              prefixStyle: AppType.balance.copyWith(
                color: AppColors.textMuted,
                fontFeatures: AppType.tabular,
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          Text(
            _forAll
                ? tr('Flat price for the whole line')
                : '${tr('Line total')}: ${Money.format(_lineTotal)}',
            style: AppType.caption,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                if (_qty <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(tr('Quantity must be greater than 0')),
                      backgroundColor: AppColors.danger,
                    ),
                  );
                  return;
                }
                Navigator.pop(
                  context,
                  widget.draft.copyWith(
                    quantity: _qty,
                    unit: _unit,
                    priceInput: _price,
                    forAll: _forAll,
                  ),
                );
              },
              child: Text(
                '${tr('Done')} · ${Money.format(_lineTotal)}',
                style: AppType.label.copyWith(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Selectable chips for the shop's configured units. Always includes the
/// line's current unit even if it was later removed in Settings.
class _UnitSelector extends ConsumerWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _UnitSelector({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final units = ref.watch(unitsProvider).value ?? Units.defaults;
    final options = [
      ...units,
      if (!units.contains(value)) value,
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((u) {
        final selected = u == value;
        return GestureDetector(
          onTap: () => onChanged(u),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.surface2,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              Units.label(u),
              style: AppType.label.copyWith(
                color: selected ? Colors.white : AppColors.textBody,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Compact 2-option segmented toggle.
class _Toggle<T> extends StatelessWidget {
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  const _Toggle({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: options.entries.map((e) {
          final selected = e.key == value;
          return GestureDetector(
            onTap: () => onChanged(e.key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                e.value,
                style: AppType.label.copyWith(
                  color: selected ? Colors.white : AppColors.textBody,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
