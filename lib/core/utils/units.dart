/// Helpers for the user-configurable measurement units (units, kg, cm, cm2 …).
///
/// Units are stored as plain strings on sale items, credit items and products.
/// `'units'` is the built-in default and can never be removed.
class Units {
  Units._();

  /// The base unit every shop starts with. Always present, never deletable.
  static const base = 'units';

  /// The units seeded on first run.
  static const defaults = <String>[base, 'kg'];

  /// Short label shown next to a quantity, e.g. `2 pcs`, `3 kg`, `50 cm`.
  /// The base unit reads nicer as `pcs` than `units`.
  static String short(String unit) => unit == base ? 'pcs' : unit;

  /// Title-cased label for toggles/selectors.
  static String label(String unit) =>
      unit == base ? 'Units' : unit;

  /// Normalises a stored/typed value, falling back to the base unit.
  static String normalize(String? unit) {
    final u = unit?.trim() ?? '';
    return u.isEmpty ? base : u;
  }
}
