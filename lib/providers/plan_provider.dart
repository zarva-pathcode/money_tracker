import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/expense.dart';
import '../models/financial_plan.dart';
import '../models/plan_item.dart';
import '../services/hive_service.dart';
import '../services/savings_service.dart';
import '../utils/constants.dart';
import '../utils/money_amount_validator.dart';
import 'expense_provider.dart';

class PlanProvider with ChangeNotifier {
  final HiveService _hiveService;
  final SavingsService _savingsService;
  List<PlanItem> _plans = [];

  List<PlanItem> get plans => _plans;
  SavingsService get savingsService => _savingsService;

  /// Total saldo plan yang bisa ditarik (hanya saldo positif).
  double get totalSavingsBalance => _plans
      .where((plan) => plan.currentAmount > 0)
      .fold<double>(0, (sum, plan) => sum + plan.currentAmount);

  PlanProvider({
    required HiveService hiveService,
    SavingsService? savingsService,
  }) : _hiveService = hiveService,
       _savingsService =
           savingsService ?? SavingsService(hiveService: hiveService) {
    _loadPlans();
  }

  void _loadPlans() {
    _plans = _hiveService.getAllPlans();
    notifyListeners();
  }

  void reload() => _loadPlans();

  Future<void> addPlan(PlanItem plan) async {
    await _hiveService.addPlan(plan);
    _loadPlans();
  }

  Future<void> createPlanWithInitial(
    PlanItem plan, {
    required double initialAmount,
    ExpenseProvider? expenseProvider,
    String? idempotencyKey,
  }) async {
    await _savingsService.createPlanWithInitial(
      plan: plan,
      initialAmount: initialAmount,
      idempotencyKey: idempotencyKey,
    );
    _loadPlans();
    expenseProvider?.loadExpenses();
  }

  Future<void> updatePlan(PlanItem plan) async {
    await _hiveService.updatePlan(plan);
    _loadPlans();
  }

  Future<void> depositToPlan(
    String id,
    double amount, {
    ExpenseProvider? expenseProvider,
    String? idempotencyKey,
  }) async {
    final index = _plans.indexWhere((p) => p.id == id);
    if (index == -1) {
      throw ArgumentError('Target tabungan tidak ditemukan');
    }
    await _savingsService.deposit(
      plan: _plans[index],
      amount: amount,
      idempotencyKey: idempotencyKey,
    );
    _loadPlans();
    expenseProvider?.loadExpenses();
  }

  Future<void> withdrawFromPlanWithSync(
    String id,
    double amount, {
    ExpenseProvider? expenseProvider,
    String? idempotencyKey,
  }) async {
    final index = _plans.indexWhere((p) => p.id == id);
    if (index == -1) {
      throw ArgumentError('Target tabungan tidak ditemukan');
    }
    await _savingsService.withdraw(
      plan: _plans[index],
      amount: amount,
      idempotencyKey: idempotencyKey,
    );
    _loadPlans();
    expenseProvider?.loadExpenses();
  }

  Future<void> payExpenseFromPlan({
    required String planId,
    required Expense expense,
    ExpenseProvider? expenseProvider,
    String? idempotencyKey,
  }) async {
    final index = _plans.indexWhere((p) => p.id == planId);
    if (index == -1) {
      throw ArgumentError('Target tabungan tidak ditemukan');
    }
    await _savingsService.payExpenseFromSavings(
      plan: _plans[index],
      expense: expense,
      idempotencyKey: idempotencyKey,
    );
    _loadPlans();
    expenseProvider?.loadExpenses();
  }

  Future<void> deletePlan(
    String id, {
    bool returnFundsToWallet = true,
    ExpenseProvider? expenseProvider,
    String? idempotencyKey,
  }) async {
    final index = _plans.indexWhere((p) => p.id == id);
    if (index == -1) {
      await _hiveService.deletePlan(id);
      _loadPlans();
      return;
    }

    final plan = _plans[index];

    if (returnFundsToWallet) {
      await _savingsService.deleteWithRefund(
        plan: plan,
        idempotencyKey: idempotencyKey,
      );
      _loadPlans();
      expenseProvider?.loadExpenses();
      return;
    }

    await _hiveService.deletePlan(id);
    _loadPlans();
  }

  Future<void> addAllPlans(List<PlanItem> plans) async {
    await _hiveService.addAllPlans(plans);
    _loadPlans();
  }

  /// Sinkronkan target khusus dari Financial Planner ke Target Impian.
  ///
  /// Nama dicocokkan tanpa peduli huruf besar/kecil dan spasi tepi. Target
  /// baru selalu mulai dari saldo 0 agar tidak memotong saldo kas; target
  /// yang sudah ada hanya diperbarui nominal/deadline tanpa menyentuh saldo.
  Future<void> syncFinancialPlannerGoal(
    FinancialPlanCoreInput input, {
    DateTime? now,
  }) async {
    if (!input.hasCustomGoal) return;
    final name = input.customGoalName.trim();
    if (name.isEmpty) return;
    final amount = input.customGoalAmount;
    if (MoneyAmountValidator.validatePositive(amount.toDouble()) != null) {
      return;
    }
    final targetDate = _deadlineFromMonths(input.customGoalMonths, now: now);
    final normalizedName = name.toLowerCase();
    final existing =
        _plans
            .where(
              (plan) =>
                  !plan.isArchived &&
                  plan.title.trim().toLowerCase() == normalizedName,
            )
            .firstOrNull;
    if (existing != null) {
      await updatePlan(
        existing.copyWith(
          targetAmount: amount.toDouble(),
          targetDate: targetDate ?? existing.targetDate,
        ),
      );
      return;
    }

    final newPlan = PlanItem(
      id: const Uuid().v4(),
      title: name,
      targetAmount: amount.toDouble(),
      currentAmount: 0,
      colorValue: 0xFF2563FF,
      iconCodePoint: Constants.planIcons.first.codePoint,
      targetDate: targetDate,
    );
    await createPlanWithInitial(newPlan, initialAmount: 0);
  }

  static DateTime? _deadlineFromMonths(int months, {DateTime? now}) {
    if (months <= 0) return null;
    final safeMonths = months.clamp(1, 1200);
    final base = now ?? DateTime.now();
    final monthIndex = base.month - 1 + safeMonths;
    final year = base.year + monthIndex ~/ 12;
    final month = monthIndex % 12 + 1;
    final lastDay = DateTime(year, month + 1, 0).day;
    final day = base.day > lastDay ? lastDay : base.day;
    return DateTime(year, month, day);
  }
}
