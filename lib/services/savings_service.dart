import 'dart:async';

import 'package:uuid/uuid.dart';

import '../models/expense.dart';
import '../models/plan_item.dart';
import '../utils/app_logger.dart';
import '../utils/single_flight_guard.dart';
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
  final IdempotencyGuard _idempotency = IdempotencyGuard();
  Future<void> _mutationTail = Future<void>.value();

  SavingsService({required HiveService hiveService, DateTime Function()? now})
    : _hiveService = hiveService,
      _now = now ?? DateTime.now;

  Future<void> _runMutation(
    String? idempotencyKey,
    Future<void> Function() action,
  ) async {
    final key = idempotencyKey?.trim();
    if (key == null || key.isEmpty) {
      await _serialize(action);
      return;
    }
    await _idempotency.run<void>(
      idempotencyKey: key,
      action: () => _serialize(action),
    );
  }

  Future<T> _serialize<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _mutationTail = _mutationTail.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        AppLogger.error('SAVINGS', 'Mutasi tabungan gagal', error, stackTrace);
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  /// Menyetor [amount] ke [plan]: buat Expense 'Tabungan' (expense) dan
  /// naikkan currentAmount plan. Rollback expense jika update plan gagal.
  ///
  /// Plan dibaca ulang dari Hive di dalam antrean agar snapshot pemanggil yang
  /// basi tidak menimpa saldo terbaru.
  Future<void> deposit({
    required PlanItem plan,
    required double amount,
    String? idempotencyKey,
  }) {
    return _runMutation(
      idempotencyKey,
      () => _depositLocked(planId: plan.id, amount: amount),
    );
  }

  Future<void> _depositLocked({
    required String planId,
    required double amount,
  }) async {
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('Nominal deposit harus lebih dari 0');
    }
    final freshPlan = _findPlan(planId);
    if (freshPlan == null) {
      throw PlanNotFoundException(planId);
    }

    final expense = Expense(
      id: const Uuid().v4(),
      title: 'Tabungan: ${freshPlan.title}',
      amount: amount,
      date: _now(),
      category: 'Tabungan',
      type: 'expense',
      planId: freshPlan.id,
    );

    await _hiveService.addExpense(expense);
    try {
      final updated = freshPlan.copyWith(
        currentAmount: freshPlan.currentAmount + amount,
      );
      await _hiveService.updatePlan(updated);
    } catch (e) {
      _hiveService.resetFailureInjection();
      await _hiveService.deleteExpense(expense.id);
      rethrow;
    }
  }

  /// Mengubah saldo plan tanpa membuat ledger transaksi.
  ///
  /// Dipakai jalur lama yang hanya memindahkan saldo plan. Tetap masuk antrean
  /// yang sama agar tidak menimpa saldo dari deposit/withdraw paralel.
  Future<void> adjustPlanBalance({
    required String planId,
    required double delta,
    String? idempotencyKey,
  }) {
    return _runMutation(
      idempotencyKey,
      () => _adjustPlanBalanceLocked(planId: planId, delta: delta),
    );
  }

  Future<void> _adjustPlanBalanceLocked({
    required String planId,
    required double delta,
  }) async {
    if (!delta.isFinite) {
      throw const InvalidAmountException('Perubahan saldo tidak valid');
    }
    final freshPlan = _findPlan(planId);
    if (freshPlan == null) {
      throw PlanNotFoundException(planId);
    }
    final newBalance = freshPlan.currentAmount + delta;
    if (newBalance < -0.000001) {
      throw InsufficientSavingsException(
        planTitle: freshPlan.title,
        available: freshPlan.currentAmount,
        requested: delta.abs(),
      );
    }
    await _hiveService.updatePlan(
      freshPlan.copyWith(currentAmount: newBalance.clamp(0.0, double.infinity)),
    );
  }

  /// Menarik [amount] dari [plan]: buat Expense 'Tabungan' (income) dan
  /// turunkan currentAmount plan. Validasi saldo sebelum penulisan.
  Future<void> withdraw({
    required PlanItem plan,
    required double amount,
    String? idempotencyKey,
  }) {
    return _runMutation(
      idempotencyKey,
      () => _withdrawLocked(planId: plan.id, amount: amount),
    );
  }

  Future<void> _withdrawLocked({
    required String planId,
    required double amount,
  }) async {
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('Nominal withdraw harus lebih dari 0');
    }
    final freshPlan = _findPlan(planId);
    if (freshPlan == null) {
      throw PlanNotFoundException(planId);
    }
    if (amount > freshPlan.currentAmount) {
      throw ArgumentError('Nominal melebihi saldo plan');
    }

    final expense = Expense(
      id: const Uuid().v4(),
      title: 'Penarikan: ${freshPlan.title}',
      amount: amount,
      date: _now(),
      category: 'Tabungan',
      type: 'income',
      planId: freshPlan.id,
    );

    await _hiveService.addExpense(expense);
    try {
      final updated = freshPlan.copyWith(
        currentAmount: (freshPlan.currentAmount - amount).clamp(
          0.0,
          freshPlan.currentAmount,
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
    String? idempotencyKey,
  }) {
    return _runMutation(
      idempotencyKey,
      () => _createPlanWithInitialLocked(
        plan: plan,
        initialAmount: initialAmount,
      ),
    );
  }

  Future<void> _createPlanWithInitialLocked({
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
  Future<void> deleteWithRefund({
    required PlanItem plan,
    String? idempotencyKey,
  }) {
    return _runMutation(
      idempotencyKey,
      () => _deleteWithRefundLocked(planId: plan.id),
    );
  }

  Future<void> _deleteWithRefundLocked({required String planId}) async {
    final freshPlan = _findPlan(planId);
    if (freshPlan == null) return;

    Expense? refund;
    if (freshPlan.currentAmount > 0) {
      refund = Expense(
        id: const Uuid().v4(),
        title: 'Penarikan: ${freshPlan.title}',
        amount: freshPlan.currentAmount,
        date: _now(),
        category: 'Tabungan',
        type: 'income',
        planId: freshPlan.id,
      );
      await _hiveService.addExpense(refund);
    }

    try {
      await _hiveService.deletePlan(freshPlan.id);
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
    String? idempotencyKey,
  }) {
    return _runMutation(
      idempotencyKey,
      () => _payExpenseFromSavingsLocked(planId: plan.id, expense: expense),
    );
  }

  Future<void> _payExpenseFromSavingsLocked({
    required String planId,
    required Expense expense,
  }) async {
    if (!expense.amount.isFinite || expense.amount <= 0) {
      throw ArgumentError('Nominal transaksi harus lebih dari 0');
    }
    final freshPlan = _findPlan(planId);
    if (freshPlan == null) {
      throw PlanNotFoundException(planId);
    }
    if (expense.amount > freshPlan.currentAmount) {
      throw ArgumentError('Nominal melebihi saldo tabungan');
    }

    final withdrawal = Expense(
      id: const Uuid().v4(),
      title: 'Penarikan: ${freshPlan.title}',
      amount: expense.amount,
      date: _now(),
      category: 'Tabungan',
      type: 'income',
      planId: freshPlan.id,
    );

    await _hiveService.addExpense(withdrawal);
    try {
      final updated = freshPlan.copyWith(
        currentAmount: (freshPlan.currentAmount - expense.amount).clamp(
          0.0,
          freshPlan.currentAmount,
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
      await _hiveService.updatePlan(freshPlan);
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
    String? idempotencyKey,
  }) {
    return _runMutation(
      idempotencyKey,
      () => _withdrawMultipleLocked(allocations: allocations),
    );
  }

  Future<void> _withdrawMultipleLocked({
    required Map<String, double> allocations,
  }) async {
    final validated = <({PlanItem plan, double amount})>[];
    for (final entry in allocations.entries) {
      if (entry.value == 0) continue;
      if (!entry.value.isFinite || entry.value < 0) {
        throw ArgumentError('Nominal alokasi tidak boleh negatif');
      }
      final plan = _findPlan(entry.key);
      if (plan == null) {
        throw ArgumentError('Target tabungan tidak ditemukan: ${entry.key}');
      }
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
    String? idempotencyKey,
  }) {
    return _runMutation(
      idempotencyKey,
      () => _saveExpensesWithAllocationsLocked(
        mainExpenses: mainExpenses,
        allocations: allocations,
        timestamp: timestamp,
        subscriptionKey: subscriptionKey,
        subscriptionData: subscriptionData,
      ),
    );
  }

  Future<void> _saveExpensesWithAllocationsLocked({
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
        await _hiveService.saveSubscription(subscriptionKey, subscriptionData);
      }
    } catch (error, stackTrace) {
      _hiveService.resetFailureInjection();
      AppLogger.warn(
        'SAVINGS',
        'Rollback saveExpensesWithAllocations dijalankan',
        error,
      );
      AppLogger.debug('SAVINGS', stackTrace.toString());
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
    String? idempotencyKey,
  }) {
    return _runMutation(
      idempotencyKey,
      () => _updateExpenseWithAllocationsLocked(
        originalExpense: originalExpense,
        updatedExpense: updatedExpense,
        allocations: allocations,
        timestamp: timestamp,
      ),
    );
  }

  Future<void> _updateExpenseWithAllocationsLocked({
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
    } catch (error, stackTrace) {
      _hiveService.resetFailureInjection();
      AppLogger.warn(
        'SAVINGS',
        'Rollback updateExpenseWithAllocations dijalankan',
        error,
      );
      AppLogger.debug('SAVINGS', stackTrace.toString());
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
  Future<void> deleteSavingsTransaction(Expense tx, {String? idempotencyKey}) {
    return _runMutation(
      idempotencyKey,
      () => _deleteSavingsTransactionLocked(tx),
    );
  }

  Future<void> _deleteSavingsTransactionLocked(Expense tx) async {
    final current = _findExpense(tx.id);
    if (current == null) return;
    if (!current.amount.isFinite || current.amount <= 0) {
      throw const InvalidAmountException('Nominal transaksi tidak valid');
    }

    final plan = _findPlan(current.planId);
    if (plan == null) {
      await _hiveService.deleteExpense(current.id);
      return;
    }
    if (!plan.currentAmount.isFinite) {
      throw const InvalidAmountException('Saldo target tidak valid');
    }

    final isWithdrawal = current.type == 'income';
    final newBalance =
        isWithdrawal
            ? plan.currentAmount + current.amount
            : plan.currentAmount - current.amount;
    if (newBalance < -0.000001) {
      throw InsufficientSavingsException(
        planTitle: plan.title,
        available: plan.currentAmount,
        requested: current.amount,
      );
    }

    try {
      await _hiveService.updatePlan(
        plan.copyWith(currentAmount: newBalance.clamp(0.0, double.infinity)),
      );
      await _hiveService.deleteExpense(current.id);
    } catch (_) {
      _hiveService.resetFailureInjection();
      await _hiveService.updatePlan(plan);
      await _hiveService.addExpense(current);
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
    String? idempotencyKey,
  }) {
    return _runMutation(
      idempotencyKey,
      () => _updateSavingsTransactionAmountLocked(
        original: original,
        newAmount: newAmount,
        newTitle: newTitle,
        newDate: newDate,
        allowNegativeCash: allowNegativeCash,
      ),
    );
  }

  Future<void> _updateSavingsTransactionAmountLocked({
    required Expense original,
    required double newAmount,
    String? newTitle,
    DateTime? newDate,
    bool allowNegativeCash = false,
  }) async {
    if (!newAmount.isFinite || newAmount <= 0) {
      throw const InvalidAmountException('Nominal transaksi tidak valid');
    }

    final freshOriginal = _findExpense(original.id) ?? original;
    final updated = freshOriginal.copyWith(
      amount: newAmount,
      title: newTitle,
      date: newDate,
    );
    final plan = _findPlan(freshOriginal.planId);
    if (plan == null) {
      await _hiveService.updateExpense(updated);
      return;
    }
    if (!plan.currentAmount.isFinite) {
      throw const InvalidAmountException('Saldo target tidak valid');
    }

    final delta = newAmount - freshOriginal.amount;
    final isWithdrawal = freshOriginal.type == 'income';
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
        original: freshOriginal,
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
      await _hiveService.updateExpense(freshOriginal);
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
