# Judah — Flutter + SQLite Implementation Guide

**Audience:** This document is written as a build specification for an AI coding model (or developer). Follow it top to bottom. Every feature includes a **design plan**, the **data model**, **database operations**, **state management (Riverpod)**, **UI**, and **animations**. Code is illustrative and consistent across sections — model field names, table columns, and method signatures are designed to line up.

**App:** Judah — an offline-first store management app (stock, sales, credit, expenses, dashboard, reports) using a local embedded SQLite database.

---

## 0. How to use this document (instructions for the building model)

1. Read sections 1–7 first. They define the stack, folder layout, database, state pattern, animation system, and theme. **Do not skip them** — every feature in section 8 depends on these foundations.
2. Build in the order given in **Section 10 (Build Order Checklist)**. Foundations before features; products before sales; sales before credit/dashboard/reports.
3. Keep all database writes that touch more than one table inside a single SQLite transaction (e.g. a sale must update `sales`, `sale_items`, `products`, and possibly `credits` atomically).
4. Treat money as a stored `REAL` but always format for display through the shared `Money` helper. Treat all dates as ISO-8601 strings in the DB.
5. When a code block says `// ...`, implement the obvious remainder following the established pattern.

---

## 1. Tech stack & dependencies

| Concern | Choice | Why |
|---|---|---|
| Framework | Flutter (SDK `^3.7.0`) | Cross-platform, single codebase |
| Local DB | `sqflite` + `path` | Embedded SQLite, no server, offline-first |
| State management | `flutter_riverpod` (3.x) | Compile-safe DI, async state, testable |
| Charts | `fl_chart` | Dashboard & report visualisations |
| Formatting | `intl` | Currency & date formatting |
| Notifications | `flutter_local_notifications` | System-level low-stock alerts (optional) |
| IDs/util | `uuid` (optional) | Only if you prefer string IDs; this guide uses INTEGER auto-increment |

Add packages with `flutter pub add` so you always pull current versions:

```bash
flutter pub add sqflite path path_provider flutter_riverpod intl fl_chart flutter_local_notifications
```

Resulting `pubspec.yaml` dependencies (versions are indicative — `pub add` will set current ones):

```yaml
environment:
  sdk: ^3.7.0

dependencies:
  flutter:
    sdk: flutter
  sqflite: ^2.4.0
  path: ^1.9.0
  path_provider: ^2.1.0
  flutter_riverpod: ^3.3.2
  intl: ^0.20.0
  fl_chart: ^0.69.0
  flutter_local_notifications: ^18.0.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0
```

> **Riverpod 3 note:** This guide uses the hand-written `Notifier` / `AsyncNotifier` API (no code generation) so the instructions are explicit and dependency-light. In Riverpod 3 the family variants are unified under `Notifier`/`AsyncNotifier`.

---

## 2. Architecture & folder structure

Use a **layered architecture**: `data` (SQLite + repositories) → `application` (Riverpod state/notifiers) → `presentation` (screens, widgets, animations). Group by feature.

```
lib/
├── main.dart
├── app.dart                      # MaterialApp, theme, routes, ProviderScope
├── core/
│   ├── db/
│   │   ├── database_helper.dart   # opens DB, creates schema, migrations
│   │   └── tables.dart            # table/column name constants
│   ├── theme/
│   │   ├── app_theme.dart
│   │   └── app_colors.dart
│   ├── utils/
│   │   ├── money.dart             # currency formatting
│   │   ├── dates.dart             # date formatting/parsing
│   │   └── result.dart            # Result<T> for error handling
│   ├── widgets/                   # shared widgets
│   │   ├── primary_button.dart
│   │   ├── empty_state.dart
│   │   └── app_card.dart
│   └── animations/                # reusable animation widgets
│       ├── fade_slide_in.dart
│       ├── animated_count.dart
│       ├── pulse.dart
│       └── page_transitions.dart
├── features/
│   ├── products/
│   │   ├── data/product.dart            # model
│   │   ├── data/product_repository.dart # DB CRUD
│   │   ├── application/product_providers.dart
│   │   └── presentation/...             # screens & widgets
│   ├── sales/
│   ├── credit/
│   ├── expenses/
│   ├── dashboard/
│   └── reports/
└── shared/
    └── models/...                 # cross-feature value types if needed
```

**Rules**

- Presentation never touches `sqflite` directly. It talks to Riverpod providers; providers talk to repositories; repositories talk to the DB.
- One repository per feature. Each repository receives the shared `Database` instance.
- Models are immutable (`final` fields) with `fromMap` / `toMap` / `copyWith`.

---

## 3. App-wide conventions

**Money** (`core/utils/money.dart`) — store as `REAL`, format for display. Replace the symbol/locale to suit the store.

```dart
import 'package:intl/intl.dart';

class Money {
  static final _fmt = NumberFormat.currency(locale: 'en_US', symbol: '\$');
  static String format(num value) => _fmt.format(value);
  static double round2(num v) => (v * 100).roundToDouble() / 100;
}
```

**Dates** (`core/utils/dates.dart`) — store ISO-8601 strings.

```dart
import 'package:intl/intl.dart';

class Dates {
  static String nowIso() => DateTime.now().toIso8601String();
  static DateTime parse(String iso) => DateTime.parse(iso);
  static String pretty(String iso) => DateFormat('MMM d, y').format(DateTime.parse(iso));
  static String startOfDayIso(DateTime d) => DateTime(d.year, d.month, d.day).toIso8601String();
}
```

**Result type** (`core/utils/result.dart`) — for predictable error handling in the UI.

```dart
sealed class Result<T> {
  const Result();
}
class Ok<T> extends Result<T> {
  final T value;
  const Ok(this.value);
}
class Err<T> extends Result<T> {
  final String message;
  const Err(this.message);
}
```

---

## 4. Database design (the single source of truth)

### 4.1 Entity overview

```
products ──< sale_items >── sales ──(optional)── credits ──< credit_payments
   │                                                  
   └──< stock_movements                               
expenses (standalone)
```

