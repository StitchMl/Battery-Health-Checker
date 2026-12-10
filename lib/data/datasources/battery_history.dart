import 'package:html/dom.dart';

import '../../domain/entities/battery_insights.dart';
import '../../domain/entities/capacity_sample.dart';

final _isoDate = RegExp(r'^\s*(\d{4})-(\d{2})-(\d{2})(?=\s|$)');
final _mwhValue = RegExp(
  r'^\s*([0-9][0-9.,\s\u00a0\u202f]*)\s*mWh\s*$',
  caseSensitive: false,
);

/// Optional section of the HTML report. Invalid/missing history never masks
/// the current battery reading. Use only unambiguous ISO start-of-period dates.
List<CapacitySample> readBatteryHistory(Document report, DateTime today) {
  const sectionNames = {
    'battery capacity history',
    'cronologia capacità batteria',
    'cronologia della capacità della batteria',
    'cronologia capacità della batteria',
    'historial de capacidad de la batería',
  };
  final byDate = <DateTime, CapacitySample>{};
  for (final heading in report.querySelectorAll('h2')) {
    if (!sectionNames.contains(heading.text.trim().toLowerCase())) continue;
    var table = heading.nextElementSibling;
    while (table != null && table.localName != 'table') {
      if (table.localName == 'h2' || table.localName == 'h1') return const [];
      table = table.nextElementSibling;
    }
    if (table == null) return const [];
    for (final row in table.querySelectorAll('tr')) {
      final cells = row.querySelectorAll('td');
      if (cells.length != 3) continue;
      final date = _isoDate.firstMatch(cells[0].text);
      if (date == null) continue;
      final checkedDate = BatteryInsights.manufactureDate(
        int.parse(date[1]!),
        int.parse(date[2]!),
        int.parse(date[3]!),
        today,
      );
      final full = _readMwh(cells[1].text);
      final design = _readMwh(cells[2].text);
      if (checkedDate != null && full != null && design != null) {
        byDate[checkedDate] = CapacitySample(checkedDate, full, design);
      }
    }
    break;
  }
  final readings = byDate.values.toList()
    ..sort((a, b) => a.date.compareTo(b.date));
  return List.unmodifiable(readings);
}

int? _readMwh(String text) {
  final m = _mwhValue.firstMatch(text);
  if (m == null) return null;
  final amount = int.tryParse(m[1]!.replaceAll(RegExp(r'[^0-9]'), ''));
  return amount != null && amount > 0 ? amount : null;
}
