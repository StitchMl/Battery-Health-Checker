import 'package:battery_checker/core/services/battery_power_optimizer.dart';
import 'package:battery_checker/presentation/pages/battery/battery_power_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('only changes the battery mode after a click and restores it', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var active = BatteryPowerMode.balanced;
    var writes = 0;
    final optimizer = BatteryPowerOptimizer(
      prefs: prefs,
      read: () async => active,
      change: (expected, target) async {
        expect(active, expected);
        active = target;
        writes++;
        return BatteryPowerChange.applied;
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BatteryPowerControls(optimizer: optimizer)),
      ),
    );
    await tester.pumpAndSettle();
    expect(writes, 0);
    expect(find.text('Battery power mode: Balanced'), findsOneWidget);
    await tester.tap(find.text('Optimize on battery'));
    await tester.pumpAndSettle();
    expect(active, BatteryPowerMode.efficiency);
    expect(find.text('Restore previous mode'), findsOneWidget);
    await tester.tap(find.text('Restore previous mode'));
    await tester.pumpAndSettle();
    expect(active, BatteryPowerMode.balanced);
    expect(find.text('Previous battery power mode restored.'), findsOneWidget);
    expect(writes, 2);
    expect(tester.takeException(), isNull);
  });
}