- A **sale** is one transaction. It has many **sale_items** (line items).
- Each sale item decrements a **product**'s stock and writes a **stock_movement** for audit.
- A credit **sale** also creates a **credit** ledger row. A **manual credit** creates a credit row with `sale_id = NULL`.
- Repayments are recorded in **credit_payments** and update the parent credit's balance/status.

### 4.2 Schema

`core/db/tables.dart` — keep all names in constants to avoid typos:

```dart
class T {
  static const products = 'products';
  static const sales = 'sales';
  static const saleItems = 'sale_items';
  static const expenses = 'expenses';
  static const credits = 'credits';
  static const creditPayments = 'credit_payments';
  static const stockMovements = 'stock_movements';
}
```

Schema DDL (executed in `onCreate`):

```sql
CREATE TABLE products (
  id                 INTEGER PRIMARY KEY AUTOINCREMENT,
  name               TEXT    NOT NULL,
  category           TEXT,
  cost_price         REAL    NOT NULL DEFAULT 0,
  selling_price      REAL    NOT NULL DEFAULT 0,
  stock_quantity     INTEGER NOT NULL DEFAULT 0,
  low_stock_threshold INTEGER NOT NULL DEFAULT 5,
  is_archived        INTEGER NOT NULL DEFAULT 0,
  created_at         TEXT    NOT NULL,
  updated_at         TEXT    NOT NULL
);

CREATE TABLE sales (
  id             INTEGER PRIMARY KEY AUTOINCREMENT,
  sale_date      TEXT    NOT NULL,
  total_amount   REAL    NOT NULL,
  amount_paid    REAL    NOT NULL DEFAULT 0,
  balance        REAL    NOT NULL DEFAULT 0,      -- total_amount - amount_paid
  payment_status TEXT    NOT NULL,                -- 'paid' | 'partial' | 'credit'
  customer_name  TEXT,
  customer_phone TEXT,
  note           TEXT,
  created_at     TEXT    NOT NULL
);

CREATE TABLE sale_items (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  sale_id      INTEGER NOT NULL,
  product_id   INTEGER NOT NULL,
  product_name TEXT    NOT NULL,                  -- snapshot at sale time
  quantity     INTEGER NOT NULL,
  unit_price   REAL    NOT NULL,                  -- snapshot
  line_total   REAL    NOT NULL,
  FOREIGN KEY (sale_id)    REFERENCES sales(id)    ON DELETE CASCADE,
  FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE RESTRICT
);

CREATE TABLE expenses (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  title        TEXT    NOT NULL,
  category     TEXT,
  amount       REAL    NOT NULL,
  expense_date TEXT    NOT NULL,
  note         TEXT,
  created_at   TEXT    NOT NULL
);

CREATE TABLE credits (
  id              INTEGER PRIMARY KEY AUTOINCREMENT,
  customer_name   TEXT    NOT NULL,
  customer_phone  TEXT,
  sale_id         INTEGER,                         -- NULL for manual credit
  source          TEXT    NOT NULL,                -- 'sale' | 'manual'
  original_amount REAL    NOT NULL,
  amount_paid     REAL    NOT NULL DEFAULT 0,
  balance         REAL    NOT NULL,                -- original_amount - amount_paid
  status          TEXT    NOT NULL,                -- 'open' | 'settled'
  note            TEXT,
  created_at      TEXT    NOT NULL,
  updated_at      TEXT    NOT NULL,
  FOREIGN KEY (sale_id) REFERENCES sales(id) ON DELETE SET NULL
);

CREATE TABLE credit_payments (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  credit_id    INTEGER NOT NULL,
  amount       REAL    NOT NULL,
  payment_date TEXT    NOT NULL,
  FOREIGN KEY (credit_id) REFERENCES credits(id) ON DELETE CASCADE
);

CREATE TABLE stock_movements (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  product_id   INTEGER NOT NULL,
  change       INTEGER NOT NULL,                  -- negative = sale, positive = restock
  reason       TEXT    NOT NULL,                  -- 'sale' | 'restock' | 'adjustment'
  reference_id INTEGER,                           -- e.g. sale_id
  created_at   TEXT    NOT NULL,
  FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
);

CREATE INDEX idx_sale_items_sale   ON sale_items(sale_id);
CREATE INDEX idx_sale_items_prod   ON sale_items(product_id);
CREATE INDEX idx_sales_date        ON sales(sale_date);
CREATE INDEX idx_expenses_date     ON expenses(expense_date);
CREATE INDEX idx_credits_status    ON credits(status);
```

### 4.3 DatabaseHelper

`core/db/database_helper.dart` — a singleton that opens the DB, enables foreign keys, creates the schema, and hosts migrations.

```dart
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const _dbName = 'judah.db';
  static const _dbVersion = 1;

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        for (final stmt in _ddl) {
          await db.execute(stmt);
        }
      },
      onUpgrade: (db, oldV, newV) async {
        // Add ALTER TABLE / new CREATE TABLE statements per version here.
      },
    );
  }

  // Split the SQL from section 4.2 into individual statements in this list.
  static final List<String> _ddl = [ /* products, sales, ... , indexes */ ];
}
```

> **Implementation note:** paste each `CREATE TABLE` / `CREATE INDEX` from 4.2 as a separate string in `_ddl`. `db.execute` runs one statement at a time.

---

## 5. State management strategy (Riverpod 3.x)

### 5.1 The three provider tiers

1. **Database provider** — exposes the open `Database`.
2. **Repository providers** — one per feature, depend on the database provider.
3. **State notifiers** — `AsyncNotifier`s that load lists and expose mutation methods; the UI watches these. Derived/computed providers (dashboard totals, reports) read from repositories.

```dart
// core/db/db_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';

final databaseProvider = FutureProvider<Database>((ref) async {
  return DatabaseHelper.instance.database;
});
```

### 5.2 Standard list-notifier pattern (reuse for every feature)

Every list screen follows this shape. Example shown fully for products; replicate it for sales, expenses, credits.

