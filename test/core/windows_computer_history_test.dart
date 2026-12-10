import 'package:battery_checker/core/services/windows_computer_history.dart';
import 'package:flutter_test/flutter_test.dart';

String event(
  String start, {
  String created = '2026-09-15T07:03:02Z',
  String provider = 'Microsoft-Windows-Kernel-General',
  int id = 12,
}) =>
    '''
<Event xmlns="http://schemas.microsoft.com/win/2004/08/events/event">
  <System><Provider Name="$provider"/><EventID>$id</EventID>
  <TimeCreated SystemTime="$created"/><EventRecordID>700</EventRecordID></System>
  <EventData><Data Name="StartTime">$start</Data></EventData>
</Event>
''';

void main() {
  final now = DateTime.utc(2026, 12, 10);
  test('uses the boot timestamp from a genuine Kernel-General event', () {
    expect(
      WindowsComputerHistory.parseBoot(
        event('2026-09-15T07:00:00.1234567Z'),
        now,
      ),
      DateTime.utc(2026, 9, 15, 7, 0, 0, 123, 456),
    );
  });

  test(
    'falls back to the event timestamp, rejecting unrelated and future logs',
    () {
      expect(
        WindowsComputerHistory.parseBoot(event(''), now),
        DateTime.utc(2026, 9, 15, 7, 3, 2),
      );
      expect(WindowsComputerHistory.parseBoot(event('', id: 13), now), isNull);
      expect(
        WindowsComputerHistory.parseBoot(event('', provider: 'unrelated'), now),
        isNull,
      );
      expect(
        WindowsComputerHistory.parseBoot(
          event('2027-01-01T04:05:06Z', created: '2027-01-01T04:05:06Z'),
          now,
        ),
        isNull,
      );
      expect(WindowsComputerHistory.parseBoot('<Event', now), isNull);
    },
  );

  test(
    'handles namespaced records in an optional Events wrapper, oldest first',
    () {
      final xml =
          '<Events>${event('2026-10-12T00:00:00Z')}'
          '${event('2026-09-15T07:00:00Z')}</Events>';
      expect(
        WindowsComputerHistory.parseBoot(xml, now),
        DateTime.utc(2026, 9, 15, 7),
      );
    },
  );

  test('reads InstallDate as UTC epoch seconds, never treats it as a boot', () {
    final install = DateTime.utc(2026, 5, 1, 8);
    final hex = (install.millisecondsSinceEpoch ~/ 1000).toRadixString(16);
    expect(
      WindowsComputerHistory.parseInstall(
        '  InstallDate   REG_DWORD   0x$hex\r\n',
        now,
      ),
      install,
    );
    expect(
      WindowsComputerHistory.parseInstall(
        '  InstallDate   REG_DWORD   0x0',
        now,
      ),
      isNull,
    );
    expect(
      WindowsComputerHistory.parseInstall(
        '  OtherDate   REG_DWORD   0x$hex',
        now,
      ),
      isNull,
    );
  });

  test(
    'only reads relevant records; a blocked registry does not hide startup',
    () async {
      final results = await WindowsComputerHistory.load(
        now: now,
        run: (exe, args) async {
          if (exe == 'wevtutil.exe') {
            expect(args.take(2), ['qe', 'System']);
            expect(args, containsAll(['/rd:false', '/c:1', '/f:xml']));
            return event('');
          }
          expect(exe, 'reg.exe');
          expect(args.first, 'query');
          throw const FormatException('unavailable');
        },
      );
      expect(results.firstRecordedBoot, DateTime.utc(2026, 9, 15, 7, 3, 2));
      expect(results.windowsInstall, isNull);
    },
  );
}
