import 'dart:math' as math;

import '../models/expense.dart';
import '../models/plan_item.dart';
import '../providers/expense_provider.dart';
import '../providers/plan_provider.dart';
import 'cash_balance_service.dart';
import 'savings_service.dart';

class OverspendService {
  static Map<String, double> calculateProportionalAllocation({
    required List<PlanItem> plans,
    required double shortfall,
    required double totalPlansBalance,
  }) {
    final allocations = <String, double>{};
    for (final plan in plans) {
      final autoAmount =
          totalPlansBalance > 0
              ? ((plan.currentAmount / totalPlansBalance) * shortfall).clamp(
                0.0,
                plan.currentAmount,
              )
              : 0.0;
      allocations[plan.id] = autoAmount;
    }
    return _rebalanceAllocations(allocations, plans, shortfall);
  }

  static Map<String, double> _rebalanceAllocations(
    Map<String, double> allocations,
    List<PlanItem> plans,
    double shortfall,
  ) {
    final selectedIds =
        allocations.entries
            .where((e) => e.value > 0)
            .map((e) => e.key)
            .toList();
    if (selectedIds.isEmpty) return allocations;

    final totalSelected = selectedIds.fold<double>(
      0,
      (sum, id) => sum + allocations[id]!,
    );
    if (totalSelected == 0) return allocations;

    for (final id in selectedIds) {
      final plan = plans.firstWhere((p) => p.id == id);
      final ratio = allocations[id]! / totalSelected;
      allocations[id] = (ratio * shortfall).clamp(0.0, plan.currentAmount);
    }

    final totalNow = selectedIds.fold<double>(
      0,
      (sum, id) => sum + allocations[id]!,
    );
    final remainder = shortfall - totalNow;
    if (remainder.abs() > 0.01 && selectedIds.isNotEmpty) {
      // Cari plan dengan alokasi terbesar yang masih punya ruang (jika menambah)
      final candidates =
          selectedIds.where((id) {
            final plan = plans.firstWhere((p) => p.id == id);
            return remainder > 0
                ? allocations[id]! < plan.currentAmount
                : allocations[id]! > 0;
          }).toList();
      if (candidates.isNotEmpty) {
        final targetId = candidates.reduce(
          (a, b) => allocations[a]! >= allocations[b]! ? a : b,
        );
        final targetPlan = plans.firstWhere((p) => p.id == targetId);
        allocations[targetId] = (allocations[targetId]! + remainder).clamp(
          0.0,
          targetPlan.currentAmount,
        );
      }
    }

    return allocations;
  }

  /// Menghitung tambahan beban kas saat transaksi diedit.
  ///
  /// Memakai kontribusi kas lama vs baru, sehingga perubahan nominal, tipe,
  /// kategori, dan tanggal ikut diperhitungkan. Tidak ada bypass `Tabungan`.
  static double calculateEditCashImpact({
    required Expense original,
    required String newType,
    required double newAmount,
    String? newCategory,
    DateTime? newDate,
  }) {
    final updated = original.copyWith(
      type: newType,
      amount: newAmount,
      category: newCategory,
      date: newDate,
    );
    final oldContribution = CashBalanceService.cashContribution(original);
    final newContribution = CashBalanceService.cashContribution(updated);
    return math.max(0.0, oldContribution - newContribution);
  }

  static Future<void> executeAllocations({
    required Map<String, double> allocations,
    required List<PlanItem> plans,
    required ExpenseProvider expenseProvider,
    required PlanProvider planProvider,
    SavingsService? savingsService,
  }) async {
    final service = savingsService ?? planProvider.savingsService;
    await service.withdrawMultiple(allocations: allocations, plans: plans);
    planProvider.reload();
    expenseProvider.loadExpenses();
  }
}
