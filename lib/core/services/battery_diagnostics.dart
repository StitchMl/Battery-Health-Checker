import 'dart:async';
import 'dart:io';

enum BatteryDiagnostic { battery, sleep }

enum DiagnosticFailure { unavailable, command, timeout, noReport }

final class DiagnosticException implements Exception {
  final DiagnosticFailure reason;
  final int? exitCode;
  const DiagnosticException(this.reason, {this.exitCode});
}

/// A prepared command for the user to paste in an elevated system console.
final class ManualSleepStudy {
  final File report;
  const ManualSleepStudy(this.report);

  String get command {
    final path = report.path.replaceAllMapped(
      RegExp("['‘’‚‛]"),
      (quote) => '${quote[0]}${quote[0]}',
    );
    const base =
        r'& "$env:SystemRoot\System32\powercfg.exe" /sleepstudy /duration 3 /output';
    return "$base '$path'";
  }
}

final class BatteryDiagnostics {
  final Future<int> Function(List<String>) _run;
  final Future<Directory> Function() _makeDirectory;

  BatteryDiagnostics({
    Future<int> Function(List<String>)? run,
    Future<Directory> Function()? makeDirectory,
  }) : _run = run ?? _runPowercfg,
       _makeDirectory =
           makeDirectory ??
           (() =>
               Directory.systemTemp.createTemp('battery-checker-diagnostic-'));

  Future<ManualSleepStudy> prepareManualSleepStudy() async {
    final directory = await _makeDirectory();
    return ManualSleepStudy(
      File('${directory.path}${Platform.pathSeparator}sleep-study.html'),
    );
  }

  Future<File> generate(BatteryDiagnostic kind) async {
    final directory = await _makeDirectory();
    final sleep = kind == BatteryDiagnostic.sleep;
    final path =
        '${directory.path}${Platform.pathSeparator}'
        '${sleep ? 'sleep-study' : 'battery-report'}.html';
    var keep = false;
    try {
      final code = await _run([
        sleep ? '/sleepstudy' : '/batteryreport',
        '/output',
        path,
        if (sleep) ...['/duration', '3'],
      ]);
      if (code != 0) {
        throw DiagnosticException(DiagnosticFailure.command, exitCode: code);
      }
      final report = File(path);
      if (!await report.exists() || await report.length() == 0) {
        throw const DiagnosticException(DiagnosticFailure.noReport);
      }
      keep = true;
      return report;
    } finally {
      if (!keep) {
        try {
          await directory.delete(recursive: true);
        } on FileSystemException {
          // Don't mask the diagnostic failure.
        }
      }
    }
  }

  static Future<int> _runPowercfg(List<String> args) async {
    final root = Platform.environment['SystemRoot'];
    if (!Platform.isWindows || root == null || root.isEmpty) {
      throw const DiagnosticException(DiagnosticFailure.unavailable);
    }
    final process = await Process.start('$root\\System32\\powercfg.exe', args);
    final stdout = process.stdout.drain<void>();
    final stderr = process.stderr.drain<void>();
    try {
      final code = await process.exitCode.timeout(const Duration(seconds: 45));
      await Future.wait([stdout, stderr]);
      return code;
    } on TimeoutException {
      process.kill();
      throw const DiagnosticException(DiagnosticFailure.timeout);
    }
  }
}
