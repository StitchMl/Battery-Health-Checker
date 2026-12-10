import 'package:battery_checker/core/services/windows_computer_history.dart';
import 'package:battery_checker/core/l10n/app_strings.dart';
import 'package:battery_checker/presentation/pages/battery/computer_history_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Italian PC dates show the year and do not claim first power-on',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await AppStrings.init();
      await AppStrings.setLocale(const Locale('it'));
      addTearDown(() => AppStrings.setLocale(const Locale('en')));
      await tester.pumpWidget(
        MaterialApp(
          locale: AppStrings.currentLocale,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppStrings.supportedLocales,
          home: Scaffold(
            body: ComputerHistoryCard(
              history: Future.value(
                ComputerHistory(
                  firstRecordedBoot: DateTime(2026, 9, 20, 12),
                  windowsInstall: DateTime(2026, 9, 10, 12),
                ),
              ),
              firstCapacityPeriod: DateTime(2026, 9, 15),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Non verificabile da Windows'), findsOneWidget);
      expect(find.text('Primo avvio nel registro di Windows'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^20/0?9/2026$')), findsOneWidget);
      expect(find.textContaining(RegExp(r'^10/0?9/2026$')), findsOneWidget);
      expect(find.textContaining(RegExp(r'^15/0?9/2026$')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
