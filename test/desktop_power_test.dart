import 'package:battery_checker/core/services/windows_desktop_power.dart';
import 'package:battery_checker/core/services/windows_computer_history.dart';
import 'package:battery_checker/core/services/windows_notification_service.dart';
import 'package:battery_checker/data/datasources/windows_battery_data_source.dart';
import 'package:battery_checker/data/repositories/settings_repository_impl.dart';
import 'package:battery_checker/domain/entities/battery_info.dart';
import 'package:battery_checker/domain/repositories/battery_repository.dart';
import 'package:battery_checker/presentation/pages/battery/battery_screen.dart';
import 'package:battery_checker/presentation/providers/alerts_provider.dart';
import 'package:battery_checker/presentation/providers/battery_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DesktopRepository implements BatteryRepository {
  final bool ups;
  const _DesktopRepository({required this.ups});
  @override
  Future<BatteryInfo> getBatteryInfo({bool forceRefreshReport = false}) async {
    throw NoBatteryException(ups: ups);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'data source bypasses battery reports for Windows desktop and UPS',
    () async {
      const channel = MethodChannel('battery_checker/windows_metrics');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var kind = 'mains';
      final methods = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        methods.add(call.method);
        return <String, Object?>{'kind': kind};
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final data = WindowsBatteryDataSource();
      await expectLater(
        data.getBatteryInfo(),
        throwsA(isA<NoBatteryException>().having((e) => e.ups, 'ups', isFalse)),
      );
      kind = 'ups';
      await expectLater(
        data.getBatteryInfo(),
        throwsA(isA<NoBatteryException>().having((e) => e.ups, 'ups', isTrue)),
      );
      expect(methods, ['systemSupply', 'systemSupply']);
    },
  );

  test(
    'read-only diagnostics use fixed projections and retain local Windows text',
    () async {
      final commands = <String>[];
      final info = await WindowsDesktopPower(
        command: (argument) async {
          commands.add(argument);
          return switch (argument) {
            '/getactivescheme' =>
              'GUID: 381b4222-f694-41f0-9685-ff5bb260df2e  (Bilanciato)',
            '/a' => 'Stati disponibili:\r\n    Standby (S3)\r\n',
            '/lastwake' => throw StateError('unavailable'),
            _ => throw StateError(argument),
          };
        },
      ).load();
      expect(commands, ['/getactivescheme', '/a', '/lastwake']);
      expect(info.scheme, 'Bilanciato');
      expect(info.sleep, contains('Standby (S3)'));
      expect(info.wake, isNull);
    },
  );

  test('UPS shows only substantiated percent and remaining time', () {
    final real = DesktopSupply.fromNative({
      'kind': 'ups',
      'percent': 72,
      'seconds': 360,
      'plugged': false,
    });
    expect(real.kind, DesktopSupplyKind.ups);
    expect(real.percent, 72);
    expect(real.minutes, 6);
    final unknown = DesktopSupply.fromNative({
      'kind': 'ups',
      'percent': 255,
      'seconds': 4294967295,
      'plugged': false,
    });
    expect(unknown.percent, isNull);
    expect(unknown.minutes, isNull);
    expect(
      DesktopSupply.fromNative({
        'kind': 'battery',
        'percent': 72,
        'seconds': 360,
        'plugged': false,
      }).percent,
      isNull,
    );
  });

  for (final ups in [false, true]) {
    testWidgets('main screen opens in read-only mode; UPS=$ups', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final alerts = AlertsProvider(
        settingsRepository: SettingsRepositoryImpl(prefs: prefs),
      );
      final provider = BatteryProvider(
        repository: _DesktopRepository(ups: ups),
        alertsProvider: alerts,
        notificationService: WindowsNotificationService(
          showNotification: (_) async {},
        ),
      );
      addTearDown(provider.dispose);
      addTearDown(alerts.dispose);
      await provider.fetchBatteryInfo();
      final source = WindowsDesktopPower(
        command: (_) async => null,
        readSupply: () async => {
          'kind': ups ? 'ups' : 'mains',
          if (ups) 'percent': 72,
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BatteryScreen(
              batteryProvider: provider,
              desktopPower: source,
              computerHistory: Future.value(const ComputerHistory()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('PC power'), findsOneWidget);
      expect(find.text('Active power plan'), findsOneWidget);
      expect(find.text('First physical power-on'), findsOneWidget);
      expect(find.text('72%'), ups ? findsOneWidget : findsNothing);
      expect(find.text('Battery health'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