```dart
// features/products/application/product_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/product.dart';
import '../data/product_repository.dart';
import '../../../core/db/db_providers.dart';

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  final dbAsync = ref.watch(databaseProvider);
  final db = dbAsync.requireValue; // safe once DB has loaded (gate in app.dart)
  return ProductRepository(db);
});

// The list of products as async state.
final productListProvider =
    AsyncNotifierProvider<ProductListNotifier, List<Product>>(
  ProductListNotifier.new,
);

class ProductListNotifier extends AsyncNotifier<List<Product>> {
  ProductRepository get _repo => ref.read(productRepositoryProvider);

  @override
  Future<List<Product>> build() => _repo.getAll();

  Future<void> add(Product p) async {
    await _repo.insert(p);
    ref.invalidateSelf();              // re-runs build()
    await future;                       // wait for refreshed state
  }

  Future<void> update(Product p) async {
    await _repo.update(p);
    ref.invalidateSelf();
    await future;
  }

  Future<void> archive(int id) async {
    await _repo.archive(id);
    ref.invalidateSelf();
    await future;
  }
}
```

The UI watches it with `ref.watch(productListProvider)` and renders `.when(data:, loading:, error:)`. Mutations call `ref.read(productListProvider.notifier).add(...)`.

### 5.3 Derived/computed providers

For low-stock items, dashboard totals, and reports, expose **computed** providers so the UI stays declarative:

```dart
final lowStockProductsProvider = Provider<List<Product>>((ref) {
  final products = ref.watch(productListProvider).valueOrNull ?? const [];
  return products.where((p) => p.stockQuantity <= p.lowStockThreshold && !p.isArchived).toList();
});

final lowStockCountProvider = Provider<int>((ref) => ref.watch(lowStockProductsProvider).length);
```

### 5.4 Cross-feature invalidation

A sale changes products *and* (maybe) credits *and* dashboard numbers. After committing a sale, invalidate the affected providers so every screen refreshes:

```dart
ref.invalidate(productListProvider);
ref.invalidate(salesListProvider);
ref.invalidate(creditListProvider);
ref.invalidate(dashboardSummaryProvider);
```

Centralise this in the sales notifier's `recordSale` method so callers don't have to remember.

### 5.5 App startup gate

In `app.dart`, wrap the app so the DB is ready before any repository provider is read:

```dart
class App extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(databaseProvider);
    return MaterialApp(
      theme: AppTheme.light,
      home: db.when(
        data: (_) => const HomeShell(),
        loading: () => const SplashScreen(),
        error: (e, _) => ErrorScreen(message: '$e'),
      ),
    );
  }
}
```

---

## 6. Animation system

Define a small set of **reusable animation widgets** so feature code stays clean and motion is consistent. Keep durations in one place.

```dart
// core/animations/motion.dart
class Motion {
  static const fast = Duration(milliseconds: 180);
  static const base = Duration(milliseconds: 280);
  static const slow = Duration(milliseconds: 450);
  static const curve = Curves.easeOutCubic;
}
```

### 6.1 Entrance animation — `FadeSlideIn`

Used for cards/list items appearing. Combine with a staggered delay by index.

```dart
// core/animations/fade_slide_in.dart
import 'package:flutter/material.dart';
import 'motion.dart';

class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  const FadeSlideIn({super.key, required this.child, this.delay = Duration.zero});

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: Motion.base);
  late final Animation<double> _fade =
      CurvedAnimation(parent: _c, curve: Motion.curve);
  late final Animation<Offset> _slide =
      Tween(begin: const Offset(0, .08), end: Offset.zero).animate(_fade);

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () { if (mounted) _c.forward(); });
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _fade, child: SlideTransition(position: _slide, child: widget.child));
}
```

Usage in a list:

```dart
itemBuilder: (_, i) => FadeSlideIn(
  delay: Duration(milliseconds: 40 * i),
  child: ProductTile(product: items[i]),
),
```

### 6.2 Animated number — `AnimatedCount`

For dashboard metrics that count up when they change.

```dart
// core/animations/animated_count.dart
import 'package:flutter/material.dart';
import '../utils/money.dart';
import 'motion.dart';

class AnimatedCount extends StatelessWidget {
  final num value;
  final bool money;
  final TextStyle? style;
  const AnimatedCount({super.key, required this.value, this.money = false, this.style});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: Motion.slow,
      curve: Motion.curve,
      builder: (_, v, __) => Text(
        money ? Money.format(v) : v.toStringAsFixed(0),
        style: style,
      ),
    );
  }
}
```

### 6.3 Attention pulse — `Pulse`

Wrap low-stock badges so they gently pulse to draw the eye.

```dart
// core/animations/pulse.dart
import 'package:flutter/material.dart';

class Pulse extends StatefulWidget {
  final Widget child;
  final bool active;
  const Pulse({super.key, required this.child, this.active = true});
  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;
    return ScaleTransition(
      scale: Tween(begin: 0.96, end: 1.06).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: widget.child,
    );
  }
}
```

### 6.4 Other motion to apply

- **List add/remove:** use `AnimatedList` or wrap tiles in `AnimatedSwitcher` keyed by id so deletes fade out.
- **Stock change feedback:** wrap the stock number in `AnimatedSwitcher` (slide/fade) so the new value animates in after a sale.
- **Page transitions:** custom `PageRouteBuilder` with a shared fade-through (see `core/animations/page_transitions.dart`).
- **Hero:** tag product image/name with `Hero(tag: 'product-$id')` between list and detail.
- **Loading:** shimmer placeholder cards while `AsyncValue` is loading (a simple animated gradient container).
- **Success:** a brief scale-in check icon on a completed sale.

> **Performance rule:** dispose every `AnimationController`. Prefer implicit animations (`TweenAnimationBuilder`, `AnimatedSwitcher`, `AnimatedContainer`) where possible; reserve explicit controllers for looping/staggered motion.

---

## 7. Theming & design system

