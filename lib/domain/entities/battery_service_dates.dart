import 'battery_insights.dart';

/// Dates from a single battery pack, never from the PC's boot history.
class BatteryServiceDates {
  final DateTime? manufactured;
  final DateTime? firstUse;
  final bool lenovo;
  final bool manufactureFromLenovo;

  const BatteryServiceDates({
    this.manufactured,
    this.firstUse,
    this.lenovo = false,
    this.manufactureFromLenovo = false,
  });

  factory BatteryServiceDates.fromNative(
    Map<String, Object?>? raw,
    DateTime today,
  ) {
    int value(String key) {
      final result = raw?[key];
      return result is int ? result : 0;
    }

    final standard = BatteryInsights.manufactureDate(
      value('year'),
      value('month'),
      value('day'),
      today,
    );
    final lenovo = raw?['lenovo'] == true;
    final vendor = lenovo ? _packed(value('manufacturePacked'), today) : null;
    final manufactured = standard ?? vendor;
    var firstUse = lenovo ? _packed(value('firstUsePacked'), today) : null;
    if ((standard != null && vendor != null && standard != vendor) ||
        (manufactured != null && firstUse?.isBefore(manufactured) == true)) {
      firstUse = null;
    }
    return BatteryServiceDates(
      manufactured: manufactured,
      firstUse: firstUse,
      lenovo: lenovo,
      manufactureFromLenovo: standard == null && vendor != null,
    );
  }

  static DateTime? _packed(int value, DateTime today) {
    if (value <= 0 || value >= 0xffff) return null;
    final year = 1980 + (value >> 9);
    // Smart batteries may ship with a placeholder such as 1980 or 2000.
    if (year < 2010) return null;
    return BatteryInsights.manufactureDate(
      year,
      (value >> 5) & 15,
      value & 31,
      today,
    );
  }
}
