import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/services/windows_computer_history.dart';
import '../../../core/services/windows_desktop_power.dart';
import '../../../core/widgets/glass_card.dart';
import 'computer_history_card.dart';

class DesktopPowerScreen extends StatefulWidget {
  final bool upsDetected;
  final Future<void> Function() recheck;
  final Future<ComputerHistory>? history;
  final WindowsDesktopPower source;

  const DesktopPowerScreen({
    super.key,
    required this.upsDetected,
    required this.recheck,
    required this.history,
    required this.source,
  });

  @override
  State<DesktopPowerScreen> createState() => _DesktopPowerScreenState();
}

String _tr(String key) => AppStrings.tr('desktop_$key');

class _DesktopPowerScreenState extends State<DesktopPowerScreen> {
  late Future<DesktopPowerSnapshot> _snapshot = widget.source.load();

  void _refresh() {
    setState(() {
      _snapshot = widget.source.load();
    });
    widget.recheck();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: FutureBuilder<DesktopPowerSnapshot>(
            future: _snapshot,
            builder: (context, result) {
              final waiting = result.connectionState != ConnectionState.done;
              final info = waiting ? null : result.data;
              final supply = info?.supply;
              final isUps =
                  widget.upsDetected || supply?.kind == DesktopSupplyKind.ups;
              final unknown = AppStrings.tr(
                waiting ? 'pc_dates_checking' : 'not_reported',
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.power_outlined),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _tr('title'),
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: waiting ? null : _refresh,
                        icon: const Icon(Icons.refresh),
                        label: Text(AppStrings.tr('refresh')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(_tr(isUps ? 'ups_note' : 'mains_note')),
                  const SizedBox(height: 12),
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _value(context, _tr('plan'), info?.scheme ?? unknown),
                        if (isUps) ...[
                          const Divider(),
                          _value(
                            context,
                            _tr('ups_charge'),
                            supply?.percent == null
                                ? unknown
                                : '${supply!.percent}%',
                          ),
                          const SizedBox(height: 8),
                          _value(
                            context,
                            _tr('ups_runtime'),
                            supply?.minutes == null
                                ? unknown
                                : '${supply!.minutes} min',
                          ),
                        ],
                        const Divider(),
                        _details('sleep', info?.sleep ?? unknown),
                        _details('wake', info?.wake ?? unknown),
                      ],
                    ),
                  ),
                  if (widget.history case final history?) ...[
                    const SizedBox(height: 12),
                    ComputerHistoryCard(history: history),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    ),
  );

  Widget _value(BuildContext context, String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelLarge),
      SelectableText(value),
    ],
  );

  Widget _details(String key, String value) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: Text(_tr(key)),
    childrenPadding: const EdgeInsets.only(bottom: 8),
    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
    children: [SelectableText(value)],
  );
}
