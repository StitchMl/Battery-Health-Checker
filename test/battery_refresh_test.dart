import 'dart:async';

import 'package:battery_checker/core/services/windows_notification_service.dart';
import 'package:battery_checker/data/datasources/windows_battery_data_source.dart';
import 'package:battery_checker/data/repositories/settings_repository_impl.dart';
import 'package:battery_checker/domain/entities/battery_info.dart';
import 'package:battery_checker/domain/repositories/battery_repository.dart';
import 'package:battery_checker/presentation/pages/battery/battery_screen.dart';
import 'package:battery_checker/presentation/providers/alerts_provider.dart';
import 'package:battery_checker/presentation/providers/battery_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const battery = BatteryInfo(
  level: 64,
  isCharging: false,
  designCapacityMwh: 50000,
  fullChargeCapacityMwh: 47000,
);

class ControlledBatteryRepository implements BatteryRepository {
  final modes = <bool>[];
  final reads = <Completer<BatteryInfo>>[];

  @override
  Future<BatteryInfo> getBatteryInfo({bool forceRefreshReport = false}) {
    modes.add(forceRefreshReport);
    final read = Completer<BatteryInfo>();
    reads.add(read);
    return read.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ControlledBatteryRepository repository;
  late BatteryProvider provider;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    repository = ControlledBatteryRepository();
    final alerts = AlertsProvider(
      settingsRepository: SettingsRepositoryImpl(prefs: prefs),
    );
    provider = BatteryProvider(
      repository: repository,
      alertsProvider: alerts,
      notificationService: WindowsNotificationService(
        showNotification: (_) async {},
      ),
    );
    addTearDown(provider.dispose);
    addTearDown(alerts.dispose);
  });

  test(
    'manual refresh during polling queues one full report and waits for it',
    () async {
      final poll = provider.fetchBatteryInfo();
      final first = provider.refresh();
      final second = provider.refresh();
      var finished = false;
      unawaited(first.then((_) => finished = true));
      expect(repository.modes, [false]);

      repository.reads[0].complete(battery);
      await poll;
      expect(repository.modes, [false, true]);
      expect(finished, isFalse);
      await provider.fetchBatteryInfo();
      expect(repository.modes, [false, true]);
      repository.reads[1].complete(battery);
      await Future.wait([first, second]);
      expect(finished, isTrue);
    },
  );

  test('confirmed missing battery clears previous reading', () async {
    final first = provider.fetchBatteryInfo();
    repository.reads[0].complete(battery);
    await first;
    final next = provider.refresh();
    repository.reads[1].completeError(NoBatteryException());
    await next;
    expect(provider.batteryInfo, isNull);
    expect(provider.isNoBattery, isTrue);
  });

  testWidgets('battery screen labels cached readings until a retry succeeds', (
    tester,
  ) async {
    final original = provider.fetchBatteryInfo();
    repository.reads[0].complete(battery);
    await original;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BatteryScreen(batteryProvider: provider, isActive: false),
        ),
      ),
    );
    final read = provider.fetchBatteryInfo();
    repository.reads[1].completeError(BatteryReportException('test error'));
    await read;
    await tester.pump();
    expect(find.text('Showing the last successful reading.'), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'^Last reading: .+ · .+')),
      findsOneWidget,
    );
    expect(provider.batteryInfo, same(battery));

    await tester.tap(find.text('Refresh'));
    repository.reads[2].complete(battery);
    await tester.pumpAndSettle();
    expect(find.text('Showing the last successful reading.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
