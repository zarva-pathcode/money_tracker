import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/services/overspend_service.dart';
import 'package:money_tracker/services/savings_service.dart';

import '../helpers/fake_hive_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  PlanItem makePlan(String id, String title, double current, double target) {
    return PlanItem(
      id: id,
      title: title,
      currentAmount: current,
      targetAmount: target,
      colorValue: 0xFF000000,
      iconCodePoint: 0xe800,
    );
  }

  group('OverspendService.calculateProportionalAllocation', () {
    test('distribusi proporsional ke semua plan', () {
      final plans = [
        makePlan('1', 'A', 40000, 100000),
        makePlan('2', 'B', 60000, 100000),
      ];
      final result = OverspendService.calculateProportionalAllocation(
        plans: plans,
        shortfall: 50000,
        totalPlansBalance: 100000,
      );
      expect(result['1'], closeTo(20000, 1));
      expect(result['2'], closeTo(30000, 1));
    });

    test('shortfall lebih besar dari balance total — ambil semua', () {
      final plans = [
        makePlan('1', 'A', 30000, 50000),
        makePlan('2', 'B', 10000, 50000),
      ];
      final result = OverspendService.calculateProportionalAllocation(
        plans: plans,
        shortfall: 100000,
        totalPlansBalance: 40000,
      );
      expect(result['1'], closeTo(30000, 1));
      expect(result['2'], closeTo(10000, 1));
      final total = result.values.fold<double>(0, (s, v) => s + v);
      expect(total, closeTo(40000, 1));
    });

    test('shortfall 0 — semua alokasi 0', () {
      final plans = [makePlan('1', 'A', 50000, 100000)];
      final result = OverspendService.calculateProportionalAllocation(
        plans: plans,
        shortfall: 0,
        totalPlansBalance: 50000,
      );
      expect(result['1'], 0);
    });

    test('satu plan dengan balance cukup', () {
      final plans = [makePlan('1', 'A', 100000, 100000)];
      final result = OverspendService.calculateProportionalAllocation(
        plans: plans,
        shortfall: 25000,
        totalPlansBalance: 100000,
      );
      expect(result['1'], 25000);
    });

    test('totalPlansBalance 0 — semua alokasi 0', () {
      final plans = [makePlan('1', 'A', 0, 50000)];
      final result = OverspendService.calculateProportionalAllocation(
        plans: plans,
        shortfall: 10000,
        totalPlansBalance: 0,
      );
      expect(result['1'], 0);
    });

    test('rebalance ketika satu plan di-0-kan', () {
      final plans = [
        makePlan('1', 'A', 10000, 50000),
        makePlan('2', 'B', 10000, 50000),
      ];
      final result = OverspendService.calculateProportionalAllocation(
        plans: plans,
        shortfall: 15000,
        totalPlansBalance: 20000,
      );
      final total = result.values.fold<double>(0, (s, v) => s + v);
      expect(total, closeTo(15000, 100));
    });

    test(
      'sisa pembulatan 3 plan identik tetap tepat sama dengan shortfall',
      () {
        final plans = [
          makePlan('1', 'A', 10000, 50000),
          makePlan('2', 'B', 10000, 50000),
          makePlan('3', 'C', 10000, 50000),
        ];
        final result = OverspendService.calculateProportionalAllocation(
          plans: plans,
          shortfall: 10000,
          totalPlansBalance: 30000,
        );
        final total = result.values.fold<double>(0, (s, v) => s + v);
        expect(total, closeTo(10000, 0.01));
      },
    );
  });

  group('OverspendService.calculateEditCashImpact', () {
    Expense baseExpense({
      String type = 'expense',
      double amount = 100000,
      String category = 'Makanan',
    }) {
      return Expense(
        id: 'e1',
        title: 'Tes',
        amount: amount,
        date: DateTime(2026, 10, 1),
        category: category,
        type: type,
      );
    }

    test('expense naik -> delta positif', () {
      final impact = OverspendService.calculateEditCashImpact(
        original: baseExpense(type: 'expense', amount: 100000),
        newType: 'expense',
        newAmount: 150000,
      );
      expect(impact, 50000);
    });

    test('expense turun -> 0', () {
      final impact = OverspendService.calculateEditCashImpact(
        original: baseExpense(type: 'expense', amount: 100000),
        newType: 'expense',
        newAmount: 80000,
      );
      expect(impact, 0);
    });

    test('income diubah jadi expense -> dampak old + new', () {
      final impact = OverspendService.calculateEditCashImpact(
        original: baseExpense(type: 'income', amount: 500000),
        newType: 'expense',
        newAmount: 200000,
      );
      expect(impact, 700000);
    });

    test('income turun -> selisih berkurangnya pemasukan', () {
      final impact = OverspendService.calculateEditCashImpact(
        original: baseExpense(type: 'income', amount: 500000),
        newType: 'income',
        newAmount: 300000,
      );
      expect(impact, 200000);
    });

    test('expense diubah jadi income -> 0', () {
      final impact = OverspendService.calculateEditCashImpact(
        original: baseExpense(type: 'expense', amount: 100000),
        newType: 'income',
        newAmount: 100000,
      );
      expect(impact, 0);
    });

    test('kategori Tabungan tidak lagi di-bypass menjadi 0', () {
      final impact = OverspendService.calculateEditCashImpact(
        original: baseExpense(
          type: 'expense',
          amount: 100000,
          category: 'Tabungan',
        ),
        newType: 'expense',
        newAmount: 500000,
      );
      expect(impact, 400000);
    });
  });

  group('OverspendService.executeAllocations (chaos)', () {
    late FakeHiveService hive;
    late SavingsService savingsService;
    late PlanProvider planProvider;
    late ExpenseProvider expenseProvider;

    setUp(() async {
      hive = FakeHiveService();
      savingsService = SavingsService(hiveService: hive);
      await hive.addPlan(makePlan('p1', 'Motor', 500000, 1000000));
      await hive.addPlan(makePlan('p2', 'Liburan', 300000, 1000000));
      planProvider = PlanProvider(
        hiveService: hive,
        savingsService: savingsService,
      );
      expenseProvider = ExpenseProvider(hiveService: hive);
    });

    test(
      'sukses menyinkronkan PlanProvider dan ExpenseProvider dengan planId',
      () async {
        await OverspendService.executeAllocations(
          allocations: {'p1': 200000, 'p2': 100000},
          plans: planProvider.plans,
          expenseProvider: expenseProvider,
          planProvider: planProvider,
        );

        final plansById = {for (final p in planProvider.plans) p.id: p};
        expect(plansById['p1']!.currentAmount, 300000);
        expect(plansById['p2']!.currentAmount, 200000);
        expect(expenseProvider.allExpenses.length, 2);
        expect(expenseProvider.allExpenses.map((e) => e.planId).toSet(), {
          'p1',
          'p2',
        });
      },
    );

    test('rollback penuh saat gagal menulis goal ke-2', () async {
      hive.failAfterWrites = 2;

      await expectLater(
        () => OverspendService.executeAllocations(
          allocations: {'p1': 200000, 'p2': 100000},
          plans: planProvider.plans,
          expenseProvider: expenseProvider,
          planProvider: planProvider,
        ),
        throwsA(isA<HiveError>()),
      );

      final plansById = {for (final p in hive.getAllPlans()) p.id: p};
      expect(plansById['p1']!.currentAmount, 500000);
      expect(plansById['p2']!.currentAmount, 300000);
      expect(hive.getAllExpenses(), isEmpty);
    });
  });
}
