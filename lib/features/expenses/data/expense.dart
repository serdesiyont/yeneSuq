class Expense {
  final int? id;
  final String title;
  final String? category;
  final double amount;
  final String expenseDate;
  final String? note;
  final String createdAt;

  const Expense({
    this.id,
    required this.title,
    this.category,
    required this.amount,
    required this.expenseDate,
    this.note,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'category': category,
        'amount': amount,
        'expense_date': expenseDate,
        'note': note,
        'created_at': createdAt,
      };

  factory Expense.fromMap(Map<String, Object?> m) => Expense(
        id: m['id'] as int?,
        title: m['title'] as String,
        category: m['category'] as String?,
        amount: (m['amount'] as num).toDouble(),
        expenseDate: m['expense_date'] as String,
        note: m['note'] as String?,
        createdAt: m['created_at'] as String,
      );

  Expense copyWith({
    int? id,
    String? title,
    String? category,
    double? amount,
    String? expenseDate,
    String? note,
    String? createdAt,
  }) {
    return Expense(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      expenseDate: expenseDate ?? this.expenseDate,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
