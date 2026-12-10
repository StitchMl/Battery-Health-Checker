import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/services/battery_power_optimizer.dart';

class BatteryPowerControls extends StatefulWidget {
  final BatteryPowerOptimizer optimizer;
  const BatteryPowerControls({super.key, required this.optimizer});

  @override
  State<BatteryPowerControls> createState() => _BatteryPowerControlsState();
}

class _BatteryPowerControlsState extends State<BatteryPowerControls>
    with WidgetsBindingObserver {
  BatteryPowerSnapshot? _snapshot;
  bool _busy = false;
  String? _notice;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_busy) _refresh();
  }

  Future<void> _refresh() async {
    final revision = ++_revision;
    final snapshot = await widget.optimizer.inspect();
    if (mounted && revision == _revision) {
      setState(() => _snapshot = snapshot);
    }
  }

  Future<void> _run({required bool restore}) async {
    if (_busy) return;
    _revision++;
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final result = restore
          ? await widget.optimizer.restore()
          : await widget.optimizer.optimize();
      if (!mounted) return;
      final notice = switch (result) {
        BatteryPowerChange.applied =>
          restore ? 'power_restored' : 'power_applied',
        BatteryPowerChange.alreadyEfficient => 'power_already',
        BatteryPowerChange.changedElsewhere => 'power_changed',
        BatteryPowerChange.unsupported => 'power_unsupported',
        BatteryPowerChange.storageFailed => 'power_storage_failed',
        BatteryPowerChange.unverified => 'power_unverified',
        BatteryPowerChange.noPrevious => 'power_no_previous',
        _ => 'power_denied',
      };
      setState(() => _notice = notice);
      await _refresh();
    } catch (_) {
      if (mounted) setState(() => _notice = 'power_denied');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    if (snapshot == null) return const SizedBox.shrink();
    final current = snapshot.current;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (current == null)
            Text(AppStrings.tr('power_unsupported'))
          else ...[
            Text(
              AppStrings.trWithParam(
                'power_current',
                'mode',
                AppStrings.tr('power_mode_${current.name}'),
              ),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(AppStrings.tr('power_scope')),
            if (snapshot.canRestore ||
                current != BatteryPowerMode.efficiency) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _run(restore: snapshot.canRestore),
                icon: Icon(
                  snapshot.canRestore ? Icons.restore : Icons.eco_outlined,
                ),
                label: Text(
                  AppStrings.tr(
                    snapshot.canRestore ? 'power_restore' : 'power_optimize',
                  ),
                ),
              ),
            ],
          ],
          if (_busy) ...[
            const SizedBox(height: 6),
            const LinearProgressIndicator(),
          ],
          if (_notice case final notice?)
            if (notice != 'power_unsupported' || current != null) ...[
              const SizedBox(height: 6),
              Semantics(liveRegion: true, child: Text(AppStrings.tr(notice))),
            ],
        ],
      ),
    );
  }
}
