import '../models/budget_item.dart';
import '../models/expense.dart';
import '../models/plan_item.dart';
import '../utils/app_logger.dart';
import 'hive_service.dart';
import 'import_service.dart';

/// Layanan restore backup dan reset total data secara atomik.
///
/// Menjamin tidak ada kondisi setengah-impor atau setengah-terhapus jika
/// operasi penulisan/penghapusan ke-N di Hive gagal.
class BackupRestoreService {
  final HiveService _hiveService;

  BackupRestoreService({required HiveService hiveService})
    : _hiveService = hiveService;

  /// Mengimpor hasil [ImportResult] ke Hive secara atomik.
  ///
  /// Jika salah satu tahap (`plans` atau `budgets`) gagal, seluruh data
  /// yang sudah tertulis pada tahap sebelumnya di-rollback ke kondisi awal.
  Future<void> restoreBackup(ImportResult data) async {
    if (data.isEmpty) return;

    final prevExpensesById = {
      for (final e in _hiveService.getAllExpenses()) e.id: e,
    };
    final prevPlansById = {for (final p in _hiveService.getAllPlans()) p.id: p};
    final prevBudgetsById = {
      for (final b in _hiveService.getAllBudgets()) b.id: b,
    };

    try {
      if (data.expenses.isNotEmpty) {
        await _hiveService.addAllExpenses(data.expenses);
      }
      if (data.plans.isNotEmpty) {
        await _hiveService.addAllPlans(data.plans);
      }
      if (data.budgets.isNotEmpty) {
        await _hiveService.addAllBudgets(data.budgets);
      }
    } catch (error, stackTrace) {
      _hiveService.resetFailureInjection();
      AppLogger.warn('BACKUP', 'Restore gagal; rollback dijalankan', error);
      AppLogger.debug('BACKUP', stackTrace.toString());
      if (data.expenses.isNotEmpty) {
        await _rollbackExpenses(data.expenses, prevExpensesById);
      }
      if (data.plans.isNotEmpty) {
        await _rollbackPlans(data.plans, prevPlansById);
      }
      if (data.budgets.isNotEmpty) {
        await _rollbackBudgets(data.budgets, prevBudgetsById);
      }
      rethrow;
    }
  }

  Future<void> _rollbackExpenses(
    List<Expense> written,
    Map<String, Expense> prevById,
  ) async {
    final toRestore = <Expense>[];
    final toDelete = <String>[];
    for (final e in written) {
      final prev = prevById[e.id];
      if (prev != null) {
        toRestore.add(prev);
      } else {
        toDelete.add(e.id);
      }
    }
    if (toRestore.isNotEmpty) {
      await _hiveService.addAllExpenses(toRestore);
    }
    if (toDelete.isNotEmpty) {
      await _hiveService.deleteAllExpensesByIds(toDelete);
    }
  }

  Future<void> _rollbackPlans(
    List<PlanItem> written,
    Map<String, PlanItem> prevById,
  ) async {
    final toRestore = <PlanItem>[];
    final toDelete = <String>[];
    for (final p in written) {
      final prev = prevById[p.id];
      if (prev != null) {
        toRestore.add(prev);
      } else {
        toDelete.add(p.id);
      }
    }
    if (toRestore.isNotEmpty) {
      await _hiveService.addAllPlans(toRestore);
    }
    if (toDelete.isNotEmpty) {
      await _hiveService.deleteAllPlansByIds(toDelete);
    }
  }

  Future<void> _rollbackBudgets(
    List<BudgetItem> written,
    Map<String, BudgetItem> prevById,
  ) async {
    final toRestore = <BudgetItem>[];
    final toDelete = <String>[];
    for (final b in written) {
      final prev = prevById[b.id];
      if (prev != null) {
        toRestore.add(prev);
      } else {
        toDelete.add(b.id);
      }
    }
    if (toRestore.isNotEmpty) {
      await _hiveService.addAllBudgets(toRestore);
    }
    if (toDelete.isNotEmpty) {
      await _hiveService.deleteAllBudgetsByIds(toDelete);
    }
  }

  /// Menghapus seluruh data aplikasi (transaksi, target tabungan, anggaran,
  /// langganan, dan koreksi kata) secara atomik.
  ///
  /// Jika salah satu box gagal dibersihkan, seluruh box yang sudah sempat
  /// dibersihkan dipulihkan kembali dari snapshot.
  Future<void> clearAllData() async {
    final List<Expense> oldExpenses = _hiveService.getAllExpenses();
    final List<PlanItem> oldPlans = _hiveService.getAllPlans();
    final List<BudgetItem> oldBudgets = _hiveService.getAllBudgets();
    final Map<String, Map<String, dynamic>> oldSubscriptions =
        _hiveService.getAllSubscriptions();

    bool clearedExpenses = false;
    bool clearedPlans = false;
    bool clearedBudgets = false;
    bool clearedSubs = false;

    try {
      await _hiveService.clearAllExpenses();
      clearedExpenses = true;
      await _hiveService.clearAllPlans();
      clearedPlans = true;
      await _hiveService.clearAllBudgets();
      clearedBudgets = true;
      await _hiveService.clearAllSubscriptions();
      clearedSubs = true;
      await _hiveService.clearAllWordCorrections();
    } catch (error, stackTrace) {
      _hiveService.resetFailureInjection();
      AppLogger.warn(
        'BACKUP',
        'Clear all data gagal; rollback dijalankan',
        error,
      );
      AppLogger.debug('BACKUP', stackTrace.toString());
      if (clearedSubs && oldSubscriptions.isNotEmpty) {
        for (final entry in oldSubscriptions.entries) {
          await _hiveService.saveSubscription(entry.key, entry.value);
        }
      }
      if (clearedBudgets && oldBudgets.isNotEmpty) {
        await _hiveService.addAllBudgets(oldBudgets);
      }
      if (clearedPlans && oldPlans.isNotEmpty) {
        await _hiveService.addAllPlans(oldPlans);
      }
      if (clearedExpenses && oldExpenses.isNotEmpty) {
        await _hiveService.addAllExpenses(oldExpenses);
      }
      rethrow;
    }
  }
}
