import 'dart:io';
import 'package:battery_checker/core/services/battery_diagnostics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory scratch;

  setUp(
    () async =>
        scratch = await Directory.systemTemp.createTemp('battery-test-'),
  );
  tearDown(() async => scratch.delete(recursive: true));

  test(
    'runs only a bounded SleepStudy and returns the actual generated file',
    () async {
      final diagnostics = BatteryDiagnostics(
        makeDirectory: () => scratch.createTemp('report-'),
        run: (args) async {
          expect(args, hasLength(5));
          expect(args.take(2), ['/sleepstudy', '/output']);
          expect(args.skip(3), ['/duration', '3']);
          await File(args[2]).writeAsString('<html>ok</html>');
          return 0;
        },
      );
      final generated = await diagnostics.generate(BatteryDiagnostic.sleep);
      expect(await generated.exists(), isTrue);
    },
  );

  test(
    'missing report is explicit and cleans up the incomplete directory',
    () async {
      final diagnostics = BatteryDiagnostics(
        makeDirectory: () => scratch.createTemp('report-'),
        run: (args) async {
          expect(args.take(2), ['/batteryreport', '/output']);
          return 0;
        },
      );
      await expectLater(
        diagnostics.generate(BatteryDiagnostic.battery),
        throwsA(
          isA<DiagnosticException>().having(
            (e) => e.reason,
            'reason',
            DiagnosticFailure.noReport,
          ),
        ),
      );
      expect(await scratch.list().length, 0);
    },
  );
  test(
    'manual SleepStudy makes a local target, not an elevated app copy',
    () async {
      final diagnostics = BatteryDiagnostics(
        makeDirectory: () => scratch.createTemp("O'Brien-"),
        run: (args) async => throw StateError('should not run a command'),
      );
      final manual = await diagnostics.prepareManualSleepStudy();
      expect(manual.command, contains('powercfg.exe'));
      expect(manual.command, contains('/sleepstudy /duration 3 /output '));
      expect(manual.command, contains("O''Brien"));
      expect(manual.report.path, endsWith('sleep-study.html'));
      expect(await manual.report.exists(), isFalse);
    },
  );
}
