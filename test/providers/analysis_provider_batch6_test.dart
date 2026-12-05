import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/recent_widget_provider.dart';
import 'package:money_tracker/utils/constants.dart';

import '../helpers/fake_hive_service.dart';

Expense _tx({
  required String id,
  required double amount,
  required DateTime date,
  String type = 'expense',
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Batch 6 AnalysisProvider periode', () {
    late FakeHiveService hive;
    late ExpenseProvider expenseProvider;
    late AnalysisProvider analysisProvider;

    setUp(() async {
      hive = FakeHiveService();
      await hive.addAllExpenses([
        _tx(id: 'nov30', amount: 150000, date: DateTime(2025, 11, 30)),
        _tx(id: 'des28', amount: 200000, date: DateTime(2025, 12, 28)),
        _tx(id: 'jan5', amount: 300000, date: DateTime(2026, 1, 5)),
        _tx(id: 'jan26', amount: 900000, date: DateTime(2026, 1, 26)),
        _tx(
          id: 'saving',
          amount: 700000,
          date: DateTime(2026, 1, 10),
          category: 'Tabungan',
        ),
      ]);
      expenseProvider = ExpenseProvider(
        hiveService: hive,
        syncRecentWidget: false,
      );
      expenseProvider.setMonthFilter(MonthFilter.januari, year: 2026);
      analysisProvider = AnalysisProvider(expenseProvider: expenseProvider);
    });

    test('payDay 25 memakai 25 Des–24 Jan dan mengecualikan Tabungan', () {
      final period = analysisProvider.periodExpensesForSelection(25);

      expect(period.map((e) => e.id), containsAll(['des28', 'jan5']));
      expect(period.map((e) => e.id), isNot(contains('jan26')));
      expect(analysisProvider.operationalExpense(period), 500000);
      expect(
        analysisProvider.periodLabelForSelection(25),
        allOf(contains('25 Des'), contains('24 Jan')),
      );
    });

    test('payDay 1 memakai bulan kalender dan label bulan/tahun terpilih', () {
      final period = analysisProvider.periodExpensesForSelection(1);
      expect(period.map((e) => e.id), containsAll(['jan5', 'jan26']));
      expect(analysisProvider.periodLabelForSelection(1), 'Januari 2026');
    });

    test('previous period operational hanya periode sebelumnya', () {
      final prev = analysisProvider.getPreviousPeriodOperationalExpenses(
        payDay: 25,
      );
      expect(prev, 150000);
    });
  });

  group('Batch 6 yearly net saving & widget', () {
    test(
      'yearlyNetSaving memakai tahun terpilih, bukan bulan berjalan',
      () async {
        final hive = FakeHiveService();
        await hive.addAllExpenses([
          _tx(
            id: 'dep25',
            amount: 6000000,
            date: DateTime(2025, 3, 1),
            category: 'Tabungan',
          ),
          _tx(
            id: 'wd25',
            amount: 1000000,
            date: DateTime(2025, 4, 1),
            type: 'income',
            category: 'Tabungan',
          ),
          _tx(
            id: 'dep26',
            amount: 100000,
            date: DateTime(2026, 12, 1),
            category: 'Tabungan',
          ),
        ]);
        final expenseProvider = ExpenseProvider(
          hiveService: hive,
          syncRecentWidget: false,
        );
        final analysis = AnalysisProvider(expenseProvider: expenseProvider);

        expect(analysis.yearlyNetSaving(2025), 5000000);
        expect(analysis.yearlyNetSaving(2026), 100000);
      },
    );

    test('payload widget memakai kas all-time dan label periode payDay', () {
      final payload = RecentWidgetProvider.buildPayload(
        [
          _tx(
            id: 'income',
            amount: 1000000,
            date: DateTime(2025, 12, 28),
            type: 'income',
            category: 'Gaji',
          ),
          _tx(id: 'expense', amount: 300000, date: DateTime(2026, 1, 5)),
        ],
        payDay: 25,
        now: DateTime(2026, 1, 10),
      );

      expect(payload.balance, 700000);
      expect(payload.periodExpenses, 300000);
      expect(
        payload.periodLabel,
        allOf(contains('25 Des'), contains('24 Jan')),
      );
    });
  });
}
