import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/units.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../settings/application/settings_providers.dart';
import '../data/product.dart';
import '../application/product_providers.dart';
import '../../../core/widgets/sheet_kit.dart';

/// Sentinel category meaning "no category" — stored as a null category.
const _noneCategory = 'None';

/// Web-style quick-add product bottom sheet (ShopTrack SimpleAddModal).
Future<void> showAddProductSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _AddProductSheet(),
  );
}

class _AddProductSheet extends ConsumerStatefulWidget {
  const _AddProductSheet();

  @override
  ConsumerState<_AddProductSheet> createState() => _AddProductSheetState();
}

class _AddProductSheetState extends ConsumerState<_AddProductSheet> {
  final _name = TextEditingController();
  final _cost = TextEditingController();
  final _selling = TextEditingController();
  final _stock = TextEditingController();
  String _category = _noneCategory;
  String _unit = Units.base;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _cost.dispose();
    _selling.dispose();
    _stock.dispose();
    super.dispose();
  }

  bool get _valid =>
      _name.text.trim().isNotEmpty &&
      (double.tryParse(_selling.text) ?? 0) > 0 &&
      (double.tryParse(_stock.text) ?? -1) >= 0;

  Future<void> _save() async {
    if (!_valid || _saving) return;
    setState(() => _saving = true);
    final now = Dates.nowIso();
    await ref.read(productListProvider.notifier).add(Product(
          name: _name.text.trim(),
          category: _category == _noneCategory ? null : _category,
          costPrice: double.tryParse(_cost.text) ?? 0,
          sellingPrice: double.parse(_selling.text),
          stockQuantity: double.parse(_stock.text),
          unit: _unit,
          createdAt: now,
          updatedAt: now,
        ));
    if (!mounted) return;
    Navigator.pop(context);
    AppSnackBar.success(context, tr('Product added'));
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final units = ref.watch(unitsProvider).value ?? Units.defaults;

    return SheetScaffold(
      title: tr('Add Product'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetLabel(tr('Product Name')),
          SheetField(controller: _name, hint: tr('e.g. Oat Milk'), onChanged: (_) => setState(() {})),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SheetLabel(tr('Cost Price')),
                    SheetField(controller: _cost, hint: '0.00', number: true),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SheetLabel(tr('Selling Price')),
                    SheetField(controller: _selling, hint: '0.00', number: true, onChanged: (_) => setState(() {})),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SheetLabel(tr('Stock')),
                    SheetField(controller: _stock, hint: '0', number: true, onChanged: (_) => setState(() {})),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SheetLabel(tr('Unit')),
                    _Dropdown<String>(
                      value: units.contains(_unit) ? _unit : Units.base,
                      items: [
                        for (final u in units)
                          DropdownMenuItem(value: u, child: Text(Units.label(u), style: AppType.body)),
                      ],
                      onChanged: (v) => setState(() => _unit = v ?? _unit),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SheetLabel(tr('Category')),
          _Dropdown<String>(
            value: _category,
            items: [
              DropdownMenuItem(value: _noneCategory, child: Text(tr(_noneCategory))),
              for (final c in categories)
                DropdownMenuItem(value: c, child: Text(c, style: AppType.body)),
            ],
            onChanged: (v) => setState(() => _category = v ?? _category),
          ),
          const SizedBox(height: 20),
          SheetSaveButton(label: tr('Save'), enabled: _valid, loading: _saving, onTap: _save),
        ],
      ),
    );
  }
}

/// Soft-filled dropdown matching [SheetField]'s look.
class _Dropdown<T> extends StatelessWidget {
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  const _Dropdown({required this.value, required this.items, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
