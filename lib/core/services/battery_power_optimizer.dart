import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum BatteryPowerMode { efficiency, balanced, performance }

enum BatteryPowerChange {
  applied,
  alreadyEfficient,
  noPrevious,
  changedElsewhere,
  unsupported,
  denied,
  unverified,
  storageFailed,
  busy,
}

class BatteryPowerSnapshot {
  final BatteryPowerMode? current;
  final bool canRestore;

  const BatteryPowerSnapshot(this.current, {required this.canRestore});
}

/// Manual-only controller for the Windows *on-battery* mode. Changes the
/// configured preference, not the effective policy or the AC mode.
class BatteryPowerOptimizer {
  static const _backupKey = 'battery_previous_power_mode';
  static const _channel = MethodChannel('battery_checker/windows_metrics');
  final SharedPreferences _prefs;
  final Future<BatteryPowerMode?> Function() _read;
  final Future<BatteryPowerChange> Function(BatteryPowerMode, BatteryPowerMode)
  _change;
  bool _busy = false;

  BatteryPowerOptimizer({
    required SharedPreferences prefs,
    Future<BatteryPowerMode?> Function()? read,
    Future<BatteryPowerChange> Function(BatteryPowerMode, BatteryPowerMode)?
    change,
  }) : _prefs = prefs,
       _read = read ?? _readNative,
       _change = change ?? _changeNative;

  BatteryPowerMode? get _backup {
    final mode = _parse(_prefs.getString(_backupKey));
    return mode == BatteryPowerMode.efficiency ? null : mode;
  }

  Future<BatteryPowerSnapshot> inspect() async {
    final mode = await _read();
    return BatteryPowerSnapshot(
      mode,
      canRestore: mode == BatteryPowerMode.efficiency && _backup != null,
    );
  }

  Future<BatteryPowerChange> optimize() => _run(() async {
    final previous = await _read();
    if (previous == null) return BatteryPowerChange.unsupported;
    if (previous == BatteryPowerMode.efficiency) {
      return BatteryPowerChange.alreadyEfficient;
    }
    // Never set the mode if we cannot first persist the restore point.
    try {
      if (!await _prefs.setString(_backupKey, previous.name)) {
        return BatteryPowerChange.storageFailed;
      }
    } catch (_) {
      return BatteryPowerChange.storageFailed;
    }
    final result = await _change(previous, BatteryPowerMode.efficiency);
    if (result != BatteryPowerChange.applied &&
        result != BatteryPowerChange.unverified) {
      await _forgetBackup();
    }
    return result;
  });

  Future<BatteryPowerChange> restore() => _run(() async {
    final previous = _backup;
    if (previous == null) return BatteryPowerChange.noPrevious;
    final current = await _read();
    if (current == null) return BatteryPowerChange.unsupported;
    if (current != BatteryPowerMode.efficiency) {
      await _forgetBackup();
      return BatteryPowerChange.changedElsewhere;
    }
    final result = await _change(BatteryPowerMode.efficiency, previous);
    if (result == BatteryPowerChange.applied ||
        result == BatteryPowerChange.changedElsewhere) {
      await _forgetBackup();
    }
    return result;
  });

  Future<void> _forgetBackup() async {
    try {
      await _prefs.remove(_backupKey);
    } catch (_) {
      // A stale backup is never applied if the current mode has changed.
    }
  }

  Future<BatteryPowerChange> _run(
    Future<BatteryPowerChange> Function() work,
  ) async {
    if (_busy) return BatteryPowerChange.busy;
    _busy = true;
    try {
      return await work();
    } finally {
      _busy = false;
    }
  }

  static BatteryPowerMode? _parse(String? value) =>
      BatteryPowerMode.values.where((mode) => mode.name == value).firstOrNull;

  static Future<BatteryPowerMode?> _readNative() async {
    try {
      return _parse(
        await _channel.invokeMethod<String>('readBatteryPowerMode'),
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<BatteryPowerChange> _changeNative(
    BatteryPowerMode expected,
    BatteryPowerMode target,
  ) async {
    try {
      final result = await _channel.invokeMethod<String>(
        'setBatteryPowerMode',
        {'expected': expected.name, 'target': target.name},
      );
      return switch (result) {
        'applied' => BatteryPowerChange.applied,
        'changed' => BatteryPowerChange.changedElsewhere,
        'unverified' => BatteryPowerChange.unverified,
        'unsupported' => BatteryPowerChange.unsupported,
        _ => BatteryPowerChange.denied,
      };
    } on PlatformException {
      return BatteryPowerChange.denied;
    } on MissingPluginException {
      return BatteryPowerChange.unsupported;
    }
  }
}
