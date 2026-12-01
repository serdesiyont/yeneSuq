import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/units.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/sheet_kit.dart';
import '../../products/data/product.dart';
import '../../products/application/product_providers.dart';
import '../data/sale.dart';
import '../application/sale_providers.dart';

/// Web-style (ShopTrack MultiSaleModal) record-sale bottom sheet: multi-item
/// rows with a product dropdown, qty and unit price, a running grand total,
/// and an inline Cash / Credit choice so partial & credit sales still work.
Future<void> showRecordSaleSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _RecordSaleSheet(),
  );
}

class _SaleDraft {
  Product? product;
  final qty = TextEditingController(text: '1');
  final price = TextEditingController();
  double get qtyValue => double.tryParse(qty.text) ?? 0;
  double get priceValue => double.tryParse(price.text) ?? 0;
  double get lineTotal => qtyValue * priceValue;
  bool get valid => product != null && qtyValue > 0 && priceValue >= 0;
  void dispose() {
    qty.dispose();
    price.dispose();
  }
}

class _RecordSaleSheet extends ConsumerStatefulWidget {
  const _RecordSaleSheet();

  @override
  ConsumerState<_RecordSaleSheet> createState() => _RecordSaleSheetState();
}

class _RecordSaleSheetState extends ConsumerState<_RecordSaleSheet> {
  final _items = <_SaleDraft>[_SaleDraft()];
  final _customer = TextEditingController();
  final _phone = TextEditingController();
  final _cashNow = TextEditingController();
  final _note = TextEditingController();
  bool _isCredit = false;
  bool _saving = false;

  @override
  void dispose() {
    for (final it in _items) {
      it.dispose();
    }
    _customer.dispose();
    _phone.dispose();
    _cashNow.dispose();
    _note.dispose();
    super.dispose();
  }

  double get _total => _items.fold(0, (s, it) => s + it.lineTotal);
  bool get _valid => _items.isNotEmpty && _items.every((it) => it.valid);

  double get _cashReceived {
    final v = double.tryParse(_cashNow.text) ?? 0;
    return v.clamp(0, _total).toDouble();
  }

  double get _creditBalance => Money.round2(_total - _cashReceived);

  /// Prefills a row's price from the chosen product's selling price.
  void _selectProduct(_SaleDraft it, Product? p) {
    setState(() {
      it.product = p;
      if (p != null) it.price.text = Money.qty(p.sellingPrice);
    });
  }

