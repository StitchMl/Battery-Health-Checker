import 'dart:convert';
import 'dart:math' as math;

enum MonitorAlert { fastDrain, highPlugged }

final class BatteryPoint {
  final DateTime time;
  final int level;
  final bool? plugged;
  const BatteryPoint(this.time, this.level, this.plugged);
}

/// Bounded on-device sampling and alerts. No identifying hardware data.
final class BatteryMonitor {
  static const retention = Duration(days: 8);
  static const _gap = Duration(minutes: 5);
  static const _limit = 6500;
  final List<BatteryPoint> _points = [];
  final Map<MonitorAlert, DateTime> _sent = {};

  List<BatteryPoint> get points => List.unmodifiable(_points);

  static bool joinable(BatteryPoint first, BatteryPoint second) {
    final elapsed = second.time.difference(first.time);
    return elapsed > Duration.zero && elapsed <= _gap;
  }

  bool add(BatteryPoint point) {
    if (point.level < 0 || point.level > 100) return false;
    final previous = _points.lastOrNull;
    if (previous != null) {
      final elapsed = point.time.difference(previous.time);
      if (elapsed <= Duration.zero ||
          (elapsed < const Duration(minutes: 2) &&
              point.plugged == previous.plugged)) {
        return false;
      }
    }
    _points.add(point);
    final cut = point.time.subtract(retention);
    while (_points.first.time.isBefore(cut) || _points.length > _limit) {
      _points.removeAt(0);
    }
    return true;
  }

  Iterable<MonitorAlert> findAlerts(DateTime now) sync* {
    final point = _points.lastOrNull;
    if (point == null || now.difference(point.time).abs() > _gap) return;
    if (point.plugged == false &&
        _canAlert(MonitorAlert.fastDrain, now, const Duration(hours: 12)) &&
        _unusualDrain(now)) {
      yield MonitorAlert.fastDrain;
    }
    if (point.plugged == true &&
        point.level >= 90 &&
        _canAlert(MonitorAlert.highPlugged, now, const Duration(days: 7)) &&
        _recurringHighCharge(now)) {
      yield MonitorAlert.highPlugged;
    }
  }

  void markAlert(MonitorAlert alert, DateTime time) => _sent[alert] = time;

  bool _canAlert(MonitorAlert alert, DateTime now, Duration delay) {
    final previous = _sent[alert];
    return previous == null || now.difference(previous) >= delay;
  }

  bool _unusualDrain(DateTime now) {
    final last = _points.last;
    var start = _points.length - 1;
    while (start > 0) {
      final before = _points[start - 1];
      if (before.plugged != false || !joinable(before, _points[start])) break;
      start--;
      if (last.time.difference(_points[start].time).inMinutes >= 15) break;
    }
    final current = _points[start];
    if (last.time.difference(current.time).inMinutes < 15) return false;
    final rate = _rate(current, last);
    if (rate < 16 || current.level - last.level < 5) return false;

    final floor = now.subtract(const Duration(days: 7));
    final priorRates = <double>[];
    BatteryPoint? windowStart;
    BatteryPoint? previous;
    for (var i = 0; i < start; i++) {
      final sample = _points[i];
      if (sample.time.isBefore(floor) || sample.plugged != false) {
        windowStart = previous = null;
        continue;
      }
      if (previous == null || !joinable(previous, sample)) windowStart = sample;
      previous = sample;
      final beginning = windowStart!;
      if (sample.time.difference(beginning.time).inMinutes >= 15) {
        if (sample.level <= beginning.level) {
          priorRates.add(_rate(beginning, sample));
        }
        windowStart = sample;
      }
    }
    if (priorRates.length < 8) return false;
    priorRates.sort();
    final count = priorRates.length;
    final median = (priorRates[(count - 1) ~/ 2] + priorRates[count ~/ 2]) / 2;
    return rate >= math.max(median * 1.7, median + 8);
  }

  double _rate(BatteryPoint first, BatteryPoint last) =>
      (first.level - last.level) *
      3600000 /
      last.time.difference(first.time).inMilliseconds;

  bool _recurringHighCharge(DateTime now) {
    final floor = now.subtract(const Duration(days: 7));
    final observed = <String, Duration>{};
    for (var i = 1; i < _points.length; i++) {
      final first = _points[i - 1], second = _points[i];
      if (first.time.isBefore(floor) ||
          first.plugged != true ||
          second.plugged != true ||
          first.level < 90 ||
          second.level < 90 ||
          !joinable(first, second)) {
        continue;
      }
      final local = first.time.toLocal(), end = second.time.toLocal();
      if (local.day != end.day) continue;
      final key = '${local.year}-${local.month}-${local.day}';
      final span = second.time.difference(first.time);
      observed.update(key, (old) => old + span, ifAbsent: () => span);
    }
    return observed.values.where((span) => span.inHours >= 4).length >= 3;
  }

  String encode() => jsonEncode({
    'points': [
      for (final p in _points)
        [
          p.time.millisecondsSinceEpoch ~/ 1000,
          p.level,
          p.plugged == null ? -1 : (p.plugged! ? 1 : 0),
        ],
    ],
    'alerts': {
      for (final e in _sent.entries) e.key.name: e.value.millisecondsSinceEpoch,
    },
  });

  static BatteryMonitor restore(String? raw, {DateTime? now}) {
    final result = BatteryMonitor();
    if (raw == null) return result;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return result;
      final points = decoded['points'], cutoff = now?.subtract(retention);
      if (points is List) {
        for (final row in points.skip(math.max(0, points.length - _limit))) {
          if (row is! List ||
              row.length != 3 ||
              row[0] is! int ||
              row[1] is! int ||
              row[2] is! int) {
            continue;
          }
          final seconds = row[0] as int, source = row[2] as int;
          if (seconds <= 0 ||
              seconds >= 4102444800 ||
              source < -1 ||
              source > 1) {
            continue;
          }
          final time = DateTime.fromMillisecondsSinceEpoch(
            seconds * 1000,
            isUtc: true,
          );
          if ((cutoff != null && time.isBefore(cutoff)) ||
              (now != null && time.isAfter(now))) {
            continue;
          }
          result.add(
            BatteryPoint(
              time,
              row[1] as int,
              source == -1 ? null : source == 1,
            ),
          );
        }
      }
      final alerts = decoded['alerts'];
      if (alerts is Map) {
        for (final type in MonitorAlert.values) {
          final stamp = alerts[type.name];
          if (stamp is int && stamp > 0 && stamp < 4102444800000) {
            final date = DateTime.fromMillisecondsSinceEpoch(
              stamp,
              isUtc: true,
            );
            if (now == null || !date.isAfter(now)) result.markAlert(type, date);
          }
        }
      }
    } on FormatException {
      // Corrupt local history is not fatal.
    }
    return result;
  }
}