`core/theme/app_colors.dart` and `app_theme.dart`. Define semantic colors: primary, surface, success (paid), warning (low stock), danger (credit owed). Use Material 3.

```dart
// core/theme/app_theme.dart
import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B5E20)),
        cardTheme: const CardThemeData(elevation: 0, margin: EdgeInsets.zero),
        inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
      );
}
```

Semantic status colors used across features:
- **Paid / in-stock:** green
- **Low stock / partial payment:** amber
- **Credit owed / out of stock:** red

---

## 8. Feature implementations

Each feature below is self-contained: **Design plan → Model → Repository (DB) → State → UI → Animations.**

---

### 8.1 Products & Stock

**Design plan**
- Screens: Product List (searchable, shows stock + low-stock badge), Add/Edit Product form, Product Detail (with stock history and a "Restock" action).
- A product holds name, category, cost & selling price, stock quantity, and a low-stock threshold.
- Stock is only ever changed through controlled operations (sale = decrement, restock = increment, adjustment = manual) and every change writes a `stock_movements` row.
- Deleting is a soft **archive** (`is_archived = 1`) to preserve historical sale references.

**Model** — `features/products/data/product.dart`

```dart
class Product {
  final int? id;
  final String name;
  final String? category;
  final double costPrice;
  final double sellingPrice;
  final int stockQuantity;
  final int lowStockThreshold;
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
        stockQuantity: m['stock_quantity'] as int,
        lowStockThreshold: m['low_stock_threshold'] as int,
        isArchived: (m['is_archived'] as int) == 1,
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
      );

  Product copyWith({ /* mirror all fields */ }) => /* ... */;
}
```

**Repository** — `features/products/data/product_repository.dart`

```dart
import 'package:sqflite/sqflite.dart';
import '../../../core/db/tables.dart';
import '../../../core/utils/dates.dart';
import 'product.dart';

class ProductRepository {
  final Database db;
  ProductRepository(this.db);

  Future<List<Product>> getAll({bool includeArchived = false}) async {
    final rows = await db.query(
      T.products,
      where: includeArchived ? null : 'is_archived = 0',
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<Product?> getById(int id) async {
    final rows = await db.query(T.products, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Product.fromMap(rows.first);
  }

  Future<int> insert(Product p) => db.insert(T.products, p.toMap()..remove('id'));

  Future<void> update(Product p) => db.update(
        T.products, p.toMap(), where: 'id = ?', whereArgs: [p.id]);

  Future<void> archive(int id) => db.update(
        T.products, {'is_archived': 1, 'updated_at': Dates.nowIso()},
        where: 'id = ?', whereArgs: [id]);

  /// Increment stock (restock) and log a movement, atomically.
  Future<void> restock(int productId, int qty) async {
    await db.transaction((txn) async {
      await txn.rawUpdate(
        'UPDATE ${T.products} SET stock_quantity = stock_quantity + ?, updated_at = ? WHERE id = ?',
        [qty, Dates.nowIso(), productId],
      );
      await txn.insert(T.stockMovements, {
        'product_id': productId, 'change': qty, 'reason': 'restock',
        'reference_id': null, 'created_at': Dates.nowIso(),
      });
    });
  }
}
```

**State** — use the standard `AsyncNotifier` pattern from 5.2 (`productListProvider`, `ProductListNotifier`). Add a `restock` method that calls `_repo.restock` then `invalidateSelf()`.

**UI**
- `ProductListScreen`: `ListView.builder` of `ProductTile`s wrapped in `FadeSlideIn`; search field filters in-memory; FAB → `ProductFormScreen`. Each tile shows name, price (`Money.format`), and a stock chip. If `isLowStock`, render the chip inside `Pulse` with the amber/red color.
- `ProductFormScreen`: validated `TextFormField`s for name, prices (numeric), stock, threshold. On save, build a `Product` (set `createdAt`/`updatedAt`) and call notifier `add`/`update`.
- `ProductDetailScreen`: shows details + a "Restock" dialog + list of recent `stock_movements`.

**Animations**: staggered `FadeSlideIn` entrance; `Pulse` low-stock chip; `AnimatedSwitcher` on the stock number so it animates after restock/sale; `Hero` on name between list and detail.

---

### 8.2 Sales & automatic stock reduction

**Design plan**
- A **New Sale** screen: pick products into a cart (each line = product + quantity, price defaults to `sellingPrice` but is editable), see a running total.
- Choose payment: **Paid in full**, **Partial** (enter amount paid; remainder becomes credit), or **Credit** (nothing paid now). Partial/Credit require a customer name.
- On confirm, run **one DB transaction** that: inserts the `sales` row, inserts each `sale_items` row, **decrements each product's stock**, writes `stock_movements`, and—if not fully paid—creates a `credits` row.
- Guard against overselling: block (or warn) if `quantity > stock_quantity`.

**Models** — `Sale`, `SaleItem` (snapshots `product_name`/`unit_price` so historical sales stay correct even if the product later changes).

```dart
enum PaymentStatus { paid, partial, credit }

class SaleItemDraft { // used while building the cart
  final Product product;
  final int quantity;
  final double unitPrice;
  SaleItemDraft(this.product, this.quantity, this.unitPrice);
  double get lineTotal => unitPrice * quantity;
}
```

**Repository (the critical transaction)** — `features/sales/data/sale_repository.dart`

