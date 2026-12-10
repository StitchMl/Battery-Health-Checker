import 'package:battery_checker/core/services/windows_power_links.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('power opens the standard Power and battery page first', () async {
    final seen = <String>[];
    final links = WindowsPowerLinks(
      launch: (uri) async {
        seen.add(uri.toString());
        return true;
      },
    );
    expect(await links.openPower(), isTrue);
    expect(seen, ['ms-settings:powersleep']);
  });

  test('app usage falls back to power settings after link failure', () async {
    final seen = <String>[];
    final links = WindowsPowerLinks(
      launch: (uri) async {
        seen.add(uri.toString());
        if (seen.length == 1) throw StateError('unavailable');
        return true;
      },
    );
    expect(await links.openUsage(), isTrue);
    expect(seen, [
      'ms-settings:batterysaver-usagedetails',
      'ms-settings:powersleep',
    ]);
  });

  test('returns failure when Windows rejects every settings route', () async {
    final seen = <String>[];
    final links = WindowsPowerLinks(
      launch: (uri) async {
        seen.add(uri.toString());
        return false;
      },
    );
    expect(await links.openUsage(), isFalse);
    expect(seen.last, 'ms-settings:');
  });
}
