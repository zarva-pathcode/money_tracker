import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/services/cash_balance_service.dart';

import '../helpers/fake_hive_service.dart';
import '../helpers/fixed_clock.dart';

void main() {
  Expense tx({
    required String id,
    required String type,
    required double amount,
    required DateTime date,
    String category = 'Makanan',
  }) {
    return Expense(
      id: id,
      title: id,
      amount: amount,
      date: date,
      category: category,
      type: type,
    );
  }

  test('ExpenseProvider mengekspos kas riil tanpa BuildContext', () async {
    final hive = FakeHiveService();
    await hive.addExpense(
      tx(
        id: 'in',
        type: 'income',
        amount: 1000000,
        date: DateTime(2026, 11, 1),
      ),
    );
    await hive.addExpense(
      tx(
        id: 'tabungan',
        type: 'expense',
        amount: 200000,
        date: DateTime(2026, 11, 2),
        category: 'Tabungan',
      ),
    );

    final provider = ExpenseProvider(
      hiveService: hive,
      syncRecentWidget: false,
    );

    expect(provider.availableCash, 800000);
    expect(
      provider
          .evaluateNewExpenseShortfall(
            amount: 500000,
            transactionDate: FixedClock(DateTime(2026, 11, 3))(),
            totalSavingsBalance: 0,
          )
          .shortfall,
      0,
    );
  });

  test(
    'ExpenseProvider mengevaluasi edit memakai kontribusi lama dan baru',
    () async {
      final hive = FakeHiveService();
      final original = tx(
        id: 'e1',
        type: 'expense',
        amount: 200000,
        date: DateTime(2026, 11, 1),
      );
      await hive.addExpense(
        tx(
          id: 'in',
          type: 'income',
          amount: 300000,
          date: DateTime(2026, 11, 1),
        ),
      );
      await hive.addExpense(original);

      final provider = ExpenseProvider(
        hiveService: hive,
        syncRecentWidget: false,
      );
      final updated = original.copyWith(amount: 500000);
      final evaluation = provider.evaluateEditExpenseShortfall(
        original: original,
        updated: updated,
        totalSavingsBalance: 0,
      );

      expect(evaluation.currentCash, 100000);
      expect(evaluation.cashNeeded, 300000);
      expect(evaluation.shortfall, 200000);
      expect(evaluation.status, ShortfallStatus.needsDeficitConfirmationOnly);
    },
  );

  test(
    'AnalysisProvider memakai sumber kas yang sama dengan ExpenseProvider',
    () async {
      final hive = FakeHiveService();
      await hive.addExpense(
        tx(
          id: 'in',
          type: 'income',
          amount: 900000,
          date: DateTime(2026, 11, 1),
        ),
      );
      await hive.addExpense(
        tx(
          id: 'out',
          type: 'expense',
          amount: 400000,
          date: DateTime(2026, 11, 2),
        ),
      );

      final expenseProvider = ExpenseProvider(
        hiveService: hive,
        syncRecentWidget: false,
      );
      final analysisProvider = AnalysisProvider(
        expenseProvider: expenseProvider,
      );

      expect(expenseProvider.availableCash, 500000);
      expect(analysisProvider.availableCash, 500000);
      expect(analysisProvider.allTimeBalance, 500000);
    },
  );
}
