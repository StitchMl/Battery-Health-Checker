import 'package:battery_checker/data/repositories/settings_repository_impl.dart';
import 'package:battery_checker/presentation/pages/battery/battery_care_card.dart';
import 'package:battery_checker/presentation/providers/alerts_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:battery_checker/domain/entities/battery_info.dart';
import 'package:battery_checker/domain/entities/capacity_sample.dart';
import 'package:battery_checker/presentation/pages/battery/battery_screen.dart';
import 'package:battery_checker/presentation/providers/battery_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _ReadOnlyBattery extends ChangeNotifier implements BatteryProvider {
  _ReadOnlyBattery(this.batteryInfo);

  @override
  final BatteryInfo batteryInfo;

  @override
  bool get isLoading => false;

  @override
  bool get isRefreshing => false;

  @override
  bool get hasData => true;

  @override
  String? get errorMessage => null;

  @override
  Future<void> refresh() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('does not present a Windows observation as a manufacture date', (
    tester,
  ) async {
    final provider = _ReadOnlyBattery(
      BatteryInfo(
        level: 93,
        isCharging: false,
        isPluggedIn: true,
        designCapacityMwh: 57000,
        fullChargeCapacityMwh: 51000,
        history: [CapacitySample(DateTime(2025, 6, 12), 53000, 57000)],
      ),
    );
    addTearDown(provider.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BatteryScreen(batteryProvider: provider, isActive: false),
        ),
      ),
    );
    expect(find.text('Plugged in · not charging'), findsOneWidget);
    expect(find.text('Manufactured'), findsOneWidget);
    expect(find.text('Time since manufacture'), findsNothing);
    expect(find.text('Oldest Windows capacity record'), findsOneWidget);
    expect(
      find.textContaining('may include earlier batteries'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows useful readings and keeps identifiers collapsed', (
    tester,
  ) async {
    final provider = _ReadOnlyBattery(
      BatteryInfo(
        level: 65,
        isCharging: false,
        designCapacityMwh: 50000,
        fullChargeCapacityMwh: 39000,
        manufactureDate: DateTime(2024, 6, 12),
        runtimeMinutes: 122,
        cycleCount: '191',
        serialNumber: 'test-serial',
      ),
    );
    addTearDown(provider.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BatteryScreen(batteryProvider: provider, isActive: false),
        ),
      ),
    );
    expect(find.text('22%'), findsOneWidget);
    expect(find.text('2 h 2 min'), findsOneWidget);
    expect(find.text('191'), findsOneWidget);
    expect(find.text('Manufactured'), findsOneWidget);
    expect(find.text('test-serial'), findsNothing);
    final details = find.text('Technical details');
    await tester.ensureVisible(details);
    await tester.tap(details);
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('test-serial'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('care preset persists app reminders and explains charge limits', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repository = SettingsRepositoryImpl(prefs: prefs);
    final alerts = AlertsProvider(settingsRepository: repository);
    addTearDown(alerts.dispose);
    await alerts.loadSettings();
    await alerts.setHighThreshold(95);
    await alerts.setLowAlertEnabled(false);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: BatteryCareCard(
              battery: const BatteryInfo(
                level: 93,
                isCharging: false,
                isPluggedIn: true,
                energySaver: false,
                designCapacityMwh: 57000,
                fullChargeCapacityMwh: 51000,
              ),
              alerts: alerts,
            ),
          ),
        ),
      ),
    );
    expect(find.text('Windows power settings'), findsOneWidget);
    expect(find.text('Battery use by app'), findsOneWidget);
    expect(
      find.textContaining('Reminders do not stop charging'),
      findsOneWidget,
    );
    final preset = find.text('Set 20% / 80% reminders');
    await tester.ensureVisible(preset);
    await tester.tap(preset);
    await tester.pumpAndSettle();
    expect(await repository.getLowThreshold(), 20);
    expect(await repository.getHighThreshold(), 80);
    expect(await repository.isLowAlertEnabled(), isTrue);
    expect(await repository.isHighAlertEnabled(), isTrue);
    expect(find.text('20% / 80% reminders enabled'), findsOneWidget);
  });

  testWidgets('labels the Lenovo date as battery first use, not PC power-on', (
    tester,
  ) async {
    final provider = _ReadOnlyBattery(
      BatteryInfo(
        level: 76,
        isCharging: false,
        designCapacityMwh: 57000,
        fullChargeCapacityMwh: 51000,
        manufactureDate: DateTime(2025, 6, 26),
        batteryFirstUseDate: DateTime(2026, 9, 15),
        lenovoBatteryDates: true,
        manufactureFromLenovo: true,
      ),
    );
    addTearDown(provider.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BatteryScreen(batteryProvider: provider, isActive: false),
        ),
      ),
    );
    final row = find.text('Battery first use (Lenovo)');
    await tester.ensureVisible(row);
    expect(row, findsOneWidget);
    expect(find.text('09/15/2026'), findsOneWidget);
    expect(
      find.textContaining('not the computer’s first power-on'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
