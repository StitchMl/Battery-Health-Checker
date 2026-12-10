import 'package:battery_checker/domain/entities/battery_info.dart';
import 'package:battery_checker/domain/entities/battery_monitor.dart';
import 'package:battery_checker/domain/entities/capacity_sample.dart';
import 'package:battery_checker/presentation/pages/insights/insights_screen.dart';
import 'package:battery_checker/presentation/providers/battery_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:battery_checker/core/l10n/app_strings.dart';
import 'package:flutter_test/flutter_test.dart';

class _ReadOnlyBattery extends ChangeNotifier implements BatteryProvider {
  @override
  final batteryInfo = BatteryInfo(
    level: 76,
    isCharging: false,
    designCapacityMwh: 57000,
    fullChargeCapacityMwh: 51000,
    powerRateMw: -12340,
    history: [
      CapacitySample(DateTime(2026, 11, 1), 52000, 57000),
      CapacitySample(DateTime(2026, 12, 1), 51000, 57000),
    ],
  );

  @override
  List<BatteryPoint> get monitorPoints {
    final time = DateTime.now();
    return [
      BatteryPoint(time.subtract(const Duration(minutes: 27)), 82, true),
      BatteryPoint(time.subtract(const Duration(minutes: 25)), 83, true),
      BatteryPoint(time.subtract(const Duration(minutes: 1)), 76, false),
    ];
  }

  @override
  bool get smartAlertsEnabled => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'charge and capacity charts and on-demand diagnostics render at desktop minimum',
    (tester) async {
      final provider = _ReadOnlyBattery();
      addTearDown(provider.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: InsightsScreen(provider: provider)),
        ),
      );
      expect(find.text('12.3 W'), findsOneWidget);
      expect(find.text('Charge history'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      await tester.tap(find.text('7 days'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
            .selected,
        {true},
      );
      await tester.scrollUntilVisible(find.text('Battery report'), 250);
      expect(find.text('SleepStudy (last 3 days)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Italian diagnostics and decimal numbers use the app locale', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await AppStrings.init();
    await AppStrings.setLocale(const Locale('it'));
    addTearDown(() => AppStrings.setLocale(const Locale('en')));
    final provider = _ReadOnlyBattery();
    addTearDown(provider.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: AppStrings.currentLocale,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppStrings.supportedLocales,
        home: Scaffold(body: InsightsScreen(provider: provider)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Storico e diagnosi'), findsOneWidget);
    expect(find.text('12,3 W'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Report della batteria'), 250);
    expect(find.text('SleepStudy (ultimi 3 giorni)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
