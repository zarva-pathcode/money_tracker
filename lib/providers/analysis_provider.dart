import 'package:flutter/foundation.dart';
import '../models/expense.dart';
import '../services/cash_balance_service.dart';
import '../utils/constants.dart';
import '../utils/period_helper.dart';
import '../utils/week_bucket_helper.dart';
import 'expense_provider.dart';

class AnalysisProvider with ChangeNotifier {
  final ExpenseProvider _expenseProvider;
  late final VoidCallback _expenseListener;
  bool _disposed = false;

  AnalysisProvider({required ExpenseProvider expenseProvider})
    : _expenseProvider = expenseProvider {
    _expenseListener = notifyListeners;
    expenseProvider.addListener(_expenseListener);
  }

  @override
  void dispose() {
    if (!_disposed) {
      _disposed = true;
      _expenseProvider.removeListener(_expenseListener);
    }
    super.dispose();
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

  /// Pemasukan operasional dari daftar transaksi tertentu.
  double operationalIncome(List<Expense> transactions) {
    return transactions
        .where((e) => e.type == 'income' && e.category != 'Tabungan')
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  /// Pengeluaran operasional dari daftar transaksi tertentu.
  double operationalExpense(List<Expense> transactions) {
    return transactions
        .where((e) => e.type == 'expense' && e.category != 'Tabungan')
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  /// Transaksi dalam periode gajian yang berakhir pada bulan/tahun terpilih.
  ///
  /// payDay 1 = bulan kalender; payDay > 1 = siklus gajian (mis. 25 Des–24 Jan).
  List<Expense> periodExpensesForSelection(int payDay) {
    final selectedMonth = _expenseProvider.selectedMonthFilter;
    if (selectedMonth == MonthFilter.all) return _all;
    final month = selectedMonth.index + 1;
    final year = _expenseProvider.selectedYear;
    return _all
        .where(
          (e) => PeriodHelper.isInPeriodForMonth(e.date, payDay, year, month),
        )
        .toList();
  }

  /// Transaksi dalam periode gajian aktif (bukan bulan laporan yang dipilih).
  ///
  /// Dipakai untuk menyusun konteks AI tanpa bergantung pada filter tampilan.
  List<Expense> activePeriodTransactions(int payDay, {DateTime? now}) {
    return _all
        .where(
          (expense) => PeriodHelper.isInPeriod(expense.date, payDay, now: now),
        )
        .toList(growable: false);
  }

  /// Label rentang periode terpilih; eksplisit saat payDay > 1.
  String periodLabelForSelection(int payDay) {
    final selectedMonth = _expenseProvider.selectedMonthFilter;
    final year = _expenseProvider.selectedYear;
    if (selectedMonth == MonthFilter.all) return 'Semua Bulan $year';
    final month = selectedMonth.index + 1;
    if (payDay <= 1) return '${Constants.months[month - 1]} $year';
    return PeriodHelper.formatPeriodRangeForMonth(payDay, year, month);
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
    List<Expense>? transactions,
  }) {
    final data = <String, double>{};
    for (var e in transactions ?? _filtered) {
      if (e.type != 'income') continue;
      if (!includeWithdrawals && e.category == 'Tabungan') continue;
      data[e.category] = (data[e.category] ?? 0) + e.amount;
    }
    return data;
  }

  Map<String, double> getIncomeCategoryTotals({
    bool includeWithdrawals = false,
    List<Expense>? transactions,
  }) {
    final totals = <String, double>{};
    for (var e in transactions ?? _filtered) {
      if (e.type != 'income') continue;
      if (!includeWithdrawals && e.category == 'Tabungan') continue;
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    return totals;
  }

  /// Total pengeluaran operasional (non-Tabungan) pada periode gajian
  /// sebelumnya dari periode yang sedang dipilih.
  /// Mengembalikan `null` jika filter custom/semua bulan aktif.
  double? getPreviousPeriodOperationalExpenses({int payDay = 1}) {
    final hasCustom =
        _expenseProvider.startDate != null && _expenseProvider.endDate != null;
    final selectedMonth = _expenseProvider.selectedMonthFilter;
    if (hasCustom || selectedMonth == MonthFilter.all) {
      return null;
    }
    final selectedYear = _expenseProvider.selectedYear;
    final prevDate = DateTime(selectedYear, selectedMonth.index, 1);
    final start = PeriodHelper.getPeriodStartForMonth(
      payDay,
      prevDate.year,
      prevDate.month,
    );
    final end = PeriodHelper.getPeriodEndForMonth(
      payDay,
      prevDate.year,
      prevDate.month,
    );
    return _all
        .where((e) {
          if (e.type != 'expense' || e.category == 'Tabungan') return false;
          final dateOnly = DateTime(e.date.year, e.date.month, e.date.day);
          return !dateOnly.isBefore(start) && !dateOnly.isAfter(end);
        })
        .fold<double>(0.0, (sum, e) => sum + e.amount);
  }

  // --- Chart helpers ---

  Map<String, double> getWeeklyDataForMonth({int payDay = 1}) {
    final data = <String, double>{
      for (int week = 1; week <= WeekBucketHelper.bucketCount; week++)
        'Minggu $week': 0.0,
    };
    final selectedMonth = _expenseProvider.selectedMonthFilter;
    if (selectedMonth == MonthFilter.all) return data;
    final month = selectedMonth.index + 1;
    final periodStart = PeriodHelper.getPeriodStartForMonth(
      payDay,
      _expenseProvider.selectedYear,
      month,
    );
    final summary = WeekBucketHelper.summarize(
      periodExpensesForSelection(payDay),
      periodStart: periodStart,
    );
    for (final bucket in summary) {
      data['Minggu ${bucket.index + 1}'] = bucket.expense;
    }
    return data;
  }

  Map<String, double> getCategoryDataForChart({
    bool includeSavings = false,
    List<Expense>? transactions,
  }) {
    final categoryData = <String, double>{};
    for (var expense in transactions ?? _filtered) {
      if (expense.type != 'expense') continue;
      if (!includeSavings && expense.category == 'Tabungan') continue;
      categoryData[expense.category] =
          (categoryData[expense.category] ?? 0) + expense.amount;
    }
    return categoryData;
  }

  Map<String, double> getCategoryTotals({
    bool includeSavings = false,
    List<Expense>? transactions,
  }) {
    final categoryTotals = <String, double>{};
    for (var expense in transactions ?? _filtered) {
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
    if (_expenseProvider.selectedMonthFilter == MonthFilter.all) {
      return 'Semua Bulan ${_expenseProvider.selectedYear}';
    }
    final monthName =
        Constants.months[_expenseProvider.selectedMonthFilter.index];
    return '$monthName ${_expenseProvider.selectedYear}';
  }

  double yearlyOperationalIncome(int year) {
    return _all
        .where(
          (e) =>
              e.date.year == year &&
              e.type == 'income' &&
              e.category != 'Tabungan',
        )
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  double yearlyOperationalExpense(int year) {
    return _all
        .where(
          (e) =>
              e.date.year == year &&
              e.type == 'expense' &&
              e.category != 'Tabungan',
        )
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  /// Setoran tabungan pada [year] (expense kategori Tabungan).
  double yearlySavingsDeposits(int year) {
    return _all
        .where(
          (e) =>
              e.date.year == year &&
              e.type == 'expense' &&
              e.category == 'Tabungan',
        )
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  /// Penarikan tabungan pada [year] (income kategori Tabungan).
  double yearlySavingsWithdrawals(int year) {
    return _all
        .where(
          (e) =>
              e.date.year == year &&
              e.type == 'income' &&
              e.category == 'Tabungan',
        )
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  /// Net tabungan tahun terpilih: setoran - penarikan.
  double yearlyNetSaving(int year) =>
      yearlySavingsDeposits(year) - yearlySavingsWithdrawals(year);
}
