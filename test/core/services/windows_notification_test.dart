import 'package:battery_checker/core/services/windows_notification_service.dart';
import 'package:battery_checker/domain/entities/battery_alert_gate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:battery_checker/core/l10n/app_strings.dart';
import 'package:battery_checker/domain/entities/battery_monitor.dart';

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

  test('battery and update toasts use the selected Italian language', () async {
    SharedPreferences.setMockInitialValues({});
    await AppStrings.init();
    await AppStrings.setLocale(const Locale('it'));
    addTearDown(() => AppStrings.setLocale(const Locale('en')));
    final titles = <String?>[];
    final bodies = <String?>[];
    final service = WindowsNotificationService(
      showNotification: (toast) async {
        titles.add(toast.title);
        bodies.add(toast.body);
      },
    );
    await service.showLowBatteryAlert(level: 20);
    await service.showHighBatteryAlert(level: 80);
    await service.showMonitorAlert(MonitorAlert.fastDrain);
    await service.showUpdateNotification(version: '1.3.1');
    expect(titles, [
      'Batteria scarica',
      'Soglia di carica raggiunta',
      'La batteria si scarica più in fretta del solito',
      'Aggiornamento disponibile',
    ]);
    expect(bodies[0], contains('20%'));
    expect(bodies[1], contains('80%'));
    expect(bodies[3], contains('1.3.1'));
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