```dart
class SaleRepository {
  final Database db;
  SaleRepository(this.db);

  /// Records a sale atomically: sale + items + stock decrement + movements + optional credit.
  Future<int> recordSale({
    required List<SaleItemDraft> items,
    required double amountPaid,
    required PaymentStatus status,
    String? customerName,
    String? customerPhone,
    String? note,
  }) async {
    final now = Dates.nowIso();
    final total = items.fold<double>(0, (s, it) => s + it.lineTotal);
    final balance = Money.round2(total - amountPaid);

    return db.transaction<int>((txn) async {
      // 1. Validate stock inside the transaction.
      for (final it in items) {
        final row = await txn.query(T.products,
            columns: ['stock_quantity'], where: 'id = ?', whereArgs: [it.product.id], limit: 1);
        final stock = row.first['stock_quantity'] as int;
        if (it.quantity > stock) {
          throw Exception('Not enough stock for ${it.product.name} (have $stock, need ${it.quantity})');
        }
      }

      // 2. Insert the sale.
      final saleId = await txn.insert(T.sales, {
        'sale_date': now, 'total_amount': total, 'amount_paid': amountPaid,
        'balance': balance, 'payment_status': status.name,
        'customer_name': customerName, 'customer_phone': customerPhone,
        'note': note, 'created_at': now,
      });

      // 3. Insert items, decrement stock, log movements.
      for (final it in items) {
        await txn.insert(T.saleItems, {
          'sale_id': saleId, 'product_id': it.product.id,
          'product_name': it.product.name, 'quantity': it.quantity,
          'unit_price': it.unitPrice, 'line_total': it.lineTotal,
        });
        await txn.rawUpdate(
          'UPDATE ${T.products} SET stock_quantity = stock_quantity - ?, updated_at = ? WHERE id = ?',
          [it.quantity, now, it.product.id],
        );
        await txn.insert(T.stockMovements, {
          'product_id': it.product.id, 'change': -it.quantity,
          'reason': 'sale', 'reference_id': saleId, 'created_at': now,
        });
      }

      // 4. If money is still owed, open a credit ledger entry.
      if (status != PaymentStatus.paid && balance > 0) {
        await txn.insert(T.credits, {
          'customer_name': customerName ?? 'Walk-in',
          'customer_phone': customerPhone, 'sale_id': saleId, 'source': 'sale',
          'original_amount': total, 'amount_paid': amountPaid, 'balance': balance,
          'status': 'open', 'note': note, 'created_at': now, 'updated_at': now,
        });
      }
      return saleId;
    });
  }

  Future<List<Map<String, Object?>>> recentSales({int limit = 50}) =>
      db.query(T.sales, orderBy: 'sale_date DESC', limit: limit);
}
```

**State** — `salesListProvider` (AsyncNotifier loading recent sales). The cart is its own `Notifier<List<SaleItemDraft>>` (`cartProvider`) with `addItem`, `updateQty`, `removeItem`, `clear`, and a computed `cartTotalProvider`. The notifier's `submit` calls `recordSale`, then invalidates products, sales, credits, and dashboard providers (Section 5.4).

```dart
final cartProvider = NotifierProvider<CartNotifier, List<SaleItemDraft>>(CartNotifier.new);

class CartNotifier extends Notifier<List<SaleItemDraft>> {
  @override
  List<SaleItemDraft> build() => [];
  void addItem(Product p, int qty) =>
      state = [...state, SaleItemDraft(p, qty, p.sellingPrice)];
  void clear() => state = [];
  // updateQty, removeItem ...
}

final cartTotalProvider = Provider<double>((ref) =>
    ref.watch(cartProvider).fold(0.0, (s, it) => s + it.lineTotal));
```

**UI**
- `NewSaleScreen`: top = product picker (search + tap to add, qty stepper); middle = cart list (`AnimatedList` so added lines slide in, removed lines slide out); bottom sticky bar = total + "Charge" button.
- Payment sheet (modal bottom sheet): segmented control Paid / Partial / Credit; amount-paid field for Partial; customer fields for Partial/Credit; live "Change/Balance" readout.
- On success: clear cart, show a success animation, pop. Catch the "not enough stock" exception and show a SnackBar.

**Animations**: cart `AnimatedList` insert/remove; the running total uses `AnimatedCount`; success check-mark scales in (`ScaleTransition`); after returning to product list, affected stock numbers animate via their `AnimatedSwitcher`.

---

### 8.3 Low-stock notifications

**Design plan**
Two complementary layers:
1. **In-app (always on):** the `lowStockProductsProvider` (Section 5.3) drives a badge on the app bar / dashboard card and a dedicated "Low stock" list. This needs no OS permissions and updates reactively whenever stock changes.
2. **System notification (optional):** after a sale (or app launch), if any product crossed its threshold, fire a local notification via `flutter_local_notifications`.

**Logic for "just crossed" detection** — only notify when stock *transitions* to low (to avoid spamming on every sale). Compare pre- and post-sale stock for items in the sale:

```dart
// inside the sales notifier, after recordSale succeeds:
for (final it in items) {
  final before = it.product.stockQuantity;
  final after = before - it.quantity;
  final justCrossed = before > it.product.lowStockThreshold &&
                      after <= it.product.lowStockThreshold;
  if (justCrossed) {
    await LowStockNotifier.show(it.product.name, after);
  }
}
```

**System notification helper** — `features/products/application/low_stock_notifier.dart`

```dart
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LowStockNotifier {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(const InitializationSettings(android: android, iOS: ios));
  }

  static Future<void> show(String productName, int remaining) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails('low_stock', 'Low stock alerts',
          importance: Importance.high, priority: Priority.high),
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.show(productName.hashCode, 'Low stock',
        '$productName is running low ($remaining left)', details);
  }
}
```

Call `LowStockNotifier.init()` in `main()` after `WidgetsFlutterBinding.ensureInitialized()`. On Android 13+ request the notification permission once.

**UI**
- App bar badge: a bell icon with a count from `lowStockCountProvider`, badge inside `Pulse` when count > 0.
- `LowStockScreen`: list of low/out-of-stock products with a quick "Restock" action.

**Animations**: pulsing badge; list items `FadeSlideIn`; restock removes the item with an `AnimatedSwitcher` fade-out as it leaves the low-stock set.

---

### 8.4 Payment tracking (full payment vs credited)

**Design plan**
Payment is captured *at sale time* (Section 8.2) but this section defines the rules and the views that summarise it.

