class Credit {
  final int? id;
  final String customerName;
  final String? customerPhone;
  final int? saleId;
  final String source;
  final String direction;
  final double originalAmount;
  final double amountPaid;
  final double balance;
  final String status;
  final String? note;
  final String createdAt;
  final String updatedAt;

  const Credit({
    this.id,
    required this.customerName,
    this.customerPhone,
    this.saleId,
    required this.source,
    this.direction = 'given',
    required this.originalAmount,
    required this.amountPaid,
    required this.balance,
    required this.status,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isSettled => status == 'settled';
  bool get isOpen => status == 'open';

  /// 'given' = customer owes you (receivable). 'taken' = you owe (payable).
  bool get isGiven => direction == 'given';
  bool get isTaken => direction == 'taken';

  double get progress => originalAmount > 0 ? amountPaid / originalAmount : 0;

  Map<String, Object?> toMap() => {
        'id': id,
        'customer_name': customerName,
        'customer_phone': customerPhone,
        'sale_id': saleId,
        'source': source,
        'direction': direction,
        'original_amount': originalAmount,
        'amount_paid': amountPaid,
        'balance': balance,
        'status': status,
        'note': note,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory Credit.fromMap(Map<String, Object?> m) => Credit(
        id: m['id'] as int?,
        customerName: m['customer_name'] as String,
        customerPhone: m['customer_phone'] as String?,
        saleId: m['sale_id'] as int?,
        source: m['source'] as String,
        direction: (m['direction'] as String?) ?? 'given',
        originalAmount: (m['original_amount'] as num).toDouble(),
        amountPaid: (m['amount_paid'] as num).toDouble(),
        balance: (m['balance'] as num).toDouble(),
        status: m['status'] as String,
        note: m['note'] as String?,
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
      );

  Credit copyWith({
    int? id,
    String? customerName,
    String? customerPhone,
    int? saleId,
    String? source,
    String? direction,
    double? originalAmount,
    double? amountPaid,
    double? balance,
    String? status,
    String? note,
    String? createdAt,
    String? updatedAt,
  }) {
    return Credit(
      id: id ?? this.id,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      saleId: saleId ?? this.saleId,
      source: source ?? this.source,
      direction: direction ?? this.direction,
      originalAmount: originalAmount ?? this.originalAmount,
      amountPaid: amountPaid ?? this.amountPaid,
      balance: balance ?? this.balance,
      status: status ?? this.status,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
