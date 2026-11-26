import 'package:flutter/material.dart';
import '../models/budget_item.dart';
import '../models/expense.dart';
import '../services/hive_service.dart';
import '../services/notification_service.dart';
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
    if (dailyAllowance > 0) return (spentToday / dailyAllowance).clamp(0.0, 1.0);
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

typedef BudgetAlertNotifier = Future<void> Function({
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

  List<BudgetItem> get budgets => _budgets;

  int get _currentPayDay =>
      _hiveService.getSetting('period_start_day', 1).clamp(1, 31);

  // --- Aggregation Getters ---

  double get totalBudget =>
      _budgets.fold<double>(0, (sum, b) => sum + b.limitAmount);

  double get totalSpent => totalSpentForPeriod(_currentPayDay);

  double totalSpentForPeriod(int payDay) {
    final now = _now();
    final exps = _expenseProvider?.allExpenses ?? [];
    double total = 0;
    for (final budget in _budgets) {
      total += _getCategorySpendingInPeriod(exps, budget.category, payDay, now);
    }
    return total;
  }

  double get overallProgress =>
      totalBudget > 0 ? (totalSpent / totalBudget).clamp(0.0, 1.0) : 0.0;

  double spentForCategory(String category, {int? payDay}) {
    final now = _now();
    final exps = _expenseProvider?.allExpenses ?? [];
    return _getCategorySpendingInPeriod(
      exps,
      category,
      payDay ?? _currentPayDay,
      now,
    );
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

    double globalSpentBeforeToday = 0;
    double globalSpentToday = 0;

    final List<CategoryAllowanceInfo> categoryInfos = [];

    for (final budget in _budgets) {
      double catSpentBeforeToday = 0;
      double catSpentToday = 0;

      for (final e in expenses) {
        if (e.type != 'expense') continue;
        if (e.category != budget.category) continue;

        if (!e.date.isBefore(startDateOnly) && e.date.isBefore(todayStart)) {
          catSpentBeforeToday += e.amount;
        } else if (!e.date.isBefore(todayStart) && !e.date.isAfter(todayEnd)) {
          catSpentToday += e.amount;
        }
      }

      final catRemainingBudget =
          (budget.limitAmount - catSpentBeforeToday).clamp(0.0, double.infinity);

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

      categoryInfos.add(CategoryAllowanceInfo(
        category: budget.category,
        limitAmount: budget.limitAmount,
        dailyAllowance: catAllowance,
        dailyPerDay: catPerDay,
        spentToday: catSpentToday,
        remainingToday: catRemainingToday,
        granularity: budget.granularity,
      ));

      globalSpentBeforeToday += catSpentBeforeToday;
      globalSpentToday += catSpentToday;
    }

    final globalLimit = totalBudget;
    final globalRemainingBudget =
        (globalLimit - globalSpentBeforeToday).clamp(0.0, double.infinity);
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
  })  : _hiveService = hiveService,
        _now = now ?? DateTime.now,
        _notify = notify ?? NotificationService.showBudgetAlert {
    _expenseProvider = expenseProvider;
    expenseProvider.addListener(checkAndNotify);
    _loadBudgets();
  }

  void _loadBudgets() {
    _budgets = _hiveService.getAllBudgets();
    notifyListeners();
  }

  void reload() => _loadBudgets();

  Future<void> addBudget(BudgetItem item) async {
    await _hiveService.addBudget(item);
    _loadBudgets();
  }

  Future<void> updateBudget(BudgetItem item) async {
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

  void checkAndNotify() {
    notifyListeners(); // UI harus update dulu sebelum cek alert

    final enabled = _hiveService.getSetting('budget_alerts_enabled', true);
    if (!enabled) return;

    final now = _now();
    final payDay = _currentPayDay;
    final periodKey = PeriodHelper.getPeriodKey(payDay, now: now);
    final expenses = _expenseProvider?.allExpenses ?? [];

    for (int i = 0; i < _budgets.length; i++) {
      final budget = _budgets[i];
      final spent = _getCategorySpendingInPeriod(
        expenses,
        budget.category,
        payDay,
        now,
      );
      final pct =
          budget.limitAmount > 0 ? (spent / budget.limitAmount) * 100 : 0.0;
      final alertKey = 'budget_alert_${budget.category}_$periodKey';
      final lastNotified = _hiveService.getSetting(alertKey, 0.0);

      final thresholdPct = budget.threshold;
      final notifyAt = thresholdPct < 100
          ? <double>[thresholdPct, 100.0, 120.0]
          : <double>[100.0, 120.0];

      // Cek dari level tertinggi agar loncatan langsung ke 120% tidak mengirim pesan 80%.
      for (final level in notifyAt.reversed) {
        if (pct >= level && lastNotified < level) {
          _sendBudgetNotification(
            i,
            budget.category,
            spent,
            budget.limitAmount,
            level,
          );
          _hiveService.setSetting(alertKey, level);
          break;
        }
      }

      if (pct < thresholdPct && lastNotified > 0) {
        _hiveService.setSetting(alertKey, 0.0);
      }
    }
  }

  double _getCategorySpendingInPeriod(
    List<Expense> expenses,
    String category,
    int payDay,
    DateTime now,
  ) {
    double total = 0;
    for (final e in expenses) {
      if (e.category == category &&
          e.type == 'expense' &&
          PeriodHelper.isInPeriod(e.date, payDay, now: now)) {
        total += e.amount;
      }
    }
    return total;
  }

  void _sendBudgetNotification(
    int index,
    String category,
    double spent,
    double limit,
    double level,
  ) {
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

    _notify(
      id: 200 + index,
      title: title,
      body: body,
    );
  }
}
