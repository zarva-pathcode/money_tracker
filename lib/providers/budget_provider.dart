import 'dart:async';

import 'package:flutter/material.dart';
import '../models/budget_item.dart';
import '../models/expense.dart';
import '../services/budget_exceptions.dart';
import '../services/hive_service.dart';
import '../services/notification_service.dart';
import '../utils/notification_ids.dart';
import '../utils/period_helper.dart';
import 'expense_provider.dart';

class CategoryAllowanceInfo {
  final String category;
  final double limitAmount;
  final double dailyAllowance;
  final double dailyPerDay;
  final double spentToday;
  final double remainingToday;
  final String granularity;

  CategoryAllowanceInfo({
    required this.category,
    required this.limitAmount,
    required this.dailyAllowance,
    double? dailyPerDay,
    required this.spentToday,
    required this.remainingToday,
    this.granularity = 'monthly',
  }) : dailyPerDay = dailyPerDay ?? dailyAllowance;

  double get progress {
    if (dailyAllowance > 0) {
      return (spentToday / dailyAllowance).clamp(0.0, 1.0);
    }
    if (spentToday > 0) return 1.0;
    return 0.0;
  }

  double get dailyProgress {
    if (dailyPerDay > 0) return (spentToday / dailyPerDay).clamp(0.0, 1.0);
    if (spentToday > 0) return 1.0;
    return 0.0;
  }

  double get remainingTodayPerDay => dailyPerDay - spentToday;

  bool get isOver => spentToday > dailyAllowance;

  bool get isDailyOver => spentToday > dailyPerDay;
}

class SmartDailyBudgetInfo {
  final double globalDailyAllowance;
  final double globalSpentToday;
  final double globalRemainingToday;
  final int remainingDays;
  final int totalDaysInPeriod;
  final List<CategoryAllowanceInfo> categories;

  SmartDailyBudgetInfo({
    required this.globalDailyAllowance,
    required this.globalSpentToday,
    required this.globalRemainingToday,
    required this.remainingDays,
    required this.totalDaysInPeriod,
    required this.categories,
  });

  double get progress {
    if (globalDailyAllowance > 0) {
      return (globalSpentToday / globalDailyAllowance).clamp(0.0, 1.0);
    }
    if (globalSpentToday > 0) return 1.0;
    return 0.0;
  }

  bool get isOver => globalSpentToday > globalDailyAllowance;
}

typedef BudgetAlertNotifier =
    Future<void> Function({
      required int id,
      required String title,
      required String body,
    });

class BudgetProvider with ChangeNotifier {
  final HiveService _hiveService;
  final DateTime Function() _now;
  final BudgetAlertNotifier _notify;
  List<BudgetItem> _budgets = [];
  ExpenseProvider? _expenseProvider;
  int _lastEvaluatedDataVersion = -1;
  Future<void>? _alertCheckInFlight;
  bool _alertRerunRequested = false;

  List<BudgetItem> get budgets => _budgets;

  int get _currentPayDay => _hiveService
      .getIntSetting('period_start_day', defaultValue: 1)
      .clamp(1, 31);

  static String normalizeCategory(String category) =>
      category.trim().toLowerCase();

  // --- Aggregation Getters ---

  double get totalBudget {
    double total = 0;
    final uniqueCategories = <String>{};
    for (final budget in _budgets) {
      if (uniqueCategories.add(normalizeCategory(budget.category))) {
        total += budget.limitAmount;
      }
    }
    return total;
  }

  double get totalSpent => totalSpentForPeriod(_currentPayDay);

  double totalSpentForPeriod(int payDay) {
    final now = _now();
    final exps = _expenseProvider?.allExpenses ?? [];
    final spentByCategory = _spentByCategoryInPeriod(
      exps,
      PeriodHelper.getPeriodStart(payDay, now: now),
      PeriodHelper.getPeriodEnd(payDay, now: now),
    );

    double total = 0;
    final uniqueCategories = <String>{};
    for (final budget in _budgets) {
      final key = normalizeCategory(budget.category);
      if (uniqueCategories.add(key)) {
        total += spentByCategory[key] ?? 0;
      }
    }
    return total;
  }

  double get overallProgress =>
      totalBudget > 0 ? (totalSpent / totalBudget).clamp(0.0, 1.0) : 0.0;

  double spentForCategory(String category, {int? payDay}) {
    final now = _now();
    final exps = _expenseProvider?.allExpenses ?? [];
    final safePayDay = payDay ?? _currentPayDay;
    final spentByCategory = _spentByCategoryInPeriod(
      exps,
      PeriodHelper.getPeriodStart(safePayDay, now: now),
      PeriodHelper.getPeriodEnd(safePayDay, now: now),
    );
    return spentByCategory[normalizeCategory(category)] ?? 0;
  }

