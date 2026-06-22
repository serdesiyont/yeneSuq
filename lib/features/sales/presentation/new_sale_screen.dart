import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/animations/animated_count.dart';
import '../../products/data/product.dart';
import '../../products/application/product_providers.dart';
import '../data/sale.dart';
import '../application/sale_providers.dart';
import 'sale_line_sheet.dart';
import 'payment_sheet.dart';

class NewSaleScreen extends ConsumerStatefulWidget {
  const NewSaleScreen({super.key});

  @override
  ConsumerState<NewSaleScreen> createState() => _NewSaleScreenState();
}

class _NewSaleScreenState extends ConsumerState<NewSaleScreen> {
  String _searchQuery = '';
  bool _submitting = false;

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productListProvider);
    final cart = ref.watch(cartProvider);
    final total = ref.watch(cartTotalProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('New Sale', style: AppType.h1),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SearchField(
              hintText: cart.isEmpty ? 'Add product...' : 'Add another product...',
              initialValue: _searchQuery,
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          if (_searchQuery.isEmpty && cart.isNotEmpty) ...[
            _buildCartHeader(),
            Expanded(
              child: ListView.builder(
                itemCount: cart.length,
                itemBuilder: (context, i) => _buildCartItem(cart[i], i),
              ),
            ),
          ] else
            Expanded(
              child: productsAsync.when(
                data: (products) {
                  final filtered = _searchQuery.isEmpty
                      ? products
                      : products
                          .where((p) => p.name
                              .toLowerCase()
                              .contains(_searchQuery.toLowerCase()))
                          .toList();

                  if (filtered.isEmpty) {
                    return EmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: 'No products found',
                      hint: 'Try a different search term',
                    );
                  }

                  return ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, i) {
                      final product = filtered[i];
                      final inCart = cart.any((it) => it.product.id == product.id);
                      return ListTile(
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primaryTint,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.inventory_2_outlined,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        title: Text(product.name, style: AppType.title),
                        subtitle: Text(
                          Money.format(product.sellingPrice),
                          style: AppType.caption,
                        ),
                        trailing: product.isOutOfStock
                            ? const Text('OUT', style: TextStyle(color: AppColors.danger))
                            : inCart
                                ? const Icon(Icons.check_circle,
                                    color: AppColors.success, size: 20)
                                : Text(
                                    '${Money.qty(product.stockQuantity)} left',
                                    style: AppType.caption,
                                  ),
                        onTap: product.isOutOfStock
                            ? null
                            : () => _addToCart(product),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Error: $e')),
              ),
            ),
          if (cart.isNotEmpty) _buildBottomBar(total),
        ],
      ),
    );
  }

  Widget _buildCartHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Cart', style: AppType.h2),
          Text(
            '${ref.read(cartProvider).length} items',
            style: AppType.caption,
          ),
        ],
      ),
    );
  }

  Widget _buildCartItem(SaleItemDraft item, int index) {
    final priceLabel = item.forAll
        ? 'Br ${item.priceInput.toStringAsFixed(0)} for all'
        : '${Money.format(item.priceInput)} / ${item.unit.short}';
    return ListTile(
      onTap: () => _editLine(item, index),
      title: Text(item.product.name, style: AppType.title),
      subtitle: Text(
        '${Money.qty(item.quantity)} ${item.unit.short} · $priceLabel',
        style: AppType.caption,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            Money.format(item.lineTotal),
            style: AppType.bodyStrong.copyWith(
              fontFeatures: AppType.tabular,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            onPressed: () => ref.read(cartProvider.notifier).removeItem(index),
          ),
        ],
      ),
    );
  }

  Future<void> _editLine(SaleItemDraft item, int index) async {
    final result = await showSaleLineSheet(context, item);
    if (result != null) {
      ref.read(cartProvider.notifier).updateLine(
            index,
            quantity: result.quantity,
            unit: result.unit,
            priceInput: result.priceInput,
            forAll: result.forAll,
          );
    }
  }

  Widget _buildBottomBar(double total) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total', style: AppType.h2),
              AnimatedCount(
                value: total,
                money: true,
                style: AppType.balance.copyWith(
                  fontFeatures: AppType.tabular,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Charge ${Money.format(total)}',
            loading: _submitting,
            onPressed: () => _showPaymentSheet(total),
          ),
        ],
      ),
    );
  }

  void _addToCart(Product product) {
    ref.read(cartProvider.notifier).addItem(product, 1);
    setState(() => _searchQuery = '');
  }

  void _showPaymentSheet(double total) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => PaymentSheet(
        total: total,
        onSubmit: (amountPaid, status, customerName, customerPhone, note) async {
          setState(() => _submitting = true);
          try {
            await ref.read(salesListProvider.notifier).submit(
                  amountPaid: amountPaid,
                  status: status,
                  customerName: customerName,
                  customerPhone: customerPhone,
                  note: note,
                );
            if (mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Sale completed successfully!'),
                  backgroundColor: AppColors.success,
                ),
              );
            }
          } catch (e) {
            if (mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error: $e'),
                  backgroundColor: AppColors.danger,
                ),
              );
            }
          } finally {
            if (mounted) setState(() => _submitting = false);
          }
        },
      ),
    );
  }
}
