import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/services/dictionary_service.dart';
import 'package:money_tracker/services/savings_exceptions.dart';
import 'package:money_tracker/services/savings_service.dart';
import 'package:money_tracker/services/subscription_service.dart';

import '../helpers/fake_hive_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeHiveService hive;
  late SavingsService savingsService;
  late ExpenseProvider provider;
  var planReloaded = false;

  final fixedNow = DateTime(2026, 11, 20, 12, 0, 0);

  PlanItem buildPlan({double current = 0}) {
    return PlanItem(
      id: 'p1',
      title: 'Motor',
      targetAmount: 5000000,
      currentAmount: current,
      colorValue: 0xFF2196F3,
      iconCodePoint: 0xe800,
    );
  }

  setUp(() {
    hive = FakeHiveService();
    savingsService = SavingsService(hiveService: hive, now: () => fixedNow);
    planReloaded = false;
    provider = ExpenseProvider(
      hiveService: hive,
      savingsService: savingsService,
      onPlanDataChanged: () => planReloaded = true,
      syncRecentWidget: false,
    );
    DictionaryService.instance.setHiveService(hive);
  });

  Future<Expense> seedDeposit(double amount) async {
    await hive.addPlan(buildPlan());
    await savingsService.deposit(
      plan: hive.getAllPlans().single,
      amount: amount,
    );
    provider.loadExpenses();
    return hive.getAllExpenses().single;
  }

  group('ExpenseProvider merutekan ledger tabungan', () {
    test('hapus setoran lewat provider menyinkronkan plan', () async {
      final deposit = await seedDeposit(1000000);

      await provider.deleteExpense(deposit.id);

      expect(hive.getAllPlans().single.currentAmount, 0);
      expect(hive.getAllExpenses(), isEmpty);
      expect(planReloaded, isTrue);
    });

    test('hapus setoran ditolak jika plan sudah terpakai', () async {
      final deposit = await seedDeposit(1000000);
      await savingsService.withdraw(
        plan: hive.getAllPlans().single,
        amount: 600000,
      );

      await expectLater(
        () => provider.deleteExpense(deposit.id),
        throwsA(isA<InsufficientSavingsException>()),
      );

      expect(hive.getAllPlans().single.currentAmount, 400000);
      expect(hive.getAllExpenses().any((e) => e.id == deposit.id), isTrue);
    });

    test('edit nominal setoran lewat provider menyinkronkan plan', () async {
      final deposit = await seedDeposit(1000000);

      await provider.editExpense(deposit.copyWith(amount: 500000));

      expect(hive.getAllPlans().single.currentAmount, 500000);
      expect(hive.getAllExpenses().single.amount, 500000);
      expect(planReloaded, isTrue);
    });

    test('edit tipe/kategori ledger tabungan ditolak', () async {
      final deposit = await seedDeposit(1000000);

      await expectLater(
        () => provider.editExpense(
          deposit.copyWith(type: 'income', category: 'Makanan'),
        ),
        throwsA(isA<InvalidSavingsTransactionException>()),
      );
      expect(hive.getAllPlans().single.currentAmount, 1000000);
    });
  });

  group('Dictionary dan subscription pasca-komit', () {
    test('gagal addExpense tidak menulis koreksi kamus', () async {
      hive.failAfterWrites = 0;

      await expectLater(
        () => provider.addExpense(
          Expense(
            id: 'e1',
            title: 'kopi',
            amount: 20000,
            date: fixedNow,
            category: 'Makanan',
            type: 'expense',
          ),
          sttCategory: 'Lainnya',
        ),
        throwsA(isA<HiveError>()),
      );

      expect(hive.getAllWordCorrections(), isEmpty);
    });

    test('addExpense sukses menulis koreksi kamus setelah commit', () async {
      await provider.addExpense(
        Expense(
          id: 'e2',
          title: 'kopi',
          amount: 20000,
          date: fixedNow,
          category: 'Makanan',
          type: 'expense',
        ),
        sttCategory: 'Lainnya',
      );

      expect(hive.getAllWordCorrections()['kopi'], 'Makanan');
    });

    test('gagal simpan subscription tidak menghasilkan data pincang', () async {
      hive.failAfterWrites = 0;

      await expectLater(
        () => provider.saveSubscriptionData('netflix', {
          'key': 'netflix',
          'title': 'Netflix',
        }),
        throwsA(isA<HiveError>()),
      );

      expect(hive.getAllSubscriptions(), isEmpty);
    });

    test('toggle subscription gagal mengembalikan state in-memory', () async {
      final sub = SubscriptionInfo(
        key: 'netflix',
        title: 'Netflix',
        category: 'Hiburan',
        amount: 50000,
        dayOfMonth: 10,
      );
      hive.failAfterWrites = 0;

      await expectLater(
        () => provider.toggleSubscription(sub, false),
        throwsA(isA<HiveError>()),
      );

      expect(sub.isActive, isTrue);
    });
  });
}