  SmartDailyBudgetInfo getSmartDailyBudgetInfo(int payDay) {
    final now = _now();
    final safePayDay = payDay.clamp(1, 31);
    final start = PeriodHelper.getPeriodStart(safePayDay, now: now);
    final end = PeriodHelper.getPeriodEnd(safePayDay, now: now);

    final startDateOnly = DateTime(start.year, start.month, start.day);
    final endDateOnly = DateTime(end.year, end.month, end.day);
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

    final totalDaysInPeriod = endDateOnly.difference(startDateOnly).inDays + 1;
    final remainingDays = endDateOnly.difference(todayStart).inDays + 1;
    final safeRemainingDays = remainingDays < 1 ? 1 : remainingDays;

    final expenses = _expenseProvider?.allExpenses ?? [];
    final spentBeforeByCategory = <String, double>{};
    final spentTodayByCategory = <String, double>{};

    for (final e in expenses) {
      if (e.type != 'expense') continue;
      final dateOnly = DateTime(e.date.year, e.date.month, e.date.day);
      if (dateOnly.isBefore(startDateOnly) || dateOnly.isAfter(endDateOnly)) {
        continue;
      }
      final key = normalizeCategory(e.category);
      if (dateOnly.isBefore(todayStart)) {
        spentBeforeByCategory[key] =
            (spentBeforeByCategory[key] ?? 0) + e.amount;
      } else if (!dateOnly.isAfter(todayEnd)) {
        spentTodayByCategory[key] = (spentTodayByCategory[key] ?? 0) + e.amount;
      }
    }

    double globalSpentBeforeToday = 0;
    double globalSpentToday = 0;

    final List<CategoryAllowanceInfo> categoryInfos = [];
    final globalCategories = <String>{};

    for (final budget in _budgets) {
      final key = normalizeCategory(budget.category);
      if (!globalCategories.add(key)) continue;

      final catSpentBeforeToday = spentBeforeByCategory[key] ?? 0;
      final catSpentToday = spentTodayByCategory[key] ?? 0;

      final catRemainingBudget = (budget.limitAmount - catSpentBeforeToday)
          .clamp(0.0, double.infinity);

      final catPerDay = catRemainingBudget / safeRemainingDays;
      double catAllowance = catPerDay;
      if (budget.granularity == 'weekly') {
        final remainingWeeks = safeRemainingDays / 7.0;
        catAllowance =
            catRemainingBudget / (remainingWeeks < 1.0 ? 1.0 : remainingWeeks);
      } else if (budget.granularity == 'monthly') {
        catAllowance = catRemainingBudget;
      }

      final catRemainingToday = catAllowance - catSpentToday;

      categoryInfos.add(
        CategoryAllowanceInfo(
          category: budget.category,
          limitAmount: budget.limitAmount,
          dailyAllowance: catAllowance,
          dailyPerDay: catPerDay,
          spentToday: catSpentToday,
          remainingToday: catRemainingToday,
          granularity: budget.granularity,
        ),
      );

      globalSpentBeforeToday += catSpentBeforeToday;
      globalSpentToday += catSpentToday;
    }

    final globalLimit = totalBudget;
    final globalRemainingBudget = (globalLimit - globalSpentBeforeToday).clamp(
      0.0,
      double.infinity,
    );
    final globalDailyAllowance =
        globalLimit > 0 ? globalRemainingBudget / safeRemainingDays : 0.0;
    final globalRemainingToday = globalDailyAllowance - globalSpentToday;

    return SmartDailyBudgetInfo(
      globalDailyAllowance: globalDailyAllowance,
      globalSpentToday: globalSpentToday,
      globalRemainingToday: globalRemainingToday,
      remainingDays: safeRemainingDays,
      totalDaysInPeriod: totalDaysInPeriod,
      categories: categoryInfos,
    );
  }

  BudgetProvider({
    required HiveService hiveService,
    required ExpenseProvider expenseProvider,
    DateTime Function()? now,
    BudgetAlertNotifier? notify,
  }) : _hiveService = hiveService,
       _now = now ?? DateTime.now,
       _notify = notify ?? NotificationService.showBudgetAlert {
    _expenseProvider = expenseProvider;
    expenseProvider.addListener(_onExpenseDataChanged);
    _loadBudgets();
  }

  void _onExpenseDataChanged() {
    final version = _expenseProvider?.dataVersion ?? -1;
    if (version == _lastEvaluatedDataVersion) return;
    _lastEvaluatedDataVersion = version;
    unawaited(checkAndNotify());
  }

  @override
  void dispose() {
    _expenseProvider?.removeListener(_onExpenseDataChanged);
    _expenseProvider = null;
    super.dispose();
  }

  void _loadBudgets() {
    _budgets = _hiveService.getAllBudgets();
    notifyListeners();
  }

  void reload() => _loadBudgets();

  Future<void> addBudget(BudgetItem item) async {
    _ensureUniqueCategory(item);
    await _hiveService.addBudget(item);
    _loadBudgets();
  }

  Future<void> updateBudget(BudgetItem item) async {
    _ensureUniqueCategory(item, excludeId: item.id);
    await _hiveService.updateBudget(item);
    _loadBudgets();
  }

  Future<void> deleteBudget(String id) async {
    await _hiveService.deleteBudget(id);
    _loadBudgets();
  }

