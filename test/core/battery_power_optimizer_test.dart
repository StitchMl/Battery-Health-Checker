import 'package:battery_checker/core/services/battery_power_optimizer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  late BatteryPowerMode? active;
  late List<BatteryPowerMode> writes;
  late bool rejected;
  late BatteryPowerOptimizer optimizer;

  BatteryPowerOptimizer newOptimizer() => BatteryPowerOptimizer(
    prefs: prefs,
    read: () async => active,
    change: (expected, target) async {
      if (target == BatteryPowerMode.efficiency) {
        expect(prefs.getString('battery_previous_power_mode'), expected.name);
      }
      if (active != expected) return BatteryPowerChange.changedElsewhere;
      writes.add(target);
      if (rejected) return BatteryPowerChange.denied;
      active = target;
      return BatteryPowerChange.applied;
    },
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    active = BatteryPowerMode.performance;
    writes = [];
    rejected = false;
    optimizer = newOptimizer();
  });

  test('saves before applying; restore survives restarting the app', () async {
    expect(await optimizer.optimize(), BatteryPowerChange.applied);
    expect(active, BatteryPowerMode.efficiency);
    final replacement = newOptimizer();
    expect((await replacement.inspect()).canRestore, isTrue);
    expect(await replacement.restore(), BatteryPowerChange.applied);
    expect(active, BatteryPowerMode.performance);
    expect((await replacement.inspect()).canRestore, isFalse);
    expect(writes, [BatteryPowerMode.efficiency, BatteryPowerMode.performance]);
  });

  test(
    'restore does not overwrite a mode manually changed in Windows',
    () async {
      await optimizer.optimize();
      active = BatteryPowerMode.balanced;
      expect((await optimizer.inspect()).canRestore, isFalse);
      expect(await optimizer.restore(), BatteryPowerChange.changedElsewhere);
      expect(writes, [BatteryPowerMode.efficiency]);
      expect(active, BatteryPowerMode.balanced);
    },
  );

  test(
    'an already efficient device is not changed or assigned a guessed backup',
    () async {
      active = BatteryPowerMode.efficiency;
      expect(await optimizer.optimize(), BatteryPowerChange.alreadyEfficient);
      expect((await optimizer.inspect()).canRestore, isFalse);
      expect(writes, isEmpty);
    },
  );

  test('missing support and rejected writes never report success', () async {
    active = null;
    expect(await optimizer.optimize(), BatteryPowerChange.unsupported);
    expect(writes, isEmpty);
    active = BatteryPowerMode.performance;
    rejected = true;
    expect(await optimizer.optimize(), BatteryPowerChange.denied);
    expect(active, BatteryPowerMode.performance);
    expect(prefs.getString('battery_previous_power_mode'), isNull);
  });
}
