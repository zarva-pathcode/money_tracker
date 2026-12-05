import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/expense.dart';
import '../services/cash_balance_service.dart';
import '../services/hive_service.dart';
import '../services/savings_exceptions.dart';
import '../services/savings_service.dart';
import '../utils/constants.dart';
import '../services/dictionary_service.dart';
import '../services/subscription_service.dart';
import '../services/text_normalizer.dart';
import 'recent_widget_provider.dart';

class ExpenseProvider with ChangeNotifier {
  final HiveService _hiveService;
  final SavingsService _savingsService;
  final VoidCallback? _onPlanDataChanged;
  final bool _syncRecentWidgetEnabled;
  List<Expense> _expenses = [];
  List<Expense> _filteredExpenses = [];
  List<SubscriptionInfo> _subscriptions = [];
  int _dataVersion = 0;

  List<SubscriptionInfo> get subscriptions => _subscriptions;

  // --- Filter Existing ---
  String _selectedCategory = 'Semua Kategori';
  MonthFilter _selectedMonthFilter =
      MonthFilter.values[DateTime.now().month - 1];
  int _selectedYear = DateTime.now().year;
  SortFilter _selectedSortFilter = SortFilter.newest;

  // --- Filter Baru (Custom Date, Price, Search) ---
  DateTime? _startDate;
  DateTime? _endDate;
  double? _minAmount;
  double? _maxAmount;
  String _searchQuery = '';

  // --- Getters ---
  List<Expense> get expenses => _filteredExpenses;
  List<Expense> get allExpenses => _expenses;
  int get dataVersion => _dataVersion;

  String get selectedCategory => _selectedCategory;
  MonthFilter get selectedMonthFilter => _selectedMonthFilter;
  int get selectedYear => _selectedYear;
  SortFilter get selectedSortFilter => _selectedSortFilter;

  // Getter Filter Baru
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  double? get minAmount => _minAmount;
  double? get maxAmount => _maxAmount;
  String get searchQuery => _searchQuery;

  double get totalExpenses {
    return _filteredExpenses
        .where((e) => e.type == 'expense')
        .fold(0, (sum, expense) => sum + expense.amount);
  }

  double get totalIncome {
    return _filteredExpenses
        .where((e) => e.type == 'income')
        .fold(0, (sum, expense) => sum + expense.amount);
  }

  double get balance {
    return totalIncome - totalExpenses;
  }

  ExpenseProvider({
    required HiveService hiveService,
    SavingsService? savingsService,
    VoidCallback? onPlanDataChanged,
    bool syncRecentWidget = true,
  }) : _hiveService = hiveService,
       _savingsService =
           savingsService ?? SavingsService(hiveService: hiveService),
       _onPlanDataChanged = onPlanDataChanged,
       _syncRecentWidgetEnabled = syncRecentWidget {
    loadExpenses();
  }

  // --- Subscription Wrappers ---

  Future<void> toggleSubscription(SubscriptionInfo sub, bool isActive) async {
    final previous = sub.isActive;
    sub.isActive = isActive;
    final added = !_subscriptions.any((item) => item.key == sub.key);
    if (added) {
      _subscriptions.add(sub);
    }
    try {
      await SubscriptionService.saveToHive(_hiveService, _subscriptions);
    } catch (_) {
      sub.isActive = previous;
      if (added) _subscriptions.remove(sub);
      notifyListeners();
      rethrow;
    }
    notifyListeners();
  }

  Future<void> saveSubscriptionData(
    String key,
    Map<String, dynamic> data,
  ) async {
    await _hiveService.saveSubscription(key, data);
    loadExpenses();
  }

  // --- CRUD ---

  void loadExpenses() {
    _expenses = _hiveService.getAllExpenses();
    _dataVersion++;
    _applyFilters();
    _detectSubscriptions();
    notifyListeners();
    if (_syncRecentWidgetEnabled) _syncRecentWidget();
  }

  void _detectSubscriptions() {
    final detected = SubscriptionService.detectSubscriptions(_expenses);
    final saved = SubscriptionService.loadFromHive(_hiveService);
    final merged = <String, SubscriptionInfo>{};
    for (final s in saved) {
      merged[s.key] = s;
    }
    bool hasNew = false;
    for (final d in detected) {
      if (!merged.containsKey(d.key)) {
        merged[d.key] = d;
        hasNew = true;
      }
    }
    _subscriptions = merged.values.toList();
    if (hasNew) {
      SubscriptionService.saveToHive(
        _hiveService,
        _subscriptions,
      ).catchError((Object _) {});
    }
  }

