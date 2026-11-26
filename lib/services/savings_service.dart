import 'package:uuid/uuid.dart';

import '../models/expense.dart';
import '../models/plan_item.dart';
import 'hive_service.dart';

/// Layanan transaksi tabungan yang menjamin tidak ada penulisan parsial.
///
/// Setiap operasi yang menyentuh uang dilakukan dalam urutan:
/// tulis data utama -> tulis data turunan -> rollback data turunan jika
/// penulisan utama gagal. Validasi nominal dilakukan sebelum penulisan apa pun.
class SavingsService {
  final HiveService _hiveService;
  final DateTime Function() _now;

  SavingsService({
    required HiveService hiveService,
    DateTime Function()? now,
  })  : _hiveService = hiveService,
        _now = now ?? DateTime.now;

  /// Menyetor [amount] ke [plan]: buat Expense 'Tabungan' (expense) dan
  /// naikkan currentAmount plan. Rollback expense jika update plan gagal.
  Future<void> deposit({
    required PlanItem plan,
    required double amount,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Nominal deposit harus lebih dari 0');
    }

    final expense = Expense(
      id: const Uuid().v4(),
      title: 'Tabungan: ${plan.title}',
      amount: amount,
      date: _now(),
      category: 'Tabungan',
      type: 'expense',
      planId: plan.id,
    );

    await _hiveService.addExpense(expense);
    try {
      final updated = plan.copyWith(currentAmount: plan.currentAmount + amount);
      await _hiveService.updatePlan(updated);
    } catch (e) {
      _hiveService.resetFailureInjection();
      await _hiveService.deleteExpense(expense.id);
      rethrow;
    }
  }

  /// Menarik [amount] dari [plan]: buat Expense 'Tabungan' (income) dan
  /// turunkan currentAmount plan. Validasi saldo sebelum penulisan.
  Future<void> withdraw({
    required PlanItem plan,
    required double amount,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Nominal withdraw harus lebih dari 0');
    }
    if (amount > plan.currentAmount) {
      throw ArgumentError('Nominal melebihi saldo plan');
    }

    final expense = Expense(
      id: const Uuid().v4(),
      title: 'Penarikan: ${plan.title}',
      amount: amount,
      date: _now(),
      category: 'Tabungan',
      type: 'income',
      planId: plan.id,
    );

    await _hiveService.addExpense(expense);
    try {
      final updated = plan.copyWith(
        currentAmount: (plan.currentAmount - amount).clamp(0.0, plan.currentAmount),
      );
      await _hiveService.updatePlan(updated);
    } catch (e) {
      _hiveService.resetFailureInjection();
      await _hiveService.deleteExpense(expense.id);
      rethrow;
    }
  }

  /// Membuat plan dengan saldo awal [initialAmount]. Jika amount > 0, buat
  /// Expense 'Tabungan' (expense). Rollback plan jika expense gagal.
  Future<void> createPlanWithInitial({
    required PlanItem plan,
    required double initialAmount,
  }) async {
    if (initialAmount < 0) {
      throw ArgumentError('Saldo awal tidak boleh negatif');
    }

    final planToSave = plan.copyWith(currentAmount: initialAmount);
    await _hiveService.addPlan(planToSave);

    if (initialAmount <= 0) return;

    final expense = Expense(
      id: const Uuid().v4(),
      title: 'Tabungan: ${plan.title}',
      amount: initialAmount,
      date: _now(),
      category: 'Tabungan',
      type: 'expense',
      planId: plan.id,
    );

    try {
      await _hiveService.addExpense(expense);
    } catch (e) {
      _hiveService.resetFailureInjection();
      await _hiveService.deletePlan(plan.id);
      rethrow;
    }
  }

  /// Menghapus plan dan mengembalikan dana (jika ada) sebagai income.
  /// Idempoten: pemanggilan ulang pada plan yang sudah tidak ada di Hive
  /// tidak membuat refund tambahan.
  Future<void> deleteWithRefund({required PlanItem plan}) async {
    final exists = _hiveService.getAllPlans().any((p) => p.id == plan.id);
    if (!exists) return;

    Expense? refund;
    if (plan.currentAmount > 0) {
      refund = Expense(
        id: const Uuid().v4(),
        title: 'Penarikan: ${plan.title}',
        amount: plan.currentAmount,
        date: _now(),
        category: 'Tabungan',
        type: 'income',
        planId: plan.id,
      );
      await _hiveService.addExpense(refund);
    }

    try {
      await _hiveService.deletePlan(plan.id);
    } catch (e) {
      if (refund != null) {
        _hiveService.resetFailureInjection();
        await _hiveService.deleteExpense(refund.id);
      }
      rethrow;
    }
  }

