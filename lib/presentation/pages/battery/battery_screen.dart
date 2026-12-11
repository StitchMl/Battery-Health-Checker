import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/services/battery_power_optimizer.dart';
import '../../../core/services/windows_computer_history.dart';
import '../../../core/services/windows_desktop_power.dart';
import '../../../core/widgets/app_error_widget.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../domain/entities/battery_info.dart';
import '../../../domain/entities/battery_insights.dart';
import '../../providers/battery_provider.dart';
import '../../providers/alerts_provider.dart';
import 'battery_care_card.dart';
import 'computer_history_card.dart';
import 'desktop_power_screen.dart';
import '../../widgets/battery_info_row.dart';
import '../../widgets/wave_battery_indicator.dart';

/// Main battery information screen for Windows.
///
/// Displays the wave battery indicator, health status,
/// battery details, and current charge information.
class BatteryScreen extends StatelessWidget {
  final BatteryProvider batteryProvider;
  final AlertsProvider? alertsProvider;
  final VoidCallback? openAlerts;
  final BatteryPowerOptimizer? powerOptimizer;
  final Future<ComputerHistory>? computerHistory;
  final WindowsDesktopPower desktopPower;

  /// Whether the wave animation should be active.
  final bool isActive;

  const BatteryScreen({
    super.key,
    required this.batteryProvider,
    this.alertsProvider,
    this.openAlerts,
    this.powerOptimizer,
    this.computerHistory,
    this.desktopPower = const WindowsDesktopPower(),
    this.isActive = true,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: batteryProvider,
      builder: (context, _) {
        if (!batteryProvider.hasData && batteryProvider.isNoBattery) {
          return DesktopPowerScreen(
            upsDetected: batteryProvider.isUps,
            recheck: batteryProvider.refresh,
            history: computerHistory,
            source: desktopPower,
          );
        }
        if (batteryProvider.isLoading && !batteryProvider.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (batteryProvider.errorMessage != null && !batteryProvider.hasData) {
          return AppErrorWidget(
            message: batteryProvider.errorMessage,
            onRetry: () => batteryProvider.refresh(),
          );
        }

        final info = batteryProvider.batteryInfo;
        if (info == null) {
          return AppErrorWidget(onRetry: () => batteryProvider.refresh());
        }

        return _BatteryContent(
          info: info,
          alerts: alertsProvider,
          powerOptimizer: powerOptimizer,
          computerHistory: computerHistory,
          openAlerts: openAlerts,
          onRefresh: () => batteryProvider.refresh(),
          isRefreshing: batteryProvider.isRefreshing,
          lastSuccessfulRead: batteryProvider.errorMessage == null
              ? null
              : batteryProvider.lastSuccessfulRead,
          isActive: isActive,
        );
      },
    );
  }
}

class _BatteryContent extends StatelessWidget {
  final BatteryInfo info;
  final AlertsProvider? alerts;
  final VoidCallback? openAlerts;
  final BatteryPowerOptimizer? powerOptimizer;
  final Future<ComputerHistory>? computerHistory;
  final VoidCallback onRefresh;
  final bool isRefreshing;
  final DateTime? lastSuccessfulRead;
  final bool isActive;

