import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/services/cash_balance_service.dart';

import '../helpers/fixed_clock.dart';

void main() {
  Expense tx({
    required String id,
    required String type,
    required double amount,
    required DateTime date,
    String category = 'Makanan',
  }) {
    return Expense(
      id: id,
      title: id,
      amount: amount,
      date: date,
      category: category,
      type: type,
    );
  }

  group('calculateAvailableCash (kas riil all-time)', () {
    test('menghitung seluruh income/expense termasuk mutasi Tabungan', () {
      final expenses = [
        tx(
          id: 'gaji',
          type: 'income',
          amount: 1000000,
          date: DateTime(2026, 11, 1),
        ),
        tx(
          id: 'belanja',
          type: 'expense',
          amount: 200000,
          date: DateTime(2026, 11, 2),
        ),
        tx(
          id: 'setor',
          type: 'expense',
          amount: 300000,
          date: DateTime(2026, 11, 3),
          category: 'Tabungan',
        ),
        tx(
          id: 'tarik',
          type: 'income',
          amount: 100000,
          date: DateTime(2026, 11, 4),
          category: 'Tabungan',
        ),
      ];

      expect(CashBalanceService.calculateAvailableCash(expenses), 600000);
    });
  });

  group('calculatePeriodOperationalFlow', () {
    test('hanya menghitung transaksi non-Tabungan pada periode referensi', () {
      final expenses = [
        tx(
          id: 'gaji-nov',
          type: 'income',
          amount: 1000000,
          date: DateTime(2026, 11, 1),
        ),
        tx(
          id: 'belanja-nov',
          type: 'expense',
          amount: 100000,
          date: DateTime(2026, 11, 2),
        ),
        tx(
          id: 'setor-des',
          type: 'expense',
          amount: 50000,
          date: DateTime(2026, 12, 1),
          category: 'Tabungan',
        ),
        tx(
          id: 'belanja-des',
          type: 'expense',
          amount: 20000,
          date: DateTime(2026, 12, 5),
        ),
      ];

      final flow = CashBalanceService.calculatePeriodOperationalFlow(
        expenses,
        payDay: 1,
        referenceDate: DateTime(2026, 12, 5),
      );

      expect(flow.income, 0);
      expect(flow.expenses, 20000);
      expect(flow.net, -20000);
    });
  });

  group('evaluateNewTransaction', () {
    test('carry-over lintas periode tidak memicu shortfall', () {
      final expenses = [
        tx(
          id: 'nov-in',
          type: 'income',
          amount: 8000000,
          date: DateTime(2026, 11, 1),
        ),
        tx(
          id: 'nov-out',
          type: 'expense',
          amount: 6500000,
          date: DateTime(2026, 11, 2),
        ),
      ];

      final result = CashBalanceService.evaluateNewTransaction(
        allExpenses: expenses,
        amount: 50000,
        type: 'expense',
        transactionDate: FixedClock(DateTime(2026, 12, 1))(),
        totalSavingsBalance: 0,
      );

      expect(result.currentCash, 1500000);
      expect(result.shortfall, 0);
      expect(result.status, ShortfallStatus.sufficient);
      expect(result.projectedCashWithoutSavings, 1450000);
    });

    test('penarikan Tabungan menambah kas riil', () {
      final expenses = [
        tx(
          id: 'in',
          type: 'income',
          amount: 3000000,
          date: DateTime(2026, 11, 1),
        ),
        tx(
          id: 'out',
          type: 'expense',
          amount: 2800000,
          date: DateTime(2026, 11, 2),
        ),
        tx(
          id: 'tarik',
          type: 'income',
          amount: 500000,
          date: DateTime(2026, 11, 3),
          category: 'Tabungan',
        ),
      ];

      final result = CashBalanceService.evaluateNewTransaction(
        allExpenses: expenses,
        amount: 600000,
        type: 'expense',
        transactionDate: DateTime(2026, 11, 4),
        totalSavingsBalance: 0,
      );

      expect(result.currentCash, 700000);
      expect(result.shortfall, 0);
      expect(result.status, ShortfallStatus.sufficient);
    });

    test('setoran Tabungan mengurangi kas riil', () {
      final expenses = [
        tx(
          id: 'in',
          type: 'income',
          amount: 2000000,
          date: DateTime(2026, 11, 1),
        ),
        tx(
          id: 'setor',
          type: 'expense',
          amount: 1800000,
          date: DateTime(2026, 11, 2),
          category: 'Tabungan',
        ),
      ];

      final result = CashBalanceService.evaluateNewTransaction(
        allExpenses: expenses,
        amount: 1500000,
        type: 'expense',
        transactionDate: DateTime(2026, 11, 3),
        totalSavingsBalance: 0,
      );

      expect(result.currentCash, 200000);
      expect(result.cashNeeded, 1500000);
      expect(result.shortfall, 1300000);
      expect(result.status, ShortfallStatus.needsDeficitConfirmationOnly);
      expect(result.projectedCashWithoutSavings, -1300000);
    });

    test('bayar dari Tabungan netral terhadap kas dompet', () {
      final expenses = [
        tx(
          id: 'dompet',
          type: 'income',
          amount: 1000000,
          date: DateTime(2026, 11, 1),
        ),
        tx(
          id: 'tarik',
          type: 'income',
          amount: 700000,
          date: DateTime(2026, 11, 2),
          category: 'Tabungan',
        ),
        tx(
          id: 'belanja',
          type: 'expense',
          amount: 700000,
          date: DateTime(2026, 11, 3),
        ),
      ];

      final result = CashBalanceService.evaluateNewTransaction(
        allExpenses: expenses,
        amount: 500000,
        type: 'expense',
        transactionDate: DateTime(2026, 11, 4),
        totalSavingsBalance: 0,
      );

      expect(result.currentCash, 1000000);
      expect(result.shortfall, 0);
      expect(result.status, ShortfallStatus.sufficient);
    });

    test('defisit lama tidak ditagih ulang', () {
      final expenses = [
        tx(
          id: 'out',
          type: 'expense',
          amount: 700000,
          date: DateTime(2026, 11, 1),
        ),
      ];

      final result = CashBalanceService.evaluateNewTransaction(
        allExpenses: expenses,
        amount: 100000,
        type: 'expense',
        transactionDate: DateTime(2026, 11, 2),
        totalSavingsBalance: 0,
      );

      expect(result.currentCash, -700000);
      expect(result.shortfall, 100000);
      expect(result.projectedCashWithoutSavings, -800000);
    });

    test(
      'backdate lintas periode memakai kas riil, bukan periode hari ini',
      () {
        final expenses = [
          tx(
            id: 'nov-in',
            type: 'income',
            amount: 2500000,
            date: DateTime(2026, 11, 1),
          ),
          tx(
            id: 'nov-out',
            type: 'expense',
            amount: 500000,
            date: DateTime(2026, 11, 2),
          ),
        ];

        final result = CashBalanceService.evaluateNewTransaction(
          allExpenses: expenses,
          amount: 500000,
          type: 'expense',
          transactionDate: DateTime(2026, 11, 10),
          totalSavingsBalance: 0,
        );

        expect(result.currentCash, 2000000);
        expect(result.shortfall, 0);
        expect(result.status, ShortfallStatus.sufficient);
      },
    );

    test('tanpa plan bersaldo meminta konfirmasi defisit eksplisit', () {
      final result = CashBalanceService.evaluateNewTransaction(
        allExpenses: [],
        amount: 50000,
        type: 'expense',
        transactionDate: DateTime(2026, 12, 1),
        totalSavingsBalance: 0,
      );

      expect(result.shortfall, 50000);
      expect(result.status, ShortfallStatus.needsDeficitConfirmationOnly);
    });

    test(
      'dengan plan bersaldo memakai alokasi tabungan, parsial tidak dianggap lunas',
      () {
        final result = CashBalanceService.evaluateNewTransaction(
          allExpenses: [],
          amount: 500000,
          type: 'expense',
          transactionDate: DateTime(2026, 12, 1),
          totalSavingsBalance: 100000,
        );

        expect(result.shortfall, 500000);
        expect(
          result.status,
          ShortfallStatus.needsSavingsOrDeficitConfirmation,
        );
        expect(result.remainingDeficit(totalAllocated: 1), 499999);
        expect(result.isFullyCovered(totalAllocated: 1), isFalse);
        expect(result.isFullyCovered(totalAllocated: 500000), isTrue);
      },
    );
  });

  group('evaluateEditTransaction', () {
    test('expense diperbesar: cashNeeded delta dan shortfall benar', () {
      final original = tx(
        id: 'e1',
        type: 'expense',
        amount: 200000,
        date: DateTime(2026, 11, 1),
      );
      final expenses = [
        tx(
          id: 'in',
          type: 'income',
          amount: 300000,
          date: DateTime(2026, 11, 1),
        ),
        original,
      ];
      final updated = original.copyWith(amount: 500000);

      final result = CashBalanceService.evaluateEditTransaction(
        allExpenses: expenses,
        original: original,
        updated: updated,
        totalSavingsBalance: 0,
      );

      expect(result.currentCash, 100000);
      expect(result.cashNeeded, 300000);
      expect(result.shortfall, 200000);
      expect(result.projectedCashWithoutSavings, -200000);
    });

    test('income diubah menjadi expense: cashNeeded old + new', () {
      final original = tx(
        id: 'e1',
        type: 'income',
        amount: 500000,
        date: DateTime(2026, 11, 1),
      );
      final expenses = [
        original,
        tx(
          id: 'in-lain',
          type: 'income',
          amount: 100000,
          date: DateTime(2026, 11, 2),
        ),
      ];
      final updated = original.copyWith(type: 'expense', amount: 200000);

      final result = CashBalanceService.evaluateEditTransaction(
        allExpenses: expenses,
        original: original,
        updated: updated,
        totalSavingsBalance: 0,
      );

      expect(result.currentCash, 600000);
      expect(result.cashNeeded, 700000);
      expect(result.shortfall, 100000);
      expect(result.projectedCashWithoutSavings, -100000);
    });

    test('transaksi Tabungan tidak lagi di-bypass menjadi nol', () {
      final original = tx(
        id: 'e1',
        type: 'expense',
        amount: 500000,
        date: DateTime(2026, 11, 1),
        category: 'Tabungan',
      );
      final expenses = [
        tx(
          id: 'in',
          type: 'income',
          amount: 600000,
          date: DateTime(2026, 11, 1),
        ),
        original,
      ];
      final updated = original.copyWith(amount: 900000);

      final result = CashBalanceService.evaluateEditTransaction(
        allExpenses: expenses,
        original: original,
        updated: updated,
        totalSavingsBalance: 0,
      );

      expect(result.currentCash, 100000);
      expect(result.cashNeeded, 400000);
      expect(result.shortfall, 300000);
    });

    test('perubahan tanggal tetap membawa konteks tanggal baru', () {
      final original = tx(
        id: 'e1',
        type: 'expense',
        amount: 100000,
        date: DateTime(2026, 11, 1),
      );
      final updated = original.copyWith(date: DateTime(2026, 12, 5));

      final result = CashBalanceService.evaluateEditTransaction(
        allExpenses: [original],
        original: original,
        updated: updated,
        totalSavingsBalance: 0,
      );

      expect(result.transactionDate, DateTime(2026, 12, 5));
      expect(result.cashNeeded, 0);
      expect(result.status, ShortfallStatus.sufficient);
    });
  });
}
