import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/notification_bell.dart';
import '../../../core/widgets/period_filter.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/animations/fade_slide_in.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/skeletons.dart';
import '../../../core/widgets/error_state.dart';
import '../data/product.dart';
import '../data/product_repository.dart';
import '../application/product_providers.dart';
import 'add_product_sheet.dart';
import 'product_detail_screen.dart';
import '../../../core/animations/page_transitions.dart';

// Web-matching accent greens (ShopTrack palette)
Color get _g => AppColors.c16A34A;
Color get _g50 => AppColors.cF0FDF4;
Color get _g100 => AppColors.cDCFCE7;
Color get _amber => AppColors.cD97706;

class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({super.key});

  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  String _searchQuery = '';
  String _catFilter = 'All';
  PeriodFilter _period = PeriodFilter.all;

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productListProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Products'), style: AppType.h1),
        actions: [
          PeriodFilterButton(
            value: _period,
            onChanged: (p) => setState(() => _period = p),
          ),
          const NotificationBell(),
          const SizedBox(width: 4),
        ],
      ),
      body: productsAsync.when(
        data: (products) {
          final cats = <String>[
            'All',
            ...{for (final p in products) if (p.category != null && p.category!.isNotEmpty) p.category!}
          ];
          final filtered = products.where((p) {
            final matchCat = _catFilter == 'All' || p.category == _catFilter;
            final matchSearch = _searchQuery.isEmpty ||
                p.name.toLowerCase().contains(_searchQuery.toLowerCase());
            return matchCat && matchSearch && _period.matches(p.createdAt);
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: SearchField(
                  hintText: tr('Search products…'),
                  initialValue: _searchQuery,
                  onChanged: (value) => setState(() => _searchQuery = value),
                ),
              ),
              if (cats.length > 1)
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: cats.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => _CatChip(
                      label: cats[i],
                      active: _catFilter == cats[i],
                      onTap: () => setState(() => _catFilter = cats[i]),
                    ),
                  ),
                ),
              Expanded(
                child: filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.inventory_2_outlined,
                        title: _searchQuery.isEmpty && _catFilter == 'All'
                            ? tr('No products yet')
                            : tr('No matches'),
                        hint: _searchQuery.isEmpty && _catFilter == 'All'
                            ? tr('Add your first product to get started')
                            : tr('Try a different search or filter'),
                        actionLabel: _searchQuery.isEmpty && _catFilter == 'All'
                            ? tr('Add Product')
                            : null,
                        onAction: _searchQuery.isEmpty && _catFilter == 'All'
                            ? () => showAddProductSheet(context)
                            : null,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) {
                          final product = filtered[i];
                          return FadeSlideIn(
                            delay: Duration(milliseconds: 40 * i),
                            child: _ProductCard(
                              product: product,
                              onTap: () => _openProductDetail(context, product),
                              onDelete: () => _confirmDelete(product),
                            ),
                          );
                        },
                      ),
              ),
            ],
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

  Future<void> _confirmDelete(Product product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Delete Product')),
        content: Text('${tr('Delete')} "${product.name}"?'),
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
    if (confirm != true) return;
    final result = await ref.read(productListProvider.notifier).delete(product.id!);
    if (!mounted) return;
    AppSnackBar.success(
      context,
      result == ProductDeleteResult.archived
          ? tr('Product archived (has past sales)')
          : tr('Product deleted'),
    );
  }
}

class _CatChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _CatChip({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: active ? _g : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? _g : AppColors.border),
        ),
        child: Text(
          tr(label),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _ProductCard({
    required this.product,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final low = product.isLowStock;
    final cap = (product.lowStockThreshold * 5).clamp(10, 200);
    final ratio = (product.stockQuantity / cap).clamp(0.02, 1.0);
    final stockColor = low ? _amber : _g;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.card),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Hero(
                        tag: 'product-${product.id}',
                        child: Material(
                          color: Colors.transparent,
                          child: Text(product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppType.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ),
                    if (product.category != null && product.category!.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: _g50,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: _g100),
                        ),
                        child: Text(product.category!,
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.c15803D)),
                      ),
                    ],
                    const SizedBox(width: 4),
                    IconButton(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline, size: 20),
                      color: AppColors.cF87171,
                      tooltip: tr('Delete'),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 24, minHeight: 32),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      Money.format(product.sellingPrice),
                      style: AppType.h2.copyWith(
                        color: AppColors.c15803D,
                        fontWeight: FontWeight.w800,
                        fontFeatures: AppType.tabular,
                      ),
                    ),
                    Text('/${product.unit}', style: AppType.caption),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(tr('Stock level'), style: AppType.caption),
                    Text(
                      '${Money.qty(product.stockQuantity)} ${product.unit}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: stockColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: ratio.toDouble(),
                    minHeight: 8,
                    backgroundColor: AppColors.surface2,
                    valueColor: AlwaysStoppedAnimation(stockColor),
                  ),
                ),
                if (low) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, size: 14, color: _amber),
                      const SizedBox(width: 4),
                      Text(
                        product.isOutOfStock ? tr('Out of stock — restock now') : tr('Low stock — reorder soon'),
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: _amber),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