- **Paid:** `amount_paid == total`, `balance == 0`, `payment_status = 'paid'`. Counts fully toward revenue/cash received.
- **Partial:** `0 < amount_paid < total`. A credit row holds the remaining `balance`.
- **Credit:** `amount_paid == 0`. Full `total` becomes the credit balance.
- "Money received" for cash-flow = sum of `amount_paid` across sales **plus** repayments recorded in `credit_payments`. "Revenue (accrual)" = sum of `total_amount`. Keep these two distinct in reports.

**Repository helpers** — `features/sales/data/payment_queries.dart`

```dart
Future<double> cashReceivedBetween(Database db, String fromIso, String toIso) async {
  final paidOnSales = Sqflite.firstIntValue(await db.rawQuery(
    'SELECT COALESCE(SUM(amount_paid),0) FROM ${T.sales} WHERE sale_date BETWEEN ? AND ?',
    [fromIso, toIso]))!.toDouble();
  final repayments = Sqflite.firstIntValue(await db.rawQuery(
    'SELECT COALESCE(SUM(amount),0) FROM ${T.creditPayments} WHERE payment_date BETWEEN ? AND ?',
    [fromIso, toIso]))!.toDouble();
  return paidOnSales + repayments;
}
```

> Use `rawQuery` with `SUM` and read with care: for REAL sums prefer `(rows.first.values.first as num).toDouble()` rather than `firstIntValue` (which truncates). The snippet shows structure — implement the REAL-safe read.

**UI**
- On each sale row: a colored status chip (green paid / amber partial / red credit) and the balance if any.
- A "Payments" summary card on the dashboard: cash received today, outstanding total.

**Animations**: status chips fade/scale in; the outstanding-total figure uses `AnimatedCount`.

---

### 8.5 Credit management (incl. manual credit adding)

**Design plan**
- A **Credit (Receivables) screen** listing all open credits grouped/sortable by customer, each showing original amount, paid, and outstanding balance, with a status chip (open/settled).
- **Record a repayment:** opens a sheet to enter an amount; writes to `credit_payments` and updates the parent credit's `amount_paid`, `balance`, and `status` (settle when balance hits 0) — atomically.
- **Manual credit adding:** a form to create a credit not tied to a sale (`source = 'manual'`, `sale_id = NULL`).
- Optionally show a per-customer rollup (total owed across credits).

**Model** — `features/credit/data/credit.dart`

```dart
class Credit {
  final int? id;
  final String customerName;
  final String? customerPhone;
  final int? saleId;          // null for manual
  final String source;        // 'sale' | 'manual'
  final double originalAmount;
  final double amountPaid;
  final double balance;
  final String status;        // 'open' | 'settled'
  final String? note;
  final String createdAt;
  final String updatedAt;
  // toMap / fromMap / copyWith following the Product pattern
  bool get isSettled => status == 'settled';
}
```

**Repository** — `features/credit/data/credit_repository.dart`

```dart
class CreditRepository {
  final Database db;
  CreditRepository(this.db);

  Future<List<Credit>> getAll({bool openOnly = false}) async {
    final rows = await db.query(T.credits,
        where: openOnly ? "status = 'open'" : null,
        orderBy: "status ASC, updated_at DESC");
    return rows.map(Credit.fromMap).toList();
  }

  /// Manual credit (no sale).
  Future<int> addManual({
    required String customerName, String? phone,
    required double amount, String? note,
  }) {
    final now = Dates.nowIso();
    return db.insert(T.credits, {
      'customer_name': customerName, 'customer_phone': phone,
      'sale_id': null, 'source': 'manual',
      'original_amount': amount, 'amount_paid': 0, 'balance': amount,
      'status': 'open', 'note': note, 'created_at': now, 'updated_at': now,
    });
  }

  /// Record a repayment atomically; settle when fully paid.
  Future<void> recordRepayment(int creditId, double amount) async {
    final now = Dates.nowIso();
    await db.transaction((txn) async {
      final rows = await txn.query(T.credits, where: 'id = ?', whereArgs: [creditId], limit: 1);
      if (rows.isEmpty) throw Exception('Credit not found');
      final c = Credit.fromMap(rows.first);
      final newPaid = Money.round2(c.amountPaid + amount);
      final newBalance = Money.round2(c.originalAmount - newPaid);
      if (amount <= 0) throw Exception('Amount must be positive');
      if (newBalance < -0.001) throw Exception('Payment exceeds balance');

      await txn.insert(T.creditPayments, {
        'credit_id': creditId, 'amount': amount, 'payment_date': now,
      });
      await txn.update(T.credits, {
        'amount_paid': newPaid, 'balance': newBalance < 0 ? 0 : newBalance,
        'status': newBalance <= 0.001 ? 'settled' : 'open', 'updated_at': now,
      }, where: 'id = ?', whereArgs: [creditId]);

      // Keep the originating sale in sync if this credit came from a sale.
      if (c.saleId != null) {
        await txn.rawUpdate(
          'UPDATE ${T.sales} SET amount_paid = total_amount - ?, balance = ?, '
          "payment_status = CASE WHEN ? <= 0.001 THEN 'paid' ELSE 'partial' END WHERE id = ?",
          [newBalance < 0 ? 0 : newBalance, newBalance < 0 ? 0 : newBalance, newBalance, c.saleId],
        );
      }
    });
  }

  Future<double> totalOutstanding() async {
    final r = await db.rawQuery("SELECT COALESCE(SUM(balance),0) AS s FROM ${T.credits} WHERE status='open'");
    return (r.first['s'] as num).toDouble();
  }
}
```

**State** — `creditListProvider` (AsyncNotifier) with `addManual` and `recordRepayment` methods that invalidate `creditListProvider`, `salesListProvider`, and `dashboardSummaryProvider`. A computed `totalOutstandingProvider`.

**UI**
- `CreditScreen`: list of `CreditTile`s (`FadeSlideIn`), each with a progress bar (`amountPaid / originalAmount`) and a "Record payment" button; FAB → `ManualCreditForm`.
- `ManualCreditForm`: customer name (required), phone, amount, note.
- Repayment sheet: amount field with quick chips (e.g. "Pay full balance").

