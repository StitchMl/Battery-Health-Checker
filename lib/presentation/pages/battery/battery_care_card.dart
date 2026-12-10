import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/services/battery_power_optimizer.dart';
import 'battery_power_controls.dart';
import '../../../core/services/windows_power_links.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../domain/entities/battery_info.dart';
import '../../providers/alerts_provider.dart';

class BatteryCareCard extends StatefulWidget {
  final BatteryInfo battery;
  final AlertsProvider? alerts;
  final VoidCallback? openAlerts;
  final BatteryPowerOptimizer? powerOptimizer;

  const BatteryCareCard({
    super.key,
    required this.battery,
    this.alerts,
    this.openAlerts,
    this.powerOptimizer,
  });

  @override
  State<BatteryCareCard> createState() => _BatteryCareCardState();
}

class _BatteryCareCardState extends State<BatteryCareCard> {
  bool _saving = false;
  bool _openingWindowsSettings = false;
  bool _showUsagePath = false;
  final _powerLinks = WindowsPowerLinks();

  Future<void> _openWindowsSettings({required bool usage}) async {
    if (_openingWindowsSettings) return;
    setState(() {
      _openingWindowsSettings = true;
      if (usage) _showUsagePath = true;
    });
    final opened = usage
        ? await _powerLinks.openUsage()
        : await _powerLinks.openPower();
    if (!mounted) return;
    setState(() => _openingWindowsSettings = false);
    if (!opened) _message('care_open_failed');
  }

  void _message(String key) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(AppStrings.tr(key))));
  }

  Future<void> _open(String url) async {
    try {
      if (await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (error) {
      debugPrint('Battery settings link unavailable: ${error.runtimeType}');
    }
    _message('care_open_failed');
  }

  Future<void> _applyAlerts(AlertsProvider alerts) async {
    setState(() => _saving = true);
    try {
      await alerts.applyBatteryCarePreset();
      _message('care_alerts_saved');
    } catch (error) {
      debugPrint('Battery alert settings unavailable: ${error.runtimeType}');
      _message('care_save_failed');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final battery = widget.battery;
    final plugged = battery.isPluggedIn ?? battery.isCharging;
    final alerts = widget.alerts;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.tr('battery_usage_tips'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.tr(
              plugged && battery.level > 80
                  ? 'care_plugged_high'
                  : plugged
                  ? 'tip_desk'
                  : battery.level <= 20
                  ? 'tip_low_current'
                  : 'tip_discharging',
            ),
          ),
          if (battery.energySaver case final bool enabled) ...[
            const SizedBox(height: 5),
            Text(AppStrings.tr(enabled ? 'care_saver_on' : 'care_saver_off')),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              OutlinedButton(
                onPressed: _openingWindowsSettings
                    ? null
                    : () => _openWindowsSettings(usage: false),
                child: Text(AppStrings.tr('care_open_power')),
              ),
              TextButton(
                onPressed: _openingWindowsSettings
                    ? null
                    : () => _openWindowsSettings(usage: true),
                child: Text(AppStrings.tr('care_open_usage')),
              ),
            ],
          ),
          if (_showUsagePath) Text(AppStrings.tr('care_usage_path')),
          if (widget.powerOptimizer case final optimizer?)
            BatteryPowerControls(optimizer: optimizer),
          if (alerts != null) ...[
            const SizedBox(height: 8),
            Text(AppStrings.tr('care_reminder_explanation')),
            ListenableBuilder(
              listenable: alerts,
              builder: (context, _) {
                final active =
                    alerts.lowAlertEnabled &&
                    alerts.highAlertEnabled &&
                    alerts.lowThreshold == 20 &&
                    alerts.highThreshold == 80;
                return Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (active)
                      Chip(
                        avatar: const Icon(Icons.check, size: 16),
                        label: Text(AppStrings.tr('care_alerts_active')),
                      )
                    else
                      FilledButton.tonal(
                        onPressed: _saving ? null : () => _applyAlerts(alerts),
                        child: Text(AppStrings.tr('care_apply_alerts')),
                      ),
                    if (widget.openAlerts != null)
                      TextButton(
                        onPressed: widget.openAlerts,
                        child: Text(AppStrings.tr('care_customize_alerts')),
                      ),
                  ],
                );
              },
            ),
          ],
          const Divider(height: 22),
          Text(AppStrings.tr('care_vendor_help')),
          TextButton(
            onPressed: () =>
                _open('https://support.lenovo.com/it/it/solutions/ht103159'),
            child: Text(AppStrings.tr('care_lenovo_guide')),
          ),
          Text(AppStrings.tr('tip_heat')),
          if ((battery.wearPercent ?? 0) >= 30) ...[
            const SizedBox(height: 6),
            Text(AppStrings.tr('tip_wear')),
          ],
        ],
      ),
    );
  }
}
