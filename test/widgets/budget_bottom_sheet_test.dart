import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/features/plan/widgets/add_budget_bottom_sheet.dart';
import 'package:money_tracker/features/transaction/widgets/numeric_keyboard.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';

import '../helpers/fake_hive_service.dart';

Widget _wrap(Widget child, {Size size = const Size(390, 844)}) {
  return MaterialApp(
    theme: ThemeData(useMaterial3: true),
    home: MediaQuery(
      data: MediaQueryData(size: size),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  testWidgets('kategori yang sudah dianggarkan tidak muncul di mode tambah', (
    tester,
  ) async {
    final hive = FakeHiveService();
    await hive.addBudget(
      BudgetItem(id: 'b1', category: 'Makanan', limitAmount: 100000),
    );
    final expenseProvider = ExpenseProvider(hiveService: hive);
    final budgetProvider = BudgetProvider(
      hiveService: hive,
      expenseProvider: expenseProvider,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: budgetProvider,
        child: _wrap(const AddBudgetBottomSheet()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Makanan'), findsNothing);
    expect(find.text('Transportasi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('gagal addBudget tidak menutup sheet atau menampilkan sukses', (
    tester,
  ) async {
    final hive = FakeHiveService();
    final expenseProvider = ExpenseProvider(hiveService: hive);
    final budgetProvider = BudgetProvider(
      hiveService: hive,
      expenseProvider: expenseProvider,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: budgetProvider,
        child: _wrap(const AddBudgetBottomSheet()),
      ),
    );
    await tester.pumpAndSettle();

    final keyboard = tester.widget<NumericKeyboard>(
      find.byType(NumericKeyboard),
    );
    for (var i = 0; i < 6; i++) {
      keyboard.onKeyPressed('1');
    }
    await tester.pump();

    hive.failAfterWrites = 0;
    await tester.tap(find.text('Simpan Anggaran'));
    await tester.pumpAndSettle();

    expect(
      find.text('Gagal menyimpan anggaran. Silakan coba lagi.'),
      findsOneWidget,
    );
    expect(find.text('Simpan Anggaran'), findsOneWidget);
    expect(find.textContaining('Berhasil'), findsNothing);
    expect(budgetProvider.budgets, isEmpty);
    expect(hive.getAllBudgets(), isEmpty);
  });
}
