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

  final fixedNow = DateTime(2026, 10, 31, 10, 0, 0);

  PlanItem buildPlan({
    String id = 'plan-1',
    String title = 'Motor',
    double target = 10000000,
    double current = 2000000,
    DateTime? targetDate,
    bool isArchived = false,
  }) {
    return PlanItem(
      id: id,
      title: title,
      targetAmount: target,
      currentAmount: current,
      colorValue: 0xFF2196F3,
      iconCodePoint: 0xe800,
      targetDate: targetDate,
      isArchived: isArchived,
    );
  }

  setUp(() {
    hive = FakeHiveService();
    service = SavingsService(hiveService: hive, now: () => fixedNow);
  });

  // ──────────────────────────────────────────────
  // DEPOSIT
  // ──────────────────────────────────────────────
  group('SavingsService.deposit', () {
    test('membuat expense kategori Tabungan dengan planId benar', () async {
      final plan = buildPlan();
      await hive.addPlan(plan);

      await service.deposit(plan: plan, amount: 500000);

      final expenses = hive.getAllExpenses();
      expect(expenses.length, 1);
      expect(expenses.single.category, 'Tabungan');
      expect(expenses.single.type, 'expense');
      expect(expenses.single.planId, 'plan-1');
      expect(expenses.single.amount, 500000);
    });

    test('menaikkan currentAmount plan', () async {
      final plan = buildPlan();
      await hive.addPlan(plan);

      await service.deposit(plan: plan, amount: 500000);

      final updated = hive.getAllPlans().single;
      expect(updated.currentAmount, 2500000);
    });

    test('mempertahankan targetDate saat deposit', () async {
      final plan = buildPlan(targetDate: DateTime(2027, 6, 1));
      await hive.addPlan(plan);

      await service.deposit(plan: plan, amount: 500000);

      final updated = hive.getAllPlans().single;
      expect(updated.targetDate, DateTime(2027, 6, 1));
    });

    test('nominal 0 ditolak, tidak ada penulisan', () async {
      final plan = buildPlan();
      await hive.addPlan(plan);

      expect(
        () => service.deposit(plan: plan, amount: 0),
        throwsArgumentError,
      );
      expect(hive.getAllExpenses(), isEmpty);
    });

    test('nominal negatif ditolak, tidak ada penulisan', () async {
      final plan = buildPlan();
      await hive.addPlan(plan);

      expect(
        () => service.deposit(plan: plan, amount: -1000),
        throwsArgumentError,
      );
      expect(hive.getAllExpenses(), isEmpty);
    });

    test('rollback: update plan gagal -> expense dihapus, plan utuh', () async {
      final plan = buildPlan();
      await hive.addPlan(plan);

      // Penulisan ke-1 = addExpense (berhasil), ke-2 = updatePlan (gagal)
      hive.failAfterWrites = 1;

      await expectLater(
        () => service.deposit(plan: plan, amount: 500000),
        throwsA(isA<HiveError>()),
      );

      // Rollback: expense harus sudah dihapus
      expect(hive.getAllExpenses(), isEmpty);
      // Plan tidak berubah
      expect(hive.getAllPlans().single.currentAmount, 2000000);
    });
  });

  // ──────────────────────────────────────────────
  // WITHDRAW
  // ──────────────────────────────────────────────
  group('SavingsService.withdraw', () {
    test('membuat income Penarikan dengan planId benar', () async {
      final plan = buildPlan();
      await hive.addPlan(plan);

      await service.withdraw(plan: plan, amount: 300000);

      final expenses = hive.getAllExpenses();
      expect(expenses.length, 1);
      expect(expenses.single.type, 'income');
      expect(expenses.single.category, 'Tabungan');
      expect(expenses.single.planId, 'plan-1');
      expect(expenses.single.amount, 300000);
    });

    test('menurunkan currentAmount plan', () async {
      final plan = buildPlan();
      await hive.addPlan(plan);

      await service.withdraw(plan: plan, amount: 300000);

      expect(hive.getAllPlans().single.currentAmount, 1700000);
    });

    test('nominal melebihi saldo ditolak, tidak ada penulisan', () async {
      final plan = buildPlan(current: 500000);
      await hive.addPlan(plan);

      expect(
        () => service.withdraw(plan: plan, amount: 600000),
        throwsArgumentError,
      );
      expect(hive.getAllExpenses(), isEmpty);
      expect(hive.getAllPlans().single.currentAmount, 500000);
    });

    test('nominal 0 ditolak', () async {
      final plan = buildPlan();
      await hive.addPlan(plan);

      expect(
        () => service.withdraw(plan: plan, amount: 0),
        throwsArgumentError,
      );
    });

    test('rollback: update plan gagal -> income dihapus, plan utuh', () async {
      final plan = buildPlan();
      await hive.addPlan(plan);

      hive.failAfterWrites = 1;

      await expectLater(
        () => service.withdraw(plan: plan, amount: 300000),
        throwsA(isA<HiveError>()),
      );

      expect(hive.getAllExpenses(), isEmpty);
      expect(hive.getAllPlans().single.currentAmount, 2000000);
    });
  });

  // ──────────────────────────────────────────────
  // CREATE PLAN WITH INITIAL
  // ──────────────────────────────────────────────
  group('SavingsService.createPlanWithInitial', () {
    test('plan tersimpan dengan currentAmount = initialAmount', () async {
      final plan = buildPlan(current: 500000);

      await service.createPlanWithInitial(plan: plan, initialAmount: 500000);

      expect(hive.getAllPlans().single.currentAmount, 500000);
    });

    test('expense Tabungan dibuat saat initialAmount > 0', () async {
      final plan = buildPlan(current: 500000);

      await service.createPlanWithInitial(plan: plan, initialAmount: 500000);

      final expenses = hive.getAllExpenses();
      expect(expenses.length, 1);
      expect(expenses.single.category, 'Tabungan');
      expect(expenses.single.planId, 'plan-1');
      expect(expenses.single.amount, 500000);
    });

    test('initialAmount = 0 -> tidak ada expense dibuat', () async {
      final plan = buildPlan(current: 0);

      await service.createPlanWithInitial(plan: plan, initialAmount: 0);

      expect(hive.getAllExpenses(), isEmpty);
      expect(hive.getAllPlans().single.currentAmount, 0);
    });

    test('rollback: addExpense gagal -> plan ikut dihapus', () async {
      final plan = buildPlan(current: 500000);

      // Penulisan ke-1 = addPlan (berhasil), ke-2 = addExpense (gagal)
      hive.failAfterWrites = 1;

      await expectLater(
        () => service.createPlanWithInitial(plan: plan, initialAmount: 500000),
        throwsA(isA<HiveError>()),
      );

      // Tidak boleh ada plan tanpa expense Tabungan-nya
      expect(hive.getAllPlans(), isEmpty);
      expect(hive.getAllExpenses(), isEmpty);
    });
  });

  // ──────────────────────────────────────────────
  // DELETE WITH REFUND
  // ──────────────────────────────────────────────
  group('SavingsService.deleteWithRefund', () {
    test('currentAmount > 0 -> income refund dibuat, plan terhapus', () async {
      final plan = buildPlan(current: 2000000);
      await hive.addPlan(plan);

      await service.deleteWithRefund(plan: plan);

      expect(hive.getAllPlans(), isEmpty);
      final expenses = hive.getAllExpenses();
      expect(expenses.length, 1);
      expect(expenses.single.type, 'income');
      expect(expenses.single.amount, 2000000);
      expect(expenses.single.planId, 'plan-1');
    });

    test('currentAmount = 0 -> tidak ada income, plan terhapus', () async {
      final plan = buildPlan(current: 0);
      await hive.addPlan(plan);

      await service.deleteWithRefund(plan: plan);

      expect(hive.getAllPlans(), isEmpty);
      expect(hive.getAllExpenses(), isEmpty);
    });

    test('rollback: deletePlan gagal -> refund income dihapus', () async {
      final plan = buildPlan(current: 2000000);
      await hive.addPlan(plan);

      // Penulisan ke-1 = addExpense refund (berhasil), ke-2 = deletePlan (gagal)
      hive.failAfterWrites = 1;

      await expectLater(
        () => service.deleteWithRefund(plan: plan),
        throwsA(isA<HiveError>()),
      );

      // Plan masih ada, tidak ada income nomplok
      expect(hive.getAllPlans().length, 1);
      expect(hive.getAllExpenses(), isEmpty);
    });

    test('idempoten: dipanggil dua kali -> refund hanya satu', () async {
      final plan = buildPlan(current: 2000000);
      await hive.addPlan(plan);

      await service.deleteWithRefund(plan: plan);

      // Panggil lagi dengan plan yang sudah tidak ada di hive
      await service.deleteWithRefund(plan: plan);

      // Expense refund tetap satu
      expect(hive.getAllExpenses().length, 1);
    });
  });

  // ──────────────────────────────────────────────
  // PAY EXPENSE FROM SAVINGS
  // ──────────────────────────────────────────────
  group('SavingsService.payExpenseFromSavings', () {
    Expense buildExpense({String id = 'exp-1', double amount = 300000}) {
      return Expense(
        id: id,
        title: 'Servis Motor',
        amount: amount,
        date: fixedNow,
        category: 'Transportasi',
        type: 'expense',
      );
    }

    test('sukses: withdrawal income + plan turun + expense utama tersimpan',
        () async {
      final plan = buildPlan(current: 2000000);
      await hive.addPlan(plan);
      final expense = buildExpense(amount: 300000);

      await service.payExpenseFromSavings(plan: plan, expense: expense);

      expect(hive.getAllPlans().single.currentAmount, 1700000);
      final expenses = hive.getAllExpenses();
      expect(expenses.length, 2);
      final withdrawal = expenses.firstWhere((e) => e.category == 'Tabungan');
      final mainExp = expenses.firstWhere((e) => e.id == 'exp-1');
      expect(withdrawal.type, 'income');
      expect(withdrawal.amount, 300000);
      expect(withdrawal.planId, 'plan-1');
      expect(mainExp.type, 'expense');
      expect(mainExp.amount, 300000);
    });

    test('nominal <= 0 ditolak sebelum menulis apa pun', () async {
      final plan = buildPlan(current: 2000000);
      await hive.addPlan(plan);

      await expectLater(
        () => service.payExpenseFromSavings(
          plan: plan,
          expense: buildExpense(amount: 0),
        ),
        throwsArgumentError,
      );
      expect(hive.writeAttempts, 0);
      expect(hive.getAllExpenses(), isEmpty);
    });

    test('nominal melebihi saldo goal ditolak sebelum menulis apa pun',
        () async {
      final plan = buildPlan(current: 100000);
      await hive.addPlan(plan);

      await expectLater(
        () => service.payExpenseFromSavings(
          plan: plan,
          expense: buildExpense(amount: 500000),
        ),
        throwsArgumentError,
      );
      expect(hive.writeAttempts, 0);
      expect(hive.getAllExpenses(), isEmpty);
      expect(hive.getAllPlans().single.currentAmount, 100000);
    });

    test('rollback 1: updatePlan gagal -> withdrawal income dihapus, plan utuh',
        () async {
      final plan = buildPlan(current: 2000000);
      await hive.addPlan(plan);
      hive.failAfterWrites = 1;

      await expectLater(
        () => service.payExpenseFromSavings(
          plan: plan,
          expense: buildExpense(amount: 300000),
        ),
        throwsA(isA<HiveError>()),
      );

      expect(hive.getAllExpenses(), isEmpty);
      expect(hive.getAllPlans().single.currentAmount, 2000000);
    });

    test(
        'rollback 2: addExpense utama gagal -> plan dipulihkan, withdrawal dihapus',
        () async {
      final plan = buildPlan(current: 2000000);
      await hive.addPlan(plan);
      // 1 = addExpense(withdrawal), 2 = updatePlan, 3 = addExpense(expense) gagal
      hive.failAfterWrites = 2;

      await expectLater(
        () => service.payExpenseFromSavings(
          plan: plan,
          expense: buildExpense(amount: 300000),
        ),
        throwsA(isA<HiveError>()),
      );

      expect(hive.getAllExpenses(), isEmpty);
      expect(hive.getAllPlans().single.currentAmount, 2000000);
    });
  });

  // ──────────────────────────────────────────────
  // WITHDRAW MULTIPLE (OVERSPEND ATOMIK)
  // ──────────────────────────────────────────────
  group('SavingsService.withdrawMultiple', () {
    test('sukses menarik dari 2 goal sekaligus dengan planId benar', () async {
      final p1 = buildPlan(id: 'p1', title: 'Motor', current: 500000);
      final p2 = buildPlan(id: 'p2', title: 'Liburan', current: 300000);
      await hive.addPlan(p1);
      await hive.addPlan(p2);

      await service.withdrawMultiple(
        allocations: {'p1': 200000, 'p2': 100000},
        plans: [p1, p2],
      );

      final plansById = {for (final p in hive.getAllPlans()) p.id: p};
      expect(plansById['p1']!.currentAmount, 300000);
      expect(plansById['p2']!.currentAmount, 200000);
      final expenses = hive.getAllExpenses();
      expect(expenses.length, 2);
      expect(expenses.map((e) => e.planId).toSet(), {'p1', 'p2'});
    });

    test('validasi sebelum tulis: goal ke-2 over-balance -> 0 penulisan terjadi',
        () async {
      final p1 = buildPlan(id: 'p1', title: 'Motor', current: 500000);
      final p2 = buildPlan(id: 'p2', title: 'Liburan', current: 100000);
      await hive.addPlan(p1);
      await hive.addPlan(p2);

      await expectLater(
        () => service.withdrawMultiple(
          allocations: {'p1': 200000, 'p2': 250000},
          plans: [p1, p2],
        ),
        throwsArgumentError,
      );

      expect(hive.writeAttempts, 0);
      expect(hive.getAllExpenses(), isEmpty);
      expect(hive.getAllPlans().firstWhere((p) => p.id == 'p1').currentAmount,
          500000);
    });

    test(
        'rollback 3: gagal di addExpense goal ke-2 -> goal ke-1 & income ke-1 rollback',
        () async {
      final p1 = buildPlan(id: 'p1', title: 'Motor', current: 500000);
      final p2 = buildPlan(id: 'p2', title: 'Liburan', current: 300000);
      await hive.addPlan(p1);
      await hive.addPlan(p2);

      // 1 = addExpense(p1), 2 = updatePlan(p1), 3 = addExpense(p2) gagal
      hive.failAfterWrites = 2;

      await expectLater(
        () => service.withdrawMultiple(
          allocations: {'p1': 200000, 'p2': 100000},
          plans: [p1, p2],
        ),
        throwsA(isA<HiveError>()),
      );

      final plansById = {for (final p in hive.getAllPlans()) p.id: p};
      expect(plansById['p1']!.currentAmount, 500000);
      expect(plansById['p2']!.currentAmount, 300000);
      expect(hive.getAllExpenses(), isEmpty);
    });

    test(
        'rollback 4: gagal di updatePlan goal ke-2 -> semua goal & expense rollback',
        () async {
      final p1 = buildPlan(id: 'p1', title: 'Motor', current: 500000);
      final p2 = buildPlan(id: 'p2', title: 'Liburan', current: 300000);
      await hive.addPlan(p1);
      await hive.addPlan(p2);

      // 1 = addExp(p1), 2 = updPlan(p1), 3 = addExp(p2), 4 = updPlan(p2) gagal
      hive.failAfterWrites = 3;

      await expectLater(
        () => service.withdrawMultiple(
          allocations: {'p1': 200000, 'p2': 100000},
          plans: [p1, p2],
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
