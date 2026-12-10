import 'package:battery_checker/domain/entities/battery_service_dates.dart';
import 'package:flutter_test/flutter_test.dart';

int pack(int y, int m, int d) => ((y - 1980) << 9) | (m << 5) | d;

void main() {
  final today = DateTime(2026, 12, 10);
  test(
    'uses Lenovo manufacture date if the Windows battery interface omits it',
    () {
      final dates = BatteryServiceDates.fromNative({
        'lenovo': true,
        'manufacturePacked': pack(2025, 6, 26),
        'firstUsePacked': pack(2026, 7, 9),
      }, today);
      expect(dates.manufactured, DateTime(2025, 6, 26));
      expect(dates.firstUse, DateTime(2026, 7, 9));
      expect(dates.manufactureFromLenovo, isTrue);
    },
  );

  test(
    'prefers the standard date and rejects dates from an inconsistent pack',
    () {
      final dates = BatteryServiceDates.fromNative({
        'year': 2026,
        'month': 1,
        'day': 7,
        'lenovo': true,
        'manufacturePacked': pack(2025, 6, 26),
        'firstUsePacked': pack(2026, 7, 9),
      }, today);
      expect(dates.manufactured, DateTime(2026, 1, 7));
      expect(dates.firstUse, isNull);
      expect(dates.manufactureFromLenovo, isFalse);
    },
  );

  test(
    'no fake date for zero, all ones, invalid calendar, or future values',
    () {
      for (final packed in [0, 0xffff, pack(2026, 2, 30), pack(2027, 1, 1)]) {
        final result = BatteryServiceDates.fromNative({
          'lenovo': true,
          'manufacturePacked': packed,
          'firstUsePacked': packed,
        }, today);
        expect(result.manufactured, isNull);
        expect(result.firstUse, isNull);
      }
    },
  );

  test('first use cannot predate manufacture or arrive from other OEMs', () {
    expect(
      BatteryServiceDates.fromNative({
        'lenovo': true,
        'manufacturePacked': pack(2026, 4, 8),
        'firstUsePacked': pack(2026, 4, 7),
      }, today).firstUse,
      isNull,
    );
    expect(
      BatteryServiceDates.fromNative({
        'firstUsePacked': pack(2026, 4, 8),
      }, today).firstUse,
      isNull,
    );
  });
}
