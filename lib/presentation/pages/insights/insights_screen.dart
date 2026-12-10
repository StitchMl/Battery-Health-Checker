import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/services/battery_diagnostics.dart';
import '../../../domain/entities/battery_monitor.dart';
import '../../providers/battery_provider.dart';
import 'sleep_study_admin_help.dart';

class InsightsScreen extends StatefulWidget {
  final BatteryProvider provider;
  const InsightsScreen({super.key, required this.provider});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

String _tr(String key) => AppStrings.tr('insight_$key');

class _InsightsScreenState extends State<InsightsScreen> {
  final _diagnostics = BatteryDiagnostics();
  bool _week = false;
  BatteryDiagnostic? _busy;
  String? _diagnosticStatus;
  Uri? _lastReport;
  bool _offerAdminHelp = false;

  Future<void> _openReport(BatteryDiagnostic kind) async {
    if (_busy != null) return;
    setState(() {
      _busy = kind;
      _diagnosticStatus = null;
      _lastReport = null;
      _offerAdminHelp = false;
    });
    try {
      final file = await _diagnostics.generate(kind);
      if (!mounted) return;
      final uri = Uri.file(file.path, windows: true);
      setState(() => _lastReport = uri);
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (mounted) {
        setState(
          () =>
              _diagnosticStatus = _tr(opened ? 'report_ready' : 'open_failed'),
        );
      }
    } on DiagnosticException catch (error) {
      if (!mounted) return;
      final key = switch (error.reason) {
        DiagnosticFailure.timeout => 'timeout',
        DiagnosticFailure.unavailable => 'unavailable',
        DiagnosticFailure.command when kind == BatteryDiagnostic.sleep =>
          'sleep_unavailable',
        _ => 'report_failed',
      };
      setState(() {
        _diagnosticStatus = _tr(key);
        _offerAdminHelp =
            kind == BatteryDiagnostic.sleep &&
            (error.reason == DiagnosticFailure.command ||
                error.reason == DiagnosticFailure.noReport);
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _diagnosticStatus = _tr(
            _lastReport != null ? 'open_failed' : 'report_failed',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _setAlerts(bool selected) async {
    try {
      await widget.provider.setSmartAlertsEnabled(selected);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_tr('save_failed'))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final theme = Theme.of(context);
    final now = DateTime.now();
    final period = Duration(days: _week ? 7 : 1);
    final from = now.subtract(period);
    final points = provider.monitorPoints
        .where((p) => !p.time.isBefore(from) && !p.time.isAfter(now))
        .toList();
    final info = provider.batteryInfo;
    final power = info?.powerRateMw;
    final capacity = info?.history ?? [];
    final capacityCeiling = capacity.fold<int>(
      1,
      (limit, p) => math.max(limit, math.max(p.fullMwh, p.designMwh)),
    );
    final local = MaterialLocalizations.of(context);
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final number = NumberFormat('0.0', localeName);
    String dateLabel(DateTime value) => _week
        ? local.formatShortDate(value)
        : '${local.formatShortDate(value)} · '
              '${local.formatTimeOfDay(TimeOfDay.fromDateTime(value), alwaysUse24HourFormat: true)}';
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(_tr('tab'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(_tr('local')),
        const SizedBox(height: 16),
        if (power != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.bolt_outlined),
            title: Text(_tr(power > 0 ? 'charge_power' : 'discharge_power')),
            trailing: Text(
              '${number.format(power.abs() / 1000)} W',
              style: theme.textTheme.titleLarge,
            ),
          ),
        _section(context, _tr('charge'), [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(_tr('day'))),
                ButtonSegment(value: true, label: Text(_tr('week'))),
              ],
              selected: {_week},
              onSelectionChanged: (value) =>
                  setState(() => _week = value.first),
            ),
          ),
          const SizedBox(height: 12),
          if (points.length < 2)
            Text(_tr('collecting'))
          else ...[
            _Chart(
              description: '${_tr('charge')}: ${points.last.level}%',
              topLabel: '100%',
              bottomLabel: '0%',
              startLabel: dateLabel(from),
              endLabel: dateLabel(now),
              values: [
                for (final p in points)
                  _GraphPoint(
                    p.time.difference(from).inSeconds / period.inSeconds,
                    p.level / 100,
                  ),
              ],
              join: (i) => BatteryMonitor.joinable(points[i - 1], points[i]),
              acInterval: (i) =>
                  points[i - 1].plugged == true && points[i].plugged == true,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                _Legend(
                  color: theme.colorScheme.primary,
                  label: _tr('charge_percent'),
                ),
                _Legend(
                  color: theme.colorScheme.tertiary.withValues(alpha: .38),
                  label: _tr('ac'),
                ),
                Text(_tr('gaps'), style: theme.textTheme.bodySmall),
              ],
            ),
          ],
        ]),
        _section(context, _tr('capacity'), [
          if (capacity.length < 2)
            Text(_tr('capacity_missing'))
          else ...[
            _Chart(
              description: _tr('capacity'),
              topLabel: '${number.format(capacityCeiling / 1000)} Wh',
              bottomLabel: '0 Wh',
              startLabel: local.formatShortDate(capacity.first.date),
              endLabel: local.formatShortDate(capacity.last.date),
              values: [
                for (final p in capacity)
                  _GraphPoint(
                    p.date.difference(capacity.first.date).inSeconds /
                        math.max(
                          1,
                          capacity.last.date
                              .difference(capacity.first.date)
                              .inSeconds,
                        ),
                    p.fullMwh / capacityCeiling,
                  ),
              ],
              join: (i) => capacity[i - 1].designMwh == capacity[i].designMwh,
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.tr('care_history_explanation'),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ]),
        _section(context, _tr('background'), [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_tr('smart')),
            subtitle: Text(_tr('smart_help')),
            value: provider.smartAlertsEnabled,
            onChanged: _setAlerts,
          ),
          Text(_tr('tray_help'), style: theme.textTheme.bodySmall),
        ]),
        _section(context, _tr('diagnostics'), [
          Text(_tr('diagnostics_help')),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: _busy == null
                    ? () => _openReport(BatteryDiagnostic.battery)
                    : null,
                icon: const Icon(Icons.description_outlined),
                label: Text(_tr('battery_report')),
              ),
              OutlinedButton.icon(
                onPressed: _busy == null
                    ? () => _openReport(BatteryDiagnostic.sleep)
                    : null,
                icon: const Icon(Icons.nights_stay_outlined),
                label: Text(_tr('sleep_report')),
              ),
            ],
          ),
          if (_busy != null) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (_diagnosticStatus case final message?) ...[
            const SizedBox(height: 8),
            Semantics(liveRegion: true, child: Text(message)),
          ],
          if (_offerAdminHelp) SleepStudyAdminHelp(diagnostics: _diagnostics),
          if (_lastReport case final report?)
            SelectableText(
              report.toFilePath(windows: true),
              style: theme.textTheme.bodySmall,
            ),
        ]),
      ],
    );
  }

  Widget _section(BuildContext context, String title, List<Widget> children) =>
      Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              ...children,
            ],
          ),
        ),
      );
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 14,
        height: 6,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class _GraphPoint {
  final double x;
  final double y;
  const _GraphPoint(this.x, this.y);
}

