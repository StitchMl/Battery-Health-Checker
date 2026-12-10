import 'package:battery_checker/data/datasources/battery_history.dart';
import 'package:html/parser.dart' as html;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads and sorts dated capacity samples, not unrelated tables', () {
    final history = readBatteryHistory(
      html.parse('''
      <h2>Recent usage</h2><table><tr><td>2020-01-01</td><td>10,000 mWh</td><td>55,000 mWh</td></tr></table>
      <h2>Battery capacity history</h2><p>Charge capacity history</p><table>
      <tr><th>PERIOD</th><th>FULL CHARGE CAPACITY</th><th>DESIGN CAPACITY</th></tr>
      <tr><td>2026-03-03</td><td>51 000 mWh</td><td>57,000 mWh</td></tr>
      <tr><td>2025-01-01 - 2025-01-08</td><td>56,000 mWh</td><td>57,000 mWh</td></tr>
      <tr><td>2026-02-31</td><td>45,000 mWh</td><td>57,000 mWh</td></tr>
      <tr><td>2027-01-01</td><td>20,000 mWh</td><td>57,000 mWh</td></tr></table>
    '''),
      DateTime(2026, 12, 10),
    );
    expect(history.first.date, DateTime(2025, 1, 1));
    expect(history.last.fullMwh, 51000);
    expect(history, hasLength(2));
  });

  test('missing or malformed report history is not substituted with zero', () {
    expect(
      readBatteryHistory(
        html.parse('''
      <h2>Cronologia capacità batteria</h2><table>
      <tr><td>2026-04-04</td><td>-</td><td>57.000 mWh</td></tr></table>
    '''),
        DateTime(2026, 12, 10),
      ),
      isEmpty,
    );
  });
}
