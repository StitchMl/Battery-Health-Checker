import 'package:battery_checker/domain/entities/battery_info.dart';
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
  bool get hasData => true;

  @override
  String? get errorMessage => null;

  @override
  Future<void> refresh() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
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
}
