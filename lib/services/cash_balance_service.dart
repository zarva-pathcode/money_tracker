import 'dart:math' as math;

import '../models/expense.dart';
import '../utils/period_helper.dart';

/// Status hasil evaluasi kebutuhan kas untuk sebuah transaksi.
enum ShortfallStatus {
  /// Kas riil cukup; transaksi boleh langsung disimpan.
  sufficient,

  /// Kas riil kurang dan tersedia plan bersaldo; tawarkan alokasi tabungan
  /// atau konfirmasi defisit.
  needsSavingsOrDeficitConfirmation,

  /// Kas riil kurang dan tidak ada plan bersaldo; minta konfirmasi defisit.
  needsDeficitConfirmationOnly,
}

/// Arus kas operasional pada satu periode gajian.
///
/// Ini hanya metrik tampilan/anggaran periode, bukan saldo kas yang dipakai
/// untuk validasi transaksi.
class PeriodOperationalFlow {
  final double income;
  final double expenses;

  const PeriodOperationalFlow({required this.income, required this.expenses});

  double get net => income - expenses;
}

/// Hasil murni evaluasi kas untuk transaksi baru atau edit.
class ShortfallEvaluation {
  final ShortfallStatus status;
  final double currentCash;
  final double cashNeeded;
  final double shortfall;
  final double projectedCashWithoutSavings;
  final double totalSavingsBalance;
  final DateTime transactionDate;

  const ShortfallEvaluation({
    required this.status,
    required this.currentCash,
    required this.cashNeeded,
    required this.shortfall,
    required this.projectedCashWithoutSavings,
    required this.totalSavingsBalance,
    required this.transactionDate,
  });

  bool get isSufficient => status == ShortfallStatus.sufficient;

  /// Sisa kekurangan setelah [totalAllocated] dari tabungan dipakai.
  double remainingDeficit({double totalAllocated = 0}) {
    final allocated = math.max(0.0, totalAllocated);
    return math.max(0.0, shortfall - allocated);
  }

  /// Proyeksi kas setelah [totalAllocated] ditarik dari tabungan.
  double projectedCashAfter({double totalAllocated = 0}) {
    return projectedCashWithoutSavings + math.max(0.0, totalAllocated);
  }

  /// Alokasi dianggap lunas bila menutup shortfall dalam toleransi 1 sen.
  bool isFullyCovered({double totalAllocated = 0}) {
    if (shortfall <= 0) return true;
    return (shortfall - math.max(0.0, totalAllocated)).abs() <= 0.01;
  }
}

/// Logika murni kas riil dompet.
///
/// Tidak boleh mengimpor Flutter/UI. Semua angka berasal dari transaksi
/// all-time, termasuk mutasi kategori `Tabungan`, sehingga setoran dan
/// penarikan tabungan memengaruhi kas dompet secara simetris.
class CashBalanceService {
  CashBalanceService._();

  /// Kontribusi satu transaksi ke kas dompet.
  ///
  /// Income (+), expense (-). Kategori tidak memengaruhi tanda: setoran
  /// `Tabungan` mengurangi kas, penarikan/refund `Tabungan` menambah kas.
  static double cashContribution(Expense transaction) {
    final amount =
        transaction.amount.isFinite ? math.max(0.0, transaction.amount) : 0.0;
    if (transaction.type == 'income') return amount;
    if (transaction.type == 'expense') return -amount;
    return 0.0;
  }

  /// Kas riil all-time: seluruh income dikurangi seluruh expense.
  static double calculateAvailableCash(Iterable<Expense> allExpenses) {
    var cash = 0.0;
    for (final expense in allExpenses) {
      cash += cashContribution(expense);
    }
    return cash;
  }

