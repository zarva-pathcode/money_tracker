import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/services/savings_service.dart';

import '../helpers/fake_hive_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeHiveService hive;
  late SavingsService savingsService;
  late PlanProvider planProvider;
  late ExpenseProvider expenseProvider;

  final fixedNow = DateTime(2026, 10, 31, 10, 0, 0);

  PlanItem buildPlan({
    String id = 'p1',
    String title = 'Dana Darurat',
    double target = 5000000,
    double current = 1000000,
  }) {
    return PlanItem(
      id: id,
      title: title,
      targetAmount: target,
      currentAmount: current,
      colorValue: 0xFF2196F3,
      iconCodePoint: 0xe800,
    );
  }

  setUp(() {
    hive = FakeHiveService();
    savingsService = SavingsService(hiveService: hive, now: () => fixedNow);
    planProvider = PlanProvider(
      hiveService: hive,
      savingsService: savingsService,
    );
    expenseProvider = ExpenseProvider(hiveService: hive);
  });

  group('PlanProvider sinkronisasi dengan ExpenseProvider', () {
    test('createPlanWithInitial membuat plan dan expense Tabungan tersinkron',
        () async {
      final plan = buildPlan(current: 0);
      await planProvider.createPlanWithInitial(
        plan,
        initialAmount: 500000,
        expenseProvider: expenseProvider,
      );

      expect(planProvider.plans.single.currentAmount, 500000);
      expect(expenseProvider.allExpenses.single.category, 'Tabungan');
      expect(expenseProvider.allExpenses.single.planId, 'p1');
      expect(expenseProvider.allExpenses.single.amount, 500000);
    });

    test('depositToPlan sukses dan rollback saat gagal tulis', () async {
      await planProvider.createPlanWithInitial(
        buildPlan(current: 0),
        initialAmount: 0,
        expenseProvider: expenseProvider,
      );

      await planProvider.depositToPlan(
        'p1',
        250000,
        expenseProvider: expenseProvider,
      );
      expect(planProvider.plans.single.currentAmount, 250000);
      expect(expenseProvider.allExpenses.length, 1);

      // Paksa updatePlan gagal setelah addExpense sukses
      hive.failAfterWrites = 1;
      await expectLater(
        () => planProvider.depositToPlan(
          'p1',
          100000,
          expenseProvider: expenseProvider,
        ),
        throwsA(isA<HiveError>()),
      );

      expect(hive.getAllPlans().single.currentAmount, 250000);
      expect(hive.getAllExpenses().length, 1);
    });

    test('withdrawFromPlanWithSync sukses dan tolak over-withdraw', () async {
      await planProvider.createPlanWithInitial(
        buildPlan(current: 0),
        initialAmount: 400000,
        expenseProvider: expenseProvider,
      );

      await planProvider.withdrawFromPlanWithSync(
        'p1',
        150000,
        expenseProvider: expenseProvider,
      );
      expect(planProvider.plans.single.currentAmount, 250000);
      expect(expenseProvider.allExpenses.length, 2);

      await expectLater(
        () => planProvider.withdrawFromPlanWithSync(
          'p1',
          300000,
          expenseProvider: expenseProvider,
        ),
        throwsArgumentError,
      );
      expect(planProvider.plans.single.currentAmount, 250000);
    });

    test('deletePlan langsung memunculkan refund di ExpenseProvider', () async {
      await planProvider.createPlanWithInitial(
        buildPlan(current: 0),
        initialAmount: 600000,
        expenseProvider: expenseProvider,
      );

      await planProvider.deletePlan(
        'p1',
        returnFundsToWallet: true,
        expenseProvider: expenseProvider,
      );

      expect(planProvider.plans, isEmpty);
      expect(expenseProvider.allExpenses.length, 2);
      expect(expenseProvider.allExpenses.last.type, 'income');
      expect(expenseProvider.allExpenses.last.amount, 600000);
      expect(expenseProvider.allExpenses.last.planId, 'p1');
    });

    test('payExpenseFromPlan sukses, tolak over-balance, dan rollback pada failAfterWrites = 2',
        () async {
      await planProvider.createPlanWithInitial(
        buildPlan(current: 0),
        initialAmount: 500000,
        expenseProvider: expenseProvider,
      );

      final validExpense = Expense(
        id: 'exp-ok',
        title: 'Beli Helm',
        amount: 200000,
        date: fixedNow,
        category: 'Belanja',
        type: 'expense',
      );

      await planProvider.payExpenseFromPlan(
        planId: 'p1',
        expense: validExpense,
        expenseProvider: expenseProvider,
      );
      expect(planProvider.plans.single.currentAmount, 300000);
      expect(expenseProvider.allExpenses.length, 3);

      // Tolak jika melebihi saldo tersisa (300000)
      await expectLater(
        () => planProvider.payExpenseFromPlan(
          planId: 'p1',
          expense: Expense(
            id: 'exp-over',
            title: 'Laptop',
            amount: 400000,
            date: fixedNow,
            category: 'Belanja',
            type: 'expense',
          ),
          expenseProvider: expenseProvider,
        ),
        throwsArgumentError,
      );
      expect(planProvider.plans.single.currentAmount, 300000);

      // Chaos rollback: gagal pada penulisan ke-3 (addExpense utama)
      hive.failAfterWrites = 2;
      await expectLater(
        () => planProvider.payExpenseFromPlan(
          planId: 'p1',
          expense: Expense(
            id: 'exp-fail',
            title: 'Jaket',
            amount: 100000,
            date: fixedNow,
            category: 'Belanja',
            type: 'expense',
          ),
          expenseProvider: expenseProvider,
        ),
        throwsA(isA<HiveError>()),
      );
      expect(hive.getAllPlans().single.currentAmount, 300000);
      expect(hive.getAllExpenses().length, 3);
    });
  });
}
