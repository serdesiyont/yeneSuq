import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const _dbName = 'judah.db';
  static const _dbVersion = 6;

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
        for (final stmt in ddl) {
          await db.execute(stmt);
        }
      },
      onUpgrade: (db, oldV, newV) async {
        if (oldV < 2) {
          await db.execute(
            "ALTER TABLE sale_items ADD COLUMN unit TEXT NOT NULL DEFAULT 'units'",
          );
          await db.execute(
            "ALTER TABLE credits ADD COLUMN direction TEXT NOT NULL DEFAULT 'given'",
          );
          await db.execute(_creditItemsDdl);
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_credit_items_credit ON credit_items(credit_id)',
          );
        }
        if (oldV < 3) {
          await db.execute(_appSettingsDdl);
          await db.execute(_sendLogDdl);
        }
        if (oldV < 4) {
          await db.execute(_productBatchesDdl);
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_batches_product ON product_batches(product_id)',
          );
          await db.execute(
            'ALTER TABLE sale_items ADD COLUMN cogs REAL NOT NULL DEFAULT 0',
          );
          // Seed one batch per existing product from its current price/stock so
          // FIFO costing has a starting lot to draw from.
          final products = await db.query(
            'products',
            columns: [
              'id',
              'cost_price',
              'selling_price',
              'stock_quantity',
              'created_at',
            ],
          );
          for (final p in products) {
            final qty = (p['stock_quantity'] as num).toDouble();
            await db.insert('product_batches', {
              'product_id': p['id'],
              'cost_price': p['cost_price'],
              'selling_price': p['selling_price'],
              'qty_received': qty,
              'qty_remaining': qty,
              'created_at': p['created_at'],
            });
          }
        }
        if (oldV < 5) {
          await db.execute(
            "ALTER TABLE products ADD COLUMN unit TEXT NOT NULL DEFAULT 'units'",
          );
        }
        if (oldV < 6) {
          // credit_payments becomes a full credit event log: payments plus
          // lent/borrowed additions, each with an optional note.
          await db.execute(
            "ALTER TABLE credit_payments ADD COLUMN kind TEXT NOT NULL DEFAULT 'payment'",
          );
          await db.execute('ALTER TABLE credit_payments ADD COLUMN note TEXT');
        }
      },
    );
  }

  /// Full schema; public so tests can build an in-memory copy.
  static final List<String> ddl = [
    '''CREATE TABLE products (
      id                 INTEGER PRIMARY KEY AUTOINCREMENT,
      name               TEXT    NOT NULL,
      category           TEXT,
      cost_price         REAL    NOT NULL DEFAULT 0,
      selling_price      REAL    NOT NULL DEFAULT 0,
      stock_quantity     INTEGER NOT NULL DEFAULT 0,
      low_stock_threshold INTEGER NOT NULL DEFAULT 5,
      unit               TEXT    NOT NULL DEFAULT 'units',
      is_archived        INTEGER NOT NULL DEFAULT 0,
      created_at         TEXT    NOT NULL,
      updated_at         TEXT    NOT NULL
    )''',
    '''CREATE TABLE sales (
      id             INTEGER PRIMARY KEY AUTOINCREMENT,
      sale_date      TEXT    NOT NULL,
      total_amount   REAL    NOT NULL,
      amount_paid    REAL    NOT NULL DEFAULT 0,
      balance        REAL    NOT NULL DEFAULT 0,
      payment_status TEXT    NOT NULL,
      customer_name  TEXT,
      customer_phone TEXT,
      note           TEXT,
      created_at     TEXT    NOT NULL
    )''',
    '''CREATE TABLE sale_items (
      id           INTEGER PRIMARY KEY AUTOINCREMENT,
      sale_id      INTEGER NOT NULL,
      product_id   INTEGER NOT NULL,
      product_name TEXT    NOT NULL,
      quantity     REAL    NOT NULL,
      unit         TEXT    NOT NULL DEFAULT 'units',
      unit_price   REAL    NOT NULL,
      line_total   REAL    NOT NULL,
      cogs         REAL    NOT NULL DEFAULT 0,
      FOREIGN KEY (sale_id)    REFERENCES sales(id)    ON DELETE CASCADE,
      FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE RESTRICT
    )''',
    '''CREATE TABLE expenses (
      id           INTEGER PRIMARY KEY AUTOINCREMENT,
      title        TEXT    NOT NULL,
      category     TEXT,
      amount       REAL    NOT NULL,
      expense_date TEXT    NOT NULL,
      note         TEXT,
      created_at   TEXT    NOT NULL
    )''',
    '''CREATE TABLE credits (
      id              INTEGER PRIMARY KEY AUTOINCREMENT,
      customer_name   TEXT    NOT NULL,
      customer_phone  TEXT,
      sale_id         INTEGER,
      source          TEXT    NOT NULL,
      direction       TEXT    NOT NULL DEFAULT 'given',
      original_amount REAL    NOT NULL,
      amount_paid     REAL    NOT NULL DEFAULT 0,
      balance         REAL    NOT NULL,
      status          TEXT    NOT NULL,
      note            TEXT,
      created_at      TEXT    NOT NULL,
      updated_at      TEXT    NOT NULL,
      FOREIGN KEY (sale_id) REFERENCES sales(id) ON DELETE SET NULL
    )''',
    _creditItemsDdl,
    _appSettingsDdl,
    _sendLogDdl,
    _productBatchesDdl,
    '''CREATE TABLE credit_payments (
      id           INTEGER PRIMARY KEY AUTOINCREMENT,
      credit_id    INTEGER NOT NULL,
      amount       REAL    NOT NULL,
      payment_date TEXT    NOT NULL,
      kind         TEXT    NOT NULL DEFAULT 'payment',
      note         TEXT,
      FOREIGN KEY (credit_id) REFERENCES credits(id) ON DELETE CASCADE
    )''',
    '''CREATE TABLE stock_movements (
      id           INTEGER PRIMARY KEY AUTOINCREMENT,
      product_id   INTEGER NOT NULL,
      change       INTEGER NOT NULL,
      reason       TEXT    NOT NULL,
      reference_id INTEGER,
      created_at   TEXT    NOT NULL,
      FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
    )''',
    'CREATE INDEX idx_sale_items_sale   ON sale_items(sale_id)',
    'CREATE INDEX idx_sale_items_prod   ON sale_items(product_id)',
    'CREATE INDEX idx_sales_date        ON sales(sale_date)',
    'CREATE INDEX idx_expenses_date     ON expenses(expense_date)',
    'CREATE INDEX idx_credits_status    ON credits(status)',
    'CREATE INDEX idx_credit_items_credit ON credit_items(credit_id)',
    'CREATE INDEX idx_batches_product ON product_batches(product_id)',
  ];

  /// Inventory lots. Each restock (and the initial stock) creates a batch with
  /// its own cost/selling price; sales consume the oldest remaining batch first
  /// (FIFO), so profit can use the actual cost of the goods that were sold.
  static const String _productBatchesDdl = '''CREATE TABLE IF NOT EXISTS product_batches (
      id            INTEGER PRIMARY KEY AUTOINCREMENT,
      product_id    INTEGER NOT NULL,
      cost_price    REAL    NOT NULL DEFAULT 0,
      selling_price REAL    NOT NULL DEFAULT 0,
      qty_received  REAL    NOT NULL DEFAULT 0,
      qty_remaining REAL    NOT NULL DEFAULT 0,
      created_at    TEXT    NOT NULL,
      FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
    )''';

  /// Simple key/value store for app configuration (e.g. backup recipients).
  static const String _appSettingsDdl = '''CREATE TABLE IF NOT EXISTS app_settings (
      key   TEXT PRIMARY KEY,
      value TEXT
    )''';

  /// Records every period whose email was successfully delivered, so the
  /// background worker never sends the same daily summary / weekly backup
  /// twice and can back-fill any period that was missed while offline.
  static const String _sendLogDdl = '''CREATE TABLE IF NOT EXISTS send_log (
      id         INTEGER PRIMARY KEY AUTOINCREMENT,
      kind       TEXT NOT NULL,
      period_key TEXT NOT NULL,
      sent_at    TEXT NOT NULL,
      recipients TEXT,
      UNIQUE(kind, period_key)
    )''';

  static const String _creditItemsDdl = '''CREATE TABLE IF NOT EXISTS credit_items (
      id           INTEGER PRIMARY KEY AUTOINCREMENT,
      credit_id    INTEGER NOT NULL,
      product_id   INTEGER,
      product_name TEXT    NOT NULL,
      quantity     REAL    NOT NULL,
      unit         TEXT    NOT NULL DEFAULT 'units',
      unit_price   REAL    NOT NULL,
      line_total   REAL    NOT NULL,
      FOREIGN KEY (credit_id)  REFERENCES credits(id)  ON DELETE CASCADE,
      FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE SET NULL
    )''';
}