  void _syncRecentWidget() {
    final payDay = _hiveService.getSetting('period_start_day', 1).clamp(1, 31);
    final payload = RecentWidgetProvider.buildPayload(
      _expenses,
      payDay: payDay,
    );
    RecentWidgetProvider.sync(
      balance: payload.balance,
      periodExpenses: payload.periodExpenses,
      balanceLabel: 'Saldo Tersedia',
      periodLabel: payload.periodLabel,
      recentExpenses: payload.recent,
    );
  }

  /// Menyinkronkan ulang widget tanpa memuat ulang/mengubah data transaksi.
  ///
  /// Dipakai saat `period_start_day` berubah agar label periode di widget
  /// langsung mengikuti pengaturan baru.
  void syncRecentWidget() {
    if (_syncRecentWidgetEnabled) _syncRecentWidget();
  }

  // --- Setters ---

  void setCategoryFilter(String category) {
    _selectedCategory = category;
    _applyFilters();
    notifyListeners();
  }

  void setMonthFilter(MonthFilter monthFilter, {int? year}) {
    final now = DateTime.now();
    var targetYear = year ?? _selectedYear;
    if (monthFilter != MonthFilter.all) {
      // Memilih Desember saat Januari harus membaca Desember tahun lalu,
      // bukan Desember tahun berjalan yang masih kosong.
      if (targetYear == now.year && monthFilter.index + 1 > now.month) {
        targetYear = now.year - 1;
      }
    }
    _selectedMonthFilter = monthFilter;
    _selectedYear = targetYear;
    if (monthFilter != MonthFilter.all) {
      _startDate = null;
      _endDate = null;
    }
    _applyFilters();
    notifyListeners();
  }

  void setYearFilter(int year) {
    _selectedYear = year;
    _applyFilters();
    notifyListeners();
  }

  void setSortFilter(SortFilter sortFilter) {
    _selectedSortFilter = sortFilter;
    _applyFilters();
    notifyListeners();
  }

  void setDateRange(DateTime? start, DateTime? end) {
    _startDate = start;
    _endDate = end;
    if (start != null && end != null) {
      _selectedMonthFilter = MonthFilter.all;
    }
    _applyFilters();
    notifyListeners();
  }