class _Chart extends StatelessWidget {
  final String description, topLabel, bottomLabel, startLabel, endLabel;
  final List<_GraphPoint> values;
  final bool Function(int i) join;
  final bool Function(int i)? acInterval;

  const _Chart({
    required this.description,
    required this.topLabel,
    required this.bottomLabel,
    required this.startLabel,
    required this.endLabel,
    required this.values,
    required this.join,
    this.acInterval,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelSmall;
    return Semantics(
      image: true,
      label: description,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 52,
                  height: 116,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(topLabel, style: style),
                      Text(bottomLabel, style: style),
                    ],
                  ),
                ),
                Expanded(
                  child: SizedBox(
                    height: 116,
                    child: CustomPaint(
                      painter: _GraphPainter(
                        values,
                        join,
                        acInterval,
                        theme.colorScheme.primary,
                        theme.colorScheme.tertiary,
                        theme.colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 52, top: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(startLabel, style: style),
                  Text(endLabel, style: style),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GraphPainter extends CustomPainter {
  final List<_GraphPoint> values;
  final bool Function(int) join;
  final bool Function(int)? acInterval;
  final Color series, ac, outline;

  _GraphPainter(
    this.values,
    this.join,
    this.acInterval,
    this.series,
    this.ac,
    this.outline,
  );

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 3.0;
    final width = math.max(0.0, size.width - 2 * inset);
    final height = math.max(0.0, size.height - 2 * inset);
    final grid = Paint()..color = outline;
    final line = Paint()
      ..color = series
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final band = Paint()..color = ac.withValues(alpha: .22);
    Offset pos(_GraphPoint p) =>
        Offset(inset + p.x * width, inset + (1 - p.y) * height);
    for (var i = 0; i <= 4; i++) {
      final y = inset + i * height / 4;
      canvas.drawLine(Offset(inset, y), Offset(inset + width, y), grid);
    }
    for (var i = 1; i < values.length; i++) {
      if (join(i) && (acInterval?.call(i) ?? false)) {
        canvas.drawRect(
          Rect.fromLTRB(
            pos(values[i - 1]).dx,
            inset,
            pos(values[i]).dx,
            inset + height,
          ),
          band,
        );
      }
    }
    for (var i = 0; i < values.length; i++) {
      final at = pos(values[i]);
      if (i > 0 && join(i)) {
        canvas.drawLine(pos(values[i - 1]), at, line);
      } else {
        canvas.drawCircle(at, 2, line);
      }
    }
  }

  @override
  bool shouldRepaint(_GraphPainter oldDelegate) => true;
}
