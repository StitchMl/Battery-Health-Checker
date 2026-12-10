import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/services/windows_computer_history.dart';
import '../../../core/widgets/glass_card.dart';
import '../../widgets/battery_info_row.dart';

class ComputerHistoryCard extends StatelessWidget {
  final Future<ComputerHistory> history;
  final DateTime? firstCapacityPeriod;

  const ComputerHistoryCard({
    super.key,
    required this.history,
    this.firstCapacityPeriod,
  });

  @override
  Widget build(BuildContext context) {
    final date = MaterialLocalizations.of(context).formatCompactDate;
    return FutureBuilder<ComputerHistory>(
      future: history,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final boot = data?.firstRecordedBoot?.toLocal();
        final installed = data?.windowsInstall?.toLocal();
        final period = firstCapacityPeriod;
        final checking = snapshot.connectionState != ConnectionState.done;
        final unavailable = AppStrings.tr(
          checking ? 'pc_dates_checking' : 'not_reported',
        );
        return GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.laptop_outlined, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AppStrings.tr('pc_history'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              BatteryInfoRow(
                icon: Icons.power_settings_new_outlined,
                iconColor: AppColors.iconCyan,
                label: AppStrings.tr('pc_first_power_on'),
                value: AppStrings.tr('pc_not_verifiable'),
              ),
              BatteryInfoRow(
                icon: Icons.history,
                iconColor: AppColors.iconCyan,
                label: AppStrings.tr('pc_first_recorded_boot'),
                value: boot == null ? unavailable : date(boot),
              ),
              BatteryInfoRow(
                icon: Icons.calendar_today_outlined,
                iconColor: AppColors.iconCyan,
                label: AppStrings.tr('pc_windows_install'),
                value: installed == null ? unavailable : date(installed),
              ),
              if (period != null && (boot == null || period.isBefore(boot)))
                BatteryInfoRow(
                  icon: Icons.battery_std_outlined,
                  iconColor: AppColors.iconCyan,
                  label: AppStrings.tr('pc_battery_period'),
                  value: date(period),
                ),
              Text(AppStrings.tr('pc_history_note')),
            ],
          ),
        );
      },
    );
  }
}
