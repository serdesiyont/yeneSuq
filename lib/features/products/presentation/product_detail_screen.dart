import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/animations/fade_slide_in.dart';
import '../data/product.dart';
import '../data/product_repository.dart';
import '../application/product_providers.dart';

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
            onPressed: () => _edit(context),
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Stock', style: AppType.h2),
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
            'Low stock threshold: ${_product.lowStockThreshold}',
            style: AppType.caption,
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Restock',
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pricing', style: AppType.h2),
          const SizedBox(height: 12),
          _buildPriceRow('Cost Price', Money.format(_product.costPrice)),
          const SizedBox(height: 8),
          _buildPriceRow('Selling Price', Money.format(_product.sellingPrice)),
          if (_product.sellingPrice > _product.costPrice) ...[
            const SizedBox(height: 8),
            _buildPriceRow(
              'Profit',
              Money.format(_product.sellingPrice - _product.costPrice),
              color: AppColors.success,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Details', style: AppType.h2),
          const SizedBox(height: 12),
          if (_product.category != null) ...[
            _buildInfoRow('Category', _product.category!),
            const SizedBox(height: 8),
          ],
          _buildInfoRow('Created', Dates.pretty(_product.createdAt)),
          const SizedBox(height: 8),
          _buildInfoRow('Updated', Dates.pretty(_product.updatedAt)),
        ],
      ),
    );
  }

  Widget _buildStockHistorySection(ProductRepository repo) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Stock History', style: AppType.h2),
          const SizedBox(height: 12),
          FutureBuilder<List<Map<String, Object?>>>(
            future: repo.getStockMovements(_product.id!),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final movements = snapshot.data ?? [];
              if (movements.isEmpty) {
                return Text('No stock movements yet', style: AppType.caption);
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
    final controller = TextEditingController(text: '10');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restock Product'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('How many units to add?', style: AppType.body),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Quantity',
                hintText: 'Enter quantity',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final qty = int.tryParse(controller.text);
              if (qty != null && qty > 0) {
                await ref.read(productListProvider.notifier).restock(
                      _product.id!,
                      qty,
                    );
                setState(() {
                  _product = _product.copyWith(
                    stockQuantity: _product.stockQuantity + qty,
                  );
                });
                if (mounted) Navigator.pop(context);
              }
            },
            child: const Text('Restock'),
          ),
        ],
      ),
    );
  }

  void _edit(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Consumer(
          builder: (context, ref, child) {
            return Scaffold(
              appBar: AppBar(
                title: Text('Edit ${_product.name}', style: AppType.h1),
              ),
              body: Center(child: Text('Edit form coming soon')),
            );
          },
        ),
      ),
    );
  }
}
