import 'dart:math' as math;

import '../models/financial_plan.dart';
import '../utils/constants.dart';
import 'plan_rebalancer.dart';

/// Perubahan nominal satu pos kategori pada perbandingan Sebelum vs Sesudah.
class PlannerCategoryRevisionDelta {
  const PlannerCategoryRevisionDelta({
    required this.category,
    required this.beforeAmount,
    required this.afterAmount,
    required this.deltaAmount,
    required this.isLocked,
  });

  final String category;
  final int beforeAmount;
  final int afterAmount;
  final int deltaAmount;
  final bool isLocked;

  bool get hasChanged => deltaAmount != 0;
}

/// Hasil perbandingan deterministik dua opsi rencana.
class PlannerRevisionDiff {
  const PlannerRevisionDiff({
    required this.allocatableIncome,
    required this.categories,
    required this.beforeDailyAllowance,
    required this.afterDailyAllowance,
    required this.deltaDailyAllowance,
    required this.beforeSavingAmount,
    required this.afterSavingAmount,
    required this.deltaSavingAmount,
    this.beforeTargetMonths,
    this.afterTargetMonths,
    this.deltaTargetMonths,
    required this.beforeTotal,
    required this.afterTotal,
  });

  final int allocatableIncome;
  final List<PlannerCategoryRevisionDelta> categories;
  final int beforeDailyAllowance;
  final int afterDailyAllowance;
  final int deltaDailyAllowance;
  final int beforeSavingAmount;
  final int afterSavingAmount;
  final int deltaSavingAmount;
  final int? beforeTargetMonths;
  final int? afterTargetMonths;
  final int? deltaTargetMonths;
  final int beforeTotal;
  final int afterTotal;

  PlannerCategoryRevisionDelta? categoryFor(String category) {
    final target = normalizePlannerCategoryKey(category);
    for (final entry in categories) {
      if (normalizePlannerCategoryKey(entry.category) == target) {
        return entry;
      }
    }
    return null;
  }
}

/// Mesin murni normalisasi bobot & perbandingan Sebelum vs Sesudah revisi AI.
///
/// Seluruh nominal Rupiah, Jatah Hari Ini, tabungan, dan estimasi bulan target
/// dihitung deterministik di Dart tanpa menebak teks dari AI.
class PlannerRevisionDiffEngine {
  const PlannerRevisionDiffEngine._();

  static const String savingCategory = PlanRebalancer.savingCategory;

  /// Menormalkan bobot float dari server (mis. 0.09999999999999998).
  static double cleanWeight(double raw) {
    if (!raw.isFinite) return 0;
    final clamped = raw < 0 ? 0.0 : (raw > 1 ? 1.0 : raw);
    return double.parse(clamped.toStringAsFixed(12));
  }