  Future<void> _save() async {
    if (!_valid || _saving) return;
    setState(() => _saving = true);

    final drafts = [
      for (final it in _items)
        SaleItemDraft(it.product!, it.qtyValue, it.priceValue,
            unit: it.product!.unit),
    ];

    final double amountPaid;
    final PaymentStatus status;
    if (!_isCredit) {
      amountPaid = _total;
      status = PaymentStatus.paid;
    } else {
      amountPaid = _cashReceived;
      if (amountPaid >= _total) {
        status = PaymentStatus.paid;
      } else if (amountPaid <= 0) {
        status = PaymentStatus.credit;
      } else {
        status = PaymentStatus.partial;
      }
    }

    final name = _customer.text.trim();
    final phone = _phone.text.trim();
    final note = _note.text.trim();

    try {
      ref.read(cartProvider.notifier).setAll(drafts);
      await ref.read(salesListProvider.notifier).submit(
            amountPaid: amountPaid,
            status: status,
            customerName: name.isEmpty ? null : name,
            customerPhone: phone.isEmpty ? null : phone,
            note: note.isEmpty ? null : note,
          );
      if (!mounted) return;
      Navigator.pop(context);
      AppSnackBar.success(context, tr('Sale recorded'));
    } catch (e) {
      ref.read(cartProvider.notifier).clear();
      if (!mounted) return;
      setState(() => _saving = false);
      AppSnackBar.error(context, tr('Could not record sale (check stock)'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productListProvider).value ?? const <Product>[];
    final saveLabel = _isCredit
        ? (_cashReceived <= 0
            ? tr('Record as Credit')
            : (_cashReceived >= _total
                ? tr('Complete Sale')
                : '${tr('Take')} ${Money.format(_cashReceived)} · ${Money.format(_creditBalance)} ${tr('credit')}'))
        : '${tr('Save')} ${_items.length} ${_items.length == 1 ? tr('Sale') : tr('Sales')}';

    return SheetScaffold(
      title: tr('Record Sale'),
      subtitle: '${_items.length} ${_items.length == 1 ? tr('item') : tr('items')} · ${_total > 0 ? Money.format(_total) : '—'}',
      child: products.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(tr('Add a product first before recording a sale.'),
                  textAlign: TextAlign.center, style: AppType.caption),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < _items.length; i++) _card(i, products),
                const SizedBox(height: 4),
                _addAnotherButton(),
                const SizedBox(height: 12),
                _paymentToggle(),
                // Customer name & note are only relevant on credit/partial sales.
                if (_isCredit) ...[
                  const SizedBox(height: 10),
                  SheetLabel(tr('Customer (optional)')),
                  SheetField(controller: _customer, hint: tr('Customer name or Walk-in'), dense: true, onChanged: (_) => setState(() {})),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SheetLabel(tr('Cash received now')),
                            SheetField(controller: _cashNow, hint: '0', number: true, dense: true, suffix: ' ${Money.symbol}', onChanged: (_) => setState(() {})),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SheetLabel(tr('Phone (optional)')),
                            SheetField(controller: _phone, hint: tr('Phone'), dense: true),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (_total > 0) ...[
                    const SizedBox(height: 6),
                    Text('${tr('Balance on credit')}: ${Money.format(_creditBalance)}',
                        style: AppType.caption.copyWith(color: AppColors.danger)),
                  ],
                  const SizedBox(height: 10),
                  SheetLabel(tr('Note (optional)')),
                  SheetField(controller: _note, hint: tr('Add a note'), dense: true),
                ],
                if (_total > 0) ...[
                  const SizedBox(height: 12),
                  _grandTotal(),
                ],
                const SizedBox(height: 12),
                SheetSaveButton(label: saveLabel, enabled: _valid, loading: _saving, onTap: _save),
              ],
            ),
    );
  }

  Widget _card(int i, List<Product> products) {
    final it = _items[i];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadii.control),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: it.product?.id,
                      isExpanded: true,
                      isDense: true,
                      hint: Text(tr('Select product'), style: AppType.body),
                      items: [
                        for (final p in products)
                          DropdownMenuItem(
                            value: p.id,
                            child: Text('${p.name} — ${Money.format(p.sellingPrice)}/${Units.short(p.unit)}',
                                overflow: TextOverflow.ellipsis, style: AppType.body),
                          ),
                      ],
                      onChanged: (id) => _selectProduct(it, products.firstWhere((p) => p.id == id)),
                    ),
                  ),
                ),
              ),
              if (_items.length > 1) ...[
                const SizedBox(width: 6),
                InkWell(
                  onTap: () => setState(() => _items.removeAt(i).dispose()),
                  child: Container(
                    width: 26, height: 26, alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppColors.cFEE2E2, shape: BoxShape.circle),
                    child: Icon(Icons.close, size: 14, color: AppColors.cEF4444),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SheetField(controller: it.qty, hint: tr('Qty'), number: true, dense: true, onChanged: (_) => setState(() {})),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: SheetField(controller: it.price, hint: tr('Price'), number: true, dense: true, suffix: ' ${Money.symbol}', onChanged: (_) => setState(() {})),
              ),
              if (it.lineTotal > 0) ...[
                const SizedBox(width: 8),
                Text(Money.format(it.lineTotal),
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.c15803D)),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _addAnotherButton() {
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        onTap: () => setState(() => _items.add(_SaleDraft())),
        borderRadius: BorderRadius.circular(AppRadii.control),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_circle_outline, size: 16, color: AppColors.c16A34A),
              const SizedBox(width: 6),
              Text(tr('Add another item'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.c16A34A)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _paymentToggle() {
    Widget tab(String label, IconData icon, bool credit) {
      final active = _isCredit == credit;
      return Expanded(
        child: InkWell(
          onTap: () => setState(() => _isCredit = credit),
          borderRadius: BorderRadius.circular(AppRadii.control),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: active ? AppColors.primaryContainer : AppColors.surface2,
              borderRadius: BorderRadius.circular(AppRadii.control),
              border: Border.all(color: active ? AppColors.primary : AppColors.border, width: active ? 1.5 : 1),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: active ? AppColors.primary : AppColors.textMuted),
                const SizedBox(width: 6),
                Text(label, style: AppType.label.copyWith(color: active ? AppColors.primary : AppColors.textBody)),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        tab(tr('Cash'), Icons.payments_outlined, false),
        const SizedBox(width: 8),
        tab(tr('Credit'), Icons.account_balance_wallet_outlined, true),
      ],
    );
  }

  Widget _grandTotal() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [AppColors.cF0FDF4, AppColors.cDCFCE7]),
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: AppColors.cBBF7D0),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('GRAND TOTAL'),
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: AppColors.c15803D)),
                const SizedBox(height: 2),
                Text('${_items.length} ${_items.length == 1 ? tr('item') : tr('items')} · ${_customer.text.trim().isEmpty ? tr('Walk-in') : _customer.text.trim()}',
                    style: TextStyle(fontSize: 12, color: AppColors.c16A34A)),
              ],
            ),
          ),
          Text(Money.format(_total),
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.c14532D)),
        ],
      ),
    );
  }
}
