import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';
import 'demo_seed.dart';

/// Build/run with `--dart-define=DEMO_DATA=true` to wipe the database on
/// launch and refill it with the Ahavah demo shop (screenshots, demos).
/// Works for `flutter run` and `flutter build apk` alike.
const kDemoData = bool.fromEnvironment('DEMO_DATA');

/// Seed once per process, so a hot restart or a provider refresh doesn't
/// throw away whatever was done in the running session.
bool _seeded = false;

final databaseProvider = FutureProvider<Database>((ref) async {
  final db = await DatabaseHelper.instance.database;
  if (kDemoData && !_seeded) {
    _seeded = true;
    await seedDemoData(db);
  }
  return db;
});
