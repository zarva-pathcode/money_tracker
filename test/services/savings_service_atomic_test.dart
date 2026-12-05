import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/services/cash_balance_service.dart';
import 'package:money_tracker/services/savings_exceptions.dart';
import 'package:money_tracker/services/savings_service.dart';

import '../helpers/fake_hive_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeHiveService hive;
  late SavingsService service;

  final fixedNow = DateTime(2026, 11, 20, 12, 0, 0);

  PlanItem buildPlan({
    String id = 'p1',
    String title = 'Motor',
    double current = 500000,
  }) {
    return PlanItem(
      id: id,
      title: title,
      targetAmount: 10000000,
      currentAmount: current,
      colorValue: 0xFF2196F3,
      iconCodePoint: 0xe800,
    );
  }

  Expense buildExpense({
    String id = 'e1',
    double amount = 200000,
    String type = 'expense',
    String category = 'Makanan',
    String? planId,
  }) {
    return Expense(
      id: id,
      title: 'Belanja',
      amount: amount,
      date: fixedNow,
      category: category,
      type: type,
      planId: planId,
    );
  }

  setUp(() {
    hive = FakeHiveService();
    service = SavingsService(hiveService: hive, now: () => fixedNow);
  });

  group('SavingsService.saveExpensesWithAllocations (atomik)', () {
    test(
      'rollback add: gagal tulis expense utama -> plan, income, expense bersih',
      () async {
        await hive.addPlan(buildPlan(current: 500000));

        // 1 updatePlan, 2 addExpense penarikan, 3 addExpense utama gagal
        hive.failAfterWrites = 2;

        await expectLater(
          () => service.saveExpensesWithAllocations(
            mainExpenses: [buildExpense(amount: 200000)],
            allocations: {'p1': 200000},
            timestamp: fixedNow,
          ),
          throwsA(isA<HiveError>()),
        );

        expect(hive.getAllPlans().single.currentAmount, 500000);
        expect(hive.getAllExpenses(), isEmpty);
      },
    );

    test(
      'rollback voice batch: gagal tulis expense ke-2 -> semua bersih',
      () async {
        await hive.addPlan(buildPlan(current: 500000));

        // 1 updatePlan, 2 addExpense penarikan, 3 main-1, 4 main-2 gagal
        hive.failAfterWrites = 3;

        await expectLater(
          () => service.saveExpensesWithAllocations(
            mainExpenses: [
              buildExpense(id: 'e1', amount: 100000),
              buildExpense(id: 'e2', amount: 100000),
            ],
            allocations: {'p1': 200000},
            timestamp: fixedNow,
          ),
          throwsA(isA<HiveError>()),
        );

        expect(hive.getAllPlans().single.currentAmount, 500000);
        expect(hive.getAllExpenses(), isEmpty);
      },
    );

    test(
      'rollback edit: gagal updateExpense -> plan dan expense original pulih',
      () async {
        await hive.addPlan(buildPlan(current: 500000));
        final original = buildExpense(amount: 200000);
        await hive.addExpense(original);

        // 1 updatePlan, 2 addExpense penarikan, 3 updateExpense gagal
        hive.failAfterWrites = 2;

        await expectLater(
          () => service.updateExpenseWithAllocations(
            originalExpense: original,
            updatedExpense: original.copyWith(amount: 500000),
            allocations: {'p1': 300000},
            timestamp: fixedNow,
          ),
          throwsA(isA<HiveError>()),
        );

        expect(hive.getAllPlans().single.currentAmount, 500000);
        final saved = hive.getAllExpenses().single;
        expect(saved.id, original.id);
        expect(saved.amount, 200000);
      },
    );

    test(
      'validasi alokasi sebelum tulis: NaN/negatif/plan hilang/over-balance',
      () async {
        await hive.addPlan(buildPlan(current: 500000));

        await expectLater(
          () => service.saveExpensesWithAllocations(
            mainExpenses: [buildExpense()],
            allocations: {'p1': double.nan},
            timestamp: fixedNow,
          ),
          throwsA(isA<InvalidAmountException>()),
        );
        await expectLater(
          () => service.saveExpensesWithAllocations(
            mainExpenses: [buildExpense()],
            allocations: {'p1': -1},
            timestamp: fixedNow,
          ),
          throwsA(isA<InvalidAmountException>()),
        );
        await expectLater(
          () => service.saveExpensesWithAllocations(
            mainExpenses: [buildExpense()],
            allocations: {'missing': 1000},
            timestamp: fixedNow,
          ),
          throwsA(isA<PlanNotFoundException>()),
        );
        await expectLater(
          () => service.saveExpensesWithAllocations(
            mainExpenses: [buildExpense()],
            allocations: {'p1': 600000},
            timestamp: fixedNow,
          ),
          throwsA(isA<InsufficientSavingsException>()),
        );

        expect(hive.writeAttempts, 0);
        expect(hive.getAllExpenses(), isEmpty);
        expect(hive.getAllPlans().single.currentAmount, 500000);
      },
    );

    test(
      'split bayar tabungan: plan 300k + kas 1jt, belanja 500k -> kas 800k',
      () async {
        await hive.addExpense(
          buildExpense(
            id: 'income-1',
            amount: 1000000,
            type: 'income',
            category: 'Gaji',
          ),
        );
        await hive.addPlan(buildPlan(current: 300000));

        await service.saveExpensesWithAllocations(
          mainExpenses: [buildExpense(id: 'main-1', amount: 500000)],
          allocations: {'p1': 300000},
          timestamp: fixedNow,
        );

        expect(hive.getAllPlans().single.currentAmount, 0);
        final expenses = hive.getAllExpenses();
        final withdrawal = expenses.firstWhere(
          (e) => e.category == 'Tabungan' && e.type == 'income',
        );
        expect(withdrawal.amount, 300000);
        expect(withdrawal.planId, 'p1');
        expect(expenses.firstWhere((e) => e.id == 'main-1').amount, 500000);
        expect(CashBalanceService.calculateAvailableCash(expenses), 800000);
      },
    );

    test(
      'fresh plan dari Hive: snapshot UI basi tidak boleh melewati saldo asli',
      () async {
        await hive.addPlan(buildPlan(current: 300000));

        await expectLater(
          () => service.saveExpensesWithAllocations(
            mainExpenses: [buildExpense(amount: 500000)],
            allocations: {'p1': 600000},
            timestamp: fixedNow,
          ),
          throwsA(isA<InsufficientSavingsException>()),
        );
        expect(hive.writeAttempts, 0);
        expect(hive.getAllPlans().single.currentAmount, 300000);

        await service.saveExpensesWithAllocations(
          mainExpenses: [buildExpense(id: 'main-2', amount: 500000)],
          allocations: {'p1': 300000},
          timestamp: fixedNow,
        );
        expect(hive.getAllPlans().single.currentAmount, 0);
      },
    );

    test(
      'rollback subscription: metadata gagal -> transaksi & plan ikut batal',
      () async {
        await hive.addPlan(buildPlan(current: 500000));

        // 1 updatePlan, 2 penarikan, 3 expense utama, 4 subscription gagal
        hive.failAfterWrites = 3;

        await expectLater(
          () => service.saveExpensesWithAllocations(
            mainExpenses: [buildExpense(amount: 100000)],
            allocations: {'p1': 100000},
            timestamp: fixedNow,
            subscriptionKey: 'netflix',
            subscriptionData: {'key': 'netflix', 'title': 'Netflix'},
          ),
          throwsA(isA<HiveError>()),
        );

        expect(hive.getAllPlans().single.currentAmount, 500000);
        expect(hive.getAllExpenses(), isEmpty);
        expect(hive.getAllSubscriptions(), isEmpty);
      },
    );
  });

  group('SavingsService.deleteSavingsTransaction', () {
    test('hapus setoran: plan turun, kas naik, total kekayaan tetap', () async {
      await hive.addPlan(buildPlan(current: 0));
      final plan = hive.getAllPlans().single;
      await service.deposit(plan: plan, amount: 1000000);
      final deposit = hive.getAllExpenses().single;

      await service.deleteSavingsTransaction(deposit);

      expect(hive.getAllExpenses(), isEmpty);
      expect(hive.getAllPlans().single.currentAmount, 0);
    });

    test('hapus setoran ditolak jika saldo plan sudah terpakai', () async {
      await hive.addPlan(buildPlan(current: 0));
      await service.deposit(plan: hive.getAllPlans().single, amount: 1000000);
      await service.withdraw(plan: hive.getAllPlans().single, amount: 600000);
      final deposit = hive.getAllExpenses().firstWhere(
        (e) => e.type == 'expense',
      );

      await expectLater(
        () => service.deleteSavingsTransaction(deposit),
        throwsA(isA<InsufficientSavingsException>()),
      );

      expect(hive.getAllPlans().single.currentAmount, 400000);
      expect(hive.getAllExpenses().any((e) => e.id == deposit.id), isTrue);
    });

    test('hapus penarikan: plan naik kembali', () async {
      await hive.addPlan(buildPlan(current: 0));
      await service.deposit(plan: hive.getAllPlans().single, amount: 1000000);
      await service.withdraw(plan: hive.getAllPlans().single, amount: 300000);
      final withdrawal = hive.getAllExpenses().firstWhere(
        (e) => e.type == 'income',
      );

      await service.deleteSavingsTransaction(withdrawal);

      expect(hive.getAllPlans().single.currentAmount, 1000000);
      expect(hive.getAllExpenses().any((e) => e.id == withdrawal.id), isFalse);
      expect(
        CashBalanceService.calculateAvailableCash(hive.getAllExpenses()),
        -1000000,
      );
    });

    test('legacy orphan tanpa plan dihapus aman tanpa crash', () async {
      final orphan = buildExpense(category: 'Tabungan', planId: null);
      await hive.addExpense(orphan);

      await service.deleteSavingsTransaction(orphan);

      expect(hive.getAllExpenses(), isEmpty);
    });
  });

  group('SavingsService.updateSavingsTransactionAmount', () {
    test('setoran 1jt -> 500k: plan dan expense turun sinkron', () async {
      await hive.addPlan(buildPlan(current: 0));
      await service.deposit(plan: hive.getAllPlans().single, amount: 1000000);
      final deposit = hive.getAllExpenses().single;

      await service.updateSavingsTransactionAmount(
        original: deposit,
        newAmount: 500000,
      );

      expect(hive.getAllPlans().single.currentAmount, 500000);
      expect(hive.getAllExpenses().single.amount, 500000);
      expect(
        CashBalanceService.calculateAvailableCash(hive.getAllExpenses()),
        -500000,
      );
    });

    test('rollback: update plan gagal -> expense tetap nominal lama', () async {
      await hive.addPlan(buildPlan(current: 0));
      await service.deposit(plan: hive.getAllPlans().single, amount: 1000000);
      final deposit = hive.getAllExpenses().single;

      hive.failAfterWrites = 0;

      await expectLater(
        () => service.updateSavingsTransactionAmount(
          original: deposit,
          newAmount: 500000,
        ),
        throwsA(isA<HiveError>()),
      );

      expect(hive.getAllPlans().single.currentAmount, 1000000);
      expect(hive.getAllExpenses().single.amount, 1000000);
    });

    test('nominal tidak valid ditolak sebelum menulis', () async {
      await hive.addPlan(buildPlan(current: 1000000));
      final expense = buildExpense(amount: 100000, category: 'Tabungan');

      await expectLater(
        () => service.updateSavingsTransactionAmount(
          original: expense,
          newAmount: double.infinity,
        ),
        throwsA(isA<InvalidAmountException>()),
      );
      expect(hive.writeAttempts, 0);
    });
  });
}
