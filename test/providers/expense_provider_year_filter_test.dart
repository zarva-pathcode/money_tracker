import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/utils/constants.dart';

import '../helpers/fake_hive_service.dart';

Expense _expense({
  required String id,
  required DateTime date,
  double amount = 10000,
}) {
  return Expense(
    id: id,
    title: id,
    amount: amount,
    date: date,
    category: 'Makanan',
    type: 'expense',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'filter (year, month) membaca Desember 2025 saat Januari 2026',
    () async {
      final hive = FakeHiveService();
      await hive.addAllExpenses([
        _expense(id: 'des25', date: DateTime(2025, 12, 10)),
        _expense(id: 'des26', date: DateTime(2026, 12, 10)),
      ]);
      final provider = ExpenseProvider(
        hiveService: hive,
        syncRecentWidget: false,
      );

      provider.setMonthFilter(MonthFilter.desember, year: 2025);

      expect(provider.selectedYear, 2025);
      expect(provider.selectedMonthFilter, MonthFilter.desember);
      expect(provider.expenses.map((e) => e.id), ['des25']);
    },
  );

  test('setYearFilter mengganti tahun tanpa mengubah bulan terpilih', () async {
    final hive = FakeHiveService();
    await hive.addAllExpenses([
      _expense(id: 'jan25', date: DateTime(2025, 1, 10)),
      _expense(id: 'jan26', date: DateTime(2026, 1, 10)),
    ]);
    final provider = ExpenseProvider(
      hiveService: hive,
      syncRecentWidget: false,
    );

    provider.setMonthFilter(MonthFilter.januari, year: 2025);
    provider.setYearFilter(2026);

    expect(provider.selectedMonthFilter, MonthFilter.januari);
    expect(provider.expenses.map((e) => e.id), ['jan26']);
  });
}
