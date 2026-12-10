import 'package:battery_checker/domain/entities/battery_monitor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime.utc(2026, 12, 1, 10);
  BatteryPoint at(int minute, int percent, [bool? plugged = false]) =>
      BatteryPoint(start.add(Duration(minutes: minute)), percent, plugged);

  test(
    'samples every two minutes unless AC changes; gaps are not connected',
    () {
      final m = BatteryMonitor();
      expect(m.add(at(0, 80)), isTrue);
      expect(m.add(at(1, 79)), isFalse);
      expect(m.add(at(1, 79, true)), isTrue);
      expect(m.add(at(2, 78, null)), isTrue);
      expect(BatteryMonitor.joinable(at(0, 80), at(8, 77)), isFalse);
      expect(BatteryMonitor.restore(m.encode()).points.last.plugged, isNull);
      expect(BatteryMonitor.restore('not json').points, isEmpty);
      m.add(at(16 * 1440, 95, true));
      expect(m.points, hasLength(1));
    },
  );

  test(
    'unusual sustained discharge requires a baseline and keeps a cooldown',
    () {
      final m = BatteryMonitor();
      for (var session = 0; session < 8; session++) {
        for (var minute = 0; minute <= 16; minute += 2) {
          m.add(at(session * 60 + minute, 80 - minute ~/ 8));
        }
      }
      for (var minute = 0; minute <= 16; minute += 2) {
        m.add(at(480 + minute, 80 - minute ~/ 2));
      }
      final now = at(496, 72).time;
      expect(m.findAlerts(now), contains(MonitorAlert.fastDrain));
      m.markAlert(MonitorAlert.fastDrain, now);
      expect(BatteryMonitor.restore(m.encode()).findAlerts(now), isEmpty);

      final noBaseline = BatteryMonitor();
      for (var minute = 0; minute <= 16; minute += 2) {
        noBaseline.add(at(minute, 80 - minute ~/ 2));
      }
      expect(noBaseline.findAlerts(at(16, 72).time), isEmpty);
    },
  );

  test('only observed AC time across several days counts as a habit', () {
    final m = BatteryMonitor();
    final gaps = BatteryMonitor();
    for (var day = 0; day < 3; day++) {
      for (var minute = 0; minute <= 250; minute += 2) {
        m.add(at(day * 1440 + minute, 93, true));
      }
      gaps.add(at(day * 1440, 93, true));
      gaps.add(at(day * 1440 + 250, 93, true));
    }
    final end = at(2 * 1440 + 250, 93).time;
    expect(gaps.findAlerts(end), isEmpty);
    expect(m.findAlerts(end), contains(MonitorAlert.highPlugged));
    m.markAlert(MonitorAlert.highPlugged, end);
    expect(BatteryMonitor.restore(m.encode()).findAlerts(end), isEmpty);
  });
}
