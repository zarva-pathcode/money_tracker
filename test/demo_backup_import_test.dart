import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/services/backup_restore_service.dart';
import 'package:money_tracker/services/cash_balance_service.dart';
import 'package:money_tracker/services/import_service.dart';
import 'package:money_tracker/utils/constants.dart';

import 'helpers/fake_hive_service.dart';

void main() {
  group('Demo backup JSON Monera', () {
    late String rawJson;
    late ImportResult imported;

    setUpAll(() {
      rawJson = File('docs/demo/monera_demo_backup.json').readAsStringSync();
      imported = ImportService.parseJsonContent(rawJson);
    });

    test('terbaca penuh dengan envelope v2 tanpa item terlewat', () {
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      expect(decoded['version'], 2);
      expect(decoded['expenses'], hasLength(22));
      expect(decoded['plans'], hasLength(1));
      expect(decoded['budgets'], hasLength(2));
      expect(decoded.containsKey('subscriptions'), isFalse);

      expect(imported.expenses, hasLength(22));
      expect(imported.plans, hasLength(1));
      expect(imported.budgets, hasLength(2));
      expect(imported.isEmpty, isFalse);
      expect(imported.expenses.map((e) => e.id).toSet().length, 22);
    });

    test('jumlah transaksi, kategori resmi, dan rentang tanggal valid', () {
      final expenses = imported.expenses;
      final incomeCount = expenses.where((e) => e.type == 'income').length;
      final dailyCount = expenses
          .where((e) => e.type == 'expense' && e.category != 'Tabungan')
          .length;
      final savingsCount = expenses
          .where((e) => e.type == 'expense' && e.category == 'Tabungan')
          .length;

      expect(incomeCount, 3);
      expect(dailyCount, 18);
      expect(savingsCount, 1);

      expect(expenses.every((e) => e.amount.isFinite && e.amount > 0), isTrue);
      expect(expenses.map((e) => e.id).toSet().length, expenses.length);
      expect(expenses.every((e) => !e.date.isAfter(DateTime(2026, 12, 16, 23, 59, 59))), isTrue);
      expect(expenses.every((e) => !e.date.isBefore(DateTime(2026, 11, 25))), isTrue);

      for (final expense in expenses) {
        if (expense.type == 'income') {
          expect(
            Constants.incomeCategories,
            contains(expense.category),
            reason: 'Kategori income tidak resmi: ${expense.category}',
          );
        } else {
          expect(
            Constants.expenseCategories,
            contains(expense.category),
            reason: 'Kategori expense tidak resmi: ${expense.category}',
          );
        }
      }
    });

    test('nominal, saldo kas, tabungan, dan Total Kekayaan konsisten', () {
      final expenses = imported.expenses;
      final income = expenses
          .where((e) => e.type == 'income')
          .fold<double>(0, (sum, e) => sum + e.amount);
      final dailyExpense = expenses
          .where((e) => e.type == 'expense' && e.category != 'Tabungan')
          .fold<double>(0, (sum, e) => sum + e.amount);
      final savingsLedger = expenses
          .where(
            (e) =>
                e.category == 'Tabungan' &&
                e.planId == 'plan-dana-darurat-demo' &&
                e.type == 'expense',
          )
          .fold<double>(0, (sum, e) => sum + e.amount);
      final cash = CashBalanceService.calculateAvailableCash(expenses);
      final plan = imported.plans.single;

      expect(income, 6800000);
      expect(dailyExpense, 2800000);
      expect(savingsLedger, 1500000);
      expect(cash, 2500000);
      expect(plan.title, 'Dana Darurat');
      expect(plan.targetAmount, 6000000);
      expect(plan.currentAmount, 1500000);
      expect(plan.currentAmount, savingsLedger);
      expect(cash + plan.currentAmount, 4000000);
      expect(plan.progressPercentage, 0.25);
      expect(plan.progressPercentage.isFinite, isTrue);
      expect(plan.progressPercentage.isNaN, isFalse);
    });

    test('target, ikon, deadline, dan anggaran valid tanpa target Beli Laptop', () {
      final plan = imported.plans.single;
      final planNames = imported.plans.map((p) => p.title.toLowerCase());
      expect(planNames, isNot(contains('beli laptop')));
      expect(plan.isArchived, isFalse);
      expect(plan.targetDate, DateTime(2027, 6, 30));
      expect(
        Constants.planIcons.any((icon) => icon.codePoint == plan.iconCodePoint),
        isTrue,
      );
      expect(Constants.getPlanIcon(plan.iconCodePoint).codePoint, plan.iconCodePoint);

      for (final budget in imported.budgets) {
        expect(Constants.expenseCategories, contains(budget.category));
        expect(budget.limitAmount.isFinite && budget.limitAmount > 0, isTrue);
        expect(budget.threshold, inInclusiveRange(50, 100));
        expect(budget.granularity, 'monthly');
      }
    });

    test('restoreBackup menulis seluruh data ke Hive tanpa error', () async {
      final hive = FakeHiveService();
      final restore = BackupRestoreService(hiveService: hive);

      await restore.restoreBackup(imported);

      expect(hive.getAllExpenses(), hasLength(22));
      expect(hive.getAllPlans(), hasLength(1));
      expect(hive.getAllBudgets(), hasLength(2));
      expect(
        CashBalanceService.calculateAvailableCash(hive.getAllExpenses()),
        2500000,
      );
      expect(hive.getAllPlans().single.currentAmount, 1500000);
    });
  });
}
