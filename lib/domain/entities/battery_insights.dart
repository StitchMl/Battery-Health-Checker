/// Validates measurements and keeps unavailable values distinct from zero.
abstract final class BatteryInsights {
  static DateTime? manufactureDate(
    int year,
    int month,
    int day,
    DateTime today,
  ) {
    if (year < 1980 || month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }
    final date = DateTime(year, month, day);
    if (date.month != month ||
        date.day != day ||
        date.isAfter(DateTime(today.year, today.month, today.day))) {
      return null;
    }
    return date;
  }

  /// Whole calendar months since manufacture. Month-end anniversaries are
  /// counted on the last available day (e.g. Feb 29 → Feb 28 the next year).
  static int completeMonths(DateTime manufactured, DateTime today) {
    final months =
        (today.year - manufactured.year) * 12 +
        today.month -
        manufactured.month;
    final daysInMonth = DateTime(today.year, today.month + 1, 0).day;
    final anniversaryDay = manufactured.day.clamp(1, daysInMonth);
    return (months - (today.day < anniversaryDay ? 1 : 0)).clamp(0, 10000);
  }

  static double? wearPercent(int design, int current) {
    if (design <= 0 || current <= 0) return null;
    return ((design - current) * 100.0 / design).clamp(0.0, 100.0);
  }

  static int? runtimeMinutes(int? seconds, bool charging) {
    // Windows uses an unsigned -1 when the estimate is unknown.
    if (charging || seconds == null || seconds <= 0 || seconds >= 0xffffffff) {
      return null;
    }
    return (seconds ~/ 60).clamp(1, 0xffffffff);
  }
}
