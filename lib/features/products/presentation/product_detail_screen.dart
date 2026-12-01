import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/units.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/animations/fade_slide_in.dart';
import '../data/product.dart';
import '../data/product_batch.dart';
import '../data/product_repository.dart';
import '../application/product_providers.dart';
import 'product_form_screen.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  late Product _product;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(productRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: Hero(
          tag: 'product-${_product.id}',
          child: Material(
            color: Colors.transparent,
            child: Text(_product.name, style: AppType.h1),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: tr('Edit'),
            onPressed: () => _edit(context),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: tr('Delete'),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildStockSection(),
          const SizedBox(height: 24),
          _buildPriceSection(),
          const SizedBox(height: 24),
          _buildBatchesSection(repo),
          const SizedBox(height: 24),
          _buildInfoSection(),
          const SizedBox(height: 24),
          _buildStockHistorySection(repo),
        ],
      ),
    );
  }

  Widget _buildStockSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('Stock'), style: AppType.h2),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  Money.qty(_product.stockQuantity),
                  key: ValueKey(_product.stockQuantity),
                  style: AppType.balance.copyWith(
                    fontFeatures: AppType.tabular,
                  ),
                ),
              ),
              _buildStockChip(),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${tr('Low stock threshold')}: ${_product.lowStockThreshold}',
            style: AppType.caption,
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: tr('Restock'),
            icon: Icons.add_box_outlined,
            onPressed: () => _showRestockDialog(context),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('Pricing'), style: AppType.h2),
          const SizedBox(height: 12),
          _buildPriceRow(tr('Cost Price'), Money.format(_product.costPrice)),
          const SizedBox(height: 8),
          _buildPriceRow(tr('Selling Price'), Money.format(_product.sellingPrice)),
          if (_product.sellingPrice > _product.costPrice) ...[
            const SizedBox(height: 8),
            _buildPriceRow(
              tr('Profit'),
              Money.format(_product.sellingPrice - _product.costPrice),
              color: AppColors.success,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBatchesSection(ProductRepository repo) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('Batches'), style: AppType.h2),
          const SizedBox(height: 4),
          Text(
            tr('Each restock at a different price is kept as its own batch. Sales use the oldest one with stock left first.'),
            style: AppType.caption,
          ),
          const SizedBox(height: 12),
          FutureBuilder<List<ProductBatch>>(
            future: repo.getBatches(_product.id!),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final batches = snapshot.data ?? [];
              if (batches.isEmpty) {
                return Text(tr('No batches yet'), style: AppType.caption);
              }
              return Column(children: batches.map(_buildBatchRow).toList());
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBatchRow(ProductBatch b) {
    final depleted = b.isDepleted;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${Money.qty(b.qtyRemaining)} / ${Money.qty(b.qtyReceived)} ${tr('left')}',
                  style: AppType.bodyStrong.copyWith(
                    color: depleted ? AppColors.textMuted : AppColors.textBody,
                  ),
                ),
                Text(
                  '${tr('Buy')} ${Money.format(b.costPrice)} · ${tr('Sell')} ${Money.format(b.sellingPrice)}',
                  style: AppType.caption,
                ),
              ],
            ),
          ),
          Text(Dates.pretty(b.createdAt), style: AppType.caption),
        ],
      ),
    );
  }

  Widget _buildInfoSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('Details'), style: AppType.h2),
          const SizedBox(height: 12),
          if (_product.category != null) ...[
            _buildInfoRow(tr('Category'), _product.category!),
            const SizedBox(height: 8),
          ],
          _buildInfoRow(tr('Sold by'), Units.label(_product.unit)),
          const SizedBox(height: 8),
          _buildInfoRow(tr('Created'), Dates.pretty(_product.createdAt)),
          const SizedBox(height: 8),
          _buildInfoRow(tr('Updated'), Dates.pretty(_product.updatedAt)),
        ],
      ),
    );
  }

  Widget _buildStockHistorySection(ProductRepository repo) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('Stock History'), style: AppType.h2),
          const SizedBox(height: 12),
          FutureBuilder<List<Map<String, Object?>>>(
            future: repo.getStockMovements(_product.id!),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final movements = snapshot.data ?? [];
              if (movements.isEmpty) {
                return Text(tr('No stock movements yet'), style: AppType.caption);
              }
              return Column(
                children: movements
                    .take(10)
                    .map((m) => _buildMovementRow(m))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStockChip() {
    if (_product.isOutOfStock) {
      return StatusChip.outOfStock();
    } else if (_product.isLowStock) {
      return StatusChip.lowStock(_product.stockQuantity);
    } else {
      return StatusChip.inStock(_product.stockQuantity);
    }
  }

  Widget _buildPriceRow(String label, String value, {Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppType.body),
        Text(
          value,
          style: AppType.bodyStrong.copyWith(
            color: color,
            fontFeatures: AppType.tabular,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppType.body),
        Text(value, style: AppType.bodyStrong),
      ],
    );
  }

  Widget _buildMovementRow(Map<String, Object?> m) {
    final change = m['change'] as int;
    final reason = m['reason'] as String;
    final createdAt = m['created_at'] as String;

    return FadeSlideIn(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: change > 0 ? AppColors.successBg : AppColors.dangerBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                change > 0 ? Icons.add : Icons.remove,
                size: 16,
                color: change > 0 ? AppColors.success : AppColors.danger,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reason.substring(0, 1).toUpperCase() + reason.substring(1),
                    style: AppType.bodyStrong,
                  ),
                  Text(Dates.pretty(createdAt), style: AppType.caption),
                ],
              ),
            ),
            Text(
              change > 0 ? '+$change' : '$change',
              style: AppType.bodyStrong.copyWith(
                color: change > 0 ? AppColors.success : AppColors.danger,
                fontFeatures: AppType.tabular,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showRestockDialog(BuildContext context) {
    final qtyController = TextEditingController(text: '10');
    final costController =
        TextEditingController(text: Money.qty(_product.costPrice));
    final sellController =
        TextEditingController(text: Money.qty(_product.sellingPrice));
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Restock Product')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              tr('Add a new batch. Its price is used for these units; earlier batches keep their own prices.'),
              style: AppType.caption,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: qtyController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: tr('Quantity'),
                hintText: tr('Enter quantity'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: costController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: tr('Cost price (buy)'),
                hintText: '0.00',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: sellController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: tr('Selling price'),
                hintText: '0.00',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () async {
              final qty = double.tryParse(qtyController.text);
              final cost = double.tryParse(costController.text);
              final sell = double.tryParse(sellController.text);
              if (qty == null || qty <= 0 || cost == null || sell == null) {
                return;
              }
              await ref.read(productListProvider.notifier).restock(
                    _product.id!,
                    qty: qty,
                    costPrice: cost,
                    sellingPrice: sell,
                  );
              final fresh =
                  await ref.read(productRepositoryProvider).getById(_product.id!);
              if (fresh != null) setState(() => _product = fresh);
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(tr('Restock')),
          ),
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductFormScreen(product: _product),
      ),
    );
    // Reflect any edits (name, price, unit, threshold) made in the form.
    final fresh = await ref.read(productRepositoryProvider).getById(_product.id!);
    if (fresh != null && mounted) setState(() => _product = fresh);
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Delete product')),
        content: Text(
          '${tr('Delete')} "${_product.name}"? ${tr('If it has past sales it will be archived instead so your records stay intact.')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final result =
        await ref.read(productListProvider.notifier).delete(_product.id!);
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result == ProductDeleteResult.archived
              ? '${_product.name} ${tr('archived (it has sales history)')}'
              : '${_product.name} ${tr('deleted')}',
        ),
      ),
    );
  }
}
