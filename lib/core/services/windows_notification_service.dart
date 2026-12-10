import 'package:local_notifier/local_notifier.dart';

import '../../domain/entities/battery_monitor.dart';
import '../l10n/app_strings.dart';

/// Service for showing Windows toast notifications
/// for battery alerts.
class WindowsNotificationService {
  bool _initialized = false;
  final Future<void> Function(LocalNotification) _showNotification;

  WindowsNotificationService({
    Future<void> Function(LocalNotification)? showNotification,
  }) : _showNotification = showNotification ?? _show;

  static Future<void> _show(LocalNotification notification) =>
      notification.show();

  /// Initializes the local notification system.
  /// Must be called from main() right after window manager init.
  Future<void> init() async {
    if (_initialized) return;
    await localNotifier.setup(
      appName: 'Battery Checker',
      shortcutPolicy: ShortcutPolicy.requireCreate,
    );
    _initialized = true;
  }

  /// Shows a low battery warning notification.
  Future<void> showLowBatteryAlert({required int level}) async {
    final notification = LocalNotification(
      title: AppStrings.tr('low_battery_notification_title'),
      body: AppStrings.trWithParam(
        'low_battery_notification_body',
        'level',
        level.toString(),
      ),
    );
    await _showNotification(notification);
  }

  /// Shows a full charge notification.
  Future<void> showHighBatteryAlert({required int level}) async {
    final notification = LocalNotification(
      title: AppStrings.tr('charge_target_reached'),
      body: AppStrings.trWithParam(
        'full_charge_notification_body',
        'level',
        level.toString(),
      ),
    );
    await _showNotification(notification);
  }

  Future<void> showMonitorAlert(MonitorAlert alert) async {
    final key = alert == MonitorAlert.fastDrain
        ? 'insight_drain'
        : 'insight_high';
    await _showNotification(
      LocalNotification(
        title: AppStrings.tr(key),
        body: AppStrings.tr('${key}_body'),
      ),
    );
  }

  /// Shows a notification when a new app version is
  /// available for download.
  Future<void> showUpdateNotification({required String version}) async {
    final notification = LocalNotification(
      title: AppStrings.tr('update_available'),
      body: AppStrings.trWithParam('update_new_version', 'version', version),
    );
    await _showNotification(notification);
  }
}
