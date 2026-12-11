import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

enum DesktopSupplyKind { unknown, mains, battery, ups }

final class DesktopSupply {
  final DesktopSupplyKind kind;
  final int? percent;
  final int? minutes;
  final bool? plugged;

  const DesktopSupply(this.kind, {this.percent, this.minutes, this.plugged});

  factory DesktopSupply.fromNative(Map<String, Object?>? values) {
    final kind = switch (values?['kind']) {
      'mains' => DesktopSupplyKind.mains,
      'battery' => DesktopSupplyKind.battery,
      'ups' => DesktopSupplyKind.ups,
      _ => DesktopSupplyKind.unknown,
    };
    final plugged = values?['plugged'];
    final percent = values?['percent'];
    final seconds = values?['seconds'];
    return DesktopSupply(
      kind,
      plugged: plugged is bool ? plugged : null,
      percent:
          kind == DesktopSupplyKind.ups &&
              percent is int &&
              percent >= 0 &&
              percent <= 100
          ? percent
          : null,
      minutes:
          kind == DesktopSupplyKind.ups &&
              plugged == false &&
              seconds is int &&
              seconds > 0 &&
              seconds < 0xffffffff
          ? (seconds / 60).ceil()
          : null,
    );
  }
}

final class DesktopPowerSnapshot {
  final DesktopSupply supply;
  final String? scheme;
  final String? sleep;
  final String? wake;

  const DesktopPowerSnapshot({
    required this.supply,
    this.scheme,
    this.sleep,
    this.wake,
  });
}

/// Read-only desktop diagnostics. Raw Windows reports retain the system
/// language so unsupported sleep states are not mislabeled as available.
final class WindowsDesktopPower {
  static const _metrics = MethodChannel('battery_checker/windows_metrics');
  final Future<String?> Function(String)? command;
  final Future<Map<String, Object?>?> Function()? readSupply;

  const WindowsDesktopPower({this.command, this.readSupply});

  Future<DesktopSupply> supply() async {
    try {
      final values =
          await (readSupply?.call() ??
              _metrics.invokeMapMethod<String, Object?>('systemSupply'));
      return DesktopSupply.fromNative(values);
    } on PlatformException {
      return const DesktopSupply(DesktopSupplyKind.unknown);
    } on MissingPluginException {
      return const DesktopSupply(DesktopSupplyKind.unknown);
    }
  }

  Future<DesktopPowerSnapshot> load() async {
    final supplyFuture = supply();
    final reports = await Future.wait([
      _safeRead('/getactivescheme'),
      _safeRead('/a'),
      _safeRead('/lastwake'),
    ]);
    final reportedScheme = reports[0];
    final scheme = reportedScheme == null
        ? null
        : RegExp(
            r'[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\s*\(([^\r\n]+)\)\s*$',
            caseSensitive: false,
          ).firstMatch(reportedScheme)?.group(1)?.trim();
    return DesktopPowerSnapshot(
      supply: await supplyFuture,
      scheme: scheme == null || scheme.isEmpty ? reportedScheme : scheme,
      sleep: reports[1],
      wake: reports[2],
    );
  }

  Future<String?> _safeRead(String argument) async {
    try {
      final value = (await (command ?? _readPowercfg)(argument))?.trim();
      if (value == null || value.isEmpty) return null;
      return value.length > 6000 ? '${value.substring(0, 6000)}…' : value;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _readPowercfg(String argument) async {
    if (!Platform.isWindows) return null;
    final root = Platform.environment['SystemRoot'];
    if (root == null || root.isEmpty) return null;
    final process = await Process.start('$root\\System32\\powercfg.exe', [
      argument,
    ]);
    try {
      final result = await Future.wait<Object>([
        process.exitCode,
        process.stdout.transform(systemEncoding.decoder).join(),
        process.stderr.drain<void>().then((_) => true),
      ]).timeout(const Duration(seconds: 6));
      return result[0] == 0 ? result[1] as String : null;
    } on TimeoutException {
      process.kill();
      return null;
    }
  }
}