**Animations**: the per-credit progress bar animates with `TweenAnimationBuilder`; when a credit settles, its tile transitions (e.g. greys out / moves to bottom) via `AnimatedSwitcher`; outstanding total uses `AnimatedCount`.

---

### 8.6 Expense tracking

**Design plan**
- An **Expenses screen** listing expenses (newest first), grouped by day or category, with a period filter (today / week / month / custom).
- Add/Edit expense form: title, category (free text or preset chips), amount, date, note.
- Totals feed the dashboard's profit calculation (revenue − expenses).

**Model** — `Expense { id, title, category, amount, expenseDate, note, createdAt }` (same `toMap`/`fromMap` pattern).

**Repository** — `features/expenses/data/expense_repository.dart`

```dart
class ExpenseRepository {
  final Database db;
  ExpenseRepository(this.db);

  Future<List<Expense>> getBetween(String fromIso, String toIso) async {
    final rows = await db.query(T.expenses,
        where: 'expense_date BETWEEN ? AND ?', whereArgs: [fromIso, toIso],
        orderBy: 'expense_date DESC');
    return rows.map(Expense.fromMap).toList();
  }

  Future<int> insert(Expense e) => db.insert(T.expenses, e.toMap()..remove('id'));
  Future<void> update(Expense e) =>
      db.update(T.expenses, e.toMap(), where: 'id = ?', whereArgs: [e.id]);
  Future<void> delete(int id) => db.delete(T.expenses, where: 'id = ?', whereArgs: [id]);

  Future<double> totalBetween(String fromIso, String toIso) async {
    final r = await db.rawQuery(
      'SELECT COALESCE(SUM(amount),0) AS s FROM ${T.expenses} WHERE expense_date BETWEEN ? AND ?',
      [fromIso, toIso]);
    return (r.first['s'] as num).toDouble();
  }
}
```

**State** — `expenseListProvider` (AsyncNotifier scoped to the selected period; expose a `periodProvider` the notifier watches). Mutations invalidate `expenseListProvider` and `dashboardSummaryProvider`.

**UI**: list with category icon + amount; period selector chips; FAB → form; swipe-to-delete with confirmation.

**Animations**: `FadeSlideIn` rows; deletes animate via `Dismissible` + `AnimatedList`; period total uses `AnimatedCount`.

---

### 8.7 Analysis dashboard

**Design plan**
The home screen. Compose it from **summary cards** + **charts**, all reading from computed providers so it refreshes whenever underlying data changes.

Cards/sections:
1. Today's sales (revenue) and cash received — `AnimatedCount`.
2. Outstanding credit (receivables) — links to Credit screen.
3. Low-stock count — links to Low-stock screen, badge in `Pulse`.
4. Expenses (period) and **estimated profit** (revenue − expenses).
5. **Sales trend** line/bar chart (last 7 days) via `fl_chart`.
6. **Top products** mini-list (by revenue) and a quick "needs attention" (slow movers) hint.

**Aggregate provider** — compute a `DashboardSummary` in one place.

```dart
class DashboardSummary {
  final double salesToday, cashToday, expensesToday, outstanding, profitToday;
  final int lowStockCount;
  final List<DaySales> last7Days;
  // const constructor
}

final dashboardSummaryProvider = FutureProvider<DashboardSummary>((ref) async {
  final db = ref.watch(databaseProvider).requireValue;
  final today = DateTime.now();
  final startIso = Dates.startOfDayIso(today);
  final endIso = today.toIso8601String();

  final salesToday = (await db.rawQuery(
    'SELECT COALESCE(SUM(total_amount),0) s FROM ${T.sales} WHERE sale_date BETWEEN ? AND ?',
    [startIso, endIso])).first['s'] as num;
  final expensesToday = await ExpenseRepository(db).totalBetween(startIso, endIso);
  final outstanding = await CreditRepository(db).totalOutstanding();
  final lowStock = ref.watch(lowStockCountProvider);
  // ...build last7Days with a GROUP BY date(sale_date) query...

  return DashboardSummary(
    salesToday: salesToday.toDouble(),
    expensesToday: expensesToday,
    outstanding: outstanding,
    profitToday: salesToday.toDouble() - expensesToday,
    lowStockCount: lowStock,
    // cashToday, last7Days
  );
});
```

7-day trend query:

```sql
SELECT date(sale_date) AS d, SUM(total_amount) AS total
FROM sales
WHERE sale_date >= ?            -- 7 days ago, start of day
GROUP BY date(sale_date)
ORDER BY d ASC;
```

**UI**: a `RefreshIndicator` + scroll view of cards. Use a responsive grid for the metric cards. Charts from `fl_chart` (`LineChart`/`BarChart`).

**Animations**: cards enter staggered (`FadeSlideIn`); metric numbers `AnimatedCount`; chart bars/line animate on first build (fl_chart supports `swapAnimationDuration`); pull-to-refresh re-runs `dashboardSummaryProvider`.

---

### 8.8 Reports (best/worst performers + useful reports)

**Design plan**
A **Reports screen** with a period selector and several report types, each exportable/shareable later if desired:
1. **Best-performing products** — top sellers by units and by revenue.
2. **Slow / non-moving products** — products with zero or very low sales in the period (including ones never sold).
3. **Sales report** — totals, count, average sale, by day.
4. **Expense report** — totals by category.
5. **Credit report** — outstanding by customer.

**Repository** — `features/reports/data/report_repository.dart`

