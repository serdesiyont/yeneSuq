import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const _dbName = 'judah.db';
  static const _dbVersion = 2;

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
      },
    );
  }

  static final List<String> _ddl = [
    '''CREATE TABLE products (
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
    '''CREATE TABLE credit_payments (
      id           INTEGER PRIMARY KEY AUTOINCREMENT,
      credit_id    INTEGER NOT NULL,
      amount       REAL    NOT NULL,
      payment_date TEXT    NOT NULL,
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
  ];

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
