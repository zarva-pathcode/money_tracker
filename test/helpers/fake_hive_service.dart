import 'package:hive/hive.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/services/hive_service.dart';

/// Pengganti [HiveService] berbasis memori untuk pengujian.
///
/// Selain menghindari I/O Hive asli, kelas ini bisa dipaksa gagal pada
/// penulisan ke-N sehingga rollback bisa dibuktikan, bukan diasumsikan.
class FakeHiveService extends HiveService {
  final Map<String, Expense> _expenses = <String, Expense>{};
  final Map<String, PlanItem> _plans = <String, PlanItem>{};
  final Map<String, BudgetItem> _budgets = <String, BudgetItem>{};
  final Map<String, dynamic> _settings = <String, dynamic>{};
  final Map<String, String> _wordCorrections = <String, String>{};
  final Map<String, Map<String, dynamic>> _subscriptions =
      <String, Map<String, dynamic>>{};

  /// -1 berarti tidak pernah gagal. Nilai N berarti penulisan ke-(N+1)
  /// melempar [HiveError].
  int failAfterWrites = -1;
  int _writeCount = 0;

  /// Menunda penulisan setting agar race anti-spam bisa diuji.
  Duration setSettingDelay = Duration.zero;

  /// Jumlah percobaan penulisan yang sudah dihitung, termasuk yang gagal.
  int get writeAttempts => _writeCount;

  @override
  void resetFailureInjection() {
    failAfterWrites = -1;
    _writeCount = 0;
  }

  void _guardWrite() {
    if (failAfterWrites < 0) return;
    _writeCount++;
    if (_writeCount > failAfterWrites) {
      throw HiveError('Simulasi kegagalan penulisan ke-$_writeCount');
    }
  }

  // --- SETTINGS ---

  @override
  T getSetting<T>(String key, T defaultValue) {
    final value = _settings[key];
    return value is T ? value : defaultValue;
  }

  @override
  Future<void> setSetting<T>(String key, T value) async {
    if (setSettingDelay > Duration.zero) {
      await Future<void>.delayed(setSettingDelay);
    }
    _guardWrite();
    _settings[key] = value;
  }

  @override
  Future<void> deleteSetting(String key) async {
    _guardWrite();
    _settings.remove(key);
  }

  @override
  Future<void> clearAllSettings() async {
    _guardWrite();
    _settings.clear();
  }

  // --- EXPENSE ---

  @override
  Future<void> addExpense(Expense expense) async {
    _guardWrite();
    _expenses[expense.id] = expense;
  }

  @override
  Future<void> addAllExpenses(List<Expense> expenses) async {
    if (expenses.isEmpty) return;
    _guardWrite();
    for (final e in expenses) {
      _expenses[e.id] = e;
    }
  }

  @override
  Future<void> updateExpense(Expense expense) async {
    _guardWrite();
    _expenses[expense.id] = expense;
  }

  @override
  List<Expense> getAllExpenses() => _expenses.values.toList();

  @override
  Future<void> deleteExpense(String id) async {
    _guardWrite();
    _expenses.remove(id);
  }

  @override
  Future<void> clearAllExpenses() async {
    _guardWrite();
    _expenses.clear();
  }

  @override
  Future<void> deleteAllExpensesByIds(Iterable<String> ids) async {
    if (ids.isEmpty) return;
    _guardWrite();
    for (final id in ids) {
      _expenses.remove(id);
    }
  }

  // --- PLAN ---

  @override
  Future<void> addPlan(PlanItem plan) async {
    _guardWrite();
    _plans[plan.id] = plan;
  }

  @override
  Future<void> addAllPlans(List<PlanItem> plans) async {
    if (plans.isEmpty) return;
    _guardWrite();
    for (final p in plans) {
      _plans[p.id] = p;
    }
  }

  @override
  Future<void> updatePlan(PlanItem plan) async {
    _guardWrite();
    _plans[plan.id] = plan;
  }

  @override
  List<PlanItem> getAllPlans() => _plans.values.toList();

  @override
  Future<void> deletePlan(String id) async {
    _guardWrite();
    _plans.remove(id);
  }

  @override
  Future<void> clearAllPlans() async {
    _guardWrite();
    _plans.clear();
  }

  @override
  Future<void> deleteAllPlansByIds(Iterable<String> ids) async {
    if (ids.isEmpty) return;
    _guardWrite();
    for (final id in ids) {
      _plans.remove(id);
    }
  }

  // --- BUDGET ---

  @override
  Future<void> addBudget(BudgetItem item) async {
    _guardWrite();
    _budgets[item.id] = item;
  }

  @override
  Future<void> addAllBudgets(List<BudgetItem> budgets) async {
    if (budgets.isEmpty) return;
    _guardWrite();
    for (final b in budgets) {
      _budgets[b.id] = b;
    }
  }

  @override
  Future<void> updateBudget(BudgetItem item) async {
    _guardWrite();
    _budgets[item.id] = item;
  }

  @override
  List<BudgetItem> getAllBudgets() => _budgets.values.toList();

  @override
  Future<void> deleteBudget(String id) async {
    _guardWrite();
    _budgets.remove(id);
  }

  @override
  Future<void> clearAllBudgets() async {
    _guardWrite();
    _budgets.clear();
  }

  @override
  Future<void> deleteAllBudgetsByIds(Iterable<String> ids) async {
    if (ids.isEmpty) return;
    _guardWrite();
    for (final id in ids) {
      _budgets.remove(id);
    }
  }

  // --- WORD CORRECTIONS ---

  @override
  Map<String, String> getAllWordCorrections() =>
      Map<String, String>.from(_wordCorrections);

  @override
  Future<void> saveWordCorrection(String word, String category) async {
    _guardWrite();
    _wordCorrections[word.toLowerCase().trim()] = category;
  }

  @override
  Future<void> clearAllWordCorrections() async {
    _guardWrite();
    _wordCorrections.clear();
  }

  // --- SUBSCRIPTION ---

  @override
  Future<void> saveSubscription(String id, Map<String, dynamic> data) async {
    _guardWrite();
    _subscriptions[id] = data;
  }

  @override
  Map<String, Map<String, dynamic>> getAllSubscriptions() =>
      Map<String, Map<String, dynamic>>.from(_subscriptions);

  @override
  Future<void> deleteSubscription(String id) async {
    _guardWrite();
    _subscriptions.remove(id);
  }

  @override
  Future<void> clearAllSubscriptions() async {
    _guardWrite();
    _subscriptions.clear();
  }
}
