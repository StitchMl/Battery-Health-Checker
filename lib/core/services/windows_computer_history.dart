import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:xml/xml.dart';

/// Retained Windows observations. Neither field identifies the first
/// physical power-on of the computer.
class ComputerHistory {
  final DateTime? firstRecordedBoot;
  final DateTime? windowsInstall;

  const ComputerHistory({this.firstRecordedBoot, this.windowsInstall});
}

class WindowsComputerHistory {
  static const _provider = 'Microsoft-Windows-Kernel-General';
  static const _startupQuery =
      "*[System[Provider[@Name='$_provider'] and (EventID=12)]]";
  static final _isoUtc = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.\d+)?Z$',
  );
  static final _installDate = RegExp(
    r'^[ \t]*InstallDate[ \t]+REG_DWORD[ \t]+0x([0-9a-f]{1,8})[ \t]*\r?$',
    multiLine: true,
    caseSensitive: false,
  );

  static Future<ComputerHistory> load({
    DateTime? now,
    Future<String?> Function(String, List<String>)? run,
  }) async {
    final clock = now ?? DateTime.now();
    final command = run ?? _readCommand;
    // A denied or unavailable source must not hide a successful reading.
    final values = await Future.wait([
      _safeRead(command, 'wevtutil.exe', [
        'qe',
        'System',
        '/q:$_startupQuery',
        '/rd:false',
        '/c:1',
        '/f:xml',
        '/uni:false',
      ]),
      _safeRead(command, 'reg.exe', [
        'query',
        r'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion',
        '/v',
        'InstallDate',
        '/reg:64',
      ]),
    ]);
    return ComputerHistory(
      firstRecordedBoot: parseBoot(values[0], clock),
      windowsInstall: parseInstall(values[1], clock),
    );
  }

  static Future<String?> _safeRead(
    Future<String?> Function(String, List<String>) command,
    String exe,
    List<String> args,
  ) async {
    try {
      return await command(exe, args);
    } on Exception {
      return null;
    }
  }

  static Future<String?> _readCommand(String exe, List<String> args) async {
    final systemRoot = Platform.environment['SystemRoot'];
    if (!Platform.isWindows || systemRoot == null || systemRoot.isEmpty) {
      return null;
    }
    final process = await Process.start('$systemRoot\\System32\\$exe', args);
    try {
      final result = await Future.wait<Object>([
        process.exitCode,
        process.stdout
            .transform(const Utf8Decoder(allowMalformed: true))
            .join(),
        process.stderr.drain<void>().then((_) => ''),
      ]).timeout(const Duration(seconds: 8));
      return result[0] == 0 ? result[1] as String : null;
    } on TimeoutException {
      process.kill();
      return null;
    }
  }

  static DateTime? parseBoot(String? xml, DateTime now) {
    if (xml == null || xml.trim().isEmpty) return null;
    try {
      final document = XmlDocument.parse(xml.trim());
      DateTime? earliest;
      for (final event in document.findAllElements('Event')) {
        final system = event.getElement('System');
        if (system?.getElement('Provider')?.getAttribute('Name') != _provider ||
            system?.getElement('EventID')?.innerText.trim() != '12') {
          continue;
        }
        final data = event.getElement('EventData')?.findElements('Data');
        final start = data
            ?.where((entry) => entry.getAttribute('Name') == 'StartTime')
            .firstOrNull
            ?.innerText;
        final recorded = system
            ?.getElement('TimeCreated')
            ?.getAttribute('SystemTime');
        final date = _timestamp(start, now) ?? _timestamp(recorded, now);
        if (date != null && (earliest == null || date.isBefore(earliest))) {
          earliest = date;
        }
      }
      return earliest;
    } on XmlException {
      return null;
    }
  }

  static DateTime? parseInstall(String? registryOutput, DateTime now) {
    if (registryOutput == null) return null;
    final value = _installDate.firstMatch(registryOutput)?[1];
    if (value == null) return null;
    final seconds = int.tryParse(value, radix: 16);
    if (seconds == null || seconds == 0) return null;
    final date = DateTime.fromMillisecondsSinceEpoch(
      seconds * 1000,
      isUtc: true,
    );
    return _valid(date, now) ? date : null;
  }

  static DateTime? _timestamp(String? source, DateTime now) {
    final value = source?.trim() ?? '';
    final match = _isoUtc.firstMatch(value);
    if (match == null) return null;
    final date = DateTime.tryParse(value);
    if (date == null || !_valid(date, now)) return null;
    final expected = [
      date.year,
      date.month,
      date.day,
      date.hour,
      date.minute,
      date.second,
    ];
    // DateTime accepts overflowing components; log timestamps must not.
    for (var i = 0; i < expected.length; i++) {
      if (expected[i] != int.parse(match[i + 1]!)) return null;
    }
    return date;
  }

  static bool _valid(DateTime date, DateTime now) =>
      date.year >= 2000 && !date.isAfter(now);
}
