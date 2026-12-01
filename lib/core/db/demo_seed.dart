import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../utils/money.dart';
import 'tables.dart';

/// One catalogue entry for the demo shop.
typedef _Item = ({
  String name,
  String category,
  String unit,
  double cost,
  double price,
  double endStock, // stock left after the 60 days of trading
  int low,
  int weight, // how often it sells
  double lot, // typical quantity per sale line
});

const _catalogue = <_Item>[
  (name: 'Teff Flour (White)', category: 'Ingredients', unit: 'kg', cost: 92, price: 120, endStock: 45, low: 10, weight: 9, lot: 3),
  (name: 'Berbere Spice', category: 'Ingredients', unit: 'kg', cost: 210, price: 285, endStock: 12, low: 5, weight: 6, lot: 1),
  (name: 'Shiro Powder', category: 'Ingredients', unit: 'kg', cost: 130, price: 175, endStock: 18, low: 5, weight: 7, lot: 1),
  (name: 'Niter Kibbeh', category: 'Ingredients', unit: 'kg', cost: 320, price: 420, endStock: 4, low: 5, weight: 4, lot: 1),
  (name: 'Sunflower Oil 5L', category: 'Ingredients', unit: 'units', cost: 640, price: 780, endStock: 24, low: 6, weight: 6, lot: 1),
  (name: 'Sugar', category: 'Ingredients', unit: 'kg', cost: 62, price: 82, endStock: 60, low: 15, weight: 9, lot: 2),
  (name: 'Salt', category: 'Ingredients', unit: 'kg', cost: 14, price: 22, endStock: 40, low: 10, weight: 5, lot: 1),
  (name: 'Red Lentils', category: 'Ingredients', unit: 'kg', cost: 88, price: 115, endStock: 30, low: 8, weight: 7, lot: 2),
  (name: 'Chickpeas', category: 'Ingredients', unit: 'kg', cost: 76, price: 100, endStock: 26, low: 8, weight: 5, lot: 2),
  (name: 'Rice (Basmati)', category: 'Ingredients', unit: 'kg', cost: 105, price: 140, endStock: 35, low: 10, weight: 7, lot: 3),
  (name: 'Macaroni 500g', category: 'Food', unit: 'units', cost: 38, price: 55, endStock: 48, low: 12, weight: 8, lot: 2),
  (name: 'Injera (5 pcs)', category: 'Food', unit: 'pack', cost: 45, price: 65, endStock: 14, low: 6, weight: 10, lot: 2),
  (name: 'Fresh Eggs', category: 'Food', unit: 'units', cost: 9, price: 14, endStock: 120, low: 30, weight: 10, lot: 8),
  (name: 'Bread Loaf', category: 'Food', unit: 'units', cost: 22, price: 32, endStock: 18, low: 10, weight: 9, lot: 2),
  (name: 'Ambo Water 1L', category: 'Beverages', unit: 'units', cost: 18, price: 30, endStock: 90, low: 24, weight: 10, lot: 3),
  (name: 'Coca-Cola 300ml', category: 'Beverages', unit: 'units', cost: 20, price: 32, endStock: 72, low: 24, weight: 10, lot: 4),
  (name: 'Ethiopian Coffee Beans', category: 'Beverages', unit: 'kg', cost: 380, price: 520, endStock: 14, low: 5, weight: 7, lot: 1),
  (name: 'Shola Milk 1L', category: 'Beverages', unit: 'litre', cost: 42, price: 58, endStock: 20, low: 8, weight: 8, lot: 2),
  (name: 'Black Tea 100 bags', category: 'Beverages', unit: 'units', cost: 65, price: 95, endStock: 22, low: 6, weight: 4, lot: 1),
  (name: 'Bar Soap', category: 'Supplies', unit: 'units', cost: 25, price: 38, endStock: 55, low: 12, weight: 7, lot: 3),
  (name: 'Omo Detergent 1kg', category: 'Supplies', unit: 'units', cost: 130, price: 170, endStock: 16, low: 6, weight: 5, lot: 1),
  (name: 'Toilet Paper 4-roll', category: 'Supplies', unit: 'units', cost: 70, price: 95, endStock: 28, low: 8, weight: 5, lot: 1),
  (name: 'Charcoal Sack', category: 'Supplies', unit: 'units', cost: 330, price: 430, endStock: 3, low: 5, weight: 4, lot: 1),
  (name: 'Plastic Bags (100)', category: 'Supplies', unit: 'pack', cost: 45, price: 70, endStock: 12, low: 6, weight: 3, lot: 1),
  (name: 'Matches (10 pack)', category: 'Other', unit: 'units', cost: 12, price: 20, endStock: 4, low: 5, weight: 4, lot: 2),
  (name: 'Kerosene Stove', category: 'Equipment', unit: 'units', cost: 850, price: 1150, endStock: 3, low: 2, weight: 1, lot: 1),
];