  Future<void> addAllBudgets(List<BudgetItem> items) async {
    await _hiveService.addAllBudgets(items);
    _loadBudgets();
  }

  void _ensureUniqueCategory(BudgetItem item, {String? excludeId}) {
    final key = normalizeCategory(item.category);
    for (final existing in _budgets) {
      if (existing.id == excludeId) continue;
      if (normalizeCategory(existing.category) == key) {
        throw DuplicateBudgetCategoryException(item.category.trim());
      }
    }
  }

  Future<void> checkAndNotify() {
    final running = _alertCheckInFlight;
    if (running != null) {
      _alertRerunRequested = true;
      return running;
    }

    final future = _runCheckAndNotify();
    _alertCheckInFlight = future;
    return future.whenComplete(() {
      _alertCheckInFlight = null;
      if (_alertRerunRequested) {
        _alertRerunRequested = false;
        unawaited(checkAndNotify());
      }
    });
  }

  Future<void> _runCheckAndNotify() async {
    notifyListeners(); // UI harus update dulu sebelum cek alert

    try {
      final enabled = _hiveService.getSetting('budget_alerts_enabled', true);
      if (!enabled) return;

      final now = _now();
      final payDay = _currentPayDay;
      final periodKey = PeriodHelper.getPeriodKey(payDay, now: now);
      final expenses = _expenseProvider?.allExpenses ?? [];
      final spentByCategory = _spentByCategoryInPeriod(
        expenses,
        PeriodHelper.getPeriodStart(payDay, now: now),
        PeriodHelper.getPeriodEnd(payDay, now: now),
      );
      final seenCategories = <String>{};

      for (final budget in _budgets) {
        final categoryKey = normalizeCategory(budget.category);
        if (!seenCategories.add(categoryKey)) continue;

        final spent = spentByCategory[categoryKey] ?? 0;
        final pct =
            budget.limitAmount > 0 ? (spent / budget.limitAmount) * 100 : 0.0;
        final alertKey = 'budget_alert_${categoryKey}_$periodKey';
        final legacyAlertKey = 'budget_alert_${budget.category}_$periodKey';
        final lastNew = _hiveService.getSetting(alertKey, 0.0);
        final lastLegacy = _hiveService.getSetting(legacyAlertKey, 0.0);
        final lastNotified = lastNew > lastLegacy ? lastNew : lastLegacy;

        final thresholdPct = budget.threshold;
        final notifyAt =
            thresholdPct < 100
                ? <double>[thresholdPct, 100.0, 120.0]
                : <double>[100.0, 120.0];

        // Cek dari level tertinggi agar loncatan langsung ke 120% tidak mengirim pesan 80%.
        for (final level in notifyAt.reversed) {
          if (pct >= level && lastNotified < level) {
            await _sendBudgetNotification(
              budget,
              spent,
              budget.limitAmount,
              level,
            );
            await _hiveService.setSetting(alertKey, level);
            break;
          }
        }

        if (pct < thresholdPct && lastNotified > 0) {
          await _hiveService.setSetting(alertKey, 0.0);
          if (legacyAlertKey != alertKey) {
            await _hiveService.setSetting(legacyAlertKey, 0.0);
          }
        }
      }
    } catch (error) {
      debugPrint('[BUDGET] checkAndNotify gagal: $error');
    }
  }

  Map<String, double> _spentByCategoryInPeriod(
    List<Expense> expenses,
    DateTime start,
    DateTime end,
  ) {
    final startOnly = DateTime(start.year, start.month, start.day);
    final endOnly = DateTime(end.year, end.month, end.day);
    final totals = <String, double>{};

    for (final expense in expenses) {
      if (expense.type != 'expense') continue;
      final dateOnly = DateTime(
        expense.date.year,
        expense.date.month,
        expense.date.day,
      );
      if (dateOnly.isBefore(startOnly) || dateOnly.isAfter(endOnly)) continue;
      final key = normalizeCategory(expense.category);
      totals[key] = (totals[key] ?? 0) + expense.amount;
    }
    return totals;
  }

  Future<void> _sendBudgetNotification(
    BudgetItem budget,
    double spent,
    double limit,
    double level,
  ) async {
    final category = budget.category;
    String title;
    String body;

    if (level >= 120) {
      title = 'Anggaran $category Jebol!';
      body =
          'Pengeluaran ${spent.toStringAsFixed(0)} dari ${limit.toStringAsFixed(0)} (${level.toStringAsFixed(0)}%). Segera evaluasi!';
    } else if (level >= 100) {
      title = 'Anggaran $category Habis';
      body =
          'Kamu sudah menghabiskan seluruh anggaran $category bulan ini (${spent.toStringAsFixed(0)} dari ${limit.toStringAsFixed(0)}).';
    } else {
      title = 'Anggaran $category Hampir Habis';
      body =
          'Pengeluaran sudah mencapai ${level.toStringAsFixed(0)}% dari limit. Bijaklah dalam berbelanja!';
    }

    await _notify(
      id: NotificationIds.budgetAlertId(budget.id),
      title: title,
      body: body,
    );
  }
}
