import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/services/cash_balance_service.dart';
import 'package:money_tracker/services/demo_data_seeder.dart';

import '../helpers/fake_hive_service.dart';

void main() {
  group('DemoDataSeeder', () {
    test(
      'membuat data lengkap dengan ledger tabungan yang konsisten',
      () async {
        final hive = FakeHiveService();
        final now = DateTime(2026, 12, 5);

        await DemoDataSeeder.seed(hive, now: now, reset: true);

        final expenses = hive.getAllExpenses();
        final plans = hive.getAllPlans();
        final budgets = hive.getAllBudgets();

        expect(expenses.length, greaterThan(100));
        expect(
          expenses.every(
            (e) => !e.date.isAfter(DateTime(2026, 12, 5, 23, 59, 59)),
          ),
          isTrue,
        );
        expect(expenses.map((e) => e.id).toSet().length, expenses.length);
        expect(plans.length, 3);
        expect(budgets.length, 7);
        expect(hive.getIntSetting('period_start_day', defaultValue: 1), 25);
        expect(hive.getSetting('hasSeenOnboarding', true), isFalse);
        expect(hive.getSetting('demo_seed_applied', false), isTrue);

        for (final plan in plans) {
          final ledger = DemoDataSeeder.planLedgerBalance(expenses, plan.id);
          expect(
            plan.currentAmount,
            ledger,
            reason: 'Saldo ${plan.title} harus sama dengan mutasi ledger',
          );
        }

        final cash = CashBalanceService.calculateAvailableCash(expenses);
        expect(cash, greaterThan(10000000));
        expect(cash, lessThan(30000000));
      },
    );

    test(
      'reset mengganti data lama dan tidak menyisakan transaksi sebelumnya',
      () async {
        final hive = FakeHiveService();
        await hive.setSetting('period_start_day', 10);

        await DemoDataSeeder.seed(
          hive,
          now: DateTime(2026, 12, 5),
          reset: true,
        );

        expect(
          hive.getAllExpenses().every((e) => e.id.startsWith('demo-')),
          isTrue,
        );
        expect(hive.getIntSetting('period_start_day', defaultValue: 1), 25);
      },
    );
  });
}