  /// Arus operasional (non-`Tabungan`) pada periode [referenceDate].
  ///
  /// Hanya untuk metrik periode; jangan dipakai sebagai saldo validasi kas.
  static PeriodOperationalFlow calculatePeriodOperationalFlow(
    List<Expense> allExpenses, {
    required int payDay,
    required DateTime referenceDate,
  }) {
    var income = 0.0;
    var expenses = 0.0;
    for (final transaction in allExpenses) {
      if (transaction.type != 'income' && transaction.type != 'expense') {
        continue;
      }
      if (transaction.category == 'Tabungan') continue;
      if (!PeriodHelper.isInPeriod(
        transaction.date,
        payDay,
        now: referenceDate,
      )) {
        continue;
      }
      final amount =
          transaction.amount.isFinite ? math.max(0.0, transaction.amount) : 0.0;
      if (transaction.type == 'income') {
        income += amount;
      } else {
        expenses += amount;
      }
    }
    return PeriodOperationalFlow(income: income, expenses: expenses);
  }

  /// Evaluasi transaksi baru terhadap kas riil all-time.
  ///
  /// [transactionDate] dikirim untuk konteks evaluasi dan hasil, tetapi kas
  /// tidak difilter dengan periode tanggal tersebut. Backdate tetap diuji
  /// terhadap kas riil sehingga carry-over tidak hilang.
  static ShortfallEvaluation evaluateNewTransaction({
    required List<Expense> allExpenses,
    required double amount,
    required String type,
    required DateTime transactionDate,
    required double totalSavingsBalance,
  }) {
    final currentCash = calculateAvailableCash(allExpenses);
    final cashNeeded = type == 'expense' ? math.max(0.0, amount) : 0.0;
    final effectiveAvailable = math.max(0.0, currentCash);
    final shortfall = math.max(0.0, cashNeeded - effectiveAvailable);
    final projectedCashWithoutSavings = currentCash - cashNeeded;

    return _buildEvaluation(
      currentCash: currentCash,
      cashNeeded: cashNeeded,
      shortfall: shortfall,
      projectedCashWithoutSavings: projectedCashWithoutSavings,
      totalSavingsBalance: totalSavingsBalance,
      transactionDate: transactionDate,
    );
  }

  /// Evaluasi edit transaksi terhadap kas riil all-time.
  ///
  /// Rumus memakai kontribusi lama vs baru, sehingga perubahan nominal, tipe,
  /// kategori, dan tanggal semuanya tercermin. Tidak ada bypass `Tabungan`.
  static ShortfallEvaluation evaluateEditTransaction({
    required List<Expense> allExpenses,
    required Expense original,
    required Expense updated,
    required double totalSavingsBalance,
  }) {
    final currentCash = calculateAvailableCash(allExpenses);
    final oldContribution = cashContribution(original);
    final newContribution = cashContribution(updated);
    final cashNeeded = math.max(0.0, oldContribution - newContribution);
    final effectiveAvailable = math.max(0.0, currentCash);
    final shortfall = math.max(0.0, cashNeeded - effectiveAvailable);
    final projectedCashWithoutSavings =
        currentCash - oldContribution + newContribution;

    return _buildEvaluation(
      currentCash: currentCash,
      cashNeeded: cashNeeded,
      shortfall: shortfall,
      projectedCashWithoutSavings: projectedCashWithoutSavings,
      totalSavingsBalance: totalSavingsBalance,
      transactionDate: updated.date,
    );
  }

  static ShortfallEvaluation _buildEvaluation({
    required double currentCash,
    required double cashNeeded,
    required double shortfall,
    required double projectedCashWithoutSavings,
    required double totalSavingsBalance,
    required DateTime transactionDate,
  }) {
    final savings =
        totalSavingsBalance.isFinite ? math.max(0.0, totalSavingsBalance) : 0.0;
    final status =
        shortfall <= 0
            ? ShortfallStatus.sufficient
            : (savings > 0
                ? ShortfallStatus.needsSavingsOrDeficitConfirmation
                : ShortfallStatus.needsDeficitConfirmationOnly);

    return ShortfallEvaluation(
      status: status,
      currentCash: currentCash,
      cashNeeded: cashNeeded,
      shortfall: shortfall,
      projectedCashWithoutSavings: projectedCashWithoutSavings,
      totalSavingsBalance: savings,
      transactionDate: transactionDate,
    );
  }
}