  /// Mengubah draf opsi hasil revisi menjadi opsi Rupiah presisi 100%.
  ///
  /// Pos terkunci dipertahankan persis, bobot dinormalisasi, total selalu sama
  /// dengan alokasi yang dapat dipakai, dan pembulatan masuk ke pos yang tepat.
  static FinancialPlanOption hydrateRevision({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
    required FinancialPlanOption current,
    required AiPlannerOptionDraft draft,
    Set<String>? lockedCategories,
  }) {
    final locked = _sanitizeLocked(
      lockedCategories ?? current.lockedCategories,
    );
    final allocatable = _resolveAllocatable(input, diagnosis, current);
    final fallbackWeights = _mainWeightsFromCurrent(current);
    final mainWeights = _normalizeMainWeights(draft, fallbackWeights);
    final categoryKeys = _categoryKeys(current, draft);

    final currentAmounts = <String, int>{
      for (final key in categoryKeys)
        key: _nonNegative(current.categoryBudgets[key] ?? 0),
    };
    final lockedExpenseKeys = categoryKeys
        .where((key) => _isLockedInSet(key, locked))
        .toList(growable: false);
    var lockedExpenseSum = lockedExpenseKeys.fold<int>(
      0,
      (sum, key) => sum + (currentAmounts[key] ?? 0),
    );
    if (lockedExpenseSum > allocatable) {
      lockedExpenseSum = allocatable;
    }

    final savingLocked = _isLockedInSet(savingCategory, locked);
    var savingAmount =
        savingLocked
            ? _nonNegative(current.savingAmount).clamp(0, allocatable).toInt()
            : (allocatable * mainWeights.$3).round();
    final maxSaving = math.max(0, allocatable - lockedExpenseSum);
    if (savingAmount > maxSaving) savingAmount = maxSaving;
    if (savingAmount < 0) savingAmount = 0;

    final unlockedKeys =
        categoryKeys
            .where((key) => !_isLockedInSet(key, locked))
            .toList(growable: false);
    if (unlockedKeys.isEmpty && !savingLocked) {
      savingAmount = math.max(0, allocatable - lockedExpenseSum);
      if (savingAmount > allocatable) savingAmount = allocatable;
    }

    final spendingBudget = math.max(0, allocatable - savingAmount);
    final remainingSpending = math.max(0, spendingBudget - lockedExpenseSum);
    final rawWeights = <String, double>{
      for (final key in categoryKeys)
        key: _weightForCategory(draft.categoryWeights, key),
    };
    var unlockedWeights = <String, double>{
      for (final key in unlockedKeys) key: rawWeights[key] ?? 0,
    };
    final unlockedWeightSum = unlockedWeights.values.fold<double>(
      0,
      (sum, weight) => sum + weight,
    );
    if (unlockedKeys.isNotEmpty && unlockedWeightSum <= 0) {
      final currentUnlockedSum = unlockedKeys.fold<int>(
        0,
        (sum, key) => sum + (currentAmounts[key] ?? 0),
      );
      unlockedWeights = <String, double>{
        for (final key in unlockedKeys)
          key:
              currentUnlockedSum > 0
                  ? (currentAmounts[key] ?? 0) / currentUnlockedSum
                  : 1 / unlockedKeys.length,
      };
    }
    final distributed = _distributeByWeights(
      keys: unlockedKeys,
      weights: unlockedWeights,
      total: remainingSpending,
    );

    final categoryBudgets = <String, int>{
      for (final key in categoryKeys)
        key:
            _isLockedInSet(key, locked)
                ? math.min(currentAmounts[key] ?? 0, allocatable)
                : (distributed[key] ?? 0),
    };

    var actualSpending = categoryBudgets.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );
    var totalNow = actualSpending + savingAmount;
    if (totalNow != allocatable) {
      final delta = allocatable - totalNow;
      if (!savingLocked) {
        savingAmount = (savingAmount + delta).clamp(0, allocatable).toInt();
        totalNow = actualSpending + savingAmount;
      }
      final leftover = allocatable - totalNow;
      if (leftover != 0) {
        final targetKey =
            unlockedKeys.isNotEmpty
                ? unlockedKeys.last
                : (categoryKeys.isNotEmpty ? categoryKeys.last : null);
        if (targetKey != null) {
          final next = math.max(
            0,
            (categoryBudgets[targetKey] ?? 0) + leftover,
          );
          categoryBudgets[targetKey] = next;
          actualSpending = categoryBudgets.values.fold<int>(
            0,
            (sum, value) => sum + value,
          );
        } else {
          savingAmount = math.max(0, savingAmount + leftover);
        }
      }
    }

    final spendingAmount = actualSpending;
    final dailyAllowance = (spendingAmount / 30).round();
    final spendingWeights = mainWeights.$1 + mainWeights.$2;
    var variableAmount = 0;
    if (spendingAmount > 0) {
      variableAmount =
          spendingWeights > 0
              ? (spendingAmount * (mainWeights.$1 / spendingWeights))
                  .round()
                  .clamp(0, spendingAmount)
                  .toInt()
              : spendingAmount;
    }
    final lifestyleAmount = spendingAmount - variableAmount;
    final savingsRate =
        diagnosis.effectiveBaseIncome > 0
            ? savingAmount / diagnosis.effectiveBaseIncome
            : 0.0;
    final emergencyEta =
        diagnosis.emergencyFundGap <= 0
            ? 0
            : (savingAmount > 0
                ? (diagnosis.emergencyFundGap / savingAmount).ceil()
                : null);
    final customTarget =
        input.primaryGoal == PrimaryFinancialGoal.specificTarget &&
                input.customGoalAmount > 0
            ? input.customGoalAmount
            : null;
    final customGoalEta = _etaMonths(customTarget, savingAmount);

