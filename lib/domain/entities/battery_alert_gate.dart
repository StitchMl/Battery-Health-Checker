/// Prevents repeat notifications when a reading fluctuates by a point or the
/// charger briefly disconnects. Switching power state alone does not rearm.
enum BatteryAlert { low, high }

class BatteryAlertGate {
  static const _rearmMargin = 3;
  int? _previousLowThreshold;
  int? _previousHighThreshold;
  bool _lowSent = false;
  bool _highSent = false;

  /// A null threshold disables its alert. The initial qualifying reading can
  /// generate a notification, including when the app is opened above target.
  BatteryAlert? observe({
    required int level,
    required bool plugged,
    required int? lowThreshold,
    required int? highThreshold,
  }) {
    if (level < 0 || level > 100) return null;
    if (lowThreshold != _previousLowThreshold ||
        (lowThreshold != null && level >= lowThreshold + _rearmMargin)) {
      _lowSent = false;
    }
    if (highThreshold != _previousHighThreshold ||
        (highThreshold != null && level <= highThreshold - _rearmMargin)) {
      _highSent = false;
    }
    _previousLowThreshold = lowThreshold;
    _previousHighThreshold = highThreshold;
    if (!plugged &&
        lowThreshold != null &&
        level <= lowThreshold &&
        !_lowSent) {
      _lowSent = true;
      return BatteryAlert.low;
    }
    if (plugged &&
        highThreshold != null &&
        level >= highThreshold &&
        !_highSent) {
      _highSent = true;
      return BatteryAlert.high;
    }
    return null;
  }
}