const _customers = <({String name, String phone})>[
  (name: 'Almaz Tesfaye', phone: '+251 911 204 118'),
  (name: 'Dawit Bekele', phone: '+251 912 887 402'),
  (name: 'Hanna Girma', phone: '+251 913 550 976'),
  (name: 'Yonas Alemu', phone: '+251 914 331 208'),
  (name: 'Meseret Assefa', phone: '+251 915 742 663'),
  (name: 'Tigist Haile', phone: '+251 916 128 495'),
  (name: 'Selam Worku', phone: '+251 917 903 517'),
  (name: 'Bereket Tadesse', phone: '+251 918 645 730'),
  (name: 'Mulugeta Kebede', phone: '+251 919 470 285'),
  (name: 'Rahel Abebe', phone: '+251 910 336 941'),
];

const _days = 60;

/// Wipes every table and refills the database with ~two months of trading for
/// a fictional grocery store ("Ahavah"): catalogue, FIFO batches, sales,
/// credits both ways, repayments and expenses — enough for every screen and
/// chart to have something real-looking to draw. Deterministic, so repeated
/// runs produce the same screenshots.
Future<void> seedDemoData(Database db) async {
  final rnd = Random(20250817);
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  String iso(DateTime d) => d.toIso8601String();
  double round2(double v) => Money.round2(v);

  // ── Plan the sales in memory first, so opening stock can be derived from
  // what actually gets sold (sold + desired end stock = opening batch).
  final sold = List<double>.filled(_catalogue.length, 0);
  final totalWeight = _catalogue.fold<int>(0, (s, p) => s + p.weight);

  int pickProduct() {
    var roll = rnd.nextInt(totalWeight);
    for (var i = 0; i < _catalogue.length; i++) {
      roll -= _catalogue[i].weight;
      if (roll < 0) return i;
    }
    return _catalogue.length - 1;
  }

  final planned = <({DateTime at, List<({int idx, double qty})> lines})>[];
  for (var d = _days - 1; d >= 0; d--) {
    final day = today.subtract(Duration(days: d));
    final busy = day.weekday == DateTime.saturday || day.weekday == DateTime.sunday;
    var count = 4 + rnd.nextInt(busy ? 7 : 4);
    // Today is still in progress — a handful of sales, all in the past.
    if (d == 0) count = 6;

    for (var s = 0; s < count; s++) {
      DateTime at;
      if (d == 0) {
        at = now.subtract(Duration(minutes: 25 + s * 95));
        if (at.isBefore(day)) at = day.add(Duration(minutes: 5 + s));
      } else {
        at = day.add(Duration(
          hours: 8 + rnd.nextInt(11),
          minutes: rnd.nextInt(60),
        ));
      }

      final lineCount = 1 + rnd.nextInt(4);
      final picked = <int>{};
      final lines = <({int idx, double qty})>[];
      for (var l = 0; l < lineCount; l++) {
        final idx = pickProduct();
        if (!picked.add(idx)) continue;
        final p = _catalogue[idx];
        final qty = p.unit == 'units' || p.unit == 'pack'
            ? (p.lot + rnd.nextInt(3)).toDouble()
            : round2(p.lot * (0.5 + rnd.nextDouble()));
        sold[idx] += qty;
        lines.add((idx: idx, qty: qty));
      }
      if (lines.isNotEmpty) planned.add((at: at, lines: lines));
    }
  }

  await db.transaction((txn) async {
    for (final table in [
      T.saleItems, T.creditItems, T.creditPayments, T.stockMovements,
      T.productBatches, T.sales, T.credits, T.expenses, T.products,
      T.sendLog,
    ]) {
      await txn.delete(table);
    }
    // Keep the chosen theme and language — nothing to do with the shop's data.
    await txn.delete(
      T.appSettings,
      where: "key NOT IN ('theme_mode', 'locale')",
    );

    // ── Shop identity & pickers
    for (final e in {
      'store_name': 'Ahavah',
      'onboarded': '1',
      'custom_units': 'units\nkg\nlitre\npack',
      'custom_categories': 'Beverages\nIngredients\nFood\nSupplies\nEquipment\nOther',
      'backup_enabled': '1',
      // No recipient here: falls back to RECIEVER_MAIL_ADDRESSES from .env.
    }.entries) {
      await txn.insert(T.appSettings, {'key': e.key, 'value': e.value});
    }

    // ── Products + their opening batch (dated before the trading window)
    final opened = iso(today.subtract(const Duration(days: _days + 5)));
    final productIds = <int>[];
    for (var i = 0; i < _catalogue.length; i++) {
      final p = _catalogue[i];
      final received = round2(sold[i] + p.endStock);
      final id = await txn.insert(T.products, {
        'name': p.name,
        'category': p.category,
        'cost_price': p.cost,
        'selling_price': p.price,
        'stock_quantity': p.endStock,
        'low_stock_threshold': p.low,
        'unit': p.unit,
        'is_archived': 0,
        'created_at': opened,
        'updated_at': iso(now),
      });
      productIds.add(id);
      await txn.insert(T.productBatches, {
        'product_id': id,
        'cost_price': p.cost,
        'selling_price': p.price,
        'qty_received': received,
        'qty_remaining': p.endStock,
        'created_at': opened,
      });
      await txn.insert(T.stockMovements, {
        'product_id': id,
        'change': received,
        'reason': 'restock',
        'reference_id': null,
        'created_at': opened,
      });
    }

    // ── Sales, their lines and the credit records the unpaid ones create
    var creditSeq = 0;
    for (final sale in planned) {
      final at = iso(sale.at);
      var total = 0.0;
      for (final l in sale.lines) {
        total += _catalogue[l.idx].price * l.qty;
      }
      total = round2(total);

      // Most sales are cash; roughly one in eight goes on the book.
      final onCredit = rnd.nextInt(8) == 0;
      final customer = onCredit || rnd.nextInt(4) == 0
          ? _customers[rnd.nextInt(_customers.length)]
          : null;
      final paid = onCredit
          ? round2(total * (rnd.nextInt(3) * 0.25))
          : total;
      final balance = round2(total - paid);
      final status = balance <= 0
          ? 'paid'
          : (paid > 0 ? 'partial' : 'credit');

      final saleId = await txn.insert(T.sales, {
        'sale_date': at,
        'total_amount': total,
        'amount_paid': paid,
        'balance': balance,
        'payment_status': status,
        'customer_name': customer?.name,
        'customer_phone': customer?.phone,
        'note': null,
        'created_at': at,
      });

      for (final l in sale.lines) {
        final p = _catalogue[l.idx];
        await txn.insert(T.saleItems, {
          'sale_id': saleId,
          'product_id': productIds[l.idx],
          'product_name': p.name,
          'quantity': l.qty,
          'unit': p.unit,
          'unit_price': p.price,
          'line_total': round2(p.price * l.qty),
          'cogs': round2(p.cost * l.qty),
        });
        await txn.insert(T.stockMovements, {
          'product_id': productIds[l.idx],
          'change': -l.qty,
          'reason': 'sale',
          'reference_id': saleId,
          'created_at': at,
        });
      }

      if (balance > 0 && customer != null) {
        final creditId = await txn.insert(T.credits, {
          'customer_name': customer.name,
          'customer_phone': customer.phone,
          'sale_id': saleId,
          'source': 'sale',
          'direction': 'given',
          'original_amount': total,
          'amount_paid': paid,
          'balance': balance,
          'status': 'open',
          'note': null,
          'created_at': at,
          'updated_at': at,
        });
        for (final l in sale.lines) {
          final p = _catalogue[l.idx];
          await txn.insert(T.creditItems, {
            'credit_id': creditId,
            'product_id': productIds[l.idx],
            'product_name': p.name,
            'quantity': l.qty,
            'unit': p.unit,
            'unit_price': p.price,
            'line_total': round2(p.price * l.qty),
          });
        }
        await txn.insert(T.creditPayments, {
          'credit_id': creditId,
          'amount': balance,
          'payment_date': at,
          'kind': 'lent',
          'note': 'Goods taken on credit',
        });

        // Older debts get paid off (fully or in part) a few days later.
        creditSeq++;
        final age = today.difference(DateTime(sale.at.year, sale.at.month, sale.at.day)).inDays;
        if (age > 7 && creditSeq % 3 != 0) {
          final settle = creditSeq % 2 == 0;
          final pay = settle ? balance : round2(balance * 0.5);
          final payAt = iso(sale.at.add(Duration(days: 3 + rnd.nextInt(5))));
          final newPaid = round2(paid + pay);
          final newBalance = round2(total - newPaid);
          await txn.insert(T.creditPayments, {
            'credit_id': creditId,
            'amount': pay,
            'payment_date': payAt,
            'kind': 'payment',
            'note': settle ? 'Settled in full' : 'Part payment',
          });
          await txn.update(
            T.credits,
            {
              'amount_paid': newPaid,
              'balance': newBalance,
              'status': newBalance <= 0.001 ? 'settled' : 'open',
              'updated_at': payAt,
            },
            where: 'id = ?',
            whereArgs: [creditId],
          );
          await txn.update(
            T.sales,
            {
              'amount_paid': newPaid,
              'balance': newBalance,
              'payment_status': newBalance <= 0.001 ? 'paid' : 'partial',
            },
            where: 'id = ?',
            whereArgs: [saleId],
          );
        }
      }
    }

    // ── Money owed to suppliers and a couple of hand-written loans
    final manual = <({String name, String? phone, String dir, double amount, int daysAgo, String note})>[
      (name: 'Kebede Wholesale', phone: '+251 911 776 300', dir: 'taken', amount: 18500, daysAgo: 12, note: 'Oil & sugar delivery on account'),
      (name: 'Merkato Grain Depot', phone: '+251 912 010 664', dir: 'taken', amount: 9400, daysAgo: 5, note: 'Teff sack order'),
      (name: 'Selam Worku', phone: '+251 917 903 517', dir: 'given', amount: 2600, daysAgo: 9, note: 'Cash advance before payday'),
      (name: 'Mulugeta Kebede', phone: '+251 919 470 285', dir: 'given', amount: 4200, daysAgo: 21, note: 'Wedding order, paying weekly'),
    ];
    for (final m in manual) {
      final at = iso(today.subtract(Duration(days: m.daysAgo)).add(const Duration(hours: 10)));
      final creditId = await txn.insert(T.credits, {
        'customer_name': m.name,
        'customer_phone': m.phone,
        'sale_id': null,
        'source': 'manual',
        'direction': m.dir,
        'original_amount': m.amount,
        'amount_paid': 0,
        'balance': m.amount,
        'status': 'open',
        'note': m.note,
        'created_at': at,
        'updated_at': at,
      });
      await txn.insert(T.creditPayments, {
        'credit_id': creditId,
        'amount': m.amount,
        'payment_date': at,
        'kind': m.dir == 'given' ? 'lent' : 'borrowed',
        'note': m.note,
      });
    }
    // One of them has been chipping away at it.
    final weekly = await txn.query(
      T.credits,
      where: "customer_name = ? AND source = 'manual'",
      whereArgs: ['Mulugeta Kebede'],
      limit: 1,
    );
    if (weekly.isNotEmpty) {
      final id = weekly.first['id'] as int;
      var paidSoFar = 0.0;
      for (var w = 2; w >= 1; w--) {
        final at = iso(today.subtract(Duration(days: w * 7)).add(const Duration(hours: 16)));
        paidSoFar = round2(paidSoFar + 1000);
        await txn.insert(T.creditPayments, {
          'credit_id': id,
          'amount': 1000,
          'payment_date': at,
          'kind': 'payment',
          'note': 'Weekly instalment',
        });
        await txn.update(
          T.credits,
          {
            'amount_paid': paidSoFar,
            'balance': round2(4200 - paidSoFar),
            'status': 'open',
            'updated_at': at,
          },
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    }

    // ── Running costs
    final expenses = <({String title, String cat, double amount, int daysAgo, String? note})>[];
    for (var d = _days - 1; d >= 0; d--) {
      final day = today.subtract(Duration(days: d));
      if (day.day == 1) {
        expenses.add((title: 'Shop rent', cat: 'Rent', amount: 8500, daysAgo: d, note: 'Monthly rent, Bole branch'));
      }
      if (d % 14 == 3) {
        expenses.add((title: 'Electricity & water', cat: 'Utilities', amount: 780 + rnd.nextInt(500).toDouble(), daysAgo: d, note: null));
      }
      if (d % 15 == 1) {
        expenses.add((title: 'Shop assistant wage', cat: 'Staff', amount: 3500, daysAgo: d, note: 'Two weeks'));
      }
      // Goods bought for resale are already counted as COGS on each sale, so
      // only the odd top-up buy is logged as an expense here.
      if (d % 20 == 2) {
        expenses.add((title: 'Stock top-up', cat: 'Inventory', amount: 1500 + rnd.nextInt(1500).toDouble(), daysAgo: d, note: 'Merkato run'));
      }
      if (d % 6 == 4) {
        expenses.add((title: 'Packaging & bags', cat: 'Supplies', amount: 240 + rnd.nextInt(260).toDouble(), daysAgo: d, note: null));
      }
      if (d % 11 == 5) {
        expenses.add((title: 'Bajaj transport', cat: 'Other', amount: 150 + rnd.nextInt(200).toDouble(), daysAgo: d, note: 'Delivery to customer'));
      }
    }
    // Something for today, so the dashboard's expense tile isn't empty.
    expenses.add((title: 'Mobile card', cat: 'Other', amount: 100, daysAgo: 0, note: null));
    expenses.add((title: 'Ice for the cooler', cat: 'Supplies', amount: 180, daysAgo: 0, note: null));

    for (final e in expenses) {
      final at = e.daysAgo == 0
          ? iso(now.subtract(const Duration(hours: 2)).isBefore(today)
              ? today.add(const Duration(minutes: 20))
              : now.subtract(const Duration(hours: 2)))
          : iso(today.subtract(Duration(days: e.daysAgo)).add(const Duration(hours: 11)));
      await txn.insert(T.expenses, {
        'title': e.title,
        'category': e.cat,
        'amount': round2(e.amount),
        'expense_date': at,
        'note': e.note,
        'created_at': at,
      });
    }

    // ── A fresh delivery on a few lines, so batch history has more than one
    // lot and the newest costs differ from the opening ones.
    final restocked = {0, 4, 14, 15, 16};
    final restockAt = iso(today.subtract(const Duration(days: 2)).add(const Duration(hours: 9)));
    for (final i in restocked) {
      final p = _catalogue[i];
      final qty = (p.endStock * 0.6).roundToDouble();
      await txn.insert(T.productBatches, {
        'product_id': productIds[i],
        'cost_price': round2(p.cost * 1.08),
        'selling_price': round2(p.price * 1.08),
        'qty_received': qty,
        'qty_remaining': qty,
        'created_at': restockAt,
      });
      await txn.insert(T.stockMovements, {
        'product_id': productIds[i],
        'change': qty,
        'reason': 'restock',
        'reference_id': null,
        'created_at': restockAt,
      });
      await txn.update(
        T.products,
        {'stock_quantity': p.endStock + qty, 'updated_at': restockAt},
        where: 'id = ?',
        whereArgs: [productIds[i]],
      );
    }
  });
}
