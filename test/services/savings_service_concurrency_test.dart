import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/services/savings_service.dart';

import '../helpers/fake_hive_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeHiveService hive;
  late SavingsService service;

  final fixedNow = DateTime(2026, 12, 5, 10, 0, 0);

  PlanItem buildPlan({double current = 1000000}) {
    return PlanItem(
      id: 'goal-1',
      title: 'Dana Darurat',
      targetAmount: 10000000,
      currentAmount: current,
      colorValue: 0xFF2563FF,
      iconCodePoint: 0xe3b2,
    );
  }

  Expense buildExpense({
    String id = 'e1',
    double amount = 200000,
    String type = 'expense',
  }) {
    return Expense(
      id: id,
      title: 'Belanja',
      amount: amount,
      date: fixedNow,
      category: 'Makanan',
      type: type,
    );
  }

  setUp(() {
    hive = FakeHiveService();
    service = SavingsService(hiveService: hive, now: () => fixedNow);
  });

  group('Serialisasi mutasi tabungan', () {
    test(
      'dua setoran paralel memakai saldo plan terbaru, bukan snapshot basi',
      () async {
        final stalePlan = buildPlan(current: 1000000);
        await hive.addPlan(stalePlan);

        await Future.wait([
          service.deposit(plan: stalePlan, amount: 600000),
          service.deposit(plan: stalePlan, amount: 600000),
        ]);

        expect(hive.getAllPlans().single.currentAmount, 2200000);
        expect(hive.getAllExpenses().length, 2);
      },
    );

    test(
      'dua penarikan paralel: hanya satu yang lolos, plan tidak minus',
      () async {
        final stalePlan = buildPlan(current: 1000000);
        await hive.addPlan(stalePlan);

        Future<bool> attempt() async {
          try {
            await service.withdraw(plan: stalePlan, amount: 600000);
            return true;
          } catch (_) {
            return false;
          }
        }

        final outcomes = await Future.wait([attempt(), attempt()]);

        expect(outcomes.where((ok) => ok).length, 1);
        expect(hive.getAllPlans().single.currentAmount, 400000);
        expect(hive.getAllExpenses().length, 1);
      },
    );
  });

  group('Idempotency mutasi tabungan', () {
    test('key sama setelah sukses tidak menulis transaksi kedua', () async {
      await service.saveExpensesWithAllocations(
        mainExpenses: [buildExpense()],
        allocations: const {},
        timestamp: fixedNow,
        idempotencyKey: 'add-key-1',
      );
      await service.saveExpensesWithAllocations(
        mainExpenses: [buildExpense()],
        allocations: const {},
        timestamp: fixedNow,
        idempotencyKey: 'add-key-1',
      );

      expect(hive.getAllExpenses().length, 1);
    });

    test(
      'gagal tulis tidak menandai completed; retry key sama boleh',
      () async {
        hive.failAfterWrites = 0;

        await expectLater(
          () => service.saveExpensesWithAllocations(
            mainExpenses: [buildExpense()],
            allocations: const {},
            timestamp: fixedNow,
            idempotencyKey: 'retry-key-1',
          ),
          throwsA(isA<HiveError>()),
        );
        expect(hive.getAllExpenses(), isEmpty);

        await service.saveExpensesWithAllocations(
          mainExpenses: [buildExpense()],
          allocations: const {},
          timestamp: fixedNow,
          idempotencyKey: 'retry-key-1',
        );

        expect(hive.getAllExpenses().length, 1);
      },
    );

    test('withdraw idempoten dan memakai saldo plan dari Hive', () async {
      await hive.addPlan(buildPlan(current: 1000000));

      await service.withdraw(
        plan: buildPlan(current: 1000000),
        amount: 300000,
        idempotencyKey: 'withdraw-key-1',
      );
      await service.withdraw(
        plan: buildPlan(current: 1000000),
        amount: 300000,
        idempotencyKey: 'withdraw-key-1',
      );

      expect(hive.getAllPlans().single.currentAmount, 700000);
      expect(hive.getAllExpenses().length, 1);
    });
  });
}
