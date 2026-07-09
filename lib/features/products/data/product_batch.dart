/// One inventory lot for a product. Created on initial stock and on every
/// restock, each with its own cost and selling price. Sales draw down the
/// oldest batch with [qtyRemaining] > 0 first (FIFO).
class ProductBatch {
  final int? id;
  final int productId;
  final double costPrice;
  final double sellingPrice;
  final double qtyReceived;
  final double qtyRemaining;
  final String createdAt;

  const ProductBatch({
    this.id,
    required this.productId,
    required this.costPrice,
    required this.sellingPrice,
    required this.qtyReceived,
    required this.qtyRemaining,
    required this.createdAt,
  });

  bool get isDepleted => qtyRemaining <= 0;

  Map<String, Object?> toMap() => {
        'id': id,
        'product_id': productId,
        'cost_price': costPrice,
        'selling_price': sellingPrice,
        'qty_received': qtyReceived,
        'qty_remaining': qtyRemaining,
        'created_at': createdAt,
      };

  factory ProductBatch.fromMap(Map<String, Object?> m) => ProductBatch(
        id: m['id'] as int?,
        productId: m['product_id'] as int,
        costPrice: (m['cost_price'] as num).toDouble(),
        sellingPrice: (m['selling_price'] as num).toDouble(),
        qtyReceived: (m['qty_received'] as num).toDouble(),
        qtyRemaining: (m['qty_remaining'] as num).toDouble(),
        createdAt: m['created_at'] as String,
      );
}
