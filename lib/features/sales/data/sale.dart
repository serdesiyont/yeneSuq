import '../../products/data/product.dart';

enum PaymentStatus { paid, partial, credit }

enum SaleUnit {
  units,
  kg;

  String get label => this == SaleUnit.kg ? 'Kg' : 'Units';
  String get short => this == SaleUnit.kg ? 'kg' : 'pcs';

  static SaleUnit fromName(String? name) =>
      name == 'kg' ? SaleUnit.kg : SaleUnit.units;
}

class SaleItemDraft {
  final Product product;
  final double quantity;

  /// The price the user typed. Interpreted per the [forAll] flag.
  final double priceInput;

  /// When true, [priceInput] is the flat total for the whole line.
  /// When false, [priceInput] is the per-item price (× quantity).
  final bool forAll;
  final SaleUnit unit;

  SaleItemDraft(
    this.product,
    this.quantity,
    this.priceInput, {
    this.forAll = false,
    this.unit = SaleUnit.units,
  });

  double get lineTotal => forAll ? priceInput : priceInput * quantity;

  /// Effective per-unit price used when persisting the line.
  double get unitPrice => quantity > 0 ? lineTotal / quantity : priceInput;

  SaleItemDraft copyWith({
    Product? product,
    double? quantity,
    double? priceInput,
    bool? forAll,
    SaleUnit? unit,
  }) {
    return SaleItemDraft(
      product ?? this.product,
      quantity ?? this.quantity,
      priceInput ?? this.priceInput,
      forAll: forAll ?? this.forAll,
      unit: unit ?? this.unit,
    );
  }
}

class Sale {
  final int? id;
  final String saleDate;
  final double totalAmount;
  final double amountPaid;
  final double balance;
  final String paymentStatus;
  final String? customerName;
  final String? customerPhone;
  final String? note;
  final String createdAt;

  const Sale({
    this.id,
    required this.saleDate,
    required this.totalAmount,
    required this.amountPaid,
    required this.balance,
    required this.paymentStatus,
    this.customerName,
    this.customerPhone,
    this.note,
    required this.createdAt,
  });

  bool get isPaid => paymentStatus == 'paid';
  bool get isPartial => paymentStatus == 'partial';
  bool get isCredit => paymentStatus == 'credit';

  Map<String, Object?> toMap() => {
        'id': id,
        'sale_date': saleDate,
        'total_amount': totalAmount,
        'amount_paid': amountPaid,
        'balance': balance,
        'payment_status': paymentStatus,
        'customer_name': customerName,
        'customer_phone': customerPhone,
        'note': note,
        'created_at': createdAt,
      };

  factory Sale.fromMap(Map<String, Object?> m) => Sale(
        id: m['id'] as int?,
        saleDate: m['sale_date'] as String,
        totalAmount: (m['total_amount'] as num).toDouble(),
        amountPaid: (m['amount_paid'] as num).toDouble(),
        balance: (m['balance'] as num).toDouble(),
        paymentStatus: m['payment_status'] as String,
        customerName: m['customer_name'] as String?,
        customerPhone: m['customer_phone'] as String?,
        note: m['note'] as String?,
        createdAt: m['created_at'] as String,
      );
}

class SaleItem {
  final int? id;
  final int saleId;
  final int productId;
  final String productName;
  final double quantity;
  final SaleUnit unit;
  final double unitPrice;
  final double lineTotal;

  const SaleItem({
    this.id,
    required this.saleId,
    required this.productId,
    required this.productName,
    required this.quantity,
    this.unit = SaleUnit.units,
    required this.unitPrice,
    required this.lineTotal,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'sale_id': saleId,
        'product_id': productId,
        'product_name': productName,
        'quantity': quantity,
        'unit': unit.name,
        'unit_price': unitPrice,
        'line_total': lineTotal,
      };

  factory SaleItem.fromMap(Map<String, Object?> m) => SaleItem(
        id: m['id'] as int?,
        saleId: m['sale_id'] as int,
        productId: m['product_id'] as int,
        productName: m['product_name'] as String,
        quantity: (m['quantity'] as num).toDouble(),
        unit: SaleUnit.fromName(m['unit'] as String?),
        unitPrice: (m['unit_price'] as num).toDouble(),
        lineTotal: (m['line_total'] as num).toDouble(),
      );
}