```dart
class ReportRepository {
  final Database db;
  ReportRepository(this.db);

  /// Best performers by revenue in a period.
  Future<List<Map<String, Object?>>> bestSellers(String fromIso, String toIso, {int limit = 10}) {
    return db.rawQuery('''
      SELECT si.product_id, si.product_name,
             SUM(si.quantity)    AS units_sold,
             SUM(si.line_total)  AS revenue
      FROM ${T.saleItems} si
      JOIN ${T.sales} s ON s.id = si.sale_id
      WHERE s.sale_date BETWEEN ? AND ?
      GROUP BY si.product_id
      ORDER BY revenue DESC
      LIMIT ?
    ''', [fromIso, toIso, limit]);
  }

  /// Slow / non-moving: active products with little or no sales in the period.
  /// LEFT JOIN ensures products with zero sales appear (units_sold = 0).
  Future<List<Map<String, Object?>>> slowMovers(String fromIso, String toIso, {int limit = 20}) {
    return db.rawQuery('''
      SELECT p.id, p.name,
             COALESCE(SUM(si.quantity), 0) AS units_sold
      FROM ${T.products} p
      LEFT JOIN ${T.saleItems} si ON si.product_id = p.id
      LEFT JOIN ${T.sales} s
             ON s.id = si.sale_id AND s.sale_date BETWEEN ? AND ?
      WHERE p.is_archived = 0
      GROUP BY p.id
      ORDER BY units_sold ASC, p.name ASC
      LIMIT ?
    ''', [fromIso, toIso, limit]);
  }

  Future<Map<String, Object?>> salesSummary(String fromIso, String toIso) async {
    final r = await db.rawQuery('''
      SELECT COUNT(*) AS sale_count,
             COALESCE(SUM(total_amount),0) AS revenue,
             COALESCE(AVG(total_amount),0) AS avg_sale
      FROM ${T.sales} WHERE sale_date BETWEEN ? AND ?
    ''', [fromIso, toIso]);
    return r.first;
  }

  Future<List<Map<String, Object?>>> expensesByCategory(String fromIso, String toIso) {
    return db.rawQuery('''
      SELECT COALESCE(category,'Uncategorised') AS category, SUM(amount) AS total
      FROM ${T.expenses} WHERE expense_date BETWEEN ? AND ?
      GROUP BY category ORDER BY total DESC
    ''', [fromIso, toIso]);
  }
}
```

**State** — a `reportPeriodProvider` (StateProvider holding the from/to range) plus `FutureProvider`s for each report that watch the period:

```dart
final bestSellersProvider = FutureProvider<List<ProductPerf>>((ref) async {
  final db = ref.watch(databaseProvider).requireValue;
  final (from, to) = ref.watch(reportPeriodProvider);
  final rows = await ReportRepository(db).bestSellers(from, to);
  return rows.map(ProductPerf.fromMap).toList();
});
// slowMoversProvider, salesSummaryProvider, expensesByCategoryProvider similarly
```

**UI**: tabbed or sectioned screen. Best sellers as a ranked list + bar chart; slow movers as a flagged list (amber = low, red = zero sales); sales summary as stat cards; expense-by-category as a pie/donut (`fl_chart`). Add a period picker at the top.

**Animations**: chart entrance animations; ranked list `FadeSlideIn` with stagger; numbers `AnimatedCount`. (Optional later: generate a PDF/CSV export — out of scope for the first build, but the queries above are already export-ready.)

---

## 9. Navigation & app shell

Use a `HomeShell` with a `NavigationBar` (Material 3) holding the five primary destinations: **Dashboard, Products, New Sale (center FAB-style), Credit, More(Expenses/Reports)**. Push secondary screens (forms, detail) with custom fade-through routes from `core/animations/page_transitions.dart`.

```dart
class HomeShell extends StatefulWidget { /* IndexedStack of [Dashboard, Products, Credit, Expenses, Reports] + central New Sale */ }
```

---

## 10. Build order checklist (follow in sequence)

1. **Project + dependencies** (Sections 1–2). Create folder structure.
2. **Core utils**: `Money`, `Dates`, `Result` (Section 3).
3. **Database**: `tables.dart`, `DatabaseHelper` with full schema (Section 4). Verify it opens and creates tables.
4. **Riverpod plumbing**: `databaseProvider`, app startup gate, theme (Sections 5.5, 7).
5. **Animation widgets**: `FadeSlideIn`, `AnimatedCount`, `Pulse`, page transitions (Section 6).
6. **Products & Stock** (8.1) — model, repo, provider, list/form/detail, restock.
7. **Sales** (8.2) — cart, payment sheet, atomic `recordSale`, cross-invalidation.
8. **Low-stock notifications** (8.3) — computed providers, badge, optional local notifications.
9. **Payment views** (8.4) — status chips, payment queries.
10. **Credit** (8.5) — list, manual add, repayment with sale sync.
11. **Expenses** (8.6).
12. **Dashboard** (8.7) — summary provider + charts.
13. **Reports** (8.8) — best/slow/summary queries + charts.
14. **Navigation shell** (9) wiring it together.
15. **Polish**: empty states, loading shimmers, error SnackBars, input validation, confirm dialogs.

**Definition of done per feature:** repository methods covered by the UI, all multi-table writes wrapped in transactions, providers invalidated after mutations, list/empty/loading/error states handled, and the feature's animations applied.

---

## 11. Testing & data integrity notes

- **Transactions:** any operation touching multiple tables (sale, repayment, restock) must be a single `db.transaction`. Throwing inside rolls everything back — rely on this for the oversell guard.
- **Money math:** round to 2 decimals (`Money.round2`) before storing balances to avoid floating drift; treat near-zero (`<= 0.001`) as settled.
- **Concurrency:** sqflite serialises writes; still, always read-modify-write stock *inside* the transaction (as shown), never from stale in-memory values.
- **Migrations:** bump `_dbVersion` and add `onUpgrade` steps for any schema change after release; never edit released `onCreate` DDL.
- **Unit tests:** use `sqflite_common_ffi` to run the repositories against an in-memory database in tests (insert product → record sale → assert stock decremented and credit created).
- **Backup (future):** since it's one SQLite file, a "backup/restore" feature can simply copy `judah.db` to external storage.

---

*This guide intentionally specifies one consistent approach (Riverpod 3.x + sqflite + layered repositories) so an implementing model produces a coherent codebase. Field names, table columns, and method signatures are aligned across sections — follow them verbatim unless adapting deliberately. Package versions shift over time; run `flutter pub add` and consult pub.dev for current releases.*
