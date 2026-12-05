import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/services/backup_restore_service.dart';
import 'package:money_tracker/services/import_service.dart';

import '../helpers/fake_hive_service.dart';

void main() {
  late FakeHiveService hive;
  late BackupRestoreService service;

  final now = DateTime(2026, 11, 20, 12, 0, 0);

  Expense makeExpense(String id, double amount, {String title = 'Item'}) {
    return Expense(
      id: id,
      title: title,
      amount: amount,
      date: now,
      category: 'Makanan',
      type: 'expense',
    );
  }

  PlanItem makePlan(String id, double current) {
    return PlanItem(
      id: id,
      title: 'Goal $id',
      targetAmount: 1000000,
      currentAmount: current,
      colorValue: 0xFF2196F3,
      iconCodePoint: 0xe800,
    );
  }

  BudgetItem makeBudget(String id, double limit) {
    return BudgetItem(id: id, category: 'Makanan', limitAmount: limit);
  }

  setUp(() {
    hive = FakeHiveService();
    service = BackupRestoreService(hiveService: hive);
  });

  group('BackupRestoreService.restoreBackup (chaos)', () {
    test('sukses mengimpor expenses, plans, dan budgets', () async {
      final data = ImportResult(
        expenses: [makeExpense('e1', 50000)],
        plans: [makePlan('p1', 200000)],
        budgets: [makeBudget('b1', 500000)],
      );

      await service.restoreBackup(data);

      expect(hive.getAllExpenses().length, 1);
      expect(hive.getAllPlans().length, 1);
      expect(hive.getAllBudgets().length, 1);
    });

    test(
      'rollback 1: addAllPlans gagal -> expense baru dihapus & expense lama dipulihkan',
      () async {
        await hive.addExpense(makeExpense('e-existing', 10000, title: 'Asli'));

        final data = ImportResult(
          expenses: [
            makeExpense('e-existing', 99999, title: 'Tertimpa'),
            makeExpense('e-new', 25000, title: 'Baru'),
          ],
          plans: [makePlan('p1', 300000)],
          budgets: const [],
        );

        // 1 = addAllExpenses (sukses), 2 = addAllPlans (gagal)
        hive.failAfterWrites = 1;

        await expectLater(
          () => service.restoreBackup(data),
          throwsA(isA<HiveError>()),
        );

        final expenses = hive.getAllExpenses();
        expect(expenses.length, 1);
        expect(expenses.single.id, 'e-existing');
        expect(expenses.single.amount, 10000);
        expect(expenses.single.title, 'Asli');
        expect(hive.getAllPlans(), isEmpty);
      },
    );

    test(
      'rollback 2: addAllBudgets gagal -> expenses, plans, dan budgets rollback penuh',
      () async {
        await hive.addPlan(makePlan('p-existing', 150000));
        await hive.addBudget(makeBudget('b-existing', 250000));

        final data = ImportResult(
          expenses: [makeExpense('e1', 50000)],
          plans: [makePlan('p-existing', 999999), makePlan('p-new', 100000)],
          budgets: [
            makeBudget('b-existing', 900000),
            makeBudget('b-new', 400000),
          ],
        );

        // 1 = addAllExpenses, 2 = addAllPlans, 3 = addAllBudgets (gagal)
        hive.failAfterWrites = 2;

        await expectLater(
          () => service.restoreBackup(data),
          throwsA(isA<HiveError>()),
        );

        expect(hive.getAllExpenses(), isEmpty);
        final plans = hive.getAllPlans();
        expect(plans.length, 1);
        expect(plans.single.id, 'p-existing');
        expect(plans.single.currentAmount, 150000);
        final budgets = hive.getAllBudgets();
        expect(budgets.length, 1);
        expect(budgets.single.id, 'b-existing');
        expect(budgets.single.limitAmount, 250000);
      },
    );
  });

  group('BackupRestoreService.clearAllData (chaos)', () {
    test('sukses membersihkan seluruh 5 box data aplikasi', () async {
      await hive.addExpense(makeExpense('e1', 50000));
      await hive.addPlan(makePlan('p1', 200000));
      await hive.addBudget(makeBudget('b1', 500000));
      await hive.saveSubscription('netflix', {
        'key': 'netflix',
        'title': 'Netflix',
      });
      await hive.saveWordCorrection('boba', 'Makanan');

      await service.clearAllData();

      expect(hive.getAllExpenses(), isEmpty);
      expect(hive.getAllPlans(), isEmpty);
      expect(hive.getAllBudgets(), isEmpty);
      expect(hive.getAllSubscriptions(), isEmpty);
      expect(hive.getAllWordCorrections(), isEmpty);
    });

    test(
      'rollback clearAllData: clearAllBudgets gagal -> expenses & plans yang terhapus dipulihkan',
      () async {
        await hive.addExpense(makeExpense('e1', 50000));
        await hive.addPlan(makePlan('p1', 200000));
        await hive.addBudget(makeBudget('b1', 500000));
        await hive.saveSubscription('netflix', {
          'key': 'netflix',
          'title': 'Netflix',
        });

        // 1 = clearAllExpenses, 2 = clearAllPlans, 3 = clearAllBudgets (gagal)
        hive.failAfterWrites = 2;

        await expectLater(
          () => service.clearAllData(),
          throwsA(isA<HiveError>()),
        );

        expect(hive.getAllExpenses().length, 1);
        expect(hive.getAllPlans().length, 1);
        expect(hive.getAllBudgets().length, 1);
        expect(hive.getAllSubscriptions().length, 1);
      },
    );
  });
}
