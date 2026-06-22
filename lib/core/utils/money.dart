import 'package:intl/intl.dart';

class Money {
  static const symbol = 'Br';
  static final _fmt = NumberFormat('#,##0', 'en_US');

  /// Formats a value as the local currency, e.g. `Br 1,240`.
  static String format(num value) => '$symbol ${_fmt.format(value)}';
  static double round2(num v) => (v * 100).roundToDouble() / 100;

  /// Formats a quantity without a trailing `.0`, e.g. `2.5` or `3`.
  static String qty(num value) {
    final rounded = round2(value);
    if (rounded == rounded.roundToDouble()) return rounded.toInt().toString();
    return rounded.toString();
  }
}