  const _BatteryContent({
    required this.info,
    this.alerts,
    this.openAlerts,
    this.powerOptimizer,
    this.computerHistory,
    required this.onRefresh,
    required this.isRefreshing,
    this.lastSuccessfulRead,
    this.isActive = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lastRead = lastSuccessfulRead;
    final wear = info.wearPercent;
    final unknown = AppStrings.tr('not_reported');
    final manufacture = info.manufactureDate;
    final firstBatteryUse = info.batteryFirstUseDate;
    final plugged = info.isPluggedIn;
    final history = info.history;
    final minutes = info.runtimeMinutes;
    final months = manufacture == null
        ? null
        : BatteryInsights.completeMonths(manufacture, DateTime.now());

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Column (Battery Status and Wave)
            Expanded(
              flex: 5,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    AppStrings.tr('battery_power'),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.darkText : AppColors.lightText,
                    ),
                  ),
                  const SizedBox(height: 18),
                  WaveBatteryIndicator(
                    level: info.level,
                    isCharging: info.isCharging,
                    size: 155,
                    isActive: isActive && lastRead == null,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        info.isCharging
                            ? HugeIcons.strokeRoundedBatteryCharging01
                            : HugeIcons.strokeRoundedBatteryLow,
                        size: 16,
                        color: info.isCharging
                            ? AppColors.primary
                            : (isDark ? Colors.white54 : Colors.black45),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          AppStrings.tr(
                            info.isCharging
                                ? 'charging'
                                : plugged == true
                                ? 'care_plugged_not_charging'
                                : plugged == false
                                ? 'care_on_battery'
                                : 'discharging',
                          ),
                          style: TextStyle(
                            fontSize: 14,
                            color: info.isCharging
                                ? AppColors.primary
                                : (isDark ? Colors.white54 : Colors.black45),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (lastRead != null) ...[
                    const SizedBox(height: 12),
                    _StaleReading(lastRead: lastRead),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: 220,
                    child: OutlinedButton.icon(
                      onPressed: isRefreshing ? null : onRefresh,
                      icon: isRefreshing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                            )
                          : const Icon(
                              HugeIcons.strokeRoundedRefresh,
                              size: 18,
                            ),
                      label: Text(AppStrings.tr('refresh')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (lastRead == null)
                    BatteryCareCard(
                      battery: info,
                      alerts: alerts,
                      powerOptimizer: powerOptimizer,
                      openAlerts: openAlerts,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 24),

            // Right Column (Details and Health)
            Expanded(
              flex: 7,
              child: Column(
                children: [
                  // Battery Health section
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeader(
                          title: AppStrings.tr('battery_health'),
                          icon: HugeIcons.strokeRoundedHealth,
                        ),
                        const SizedBox(height: 8),

                        // Health percentage badge
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: info.healthColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: info.healthColor.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              wear == null
                                  ? '—'
                                  : '${info.healthPercent.round()}%',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: info.healthColor,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Health status text
                        Center(
                          child: Text(
                            wear == null
                                ? unknown
                                : AppStrings.tr(info.healthStatus),
                            style: TextStyle(
                              fontSize: 14,
                              color: info.healthColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        BatteryInfoRow(
                          icon: HugeIcons.strokeRoundedBatteryFull,
                          iconColor: AppColors.primary,
                          label: AppStrings.tr('design_capacity'),
                          value: BatteryInfo.formatCapacity(
                            info.designCapacityMwh,
                          ),
                        ),
                        BatteryInfoRow(
                          icon: HugeIcons.strokeRoundedBatteryCharging01,
                          iconColor: info.healthColor,
                          label: AppStrings.tr('full_charge_capacity'),
                          value: BatteryInfo.formatCapacity(
                            info.fullChargeCapacityMwh,
                          ),
                        ),
                        BatteryInfoRow(
                          icon: Icons.insights_outlined,
                          iconColor: AppColors.iconAmber,
                          label: AppStrings.tr('capacity_wear'),
                          value: wear == null ? unknown : '${wear.round()}%',
                        ),
                        BatteryInfoRow(
                          icon: HugeIcons.strokeRoundedRefresh,
                          iconColor: AppColors.iconCyan,
                          label: AppStrings.tr('cycle_count'),
                          value: int.tryParse(info.cycleCount) == null
                              ? unknown
                              : info.cycleCount,
                        ),
                        BatteryInfoRow(
                          icon: Icons.timer_outlined,
                          iconColor: AppColors.iconCyan,
                          label: AppStrings.tr('estimated_runtime'),
                          value: minutes == null
                              ? AppStrings.tr(
                                  (plugged ?? info.isCharging)
                                      ? 'runtime_unplugged'
                                      : 'not_reported',
                                )
                              : AppStrings.tr('runtime_value')
                                    .replaceAll('{h}', '${minutes ~/ 60}')
                                    .replaceAll('{m}', '${minutes % 60}'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeader(
                          title: AppStrings.tr('battery_age_section'),
                          icon: Icons.event_outlined,
                        ),
                        BatteryInfoRow(
                          icon: Icons.event_outlined,
                          iconColor: AppColors.iconGreen,
                          label: AppStrings.tr('manufactured'),
                          value: manufacture == null
                              ? unknown
                              : MaterialLocalizations.of(
                                  context,
                                ).formatCompactDate(manufacture),
                        ),
                        if (info.lenovoBatteryDates)
                          BatteryInfoRow(
                            icon: Icons.power_settings_new_outlined,
                            iconColor: AppColors.iconCyan,
                            label: AppStrings.tr('lenovo_battery_first_use'),
                            value: firstBatteryUse == null
                                ? unknown
                                : MaterialLocalizations.of(
                                    context,
                                  ).formatCompactDate(firstBatteryUse),
                          ),
                        if (firstBatteryUse != null)
                          Text(AppStrings.tr('lenovo_battery_first_use_note')),
                        if (info.manufactureFromLenovo)
                          Text(
                            AppStrings.tr('lenovo_battery_manufacture_source'),
                          ),
                        if (info.lenovoBatteryDates &&
                            (manufacture == null || firstBatteryUse == null))
                          Text(AppStrings.tr('lenovo_battery_dates_missing')),
                        if (months != null)
                          BatteryInfoRow(
                            icon: Icons.history,
                            iconColor: AppColors.iconCyan,
                            label: AppStrings.tr('manufacture_age'),
                            value: months < 12
                                ? AppStrings.trWithParam(
                                    'age_months',
                                    'months',
                                    '$months',
                                  )
                                : AppStrings.tr('age_years_months')
                                      .replaceAll('{years}', '${months ~/ 12}')
                                      .replaceAll('{months}', '${months % 12}'),
                          ),
                        if (history.isNotEmpty) ...[
                          BatteryInfoRow(
                            icon: Icons.history,
                            iconColor: AppColors.iconCyan,
                            label: AppStrings.tr('care_first_record'),
                            value: MaterialLocalizations.of(
                              context,
                            ).formatCompactDate(history.first.date),
                          ),
                          Text(AppStrings.tr('care_history_explanation')),
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            title: Text(AppStrings.tr('care_history')),
                            children: [
                              for (final sample in history.reversed.take(8))
                                BatteryInfoRow(
                                  icon: Icons.battery_std_outlined,
                                  iconColor: AppColors.iconCyan,
                                  label: MaterialLocalizations.of(
                                    context,
                                  ).formatCompactDate(sample.date),
                                  value: BatteryInfo.formatCapacity(
                                    sample.fullMwh,
                                  ),
                                ),
                            ],
                          ),
                        ] else
                          Text(
                            AppStrings.tr(
                              manufacture == null
                                  ? 'care_date_unavailable'
                                  : 'manufacture_explanation',
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (computerHistory case final reading?) ...[
                    ComputerHistoryCard(
                      history: reading,
                      firstCapacityPeriod: history.firstOrNull?.date,
                    ),
                    const SizedBox(height: 12),
                  ],
                  GlassCard(
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(bottom: 8),
                      title: Text(AppStrings.tr('technical_details')),
                      children: [
                        BatteryInfoRow(
                          icon: HugeIcons.strokeRoundedTag01,
                          iconColor: AppColors.iconGreen,
                          label: AppStrings.tr('battery_name'),
                          value: info.name,
                        ),
                        BatteryInfoRow(
                          icon: HugeIcons.strokeRoundedFactory,
                          iconColor: AppColors.iconCyan,
                          label: AppStrings.tr('manufacturer'),
                          value: info.manufacturer,
                        ),
                        BatteryInfoRow(
                          icon: HugeIcons.strokeRoundedBarCode01,
                          iconColor: AppColors.iconAmber,
                          label: AppStrings.tr('serial_number'),
                          value: info.serialNumber,
                        ),
                        BatteryInfoRow(
                          icon: HugeIcons.strokeRoundedTestTube,
                          iconColor: AppColors.iconPurple,
                          label: AppStrings.tr('chemistry'),
                          value: info.chemistry,
                        ),
                        Text(AppStrings.tr('battery_report_info')),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Section header with icon and title.
class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;

  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.darkText : AppColors.lightText,
          ),
        ),
      ],
    );
  }
}

class _StaleReading extends StatelessWidget {
  final DateTime lastRead;

  const _StaleReading({required this.lastRead});

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final date = localizations.formatShortDate(lastRead);
    final time = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(lastRead),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: colors.onErrorContainer),
            textAlign: TextAlign.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(AppStrings.tr('battery_stale')),
                Text(
                  AppStrings.trWithParam(
                    'battery_last_read',
                    'when',
                    '$date · $time',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
