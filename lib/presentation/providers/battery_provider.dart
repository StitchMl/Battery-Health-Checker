import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/services/windows_notification_service.dart';
import '../../data/datasources/windows_battery_data_source.dart';
import '../../domain/entities/battery_alert_gate.dart';
import '../../domain/entities/battery_info.dart';
import '../../domain/entities/battery_monitor.dart';
import '../../domain/repositories/battery_repository.dart';
import 'alerts_provider.dart';

/// ChangeNotifier managing battery information state.
///
/// - Fetches battery info on demand or periodically.
/// - Caches the powercfg report and only refreshes
///   real-time level on each periodic tick.
/// - Checks alert thresholds and fires notifications.
class BatteryProvider extends ChangeNotifier {
  final BatteryRepository _repository;
  final AlertsProvider _alertsProvider;
  final WindowsNotificationService _notificationService;

  BatteryInfo? _batteryInfo;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isNoBattery = false;
  bool _isUps = false;
  bool _isVirtualBattery = false;
  Timer? _refreshTimer;
  bool _fetchInProgress = false;
  bool _disposed = false;
  bool _pollingPausedForBattery = false;
  Completer<void>? _manualRefresh;
  DateTime? _lastSuccessfulRead;
  final _alertGate = BatteryAlertGate();
  static const _historyKey = 'battery_monitor_v1';
  static const _smartAlertKey = 'battery_smart_alerts';
  final SharedPreferences? _preferences;
  final BatteryMonitor _monitor;
  DateTime? _lastPersisted;
  bool _smartAlertsEnabled;

  BatteryProvider({
    required BatteryRepository repository,
    required AlertsProvider alertsProvider,
    required WindowsNotificationService notificationService,
    SharedPreferences? preferences,
  }) : _repository = repository,
       _alertsProvider = alertsProvider,
       _notificationService = notificationService,
       _preferences = preferences,
       _monitor = BatteryMonitor.restore(
         preferences?.getString(_historyKey),
         now: DateTime.now(),
       ),
       _smartAlertsEnabled = preferences?.getBool(_smartAlertKey) ?? true;

  BatteryInfo? get batteryInfo => _batteryInfo;
  bool get isLoading => _isLoading;
  bool get isRefreshing => _manualRefresh != null;
  DateTime? get lastSuccessfulRead => _lastSuccessfulRead;
  String? get errorMessage => _errorMessage;
  bool get isNoBattery => _isNoBattery;
  bool get isUps => _isUps;
  bool get isVirtualBattery => _isVirtualBattery;
  bool get hasData => _batteryInfo != null;
  bool get smartAlertsEnabled => _smartAlertsEnabled;
  List<BatteryPoint> get monitorPoints => _monitor.points;

  Future<void> setSmartAlertsEnabled(bool enabled) async {
    if (await _preferences?.setBool(_smartAlertKey, enabled) == false) {
      throw StateError('Could not write smart alert preference');
    }
    _smartAlertsEnabled = enabled;
    notifyListeners();
  }

  void _record(BatteryInfo info) {
    final now = DateTime.now();
    if (!_monitor.add(BatteryPoint(now, info.level, info.isPluggedIn))) return;
    if (_smartAlertsEnabled) {
      final alerts = _monitor.findAlerts(now).toList();
      for (final alert in alerts) {
        _monitor.markAlert(alert, now);
        unawaited(_showMonitorAlert(alert));
      }
      if (alerts.isNotEmpty) {
        unawaited(_saveMonitor(now));
        return;
      }
    }
    final last = _lastPersisted;
    if (last == null || now.difference(last).inMinutes >= 10) {
      unawaited(_saveMonitor(now));
    }
  }

  Future<void> saveMonitorBeforeExit() => _saveMonitor(DateTime.now());

  Future<void> _saveMonitor(DateTime now) async {
    final preferences = _preferences;
    if (preferences == null) return;
    _lastPersisted = now;
    try {
      await preferences.setString(_historyKey, _monitor.encode());
    } catch (error) {
      debugPrint('Battery history save failed: ${error.runtimeType}');
    }
  }

  Future<void> _showMonitorAlert(MonitorAlert alert) async {
    try {
      await _notificationService.showMonitorAlert(alert);
    } catch (error) {
      debugPrint('Battery notification unavailable: ${error.runtimeType}');
    }
  }