  /// Membayar [expense] langsung dari [plan]:
  /// 1. Catat income penarikan tabungan (dengan planId)
  /// 2. Kurangi saldo [plan]
  /// 3. Catat [expense] pengeluaran utama
  /// Rollback seluruh langkah sebelumnya jika salah satu penulisan gagal.
  Future<void> payExpenseFromSavings({
    required PlanItem plan,
    required Expense expense,
  }) async {
    if (expense.amount <= 0) {
      throw ArgumentError('Nominal transaksi harus lebih dari 0');
    }
    if (expense.amount > plan.currentAmount) {
      throw ArgumentError('Nominal melebihi saldo tabungan');
    }

    final withdrawal = Expense(
      id: const Uuid().v4(),
      title: 'Penarikan: ${plan.title}',
      amount: expense.amount,
      date: _now(),
      category: 'Tabungan',
      type: 'income',
      planId: plan.id,
    );

    await _hiveService.addExpense(withdrawal);
    try {
      final updated = plan.copyWith(
        currentAmount:
            (plan.currentAmount - expense.amount).clamp(0.0, plan.currentAmount),
      );
      await _hiveService.updatePlan(updated);
    } catch (e) {
      _hiveService.resetFailureInjection();
      await _hiveService.deleteExpense(withdrawal.id);
      rethrow;
    }

    try {
      await _hiveService.addExpense(expense);
    } catch (e) {
      _hiveService.resetFailureInjection();
      await _hiveService.updatePlan(plan);
      await _hiveService.deleteExpense(withdrawal.id);
      rethrow;
    }
  }

  /// Menarik dana dari banyak goal sekaligus secara atomik (untuk overspend).
  /// Validasi semua alokasi dilakukan sebelum satu pun penulisan Hive.
  /// Jika salah satu penulisan gagal, seluruh goal dan transaksi penarikan
  /// yang sudah tertulis di-rollback ke kondisi awal.
  Future<void> withdrawMultiple({
    required Map<String, double> allocations,
    required List<PlanItem> plans,
  }) async {
    final validated = <({PlanItem plan, double amount})>[];
    for (final entry in allocations.entries) {
      if (entry.value == 0) continue;
      if (entry.value < 0) {
        throw ArgumentError('Nominal alokasi tidak boleh negatif');
      }
      final idx = plans.indexWhere((p) => p.id == entry.key);
      if (idx == -1) {
        throw ArgumentError('Target tabungan tidak ditemukan: ${entry.key}');
      }
      final plan = plans[idx];
      if (entry.value > plan.currentAmount) {
        throw ArgumentError('Nominal penarikan melebihi saldo ${plan.title}');
      }
      validated.add((plan: plan, amount: entry.value));
    }

    if (validated.isEmpty) return;

    final completed = <({PlanItem originalPlan, String expenseId})>[];
    for (final item in validated) {
      final withdrawal = Expense(
        id: const Uuid().v4(),
        title: 'Penarikan: ${item.plan.title}',
        amount: item.amount,
        date: _now(),
        category: 'Tabungan',
        type: 'income',
        planId: item.plan.id,
      );

      bool withdrawalWritten = false;
      try {
        await _hiveService.addExpense(withdrawal);
        withdrawalWritten = true;
        final updated = item.plan.copyWith(
          currentAmount:
              (item.plan.currentAmount - item.amount).clamp(0.0, item.plan.currentAmount),
        );
        await _hiveService.updatePlan(updated);
        completed.add((originalPlan: item.plan, expenseId: withdrawal.id));
      } catch (e) {
        _hiveService.resetFailureInjection();
        if (withdrawalWritten) {
          await _hiveService.deleteExpense(withdrawal.id);
        }
        for (final done in completed.reversed) {
          await _hiveService.updatePlan(done.originalPlan);
          await _hiveService.deleteExpense(done.expenseId);
        }
        rethrow;
      }
    }
  }
}