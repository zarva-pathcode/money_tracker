import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:money_tracker/features/home/widgets/home_hero_card.dart';
import 'package:money_tracker/features/plan/screens/add_plan_screen.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_hive_service.dart';

Widget _scaled(Widget child, {Size size = const Size(360, 800)}) {
  return MaterialApp(
    theme: ThemeData(useMaterial3: true),
    home: MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: const TextScaler.linear(2.0),
      ),
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets('HomeHeroCard tidak overflow pada TextScaler 2.0', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final hive = FakeHiveService();
    final expense = ExpenseProvider(hiveService: hive);
    final analysis = AnalysisProvider(expenseProvider: expense);
    final plans = PlanProvider(hiveService: hive);
    final settings = SettingsProvider(hiveService: hive);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: expense),
          ChangeNotifierProvider.value(value: analysis),
          ChangeNotifierProvider.value(value: plans),
          ChangeNotifierProvider.value(value: settings),
        ],
        child: _scaled(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: HomeHeroCard(
              showKekayaanMode: false,
              onModeChanged: (_) {},
              onAddExpenseTap: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('AddPlanScreen tidak overflow pada TextScaler 2.0', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final hive = FakeHiveService();
    final expense = ExpenseProvider(hiveService: hive);
    final plans = PlanProvider(hiveService: hive);
    final settings = SettingsProvider(hiveService: hive);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: expense),
          ChangeNotifierProvider.value(value: plans),
          ChangeNotifierProvider.value(value: settings),
        ],
        child: MaterialApp(
          builder:
              (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(2.0)),
                child: child!,
              ),
          home: const AddPlanScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Target Baru'), findsOneWidget);
  });
}
