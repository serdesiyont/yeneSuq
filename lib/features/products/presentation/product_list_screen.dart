import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/notification_bell.dart';
import '../../../core/animations/fade_slide_in.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/skeletons.dart';
import '../../../core/widgets/error_state.dart';
import '../data/product.dart';
import '../application/product_providers.dart';
import 'product_form_screen.dart';
import 'product_detail_screen.dart';
import '../../../core/animations/page_transitions.dart';

class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({super.key});

  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productListProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Products', style: AppType.h1),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            color: AppColors.primary,
            tooltip: 'Add product',
            onPressed: () => _openProductForm(context),
          ),
          const NotificationBell(),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SearchField(
              hintText: 'Search products',
              initialValue: _searchQuery,
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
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
                    title: _searchQuery.isEmpty
                        ? 'No products yet'
                        : 'No matches',
                    hint: _searchQuery.isEmpty
                        ? 'Add your first product to get started'
                        : 'Try a different search',
                    actionLabel: _searchQuery.isEmpty ? 'Add Product' : null,
                    onAction: _searchQuery.isEmpty
                        ? () => _openProductForm(context)
                        : null,
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: filtered.length,
                  itemBuilder: (context, i) {
                    final product = filtered[i];
                    return FadeSlideIn(
                      delay: Duration(milliseconds: 40 * i),
                      child: _ProductTile(
                        product: product,
                        onTap: () => _openProductDetail(context, product),
                      ),
                    );
                  },
                );
              },
              loading: () => const ListSkeleton(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 16),
              ),
              error: (e, _) => ErrorState(
                message: '$e',
                onRetry: () => ref.invalidate(productListProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openProductForm(BuildContext context, [Product? product]) {
    Navigator.push(
      context,
      FadeThroughPageRoute(
        builder: (_) => ProductFormScreen(product: product),
      ),
    );
  }

  void _openProductDetail(BuildContext context, Product product) {
    Navigator.push(
      context,
      FadeThroughPageRoute(
        builder: (_) => ProductDetailScreen(product: product),
      ),
    );
  }
}

class _ProductTile extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;

  const _ProductTile({
    required this.product,
    required this.onTap,
  });

  Color get _statusBg {
    if (product.isOutOfStock) return AppColors.dangerBg;
    if (product.isLowStock) return AppColors.warningBg;
    return AppColors.successBg;
  }

  Color get _statusFg {
    if (product.isOutOfStock) return AppColors.danger;
    if (product.isLowStock) return AppColors.warning;
    return AppColors.success;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _statusBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(Icons.inventory_2_outlined, color: _statusFg, size: 22),
        ),
        title: Hero(
          tag: 'product-${product.id}',
          child: Material(
            color: Colors.transparent,
            child: Text(product.name, style: AppType.title),
          ),
        ),
        subtitle: product.category != null
            ? Text(product.category!, style: AppType.caption)
            : null,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              Money.format(product.sellingPrice),
              style: AppType.bodyStrong.copyWith(
                fontFeatures: AppType.tabular,
              ),
            ),
            const SizedBox(height: 4),
            _buildStockChip(),
          ],
        ),
      ),
    );
  }

  Widget _buildStockChip() {
    if (product.isOutOfStock) {
      return StatusChip.outOfStock();
    } else if (product.isLowStock) {
      return StatusChip.lowStock(product.stockQuantity);
    } else {
      return StatusChip.inStock(product.stockQuantity);
    }
  }
}
