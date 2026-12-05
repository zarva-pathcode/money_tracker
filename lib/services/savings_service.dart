import 'package:uuid/uuid.dart';

import '../models/expense.dart';
import '../models/plan_item.dart';
import 'cash_balance_service.dart';
import 'hive_service.dart';
import 'savings_exceptions.dart';

/// Layanan transaksi tabungan yang menjamin tidak ada penulisan parsial.
///
/// Setiap operasi yang menyentuh uang dilakukan dalam urutan:
/// tulis data utama -> tulis data turunan -> rollback data turunan jika
/// penulisan utama gagal. Validasi nominal dilakukan sebelum penulisan apa pun.
class SavingsService {
  final HiveService _hiveService;
  final DateTime Function() _now;

  SavingsService({required HiveService hiveService, DateTime Function()? now})
    : _hiveService = hiveService,
      _now = now ?? DateTime.now;

  /// Menyetor [amount] ke [plan]: buat Expense 'Tabungan' (expense) dan
  /// naikkan currentAmount plan. Rollback expense jika update plan gagal.
  Future<void> deposit({required PlanItem plan, required double amount}) async {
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
        currentAmount: (plan.currentAmount - amount).clamp(
          0.0,
          plan.currentAmount,
        ),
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
        currentAmount: (plan.currentAmount - expense.amount).clamp(
          0.0,
          plan.currentAmount,
        ),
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
          currentAmount: (item.plan.currentAmount - item.amount).clamp(
            0.0,
            item.plan.currentAmount,
          ),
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

  /// Menyimpan transaksi utama dan seluruh alokasi tabungan sebagai satu
  /// operasi atomik.
  ///
  /// Plan selalu dibaca ulang dari Hive sebelum validasi. Jika salah satu
  /// penulisan gagal, semua expense utama, income penarikan, perubahan plan,
  /// dan metadata subscription dikembalikan ke kondisi awal.
  Future<void> saveExpensesWithAllocations({
    required List<Expense> mainExpenses,
    required Map<String, double> allocations,
    required DateTime timestamp,
    String? subscriptionKey,
    Map<String, dynamic>? subscriptionData,
  }) async {
    _validateMainExpenses(mainExpenses);
    final freshPlans = {
      for (final plan in _hiveService.getAllPlans()) plan.id: plan,
    };
    final validated = _validateAllocations(allocations, freshPlans);
    final previousExpenses = {
      for (final expense in _hiveService.getAllExpenses()) expense.id: expense,
    };
    final originalPlans = {
      for (final item in validated) item.plan.id: item.plan,
    };
    final createdWithdrawalIds = <String>[];
    final createdMainExpenseIds = <String>[];
    final writesSubscription =
        subscriptionKey != null && subscriptionData != null;
    final previousSubscription =
        writesSubscription
            ? _hiveService.getAllSubscriptions()[subscriptionKey]
            : null;

    if (subscriptionData != null &&
        (subscriptionKey == null || subscriptionKey.trim().isEmpty)) {
      throw const InvalidAmountException('Kunci langganan tidak valid');
    }

    try {
      for (final item in validated) {
        await _hiveService.updatePlan(
          item.plan.copyWith(
            currentAmount: item.plan.currentAmount - item.amount,
          ),
        );
      }

      for (final item in validated) {
        final withdrawal = Expense(
          id: const Uuid().v4(),
          title: 'Penarikan: ${item.plan.title}',
          amount: item.amount,
          date: timestamp,
          category: 'Tabungan',
          type: 'income',
          planId: item.plan.id,
        );
        createdWithdrawalIds.add(withdrawal.id);
        await _hiveService.addExpense(withdrawal);
      }

      for (final expense in mainExpenses) {
        createdMainExpenseIds.add(expense.id);
        await _hiveService.addExpense(expense);
      }

      if (writesSubscription) {
        await _hiveService.saveSubscription(
          subscriptionKey,
          subscriptionData,
        );
      }
    } catch (_) {
      _hiveService.resetFailureInjection();
      for (final id in createdMainExpenseIds) {
        final previous = previousExpenses[id];
        if (previous != null) {
          await _hiveService.updateExpense(previous);
        } else {
          await _hiveService.deleteExpense(id);
        }
      }
      for (final id in createdWithdrawalIds) {
        await _hiveService.deleteExpense(id);
      }
      for (final plan in originalPlans.values) {
        await _hiveService.updatePlan(plan);
      }
      if (writesSubscription) {
        if (previousSubscription != null) {
          await _hiveService.saveSubscription(
            subscriptionKey,
            previousSubscription,
          );
        } else {
          await _hiveService.deleteSubscription(subscriptionKey);
        }
      }
      rethrow;
    }
  }

  /// Memperbarui transaksi utama dan seluruh alokasi tabungan secara atomik.
  Future<void> updateExpenseWithAllocations({
    required Expense originalExpense,
    required Expense updatedExpense,
    required Map<String, double> allocations,
    required DateTime timestamp,
  }) async {
    if (originalExpense.id != updatedExpense.id) {
      throw const InvalidAmountException('ID transaksi tidak boleh berubah');
    }
    _validateMainExpenses([updatedExpense]);

    final freshPlans = {
      for (final plan in _hiveService.getAllPlans()) plan.id: plan,
    };
    final validated = _validateAllocations(allocations, freshPlans);
    final previousExpense = _findExpense(originalExpense.id);
    final originalPlans = {
      for (final item in validated) item.plan.id: item.plan,
    };
    final createdWithdrawalIds = <String>[];

    try {
      for (final item in validated) {
        await _hiveService.updatePlan(
          item.plan.copyWith(
            currentAmount: item.plan.currentAmount - item.amount,
          ),
        );
      }

      for (final item in validated) {
        final withdrawal = Expense(
          id: const Uuid().v4(),
          title: 'Penarikan: ${item.plan.title}',
          amount: item.amount,
          date: timestamp,
          category: 'Tabungan',
          type: 'income',
          planId: item.plan.id,
        );
        createdWithdrawalIds.add(withdrawal.id);
        await _hiveService.addExpense(withdrawal);
      }

      await _hiveService.updateExpense(updatedExpense);
    } catch (_) {
      _hiveService.resetFailureInjection();
      for (final id in createdWithdrawalIds) {
        await _hiveService.deleteExpense(id);
      }
      for (final plan in originalPlans.values) {
        await _hiveService.updatePlan(plan);
      }
      if (previousExpense != null) {
        await _hiveService.updateExpense(previousExpense);
      } else {
        await _hiveService.deleteExpense(updatedExpense.id);
      }
      rethrow;
    }
  }

  /// Menghapus transaksi ledger tabungan sambil menjaga saldo plan tetap
  /// konsisten. Orphan lama tanpa plan dihapus tanpa menyentuh plan.
  Future<void> deleteSavingsTransaction(Expense tx) async {
    if (!tx.amount.isFinite || tx.amount <= 0) {
      throw const InvalidAmountException('Nominal transaksi tidak valid');
    }

    final plan = _findPlan(tx.planId);
    if (plan == null) {
      await _hiveService.deleteExpense(tx.id);
      return;
    }
    if (!plan.currentAmount.isFinite) {
      throw const InvalidAmountException('Saldo target tidak valid');
    }

    final isWithdrawal = tx.type == 'income';
    final newBalance =
        isWithdrawal
            ? plan.currentAmount + tx.amount
            : plan.currentAmount - tx.amount;
    if (newBalance < -0.000001) {
      throw InsufficientSavingsException(
        planTitle: plan.title,
        available: plan.currentAmount,
        requested: tx.amount,
      );
    }

    try {
      await _hiveService.updatePlan(
        plan.copyWith(currentAmount: newBalance.clamp(0.0, double.infinity)),
      );
      await _hiveService.deleteExpense(tx.id);
    } catch (_) {
      _hiveService.resetFailureInjection();
      await _hiveService.updatePlan(plan);
      await _hiveService.addExpense(tx);
      rethrow;
    }
  }

  /// Memperbarui nominal transaksi ledger tabungan dan plan secara atomik.
  ///
  /// [allowNegativeCash] hanya dipakai bila UI sudah meminta konfirmasi
  /// defisit eksplisit. Default menolak agar tidak ada bypass kas.
  Future<void> updateSavingsTransactionAmount({
    required Expense original,
    required double newAmount,
    String? newTitle,
    DateTime? newDate,
    bool allowNegativeCash = false,
  }) async {
    if (!newAmount.isFinite || newAmount <= 0) {
      throw const InvalidAmountException('Nominal transaksi tidak valid');
    }

    final updated = original.copyWith(
      amount: newAmount,
      title: newTitle,
      date: newDate,
    );
    final plan = _findPlan(original.planId);
    if (plan == null) {
      await _hiveService.updateExpense(updated);
      return;
    }
    if (!plan.currentAmount.isFinite) {
      throw const InvalidAmountException('Saldo target tidak valid');
    }

    final delta = newAmount - original.amount;
    final isWithdrawal = original.type == 'income';
    final newPlanBalance =
        isWithdrawal ? plan.currentAmount - delta : plan.currentAmount + delta;
    if (newPlanBalance < -0.000001) {
      throw InsufficientSavingsException(
        planTitle: plan.title,
        available: isWithdrawal ? plan.currentAmount : plan.currentAmount,
        requested: delta.abs(),
      );
    }

    if (!allowNegativeCash && delta > 0) {
      final evaluation = CashBalanceService.evaluateEditTransaction(
        allExpenses: _hiveService.getAllExpenses(),
        original: original,
        updated: updated,
        totalSavingsBalance: 0,
      );
      if (evaluation.shortfall > 0.01) {
        throw InsufficientCashException(shortfall: evaluation.shortfall);
      }
    }

    try {
      await _hiveService.updatePlan(
        plan.copyWith(
          currentAmount: newPlanBalance.clamp(0.0, double.infinity),
        ),
      );
      await _hiveService.updateExpense(updated);
    } catch (_) {
      _hiveService.resetFailureInjection();
      await _hiveService.updatePlan(plan);
      await _hiveService.updateExpense(original);
      rethrow;
    }
  }

  void _validateMainExpenses(List<Expense> expenses) {
    for (final expense in expenses) {
      if (expense.id.trim().isEmpty ||
          !expense.amount.isFinite ||
          expense.amount <= 0) {
        throw const InvalidAmountException('Transaksi utama tidak valid');
      }
    }
  }

  List<({PlanItem plan, double amount})> _validateAllocations(
    Map<String, double> allocations,
    Map<String, PlanItem> freshPlans,
  ) {
    final validated = <({PlanItem plan, double amount})>[];
    for (final entry in allocations.entries) {
      final amount = entry.value;
      if (!amount.isFinite) {
        throw const InvalidAmountException('Nominal alokasi tidak valid');
      }
      if (amount == 0) continue;
      if (amount < 0) {
        throw const InvalidAmountException(
          'Nominal alokasi tidak boleh negatif',
        );
      }
      final plan = freshPlans[entry.key];
      if (plan == null) {
        throw PlanNotFoundException(entry.key);
      }
      if (!plan.currentAmount.isFinite) {
        throw const InvalidAmountException('Saldo target tidak valid');
      }
      if (amount > plan.currentAmount + 0.000001) {
        throw InsufficientSavingsException(
          planTitle: plan.title,
          available: plan.currentAmount,
          requested: amount,
        );
      }
      validated.add((plan: plan, amount: amount));
    }
    return validated;
  }

  PlanItem? _findPlan(String? planId) {
    if (planId == null || planId.trim().isEmpty) return null;
    for (final plan in _hiveService.getAllPlans()) {
      if (plan.id == planId) return plan;
    }
    return null;
  }

  Expense? _findExpense(String id) {
    for (final expense in _hiveService.getAllExpenses()) {
      if (expense.id == id) return expense;
    }
    return null;
  }
}
