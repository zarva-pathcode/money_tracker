import 'package:flutter/foundation.dart';
import '../models/expense.dart';
import '../services/cash_balance_service.dart';
import '../utils/constants.dart';
import 'expense_provider.dart';

class AnalysisProvider with ChangeNotifier {
  final ExpenseProvider _expenseProvider;

  AnalysisProvider({required ExpenseProvider expenseProvider})
    : _expenseProvider = expenseProvider {
    expenseProvider.addListener(notifyListeners);
  }

  List<Expense> get _all => _expenseProvider.allExpenses;
  List<Expense> get _filtered => _expenseProvider.expenses;

  // --- All-time getters (tidak terpengaruh filter) ---

  double get allTimeIncome {
    return _all
        .where((e) => e.type == 'income')
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  double get allTimeExpenses {
    return _all
        .where((e) => e.type == 'expense')
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  /// Satu sumber kebenaran kas: seluruh income dikurangi seluruh expense,
  /// termasuk mutasi `Tabungan`.
  double get availableCash => CashBalanceService.calculateAvailableCash(_all);

  double get allTimeBalance => availableCash;

  double get totalNonSavingsExpenses {
    return _filtered
        .where((e) => e.type == 'expense' && e.category != 'Tabungan')
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  // --- Period-based getters (custom pay cycle) ---

  PeriodOperationalFlow getPeriodOperationalFlow(
    int payDay, {
    DateTime? referenceDate,
  }) {
    return CashBalanceService.calculatePeriodOperationalFlow(
      _all,
      payDay: payDay,
      referenceDate: referenceDate ?? DateTime.now(),
    );
  }

  double getPeriodIncome(int payDay) => getPeriodOperationalFlow(payDay).income;

  double getPeriodExpenses(int payDay) =>
      getPeriodOperationalFlow(payDay).expenses;

  double getPeriodBalance(int payDay) => getPeriodOperationalFlow(payDay).net;

  Map<String, double> getRunningBalances() {
    final sorted = List<Expense>.from(_all)..sort((a, b) {
      final cmp = a.date.compareTo(b.date);
      if (cmp != 0) return cmp;
      return a.id.compareTo(b.id);
    });

    double running = 0;
    final map = <String, double>{};
    for (final e in sorted) {
      running += e.type == 'income' ? e.amount : -e.amount;
      map[e.id] = running;
    }
    return map;
  }

  // --- Income helpers ---

  double get filteredIncome {
    return _filtered
        .where((e) => e.type == 'income')
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  /// Pemasukan operasional tersaring (mengecualikan penarikan Tabungan).
  double get filteredOperationalIncome {
    return _filtered
        .where((e) => e.type == 'income' && e.category != 'Tabungan')
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  /// Pengeluaran operasional tersaring (mengecualikan setoran Tabungan).
  double get filteredOperationalExpenses {
    return _filtered
        .where((e) => e.type == 'expense' && e.category != 'Tabungan')
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  Map<String, double> getIncomeCategoryDataForChart({
    bool includeWithdrawals = false,
  }) {
    final data = <String, double>{};
    for (var e in _filtered) {
      if (e.type != 'income') continue;
      if (!includeWithdrawals && e.category == 'Tabungan') continue;
      data[e.category] = (data[e.category] ?? 0) + e.amount;
    }
    return data;
  }

  Map<String, double> getIncomeCategoryTotals({
    bool includeWithdrawals = false,
  }) {
    final totals = <String, double>{};
    for (var e in _filtered) {
      if (e.type != 'income') continue;
      if (!includeWithdrawals && e.category == 'Tabungan') continue;
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    return totals;
  }

  double getPreviousMonthIncome() {
    final now = DateTime.now();
    final lastMonthDate = DateTime(now.year, now.month - 1, 1);
    return _all
        .where(
          (e) =>
              e.type == 'income' &&
              e.date.year == lastMonthDate.year &&
              e.date.month == lastMonthDate.month,
        )
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  /// Total pengeluaran operasional (non-Tabungan) pada bulan sebelum bulan
  /// yang sedang dipilih di [ExpenseProvider.selectedMonthFilter].
  /// Mengembalikan `null` jika filter custom/semua bulan aktif atau data bulan lalu 0.
  double? getPreviousPeriodOperationalExpenses() {
    final hasCustom =
        _expenseProvider.startDate != null && _expenseProvider.endDate != null;
    if (hasCustom || _expenseProvider.selectedMonthFilter == MonthFilter.all) {
      return null;
    }
    final now = DateTime.now();
    final selectedMonth = _expenseProvider.selectedMonthFilter.index + 1;
    final prevDate = DateTime(now.year, selectedMonth - 1, 1);
    final total = _all
        .where(
          (e) =>
              e.type == 'expense' &&
              e.category != 'Tabungan' &&
              e.date.year == prevDate.year &&
              e.date.month == prevDate.month,
        )
        .fold<double>(0.0, (sum, e) => sum + e.amount);
    return total > 0 ? total : null;
  }

  // --- Chart helpers ---

  Map<String, double> getWeeklyDataForMonth() {
    final monthData = <String, double>{};
    for (int week = 1; week <= 4; week++) {
      monthData['Minggu $week'] = 0.0;
    }

    for (var expense in _filtered) {
      if (expense.type == 'expense') {
        final week = ((expense.date.day - 1) ~/ 7) + 1;
        final weekKey = 'Minggu ${week.clamp(1, 4)}';
        monthData[weekKey] = (monthData[weekKey] ?? 0) + expense.amount;
      }
    }

    return monthData;
  }

  Map<String, double> getCategoryDataForChart({bool includeSavings = false}) {
    final categoryData = <String, double>{};
    for (var expense in _filtered) {
      if (expense.type != 'expense') continue;
      if (!includeSavings && expense.category == 'Tabungan') continue;
      categoryData[expense.category] =
          (categoryData[expense.category] ?? 0) + expense.amount;
    }
    return categoryData;
  }

  Map<String, double> getCategoryTotals({bool includeSavings = false}) {
    final categoryTotals = <String, double>{};
    for (var expense in _filtered) {
      if (expense.type != 'expense') continue;
      if (!includeSavings && expense.category == 'Tabungan') continue;
      categoryTotals[expense.category] =
          (categoryTotals[expense.category] ?? 0) + expense.amount;
    }
    return categoryTotals;
  }

  Map<int, double> getMonthlyExpenseTotals(
    int year, {
    bool includeSavings = false,
  }) {
    final data = <int, double>{};
    for (int i = 1; i <= 12; i++) {
      data[i] = 0.0;
    }
    for (var e in _all) {
      if (e.date.year != year || e.type != 'expense') continue;
      if (!includeSavings && e.category == 'Tabungan') continue;
      data[e.date.month] = (data[e.date.month] ?? 0) + e.amount;
    }
    return data;
  }

  Map<int, double> getMonthlyIncomeTotals(
    int year, {
    bool includeSavings = false,
  }) {
    final data = <int, double>{};
    for (int i = 1; i <= 12; i++) {
      data[i] = 0.0;
    }
    for (var e in _all) {
      if (e.date.year != year || e.type != 'income') continue;
      if (!includeSavings && e.category == 'Tabungan') continue;
      data[e.date.month] = (data[e.date.month] ?? 0) + e.amount;
    }
    return data;
  }

  // --- Top transaction helpers ---

  List<Expense> getTopExpenseTransactions(int count) {
    final sorted = List<Expense>.from(
      _filtered.where((e) => e.type == 'expense'),
    )..sort((a, b) => b.amount.compareTo(a.amount));
    return sorted.take(count).toList();
  }

  List<Expense> getTopIncomeTransactions(int count) {
    final sorted = List<Expense>.from(
      _filtered.where((e) => e.type == 'income'),
    )..sort((a, b) => b.amount.compareTo(a.amount));
    return sorted.take(count).toList();
  }

  // --- Date/period helpers ---

  String get currentMonthYear {
    final hasCustom =
        _expenseProvider.startDate != null && _expenseProvider.endDate != null;
    if (hasCustom) return "Filter Custom";
    final now = DateTime.now();
    if (_expenseProvider.selectedMonthFilter == MonthFilter.all) {
      return 'Semua Bulan ${now.year}';
    }
    final monthName =
        Constants.months[_expenseProvider.selectedMonthFilter.index];
    return '$monthName ${now.year}';
  }

  double get previousMonthTotal {
    final now = DateTime.now();
    final lastMonthDate = DateTime(now.year, now.month - 1, 1);
    return _all
        .where(
          (e) =>
              e.type == 'expense' &&
              e.date.year == lastMonthDate.year &&
              e.date.month == lastMonthDate.month,
        )
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  double get dailyAverage {
    final total = _expenseProvider.totalExpenses;
    if (total == 0) return 0;
    final day = DateTime.now().day;
    if (day == 0) return 0;
    return total / day;
  }
}
