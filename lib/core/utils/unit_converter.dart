/// Converts between ml and oz.
class UnitConverter {
  UnitConverter._();

  static const double _mlPerOz = 29.5735;

  /// Convert milliliters to fluid ounces.
  static double mlToOz(double ml) => ml / _mlPerOz;

  /// Convert fluid ounces to milliliters.
  static double ozToMl(double oz) => oz * _mlPerOz;

  /// Format a value with its unit label.
  static String format(double ml, {bool useOz = false, int decimals = 0}) {
    if (useOz) {
      return '${mlToOz(ml).toStringAsFixed(decimals)} oz';
    }
    return '${ml.toStringAsFixed(decimals)} ml';
  }

  /// Format a large value (e.g. 2400 ml → 2.4 L).
  static String formatLarge(double ml, {bool useOz = false}) {
    if (useOz) {
      return '${mlToOz(ml).toStringAsFixed(1)} oz';
    }
    if (ml >= 1000) {
      return '${(ml / 1000).toStringAsFixed(1)} L';
    }
    return '${ml.toStringAsFixed(0)} ml';
  }
}
