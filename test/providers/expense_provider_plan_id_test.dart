import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/providers/expense_provider.dart';

import '../helpers/fake_hive_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeHiveService hive;
  late ExpenseProvider provider;

  setUp(() {
    hive = FakeHiveService();
    provider = ExpenseProvider(hiveService: hive);
  });

  Expense savingsExpense({String id = 'e1', String? planId = 'plan-1'}) {
    return Expense(
      id: id,
      title: 'Setor Motor',
      amount: 100000,
      date: DateTime(2026, 10, 1),
      category: 'Tabungan',
      type: 'expense',
      planId: planId,
    );
  }

  group('ExpenseProvider menjaga planId', () {
    test('addExpense mempertahankan planId', () async {
      await provider.addExpense(savingsExpense());

      final saved = hive.getAllExpenses().single;
      expect(saved.planId, 'plan-1');
    });

    test(
      'addExpense mempertahankan judul apa adanya tanpa menghapus planId',
      () async {
        await provider.addExpense(
          Expense(
            id: 'e2',
            title: 'kopi',
            amount: 20000,
            date: DateTime(2026, 10, 1),
            category: 'Makanan',
            planId: 'plan-x',
          ),
        );

        final saved = hive.getAllExpenses().single;
        expect(saved.title, 'kopi');
        expect(saved.planId, 'plan-x');
      },
    );

    test('addExpense tanpa planId tetap null', () async {
      await provider.addExpense(savingsExpense(id: 'e3', planId: null));

      expect(hive.getAllExpenses().single.planId, isNull);
    });

    test('editExpense mempertahankan planId', () async {
      await provider.addExpense(savingsExpense());

      await provider.editExpense(savingsExpense().copyWith(amount: 150000));

      final saved = hive.getAllExpenses().single;
      expect(saved.amount, 150000);
      expect(saved.planId, 'plan-1');
    });

    test('addAllExpenses mempertahankan planId semua transaksi', () async {
      await provider.addAllExpenses([
        savingsExpense(id: 'e4', planId: 'plan-1'),
        savingsExpense(id: 'e5', planId: 'plan-2'),
      ]);

      final saved = hive.getAllExpenses();
      expect(saved.length, 2);
      expect(saved.map((e) => e.planId).toSet(), {'plan-1', 'plan-2'});
    });
  });
}
