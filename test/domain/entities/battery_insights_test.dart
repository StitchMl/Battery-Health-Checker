import 'package:battery_checker/domain/entities/battery_insights.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('driver dates must be real and not in the future', () {
    final today = DateTime(2026, 12, 10);
    expect(
      BatteryInsights.manufactureDate(2024, 2, 29, today),
      DateTime(2024, 2, 29),
    );
    expect(BatteryInsights.manufactureDate(2023, 2, 29, today), isNull);
    expect(BatteryInsights.manufactureDate(2027, 1, 1, today), isNull);
    expect(BatteryInsights.manufactureDate(0, 0, 0, today), isNull);
  });
  test('age counts complete months from manufacture, not first use', () {
    expect(
      BatteryInsights.completeMonths(
        DateTime(2024, 12, 11),
        DateTime(2026, 12, 10),
      ),
      23,
    );
    expect(
      BatteryInsights.completeMonths(
        DateTime(2024, 2, 29),
        DateTime(2025, 2, 28),
      ),
      12,
    );
  });
  test('missing capacity is not 100 percent wear', () {
    expect(BatteryInsights.wearPercent(50000, 0), isNull);
    expect(BatteryInsights.wearPercent(50000, 39000), 22);
    expect(BatteryInsights.wearPercent(50000, 51000), 0);
  });
  test('runtime is only shown as a valid discharging estimate', () {
    expect(BatteryInsights.runtimeMinutes(3599, false), 59);
    expect(BatteryInsights.runtimeMinutes(51, false), 1);
    expect(BatteryInsights.runtimeMinutes(0xffffffff, false), isNull);
    expect(BatteryInsights.runtimeMinutes(3599, true), isNull);
  });
}
