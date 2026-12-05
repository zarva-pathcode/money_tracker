import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../models/plan_item.dart';
import '../services/hive_service.dart';
import '../services/savings_service.dart';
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
  }) async {
    await _savingsService.createPlanWithInitial(
      plan: plan,
      initialAmount: initialAmount,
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
  }) async {
    final index = _plans.indexWhere((p) => p.id == id);
    if (index == -1) {
      throw ArgumentError('Target tabungan tidak ditemukan');
    }
    await _savingsService.deposit(plan: _plans[index], amount: amount);
    _loadPlans();
    expenseProvider?.loadExpenses();
  }

  Future<void> withdrawFromPlanWithSync(
    String id,
    double amount, {
    ExpenseProvider? expenseProvider,
  }) async {
    final index = _plans.indexWhere((p) => p.id == id);
    if (index == -1) {
      throw ArgumentError('Target tabungan tidak ditemukan');
    }
    await _savingsService.withdraw(plan: _plans[index], amount: amount);
    _loadPlans();
    expenseProvider?.loadExpenses();
  }

  Future<void> payExpenseFromPlan({
    required String planId,
    required Expense expense,
    ExpenseProvider? expenseProvider,
  }) async {
    final index = _plans.indexWhere((p) => p.id == planId);
    if (index == -1) {
      throw ArgumentError('Target tabungan tidak ditemukan');
    }
    await _savingsService.payExpenseFromSavings(
      plan: _plans[index],
      expense: expense,
    );
    _loadPlans();
    expenseProvider?.loadExpenses();
  }

  Future<void> deletePlan(
    String id, {
    bool returnFundsToWallet = true,
    ExpenseProvider? expenseProvider,
  }) async {
    final index = _plans.indexWhere((p) => p.id == id);
    if (index == -1) {
      await _hiveService.deletePlan(id);
      _loadPlans();
      return;
    }

    final plan = _plans[index];

    if (returnFundsToWallet) {
      await _savingsService.deleteWithRefund(plan: plan);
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

  Future<void> addFundToPlan(String id, double amount) async {
    final index = _plans.indexWhere((p) => p.id == id);
    if (index != -1) {
      final plan = _plans[index];
      final updatedPlan = plan.copyWith(
        currentAmount: plan.currentAmount + amount,
      );
      await updatePlan(updatedPlan);
    }
  }

  Future<void> withdrawFromPlan(String id, double amount) async {
    final index = _plans.indexWhere((p) => p.id == id);
    if (index != -1) {
      final plan = _plans[index];
      final newCurrentAmount = (plan.currentAmount - amount).clamp(
        0.0,
        plan.currentAmount,
      );
      final updatedPlan = plan.copyWith(currentAmount: newCurrentAmount);
      await updatePlan(updatedPlan);
    }
  }
}