    return FinancialPlanOption(
      id: draft.id.trim().isEmpty ? current.id : draft.id.trim(),
      name: draft.name.trim().isEmpty ? current.name : draft.name.trim(),
      tagline: draft.tagline.trim(),
      isRecommended: draft.isRecommended,
      fixedAmount: diagnosis.totalFixedObligations,
      variableAmount: variableAmount,
      lifestyleAmount: lifestyleAmount,
      savingAmount: savingAmount,
      dailyAllowance: dailyAllowance,
      savingsRate: savingsRate,
      emergencyFundEtaMonths: emergencyEta,
      customGoalEtaMonths: customGoalEta,
      categoryBudgets: Map<String, int>.unmodifiable(categoryBudgets),
      rationale: draft.rationale,
      actionSteps: draft.actionSteps,
      framework: draft.framework,
      tradeOff: draft.tradeOff,
      categoryRationales: draft.categoryRationales,
      lockedCategories: Set<String>.unmodifiable(locked),
    );
  }

  /// Membandingkan [before] dan [after] dengan total alokasi yang sama.
  static PlannerRevisionDiff compare({
    required FinancialPlanCoreInput input,
    required FinancialPlanOption before,
    required FinancialPlanOption after,
    FinancialDiagnosis? diagnosis,
    Set<String>? respectedLockedCategories,
    int? allocatableIncome,
  }) {
    final total =
        allocatableIncome ?? _resolveAllocatable(input, diagnosis, before);
    final beforeAmounts = _normalizedAmounts(before, total);
    final afterAmounts = _normalizedAmounts(after, total);
    final categoryKeys = _comparisonCategoryKeys(beforeAmounts, afterAmounts);
    final lockedLookup = <String>{
      for (final entry in <String>{
        ...before.lockedCategories,
        ...after.lockedCategories,
        ...?respectedLockedCategories,
      })
        normalizePlannerCategoryKey(entry),
    };

    final categories = <PlannerCategoryRevisionDelta>[
      for (final category in categoryKeys)
        PlannerCategoryRevisionDelta(
          category: category,
          beforeAmount: beforeAmounts[category] ?? 0,
          afterAmount: afterAmounts[category] ?? 0,
          deltaAmount:
              (afterAmounts[category] ?? 0) - (beforeAmounts[category] ?? 0),
          isLocked: lockedLookup.contains(
            normalizePlannerCategoryKey(category),
          ),
        ),
    ];

    final beforeSpending = beforeAmounts.entries
        .where((entry) => entry.key != savingCategory)
        .fold<int>(0, (sum, entry) => sum + entry.value);
    final afterSpending = afterAmounts.entries
        .where((entry) => entry.key != savingCategory)
        .fold<int>(0, (sum, entry) => sum + entry.value);
    final beforeSaving = beforeAmounts[savingCategory] ?? 0;
    final afterSaving = afterAmounts[savingCategory] ?? 0;
    final beforeDaily = (beforeSpending / 30).round();
    final afterDaily = (afterSpending / 30).round();
    final targetAmount =
        input.primaryGoal == PrimaryFinancialGoal.specificTarget &&
                input.customGoalAmount > 0
            ? input.customGoalAmount
            : null;
    final beforeTargetMonths = _etaMonths(targetAmount, beforeSaving);
    final afterTargetMonths = _etaMonths(targetAmount, afterSaving);
    final deltaTargetMonths =
        beforeTargetMonths != null && afterTargetMonths != null
            ? afterTargetMonths - beforeTargetMonths
            : null;

    return PlannerRevisionDiff(
      allocatableIncome: total,
      categories: List<PlannerCategoryRevisionDelta>.unmodifiable(categories),
      beforeDailyAllowance: beforeDaily,
      afterDailyAllowance: afterDaily,
      deltaDailyAllowance: afterDaily - beforeDaily,
      beforeSavingAmount: beforeSaving,
      afterSavingAmount: afterSaving,
      deltaSavingAmount: afterSaving - beforeSaving,
      beforeTargetMonths: beforeTargetMonths,
      afterTargetMonths: afterTargetMonths,
      deltaTargetMonths: deltaTargetMonths,
      beforeTotal: beforeAmounts.values.fold<int>(0, (a, b) => a + b),
      afterTotal: afterAmounts.values.fold<int>(0, (a, b) => a + b),
    );
  }

  static int _resolveAllocatable(
    FinancialPlanCoreInput input,
    FinancialDiagnosis? diagnosis,
    FinancialPlanOption option,
  ) {
    if (diagnosis != null) {
      if (diagnosis.disposableIncome > 0) return diagnosis.disposableIncome;
      if (diagnosis.isDeficit) return 0;
    }
    return PlanRebalancer.allocatableIncomeFor(option);
  }

  static (double, double, double) _normalizeMainWeights(
    AiPlannerOptionDraft draft,
    (double, double, double) fallback,
  ) {
    final a = _cleanNonNegative(draft.variableWeight);
    final b = _cleanNonNegative(draft.lifestyleWeight);
    final c = _cleanNonNegative(draft.savingWeight);
    final sum = a + b + c;
    if (sum <= 0) return fallback;
    return (
      cleanWeight(a / sum),
      cleanWeight(b / sum),
      cleanWeight(c / sum),
    );
  }

  static (double, double, double) _mainWeightsFromCurrent(
    FinancialPlanOption option,
  ) {
    final v = _nonNegative(option.variableAmount);
    final l = _nonNegative(option.lifestyleAmount);
    final s = _nonNegative(option.savingAmount);
    final total = v + l + s;
    if (total <= 0) return (0.45, 0.25, 0.30);
    return (
      cleanWeight(v / total),
      cleanWeight(l / total),
      cleanWeight(s / total),
    );
  }

  static List<String> _categoryKeys(
    FinancialPlanOption current,
    AiPlannerOptionDraft draft,
  ) {
    final keys = <String>[];
    void add(String raw) {
      final key = raw.trim();
      if (key.isEmpty || key == savingCategory) return;
      if (keys.any(
        (existing) =>
            normalizePlannerCategoryKey(existing) ==
            normalizePlannerCategoryKey(key),
      )) {
        return;
      }
      keys.add(key);
    }

    for (final key in current.categoryBudgets.keys) {
      add(key);
    }
    for (final key in draft.categoryWeights.keys) {
      add(key);
    }
    if (keys.isEmpty) {
      for (final key in Constants.manualExpenseCategories) {
        add(key);
      }
    }
    return keys;
  }

  static double _weightForCategory(
    Map<String, double> weights,
    String category,
  ) {
    if (weights.containsKey(category)) {
      return cleanWeight(weights[category] ?? 0);
    }
    final target = normalizePlannerCategoryKey(category);
    for (final entry in weights.entries) {
      if (normalizePlannerCategoryKey(entry.key) == target) {
        return cleanWeight(entry.value);
      }
    }
    return 0;
  }

  static Map<String, int> _rawAmounts(FinancialPlanOption option) {
    final result = <String, int>{};
    for (final entry in option.categoryBudgets.entries) {
      final key = entry.key.trim();
      if (key.isEmpty || key == savingCategory) continue;
      result[key] = _nonNegative(entry.value);
    }
    result[savingCategory] = _nonNegative(option.savingAmount);
    if (result.length == 1) {
      final spending =
          _nonNegative(option.variableAmount) +
          _nonNegative(option.lifestyleAmount);
      if (spending > 0) result['Lainnya'] = spending;
    }
    return result;
  }

  static Map<String, int> _normalizedAmounts(
    FinancialPlanOption option,
    int total,
  ) {
    final raw = _rawAmounts(option);
    if (raw.isEmpty) {
      return <String, int>{savingCategory: math.max(0, total)};
    }
    final rawTotal = raw.values.fold<int>(0, (sum, value) => sum + value);
    final safeTotal = math.max(0, total);
    if (rawTotal == safeTotal) return raw;
    final weights = <String, double>{
      for (final entry in raw.entries)
        entry.key: rawTotal > 0 ? entry.value / rawTotal : 1 / raw.length,
    };
    return _distributeByWeights(
      keys: raw.keys.toList(growable: false),
      weights: weights,
      total: safeTotal,
    );
  }

  static List<String> _comparisonCategoryKeys(
    Map<String, int> before,
    Map<String, int> after,
  ) {
    final keys = <String>[];
    void add(String raw) {
      final key = raw.trim();
      if (key.isEmpty || key == savingCategory) return;
      if (keys.any(
        (existing) =>
            normalizePlannerCategoryKey(existing) ==
            normalizePlannerCategoryKey(key),
      )) {
        return;
      }
      keys.add(key);
    }

    for (final canonical in Constants.manualExpenseCategories) {
      if (before.containsKey(canonical) || after.containsKey(canonical)) {
        add(canonical);
      }
    }
    for (final key in before.keys) {
      add(key);
    }
    for (final key in after.keys) {
      add(key);
    }
    return keys;
  }

  static Map<String, int> _distributeByWeights({
    required List<String> keys,
    required Map<String, double> weights,
    required int total,
  }) {
    if (keys.isEmpty) return <String, int>{};
    final safeTotal = math.max(0, total);
    final safeWeights = <String, double>{};
    var weightSum = 0.0;
    for (final key in keys) {
      final raw = weights[key] ?? 0;
      final safe = raw.isFinite && raw > 0 ? raw : 0.0;
      safeWeights[key] = safe;
      weightSum += safe;
    }
    if (weightSum <= 0) {
      for (final key in keys) {
        safeWeights[key] = 1;
      }
      weightSum = keys.length.toDouble();
    }

    final result = <String, int>{};
    var allocated = 0;
    final fractions = <({String key, double fraction, int index})>[];
    for (var i = 0; i < keys.length; i++) {
      final key = keys[i];
      final exact = safeTotal * (safeWeights[key]! / weightSum);
      final floor = exact.floor();
      result[key] = floor;
      allocated += floor;
      fractions.add((
        key: key,
        fraction: exact - floor,
        index: i,
      ));
    }
    var remainder = safeTotal - allocated;
    fractions.sort((a, b) {
      final cmp = b.fraction.compareTo(a.fraction);
      if (cmp != 0) return cmp;
      return a.index.compareTo(b.index);
    });
    for (var i = 0; i < fractions.length && remainder > 0; i++) {
      result[fractions[i].key] = (result[fractions[i].key] ?? 0) + 1;
      remainder--;
    }
    return result;
  }

  static int? _etaMonths(int? target, int saving) {
    if (target == null) return null;
    if (target <= 0) return 0;
    if (saving <= 0) return null;
    return (target / saving).ceil();
  }

  static Set<String> _sanitizeLocked(Set<String> raw) {
    return Set<String>.unmodifiable(
      raw.map((entry) => entry.trim()).where((entry) => entry.isNotEmpty),
    );
  }

  static bool _isLockedInSet(String category, Set<String> locked) {
    final target = normalizePlannerCategoryKey(category);
    for (final entry in locked) {
      if (normalizePlannerCategoryKey(entry) == target) return true;
    }
    return false;
  }

  static double _cleanNonNegative(double raw) {
    if (!raw.isFinite || raw <= 0) return 0;
    return double.parse(raw.toStringAsFixed(12));
  }

  static int _nonNegative(int value) => value < 0 ? 0 : value;
}
