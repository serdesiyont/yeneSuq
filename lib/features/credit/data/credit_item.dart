import '../../sales/data/sale.dart';

/// A product line optionally attached to a credit record.
class CreditItem {
  final int? id;
  final int creditId;
  final int? productId;
  final String productName;
  final double quantity;
  final SaleUnit unit;
  final double unitPrice;
  final double lineTotal;

  const CreditItem({
    this.id,
    required this.creditId,
    this.productId,
    required this.productName,
    required this.quantity,
    this.unit = SaleUnit.units,
    required this.unitPrice,
    required this.lineTotal,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'credit_id': creditId,
        'product_id': productId,
        'product_name': productName,
        'quantity': quantity,
        'unit': unit.name,
        'unit_price': unitPrice,
        'line_total': lineTotal,
      };

  factory CreditItem.fromMap(Map<String, Object?> m) => CreditItem(
        id: m['id'] as int?,
        creditId: m['credit_id'] as int,
        productId: m['product_id'] as int?,
        productName: m['product_name'] as String,
        quantity: (m['quantity'] as num).toDouble(),
        unit: SaleUnit.fromName(m['unit'] as String?),
        unitPrice: (m['unit_price'] as num).toDouble(),
        lineTotal: (m['line_total'] as num).toDouble(),
      );
}
