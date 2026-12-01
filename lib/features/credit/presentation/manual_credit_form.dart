import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/units.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/search_field.dart';
import '../../products/data/product.dart';
import '../../products/application/product_providers.dart';
import '../../sales/data/sale.dart';
import '../../sales/presentation/sale_line_sheet.dart';
import '../application/credit_providers.dart';

class ManualCreditForm extends ConsumerStatefulWidget {
  const ManualCreditForm({super.key});

  @override
  ConsumerState<ManualCreditForm> createState() => _ManualCreditFormState();
}

class _ManualCreditFormState extends ConsumerState<ManualCreditForm> {
  final _formKey = GlobalKey<FormState>();
  final _customerNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  String _direction = 'given';
  final List<SaleItemDraft> _lines = [];
  bool _amountTouched = false;
  bool _saving = false;

  @override
  void dispose() {
    _customerNameController.dispose();
    _phoneController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double get _itemsTotal =>
      _lines.fold<double>(0, (s, it) => s + it.lineTotal);

  void _syncAmountFromItems() {
    if (!_amountTouched && _lines.isNotEmpty) {
      _amountController.text = _itemsTotal.toStringAsFixed(2);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Add Credit'), style: AppType.h1),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Direction
            Text(tr('Direction'), style: AppType.caption),
            const SizedBox(height: 8),
            Row(
              children: [
                _DirCard(
                  label: tr('Given'),
                  hint: tr('They owe you'),
                  icon: Icons.call_made,
                  color: AppColors.danger,
                  selected: _direction == 'given',
                  onTap: () => setState(() => _direction = 'given'),
                ),
                const SizedBox(width: 12),
                _DirCard(
                  label: tr('Taken'),
                  hint: tr('You owe them'),
                  icon: Icons.call_received,
                  color: AppColors.warning,
                  selected: _direction == 'taken',
                  onTap: () => setState(() => _direction = 'taken'),
                ),
              ],
            ),
            const SizedBox(height: 20),

            Text(
              _direction == 'given' ? tr('Customer Name') : tr('Person / Supplier'),
              style: AppType.caption,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _customerNameController,
              decoration: InputDecoration(hintText: tr('Enter name')),
              validator: (v) => v == null || v.isEmpty ? tr('Required') : null,
            ),
            const SizedBox(height: 16),
            Text(tr('Phone (optional)'), style: AppType.caption),
            const SizedBox(height: 8),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(hintText: tr('Enter phone number')),
            ),
            const SizedBox(height: 20),

            // Optional products
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(tr('Products (optional)'), style: AppType.caption),
                TextButton.icon(
                  onPressed: _addProduct,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(tr('Add')),
                ),
              ],
            ),
            ..._lines.asMap().entries.map((e) => _buildLineTile(e.key, e.value)),
            const SizedBox(height: 8),

            Text(tr('Amount'), style: AppType.caption),
            const SizedBox(height: 8),
            TextFormField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(hintText: '0.00'),
              onChanged: (_) => _amountTouched = true,
              validator: (v) => v == null || v.isEmpty ? tr('Required') : null,
            ),
            const SizedBox(height: 16),
            Text(tr('Note (optional)'), style: AppType.caption),
            const SizedBox(height: 8),
            TextFormField(
              controller: _noteController,
              maxLines: 3,
              decoration: InputDecoration(hintText: tr('Add a note')),
            ),
            const SizedBox(height: 32),
            PrimaryButton(
              label: tr('Add Credit'),
              loading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLineTile(int index, SaleItemDraft item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => _editLine(index),
        title: Text(item.product.name, style: AppType.title),
        subtitle: Text(
          '${Money.qty(item.quantity)} ${Units.short(item.unit)} · '
          '${Money.format(item.lineTotal)}',
          style: AppType.caption,
        ),
        trailing: IconButton(
          icon: const Icon(Icons.close, size: 20),
          onPressed: () => setState(() {
            _lines.removeAt(index);
            _syncAmountFromItems();
          }),
        ),
      ),
    );
  }

  Future<void> _addProduct() async {
    final product = await _pickProduct();
    if (product == null || !mounted) return;
    final draft = await showSaleLineSheet(
      context,
      SaleItemDraft(product, 1, product.sellingPrice, unit: product.unit),
    );
    if (draft != null) {
      setState(() {
        _lines.add(draft);
        _syncAmountFromItems();
      });
    }
  }

  Future<void> _editLine(int index) async {
    final draft = await showSaleLineSheet(context, _lines[index]);
    if (draft != null) {
      setState(() {
        _lines[index] = draft;
        _syncAmountFromItems();
      });
    }
  }

  Future<Product?> _pickProduct() {
    return showModalBottomSheet<Product>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _ProductPickerSheet(),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(creditListProvider.notifier).addManual(
            customerName: _customerNameController.text.trim(),
            phone: _phoneController.text.trim().isEmpty
                ? null
                : _phoneController.text.trim(),
            amount: double.parse(_amountController.text),
            direction: _direction,
            note: _noteController.text.trim().isEmpty
                ? null
                : _noteController.text.trim(),
            items: _lines,
          );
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

class _DirCard extends StatelessWidget {
  final String label;
  final String hint;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _DirCard({
    required this.label,
    required this.hint,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryContainer : AppColors.surface2,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppType.bodyStrong),
                  Text(hint, style: AppType.micro),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductPickerSheet extends ConsumerStatefulWidget {
  const _ProductPickerSheet();

  @override
  ConsumerState<_ProductPickerSheet> createState() =>
      _ProductPickerSheetState();
}

class _ProductPickerSheetState extends ConsumerState<_ProductPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productListProvider);
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: Column(
          children: [
            SearchField(
              hintText: tr('Search products...'),
              initialValue: _query,
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: productsAsync.when(
                data: (products) {
                  final filtered = _query.isEmpty
                      ? products
                      : products
                          .where((p) => p.name
                              .toLowerCase()
                              .contains(_query.toLowerCase()))
                          .toList();
                  if (filtered.isEmpty) {
                    return EmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: tr('No products found'),
                      hint: tr('Try a different search term'),
                    );
                  }
                  return ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, i) {
                      final p = filtered[i];
                      return ListTile(
                        title: Text(p.name, style: AppType.title),
                        subtitle: Text(
                          Money.format(p.sellingPrice),
                          style: AppType.caption,
                        ),
                        onTap: () => Navigator.pop(context, p),
                      );
                    },
                  );
                },
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('${tr('Error')}: $e')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
