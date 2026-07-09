class Product {
  final int? id;
  final String name;
  final String? category;
  final double costPrice;
  final double sellingPrice;
  final double stockQuantity;
  final int lowStockThreshold;

  /// The measurement unit this product is sold in (units, kg, cm, cm2 …).
  /// Used as the default when adding it to a sale or a credit.
  final String unit;
  final bool isArchived;
  final String createdAt;
  final String updatedAt;

  const Product({
    this.id,
    required this.name,
    this.category,
    this.costPrice = 0,
    this.sellingPrice = 0,
    this.stockQuantity = 0,
    this.lowStockThreshold = 5,
    this.unit = 'units',
    this.isArchived = false,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isLowStock => stockQuantity <= lowStockThreshold;
  bool get isOutOfStock => stockQuantity <= 0;

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'cost_price': costPrice,
        'selling_price': sellingPrice,
        'stock_quantity': stockQuantity,
        'low_stock_threshold': lowStockThreshold,
        'unit': unit,
        'is_archived': isArchived ? 1 : 0,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory Product.fromMap(Map<String, Object?> m) => Product(
        id: m['id'] as int?,
        name: m['name'] as String,
        category: m['category'] as String?,
        costPrice: (m['cost_price'] as num).toDouble(),
        sellingPrice: (m['selling_price'] as num).toDouble(),
        stockQuantity: (m['stock_quantity'] as num).toDouble(),
        lowStockThreshold: m['low_stock_threshold'] as int,
        unit: (m['unit'] as String?) ?? 'units',
        isArchived: (m['is_archived'] as int) == 1,
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
      );

  Product copyWith({
    int? id,
    String? name,
    String? category,
    double? costPrice,
    double? sellingPrice,
    double? stockQuantity,
    int? lowStockThreshold,
    String? unit,
    bool? isArchived,
    String? createdAt,
    String? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      costPrice: costPrice ?? this.costPrice,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      unit: unit ?? this.unit,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