  /// Fetches battery info. First call runs the full
  /// powercfg report; subsequent calls use cached data
  /// unless [forceRefreshReport] is true.
  Future<void> fetchBatteryInfo({bool forceRefreshReport = false}) {
    if (_disposed) return Future<void>.value();
    if (forceRefreshReport) {
      final existing = _manualRefresh;
      if (existing != null) return existing.future;
      final refresh = _manualRefresh = Completer<void>();
      if (_fetchInProgress) {
        notifyListeners();
      } else {
        unawaited(_readBattery(forceReport: true));
      }
      return refresh.future;
    }
    if (_fetchInProgress) return Future<void>.value();
    return _readBattery(forceReport: false);
  }

  Future<void> _readBattery({required bool forceReport}) async {
    _fetchInProgress = true;
    _isLoading = _batteryInfo == null;
    if (_isLoading || forceReport) notifyListeners();

    try {
      final reading = await _repository.getBatteryInfo(
        forceRefreshReport: forceReport,
      );
      if (_disposed) return;
      _batteryInfo = reading;
      _lastSuccessfulRead = DateTime.now();
      _isNoBattery = false;
      _isUps = false;
      _isVirtualBattery = false;
      _errorMessage = null;
      _checkAlerts();
      _record(reading);
      if (_pollingPausedForBattery) _schedulePolling();
    } on NoBatteryException catch (e) {
      _clearReading();
      _isNoBattery = true;
      _isUps = e.ups;
      _isVirtualBattery = false;
      _errorMessage = null;
      _pausePollingForBattery();
    } on VirtualBatteryException {
      _clearReading();
      _isVirtualBattery = true;
      _isNoBattery = false;
      _isUps = false;
      _errorMessage = AppStrings.tr('error_virtual_battery');
      _pausePollingForBattery();
    } on BatteryReportException catch (e) {
      debugPrint(e.message);
      _errorMessage = AppStrings.tr('error_report_failed');
    } catch (e) {
      debugPrint('Failed to fetch battery info: $e');
      _errorMessage = AppStrings.tr('error_battery');
    } finally {
      _fetchInProgress = false;
      _isLoading = false;
      if (forceReport) {
        _manualRefresh?.complete();
        _manualRefresh = null;
      }
      if (!_disposed) {
        if (_manualRefresh != null) {
          unawaited(_readBattery(forceReport: true));
        } else {
          notifyListeners();
        }
      }
    }
  }

  void _clearReading() {
    _batteryInfo = null;
    _lastSuccessfulRead = null;
  }

  void _pausePollingForBattery() {
    if (_refreshTimer != null) {
      stopPeriodicRefresh();
      _pollingPausedForBattery = true;
    }
  }

  void _schedulePolling() {
    _pollingPausedForBattery = false;
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(
      AppConstants.refreshInterval,
      (_) => fetchBatteryInfo(),
    );
  }

  /// Starts periodic refresh and reads a full report immediately.
  void startPeriodicRefresh() {
    if (_disposed) return;
    _schedulePolling();
    unawaited(fetchBatteryInfo(forceRefreshReport: true));
  }

  /// Stops periodic refresh.
  void stopPeriodicRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    _pollingPausedForBattery = false;
  }

  /// Manually refreshes (re-runs powercfg).
  Future<void> refresh() async {
    await fetchBatteryInfo(forceRefreshReport: true);
  }

  /// Checks battery level against user thresholds
  /// and shows notifications when needed.
  ///
  /// Reads settings from the already-loaded
  /// [AlertsProvider] instead of hitting
  /// SharedPreferences on every tick.
  void _checkAlerts() {
    final info = _batteryInfo;
    if (info == null) return;

    final alert = _alertGate.observe(
      level: info.level,
      plugged: info.isPluggedIn ?? info.isCharging,
      lowThreshold: _alertsProvider.lowAlertEnabled
          ? _alertsProvider.lowThreshold
          : null,
      highThreshold: _alertsProvider.highAlertEnabled
          ? _alertsProvider.highThreshold
          : null,
    );
    if (alert != null) unawaited(_showBatteryAlert(alert, info.level));
  }

  Future<void> _showBatteryAlert(BatteryAlert alert, int level) async {
    try {
      switch (alert) {
        case BatteryAlert.low:
          await _notificationService.showLowBatteryAlert(level: level);
        case BatteryAlert.high:
          await _notificationService.showHighBatteryAlert(level: level);
      }
    } catch (error) {
      debugPrint('Battery notification unavailable: ${error.runtimeType}');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    stopPeriodicRefresh();
    _manualRefresh?.complete();
    _manualRefresh = null;
    super.dispose();
  }
}
