import 'package:battery_checker/core/services/windows_notification_service.dart';
import 'package:battery_checker/domain/entities/battery_alert_gate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('charge target toast renders the actual battery percentage', () async {
    final bodies = <String?>[];
    final service = WindowsNotificationService(
      showNotification: (notification) async => bodies.add(notification.body),
    );
    await service.showHighBatteryAlert(level: 93);
    expect(bodies.single, contains('93%'));
    expect(bodies.single, isNot(contains(r'$level')));
  });

  test(
    'same near-target reading does not ping twice, even if power flickers',
    () {
      final gate = BatteryAlertGate();
      BatteryAlert? read(int level, bool plugged) => gate.observe(
        level: level,
        plugged: plugged,
        lowThreshold: 20,
        highThreshold: 80,
      );
      expect(read(80, true), BatteryAlert.high);
      expect(read(80, false), isNull);
      expect(read(79, true), isNull);
      expect(read(81, true), isNull);
      expect(read(77, false), isNull);
      expect(read(80, true), BatteryAlert.high);
      expect(read(20, false), BatteryAlert.low);
      expect(read(21, false), isNull);
      expect(read(20, false), isNull);
      expect(read(23, true), isNull);
      expect(read(20, false), BatteryAlert.low);
    },
  );
}
