import 'package:intl/intl.dart';

class Dates {
  static String nowIso() => DateTime.now().toIso8601String();
  static DateTime parse(String iso) => DateTime.parse(iso);
  static String pretty(String iso) =>
      DateFormat('MMM d, y').format(DateTime.parse(iso));
  static String startOfDayIso(DateTime d) =>
      DateTime(d.year, d.month, d.day).toIso8601String();
  static String endOfDayIso(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59, 999).toIso8601String();
}
