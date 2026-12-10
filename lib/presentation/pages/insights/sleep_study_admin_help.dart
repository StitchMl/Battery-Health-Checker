import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/services/battery_diagnostics.dart';

class SleepStudyAdminHelp extends StatefulWidget {
  final BatteryDiagnostics diagnostics;
  const SleepStudyAdminHelp({super.key, required this.diagnostics});

  @override
  State<SleepStudyAdminHelp> createState() => _SleepStudyAdminHelpState();
}

class _SleepStudyAdminHelpState extends State<SleepStudyAdminHelp> {
  static const _windows = MethodChannel('battery_checker/windows_metrics');
  ManualSleepStudy? _manual;
  bool _busy = false;
  String? _notice;

  Future<void> _prepare() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final manual =
          _manual ?? await widget.diagnostics.prepareManualSleepStudy();
      if (!mounted) return;
      setState(() => _manual = manual);
      await Clipboard.setData(ClipboardData(text: manual.command));
      final opened = await _windows.invokeMethod<bool>('openAdminPowerShell');
      if (mounted) {
        setState(
          () =>
              _notice = opened == true ? 'sleep_paste' : 'sleep_open_manually',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _notice = _manual == null
              ? 'sleep_prepare_failed'
              : 'sleep_open_manually',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open() async {
    final manual = _manual;
    if (manual == null) return;
    String result;
    try {
      final exists =
          await manual.report.exists() && await manual.report.length() > 0;
      if (!exists) {
        result = 'sleep_waiting';
      } else {
        final opened = await launchUrl(
          Uri.file(manual.report.path, windows: true),
          mode: LaunchMode.externalApplication,
        );
        result = opened ? 'sleep_opened' : 'sleep_open_failed';
      }
    } catch (_) {
      result = 'sleep_open_failed';
    }
    if (mounted) setState(() => _notice = result);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          onPressed: _busy ? null : _prepare,
          icon: const Icon(Icons.admin_panel_settings_outlined),
          label: Text(AppStrings.tr('sleep_admin_button')),
        ),
        if (_manual case final manual?) ...[
          const SizedBox(height: 8),
          SelectableText(manual.command),
          TextButton(
            onPressed: _open,
            child: Text(AppStrings.tr('sleep_open_report')),
          ),
        ],
        if (_notice case final notice?)
          Semantics(liveRegion: true, child: Text(AppStrings.tr(notice))),
      ],
    ),
  );
}
