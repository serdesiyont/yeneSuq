import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/units.dart';
import '../../../core/widgets/primary_button.dart';
import '../../settings/application/settings_providers.dart';
import '../data/product.dart';
import '../application/product_providers.dart';

class ProductFormScreen extends ConsumerStatefulWidget {
  final Product? product;

  const ProductFormScreen({super.key, this.product});

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  String? _category;
  late final TextEditingController _costPriceController;
  late final TextEditingController _sellingPriceController;
  late final TextEditingController _stockController;
  late final TextEditingController _thresholdController;
  late String _unit;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.product?.name ?? '');
    _category = widget.product?.category;
    _costPriceController = TextEditingController(
      text: widget.product != null ? widget.product!.costPrice.toString() : '',
    );
    _sellingPriceController = TextEditingController(
      text: widget.product != null ? widget.product!.sellingPrice.toString() : '',
    );
    _stockController = TextEditingController(
      text: widget.product != null
          ? Money.qty(widget.product!.stockQuantity)
          : '0',
    );
    _thresholdController = TextEditingController(
      text: widget.product != null
          ? widget.product!.lowStockThreshold.toString()
          : '5',
    );
    _unit = widget.product?.unit ?? Units.base;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _costPriceController.dispose();
    _sellingPriceController.dispose();
    _stockController.dispose();
    _thresholdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.product != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? tr('Edit Product') : tr('Add Product'), style: AppType.h1),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildLabel(tr('Product Name')),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(hintText: tr('Enter product name')),
              validator: (v) => v == null || v.isEmpty ? tr('Required') : null,
            ),
            const SizedBox(height: 16),
            _buildLabel(tr('Category')),
            const SizedBox(height: 8),
            _buildCategoryDropdown(),
            const SizedBox(height: 16),
            _buildLabel(tr('Sold by (unit)')),
            const SizedBox(height: 8),
            _buildUnitSelector(),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLabel(tr('Cost Price')),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _costPriceController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(hintText: '0.00'),
                        validator: (v) => v == null || v.isEmpty ? tr('Required') : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLabel(tr('Selling Price')),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _sellingPriceController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(hintText: '0.00'),
                        validator: (v) => v == null || v.isEmpty ? tr('Required') : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLabel(tr('Stock Quantity')),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _stockController,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(hintText: '0'),
                        validator: (v) => v == null || v.isEmpty ? tr('Required') : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLabel(tr('Low Stock Threshold')),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _thresholdController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(hintText: '5'),
                        validator: (v) => v == null || v.isEmpty ? tr('Required') : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            PrimaryButton(
              label: isEditing ? tr('Save Changes') : tr('Add Product'),
              loading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(text, style: AppType.caption);
  }

  Widget _buildCategoryDropdown() {
    final categories = ref.watch(categoriesProvider).value ?? const <String>[];
    final options = [
      ...categories,
      // Keep a legacy category that's no longer in settings selectable.
      if (_category != null && !categories.contains(_category)) _category!,
    ];
    return DropdownButtonFormField<String?>(
      initialValue: _category,
      decoration: InputDecoration(hintText: tr('Optional')),
      items: [
        DropdownMenuItem(value: null, child: Text(tr('None'))),
        for (final c in options) DropdownMenuItem(value: c, child: Text(c)),
      ],
      onChanged: (v) => setState(() => _category = v),
    );
  }

  Widget _buildUnitSelector() {
    final units = ref.watch(unitsProvider).value ?? Units.defaults;
    final options = [
      ...units,
      if (!units.contains(_unit)) _unit,
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((u) {
        final selected = u == _unit;
        return GestureDetector(
          onTap: () => setState(() => _unit = u),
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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final now = Dates.nowIso();
    final product = Product(
      id: widget.product?.id,
      name: _nameController.text.trim(),
      category: _category,
      costPrice: double.parse(_costPriceController.text),
      sellingPrice: double.parse(_sellingPriceController.text),
      stockQuantity: double.parse(_stockController.text),
      lowStockThreshold: int.parse(_thresholdController.text),
      unit: _unit,
      createdAt: widget.product?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      if (widget.product != null) {
        await ref.read(productListProvider.notifier).updateProduct(product);
      } else {
        await ref.read(productListProvider.notifier).add(product);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${tr('Error')}: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
