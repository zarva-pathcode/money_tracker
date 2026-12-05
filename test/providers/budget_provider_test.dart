import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/services/budget_exceptions.dart';
import 'package:money_tracker/utils/constants.dart';

import '../helpers/fake_hive_service.dart';
import '../helpers/fixed_clock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeHiveService hive;
  late ExpenseProvider expenseProvider;
  late List<({int id, String title, String body})> sentAlerts;

  setUp(() {
    hive = FakeHiveService();
    expenseProvider = ExpenseProvider(hiveService: hive);
    sentAlerts = [];
  });

  BudgetProvider createBudgetProvider(DateTime now) {
    final clock = FixedClock(now);
    return BudgetProvider(
      hiveService: hive,
      expenseProvider: expenseProvider,
      now: clock.call,
      notify: ({required id, required title, required body}) async {
        sentAlerts.add((id: id, title: title, body: body));
      },
    );
  }

  group('BudgetProvider smart allowance & periode (chaos)', () {
    test(
      'weekly di akhir periode (sisa 2 hari) tidak menggelembung melebihi sisa budget',
      () async {
        // Periode payDay=1, bulan Nov (1..30). Sekarang 29 Nov -> sisa 2 hari.
        final budgetProvider = createBudgetProvider(DateTime(2026, 11, 29, 10));
        await budgetProvider.addBudget(
          BudgetItem(
            id: 'b1',
            category: 'Makanan',
            limitAmount: 100000,
            granularity: 'weekly',
          ),
        );

        final info = budgetProvider.getSmartDailyBudgetInfo(1);
        final cat = info.categories.single;
        // Sebelumnya Rp 100.000 / (2 / 7) = Rp 350.000! Sekarang harus <= Rp 100.000.
        expect(cat.dailyAllowance, 100000);
      },
    );

    test('weekly dengan 14 hari tersisa membagi rata 2 minggu', () async {
      // 17 Nov -> 17..30 Nov = 14 hari = 2 minggu
      final budgetProvider = createBudgetProvider(DateTime(2026, 11, 17, 10));
      await budgetProvider.addBudget(
        BudgetItem(
          id: 'b1',
          category: 'Makanan',
          limitAmount: 100000,
          granularity: 'weekly',
        ),
      );

      final info = budgetProvider.getSmartDailyBudgetInfo(1);
      expect(info.categories.single.dailyAllowance, closeTo(50000, 0.01));
    });

    test(
      'totalSpentForPeriod & spentForCategory konsisten dengan periodStartDay=25',
      () async {
        await hive.setSetting('period_start_day', 25);
        final budgetProvider = createBudgetProvider(DateTime(2026, 11, 10, 12));
        await budgetProvider.addBudget(
          BudgetItem(id: 'b1', category: 'Makanan', limitAmount: 500000),
        );

        // Masuk periode (25 Okt - 24 Nov)
        await expenseProvider.addExpense(
          Expense(
            id: 'e1',
            title: 'Makan Okt',
            amount: 100000,
            date: DateTime(2026, 10, 26),
            category: 'Makanan',
          ),
        );
        await expenseProvider.addExpense(
          Expense(
            id: 'e2',
            title: 'Makan Nov',
            amount: 50000,
            date: DateTime(2026, 11, 5),
            category: 'Makanan',
          ),
        );
        // Di luar periode (sebelum 25 Okt)
        await expenseProvider.addExpense(
          Expense(
            id: 'e-old',
            title: 'Makan Lama',
            amount: 200000,
            date: DateTime(2026, 10, 20),
            category: 'Makanan',
          ),
        );

        expect(budgetProvider.spentForCategory('Makanan', payDay: 25), 150000);
        expect(budgetProvider.totalSpentForPeriod(25), 150000);
      },
    );

    test('limitAmount 0 tidak menghasilkan NaN/Infinity', () async {
      final budgetProvider = createBudgetProvider(DateTime(2026, 11, 10, 12));
      await budgetProvider.addBudget(
        BudgetItem(id: 'b1', category: 'Makanan', limitAmount: 0),
      );

      final info = budgetProvider.getSmartDailyBudgetInfo(1);
      expect(info.globalDailyAllowance, 0);
      expect(info.progress, 0);
      expect(info.categories.single.progress, 0);
      expect(budgetProvider.overallProgress, 0);
    });

    test(
      'sisa budget 0 tapi ada belanja hari ini -> progress 1.0 dan isOver true',
      () async {
        final budgetProvider = createBudgetProvider(DateTime(2026, 11, 10, 12));
        await budgetProvider.addBudget(
          BudgetItem(id: 'b1', category: 'Makanan', limitAmount: 100000),
        );
        await expenseProvider.addExpense(
          Expense(
            id: 'e1',
            title: 'Kemarin',
            amount: 100000,
            date: DateTime(2026, 11, 9, 12),
            category: 'Makanan',
          ),
        );
        await expenseProvider.addExpense(
          Expense(
            id: 'e2',
            title: 'Hari Ini',
            amount: 20000,
            date: DateTime(2026, 11, 10, 9),
            category: 'Makanan',
          ),
        );

        final info = budgetProvider.getSmartDailyBudgetInfo(1);
        expect(info.globalDailyAllowance, 0);
        expect(info.progress, 1.0);
        expect(info.isOver, true);
        expect(info.categories.single.progress, 1.0);
        expect(info.categories.single.isOver, true);
      },
    );
  });

  group('BudgetProvider anti-spam notifikasi lintas periode (chaos)', () {
    test('alert bulan lalu tidak memblokir alert 80% di bulan baru', () async {
      var currentTime = DateTime(2026, 10, 20, 12);
      final budgetProvider = BudgetProvider(
        hiveService: hive,
        expenseProvider: expenseProvider,
        now: () => currentTime,
        notify: ({required id, required title, required body}) async {
          sentAlerts.add((id: id, title: title, body: body));
        },
      );
      await budgetProvider.addBudget(
        BudgetItem(
          id: 'b1',
          category: 'Makanan',
          limitAmount: 100000,
          threshold: 80,
        ),
      );

      // Bulan Oktober mencapai 100%
      await expenseProvider.addExpense(
        Expense(
          id: 'oct-1',
          title: 'Makan Okt',
          amount: 100000,
          date: DateTime(2026, 10, 20, 12),
          category: 'Makanan',
        ),
      );
      expect(sentAlerts.length, 1);
      expect(sentAlerts.last.title, contains('Habis'));

      // Pindah ke November, langsung belanja 85%
      currentTime = DateTime(2026, 11, 5, 12);
      await expenseProvider.addExpense(
        Expense(
          id: 'nov-1',
          title: 'Makan Nov',
          amount: 85000,
          date: DateTime(2026, 11, 5, 12),
          category: 'Makanan',
        ),
      );
      expect(sentAlerts.length, 2);
      expect(sentAlerts.last.title, contains('Hampir Habis'));
    });

    test(
      'loncat 0% -> 125% dalam 1 transaksi langsung kirim alert level 120%',
      () async {
        final budgetProvider = createBudgetProvider(DateTime(2026, 11, 10, 12));
        await budgetProvider.addBudget(
          BudgetItem(
            id: 'b1',
            category: 'Belanja',
            limitAmount: 100000,
            threshold: 80,
          ),
        );

        await expenseProvider.addExpense(
          Expense(
            id: 'e1',
            title: 'Belanja Besar',
            amount: 125000,
            date: DateTime(2026, 11, 10, 12),
            category: 'Belanja',
          ),
        );

        expect(sentAlerts.length, 1);
        expect(sentAlerts.single.title, contains('Jebol'));
      },
    );
  });

  group('BudgetProvider deduplikasi & integritas (chaos)', () {
    test('kategori duplikat case-insensitive ditolak eksplisit', () async {
      final budgetProvider = createBudgetProvider(DateTime(2026, 11, 10, 12));

      await budgetProvider.addBudget(
        BudgetItem(id: 'b1', category: 'Makanan', limitAmount: 1000000),
      );

      await expectLater(
        () => budgetProvider.addBudget(
          BudgetItem(id: 'b2', category: ' makanan ', limitAmount: 500000),
        ),
        throwsA(isA<DuplicateBudgetCategoryException>()),
      );

      expect(budgetProvider.budgets.length, 1);
      expect(budgetProvider.budgets.single.id, 'b1');
    });

    test(
      'data legacy duplikat tidak menggandakan totalSpentForPeriod',
      () async {
        await hive.addBudget(
          BudgetItem(id: 'legacy-1', category: 'Makanan', limitAmount: 1000000),
        );
        await hive.addBudget(
          BudgetItem(
            id: 'legacy-2',
            category: ' makanan ',
            limitAmount: 1000000,
          ),
        );

        final budgetProvider = createBudgetProvider(DateTime(2026, 11, 10, 12));
        await expenseProvider.addExpense(
          Expense(
            id: 'e1',
            title: 'Makan',
            amount: 300000,
            date: DateTime(2026, 11, 5),
            category: 'Makanan',
          ),
        );

        expect(budgetProvider.totalBudget, 1000000);
        expect(budgetProvider.totalSpentForPeriod(1), 300000);
        expect(budgetProvider.spentForCategory('Makanan', payDay: 1), 300000);
      },
    );

    test(
      'filter tidak menaikkan dataVersion dan tidak memicu alert ulang',
      () async {
        final budgetProvider = createBudgetProvider(DateTime(2026, 11, 10, 12));
        await budgetProvider.addBudget(
          BudgetItem(
            id: 'b1',
            category: 'Makanan',
            limitAmount: 100000,
            threshold: 80,
          ),
        );
        await expenseProvider.addExpense(
          Expense(
            id: 'e1',
            title: 'Makan',
            amount: 100000,
            date: DateTime(2026, 11, 10),
            category: 'Makanan',
          ),
        );

        final versionBefore = expenseProvider.dataVersion;
        final alertsBefore = sentAlerts.length;

        for (var i = 0; i < 5; i++) {
          expenseProvider.setMonthFilter(MonthFilter.all);
          expenseProvider.setSortFilter(SortFilter.oldest);
          expenseProvider.setPriceRange(0, 1000000);
          expenseProvider.setSearchQuery('makan');
        }

        expect(expenseProvider.dataVersion, versionBefore);
        expect(sentAlerts.length, alertsBefore);
      },
    );

    test('dua mutasi cepat saat setSetting lambat tetap satu alert', () async {
      final budgetProvider = createBudgetProvider(DateTime(2026, 11, 10, 12));
      await budgetProvider.addBudget(
        BudgetItem(
          id: 'b1',
          category: 'Makanan',
          limitAmount: 100000,
          threshold: 80,
        ),
      );

      hive.setSettingDelay = const Duration(milliseconds: 30);
      await Future.wait([
        expenseProvider.addExpense(
          Expense(
            id: 'e1',
            title: 'Makan 1',
            amount: 90000,
            date: DateTime(2026, 11, 10),
            category: 'Makanan',
          ),
        ),
        expenseProvider.addExpense(
          Expense(
            id: 'e2',
            title: 'Makan 2',
            amount: 1000,
            date: DateTime(2026, 11, 10),
            category: 'Makanan',
          ),
        ),
      ]);
      await Future<void>.delayed(const Duration(milliseconds: 200));

      expect(sentAlerts.length, 1);
    });

    test('addBudget gagal Hive tidak mengubah state lama', () async {
      final budgetProvider = createBudgetProvider(DateTime(2026, 11, 10, 12));
      hive.failAfterWrites = 0;

      await expectLater(
        () => budgetProvider.addBudget(
          BudgetItem(id: 'b1', category: 'Makanan', limitAmount: 100000),
        ),
        throwsA(isA<HiveError>()),
      );

      expect(budgetProvider.budgets, isEmpty);
    });

    test('updateBudget gagal Hive mempertahankan data lama', () async {
      final budgetProvider = createBudgetProvider(DateTime(2026, 11, 10, 12));
      await budgetProvider.addBudget(
        BudgetItem(id: 'b1', category: 'Makanan', limitAmount: 100000),
      );

      hive.failAfterWrites = 0;
      await expectLater(
        () => budgetProvider.updateBudget(
          BudgetItem(id: 'b1', category: 'Makanan', limitAmount: 500000),
        ),
        throwsA(isA<HiveError>()),
      );

      expect(budgetProvider.budgets.single.limitAmount, 100000);
      expect(hive.getAllBudgets().single.limitAmount, 100000);
    });

    test('deleteExpense gagal Hive mempertahankan transaksi', () async {
      await expenseProvider.addExpense(
        Expense(
          id: 'e1',
          title: 'Makan',
          amount: 100000,
          date: DateTime(2026, 11, 10),
          category: 'Makanan',
        ),
      );

      hive.failAfterWrites = 0;
      await expectLater(
        () => expenseProvider.deleteExpense('e1'),
        throwsA(isA<HiveError>()),
      );

      expect(expenseProvider.allExpenses.length, 1);
      expect(hive.getAllExpenses().length, 1);
    });
  });
}
