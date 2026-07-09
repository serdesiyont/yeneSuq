import 'dart:io';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../../core/db/tables.dart';

/// One file to attach to an email.
class Attachment {
  final String filename;
  final String mimeType;
  final Uint8List bytes;

  const Attachment({
    required this.filename,
    required this.mimeType,
    required this.bytes,
  });
}

/// Produces the weekly "entire DB" backup: a CSV per table plus the raw
/// SQLite file (so a restore is a straight file copy, with the CSVs as a
/// human-readable fallback).
class TableExporter {
  final Database db;
  TableExporter(this.db);

  static const _tables = [
    T.products,
    T.productBatches,
    T.sales,
    T.saleItems,
    T.expenses,
    T.credits,
    T.creditItems,
    T.creditPayments,
    T.stockMovements,
  ];

  Future<List<Attachment>> buildBackup() async {
    final out = <Attachment>[];
    for (final table in _tables) {
      out.add(await _tableCsv(table));
    }
    final dbFile = await _rawDbFile();
    if (dbFile != null) out.add(dbFile);
    return out;
  }

  Future<Attachment> _tableCsv(String table) async {
    final rows = await db.query(table);
    final headers = rows.isEmpty
        ? await _columns(table)
        : rows.first.keys.toList();
    final data = <List<Object?>>[headers];
    for (final r in rows) {
      data.add(headers.map((h) => r[h]).toList());
    }
    final csv = const ListToCsvConverter(eol: '\n').convert(data);
    return Attachment(
      filename: '$table.csv',
      mimeType: 'text/csv',
      bytes: Uint8List.fromList(csv.codeUnits),
    );
  }

  Future<List<String>> _columns(String table) async {
    final info = await db.rawQuery('PRAGMA table_info($table)');
    return info.map((c) => c['name'] as String).toList();
  }

  /// Reads the raw `judah.db` file from disk. A WAL checkpoint first ensures
  /// any pending writes are folded into the main file before we copy it.
  Future<Attachment?> _rawDbFile() async {
    try {
      await db.execute('PRAGMA wal_checkpoint(TRUNCATE)');
    } catch (_) {
      // Not in WAL mode (default journal) — nothing to checkpoint.
    }
    final path = p.join(await getDatabasesPath(), 'judah.db');
    final file = File(path);
    if (!await file.exists()) return null;
    return Attachment(
      filename: 'judah.db',
      mimeType: 'application/x-sqlite3',
      bytes: await file.readAsBytes(),
    );
  }
}