  void setPriceRange(double? min, double? max) {
    _minAmount = min;
    _maxAmount = max;
    _applyFilters();
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  // --- CORE LOGIC: APPLY FILTERS ---

  void _applyFilters() {
    List<Expense> tempExpenses = _expenses;

    if (_startDate != null && _endDate != null) {
      tempExpenses = _filterByCustomDateRange(tempExpenses);
    } else {
      tempExpenses = _filterByMonth(tempExpenses);
    }

    tempExpenses = _filterByCategory(tempExpenses);
    tempExpenses = _filterBySearchQuery(tempExpenses);
    tempExpenses = _filterByPrice(tempExpenses);
    _filteredExpenses = _sortExpenses(tempExpenses);
  }

  List<Expense> _filterByCustomDateRange(List<Expense> expenses) {
    final sd = _startDate;
    final ed = _endDate;
    if (sd == null || ed == null) return expenses;
    final start = DateTime(sd.year, sd.month, sd.day);
    final end = DateTime(
      ed.year,
      ed.month,
      ed.day,
    ).add(const Duration(days: 1)).subtract(const Duration(seconds: 1));
    return expenses.where((expense) {
      return expense.date.isAfter(start.subtract(const Duration(seconds: 1))) &&
          expense.date.isBefore(end.add(const Duration(seconds: 1)));
    }).toList();
  }

  List<Expense> _filterBySearchQuery(List<Expense> expenses) {
    if (_searchQuery.isEmpty) return expenses;
    final query = _searchQuery.toLowerCase();
    return expenses
        .where(
          (e) =>
              e.title.toLowerCase().contains(query) ||
              e.category.toLowerCase().contains(query),
        )
        .toList();
  }

  List<Expense> _filterByPrice(List<Expense> expenses) {
    var result = expenses;
    final min = _minAmount;
    if (min != null) {
      result = result.where((e) => e.amount >= min).toList();
    }
    final max = _maxAmount;
    if (max != null) {
      result = result.where((e) => e.amount <= max).toList();
    }
    return result;
  }

  List<Expense> _filterByMonth(List<Expense> expenses) {
    if (_selectedMonthFilter == MonthFilter.all) return expenses;
    final monthIndex = _selectedMonthFilter.index + 1;
    return expenses
        .where(
          (expense) =>
              expense.date.year == _selectedYear &&
              expense.date.month == monthIndex,
        )
        .toList();
  }

  List<Expense> _filterByCategory(List<Expense> expenses) {
    if (_selectedCategory == 'Semua Kategori') return expenses;
    return expenses
        .where((expense) => expense.category == _selectedCategory)
        .toList();
  }

  List<Expense> _sortExpenses(List<Expense> expenses) {
    switch (_selectedSortFilter) {
      case SortFilter.newest:
        return List.from(expenses)..sort((a, b) => b.date.compareTo(a.date));
      case SortFilter.oldest:
        return List.from(expenses)..sort((a, b) => a.date.compareTo(b.date));
      case SortFilter.largest:
        return List.from(expenses)
          ..sort((a, b) => b.amount.compareTo(a.amount));
      case SortFilter.smallest:
        return List.from(expenses)
          ..sort((a, b) => a.amount.compareTo(b.amount));
    }
  }

  // --- Reset ---

  void resetFilters() {
    _selectedCategory = 'Semua Kategori';
    _selectedMonthFilter = MonthFilter.all;
    _selectedYear = DateTime.now().year;
    _selectedSortFilter = SortFilter.newest;
    _startDate = null;
    _endDate = null;
    _minAmount = null;
    _maxAmount = null;
    _searchQuery = '';
    _applyFilters();
    notifyListeners();
  }

  String _resolveTitle(String title) {
    if (title.isEmpty) return title;
    final existingTitles = _expenses.map((e) => e.title).toSet().toList();
    final match = findClosestMatch(title, existingTitles, threshold: 0.7);
    return match ?? title;
  }

  Future<void> addExpense(
    Expense expense, {
    String? sttCategory,
    String? idempotencyKey,
  }) async {
    await saveExpensesWithAllocations(
      expenses: [expense],
      allocations: const {},
      sttCategory: sttCategory,
      idempotencyKey: idempotencyKey,
    );
  }

  Future<void> addAllExpenses(
    List<Expense> expenses, {
    String? idempotencyKey,
  }) async {
    await saveExpensesWithAllocations(
      expenses: expenses,
      allocations: const {},
      idempotencyKey: idempotencyKey,
    );
  }

  /// Menyimpan satu batch transaksi + alokasi tabungan secara atomik.
  ///
  /// Judul dirapikan di provider, tetapi seluruh penulisan uang didelegasikan
  /// ke [SavingsService] agar rollback gabungan tidak bisa dilewati caller.
  Future<void> saveExpensesWithAllocations({
    required List<Expense> expenses,
    required Map<String, double> allocations,
    String? sttCategory,
    String? subscriptionKey,
    Map<String, dynamic>? subscriptionData,
    DateTime? timestamp,
    String? idempotencyKey,
  }) async {
    if (expenses.isEmpty && allocations.isEmpty) return;
    final resolved = expenses
        .map((e) => e.copyWith(title: _resolveTitle(e.title)))
        .toList(growable: false);

    await _savingsService.saveExpensesWithAllocations(
      mainExpenses: resolved,
      allocations: allocations,
      timestamp: timestamp ?? DateTime.now(),
      subscriptionKey: subscriptionKey,
      subscriptionData: subscriptionData,
      idempotencyKey: idempotencyKey,
    );

    if (sttCategory != null && resolved.isNotEmpty) {
      await _saveCorrectionIfNeeded(
        sttCategory,
        resolved.first.category,
        resolved.first.title,
      );
    }
    loadExpenses();
    if (allocations.isNotEmpty) _onPlanDataChanged?.call();
  }

  Future<void> addSavingsAllocation({
    required double amount,
    required String planTitle,
    String? planId,
  }) async {
    final expense = Expense(
      id: const Uuid().v4(),
      title: 'Tabungan: $planTitle',
      amount: amount,
      date: DateTime.now(),
      category: 'Tabungan',
      type: 'expense',
      planId: planId,
    );
    await addExpense(expense);
  }

  Future<void> withdrawSavingsAllocation({
    required double amount,
    required String planTitle,
    String? planId,
  }) async {
    final expense = Expense(
      id: const Uuid().v4(),
      title: 'Penarikan: $planTitle',
      amount: amount,
      date: DateTime.now(),
      category: 'Tabungan',
      type: 'income',
      planId: planId,
    );
    await addExpense(expense);
  }

  /// Kas riil dompet all-time, termasuk seluruh mutasi kategori `Tabungan`.
  double get availableCash =>
      CashBalanceService.calculateAvailableCash(_expenses);

  /// Evaluasi kebutuhan kas untuk transaksi pengeluaran baru.
  ///
  /// Murni dan tidak menyentuh UI. [transactionDate] hanya konteks; kas yang
  /// diuji adalah kas riil all-time agar carry-over/backdate tidak hilang.
  ShortfallEvaluation evaluateNewExpenseShortfall({
    required double amount,
    required DateTime transactionDate,
    required double totalSavingsBalance,
  }) {
    return CashBalanceService.evaluateNewTransaction(
      allExpenses: _expenses,
      amount: amount,
      type: 'expense',
      transactionDate: transactionDate,
      totalSavingsBalance: totalSavingsBalance,
    );
  }

  /// Evaluasi kas untuk edit transaksi (nominal/tipe/kategori/tanggal).
  ShortfallEvaluation evaluateEditExpenseShortfall({
    required Expense original,
    required Expense updated,
    required double totalSavingsBalance,
  }) {
    return CashBalanceService.evaluateEditTransaction(
      allExpenses: _expenses,
      original: original,
      updated: updated,
      totalSavingsBalance: totalSavingsBalance,
    );
  }

  Future<void> _saveCorrectionIfNeeded(
    String? sttCategory,
    String finalCategory,
    String title,
  ) async {
    if (sttCategory == null || sttCategory == finalCategory) return;
    if (sttCategory == 'Lainnya' && finalCategory != 'Lainnya') {
      final word = title.split(' ').first;
      try {
        await DictionaryService.instance.saveCorrection(word, finalCategory);
      } catch (_) {
        // Belajar kata bersifat non-fatal setelah transaksi utama sukses.
      }
    }
  }

  bool _isSavingsTransaction(Expense expense) =>
      expense.planId != null || expense.category == Constants.savingsCategory;

  Expense? _findKnownExpense(String id) {
    for (final expense in _expenses) {
      if (expense.id == id) return expense;
    }
    for (final expense in _hiveService.getAllExpenses()) {
      if (expense.id == id) return expense;
    }
    return null;
  }

  Future<void> editExpense(
    Expense updatedExpense, {
    String? sttCategory,
    bool allowNegativeCash = false,
    String? idempotencyKey,
  }) async {
    final original = _findKnownExpense(updatedExpense.id);
    await updateExpenseWithAllocations(
      original: original ?? updatedExpense,
      updated: updatedExpense,
      allocations: const {},
      sttCategory: sttCategory,
      allowNegativeCash: allowNegativeCash,
      idempotencyKey: idempotencyKey,
    );
  }

  /// Memperbarui transaksi + alokasi tabungan, atau merutekan ledger tabungan
  /// ke operasi khusus agar `plan.currentAmount` tidak pernah tertinggal.
  Future<void> updateExpenseWithAllocations({
    required Expense original,
    required Expense updated,
    required Map<String, double> allocations,
    String? sttCategory,
    bool allowNegativeCash = false,
    String? idempotencyKey,
  }) async {
    final resolvedTitle = _resolveTitle(updated.title);
    final resolved = updated.copyWith(title: resolvedTitle);
    final currentOriginal = _findKnownExpense(original.id) ?? original;

    if (_isSavingsTransaction(currentOriginal)) {
      if (allocations.isNotEmpty) {
        throw const InvalidSavingsTransactionException(
          'Transaksi tabungan tidak menerima alokasi tambahan',
        );
      }
      if (resolved.type != currentOriginal.type ||
          resolved.category != currentOriginal.category ||
          resolved.planId != currentOriginal.planId) {
        throw const InvalidSavingsTransactionException(
          'Tipe, kategori, dan target transaksi tabungan tidak boleh diubah',
        );
      }
      await _savingsService.updateSavingsTransactionAmount(
        original: currentOriginal,
        newAmount: resolved.amount,
        newTitle: resolved.title,
        newDate: resolved.date,
        allowNegativeCash: allowNegativeCash,
        idempotencyKey: idempotencyKey,
      );
      await _saveCorrectionIfNeeded(
        sttCategory,
        resolved.category,
        resolved.title,
      );
      loadExpenses();
      _onPlanDataChanged?.call();
      return;
    }

    await _savingsService.updateExpenseWithAllocations(
      originalExpense: currentOriginal,
      updatedExpense: resolved,
      allocations: allocations,
      timestamp: resolved.date,
      idempotencyKey: idempotencyKey,
    );
    await _saveCorrectionIfNeeded(
      sttCategory,
      resolved.category,
      resolved.title,
    );
    loadExpenses();
    if (allocations.isNotEmpty) _onPlanDataChanged?.call();
  }

  Future<void> deleteExpense(String id, {String? idempotencyKey}) async {
    final original = _findKnownExpense(id);
    if (original != null && _isSavingsTransaction(original)) {
      await _savingsService.deleteSavingsTransaction(
        original,
        idempotencyKey: idempotencyKey,
      );
      loadExpenses();
      _onPlanDataChanged?.call();
      return;
    }

    await _hiveService.deleteExpense(id);
    loadExpenses();
  }

  Future<void> clearAllExpenses() async {
    await _hiveService.clearAllExpenses();
    loadExpenses();
  }
}
