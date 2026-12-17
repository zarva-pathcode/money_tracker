import 'dart:math' as math;

import '../models/financial_plan.dart';
import '../utils/constants.dart';

/// Hasil rebalancing deterministik seluruh pos alokasi (kategori + tabungan).
class PlanRebalanceResult {
  const PlanRebalanceResult({
    required this.allocatableIncome,
    required this.amounts,
    required this.weights,
    required this.lockedCategories,
    required this.spendingAmount,
    required this.savingAmount,
    required this.dailyAllowance,
    required this.savingsRate,
    required this.savingsWeight,
    this.emergencyFundEtaMonths,
    this.targetEtaMonths,
    this.isLimited = false,
    this.message,
  });

  final int allocatableIncome;
  final Map<String, int> amounts;
  final Map<String, double> weights;
  final Set<String> lockedCategories;
  final int spendingAmount;
  final int savingAmount;
  final int dailyAllowance;
  final double savingsRate;
  final double savingsWeight;
  final int? emergencyFundEtaMonths;
  final int? targetEtaMonths;
  final bool isLimited;
  final String? message;

  int get totalAllocated =>
      amounts.values.fold<int>(0, (sum, amount) => sum + amount);
}

/// Mesin murni lock & rebalance untuk Financial Planner.
///
/// Aturan:
/// - Pos terkunci tidak pernah berubah nominal maupun bobotnya.
/// - Perubahan satu pos didistribusikan proporsional ke pos lain yang tidak
///   terkunci; sisa pembulatan Rupiah masuk ke pos fleksibel terakhir.
/// - Total alokasi selalu sama persis dengan [allocatableIncome].
/// - Tidak pernah menghasilkan nominal negatif, NaN, atau Infinity.
class PlanRebalancer {
  const PlanRebalancer._();

  static const String lockMessage =
      'Buka kunci minimal satu pos lain untuk mengubah nominal ini';
  static const String savingCategory = Constants.savingsCategory;

  /// Total dana yang dialokasikan ke kategori + tabungan pada satu opsi.
  static int allocatableIncomeFor(FinancialPlanOption option) {
    final total =
        option.variableAmount + option.lifestyleAmount + option.savingAmount;
    return math.max(0, total);
  }

  /// Mengubah opsi rencana menjadi peta nominal kategori + pos Tabungan.
  static Map<String, int> amountsFromOption(FinancialPlanOption option) {
    final total = allocatableIncomeFor(option);
    final amounts = <String, int>{};
    for (final entry in option.categoryBudgets.entries) {
      if (entry.key == savingCategory) continue;
      amounts[entry.key] = math.max(0, entry.value);
    }
    amounts[savingCategory] = math.max(0, option.savingAmount);
    return _fitToTotal(amounts, total).amounts;
  }

  /// Mengembalikan bobot awal/masukan dalam fraksi 0..1.
  static Map<String, double> weightsForAmounts(
    Map<String, int> amounts,
    int allocatableIncome,
  ) {
    final safeIncome = math.max(0, allocatableIncome);
    return <String, double>{
      for (final entry in amounts.entries)
        entry.key:
            safeIncome > 0
                ? math.max(0, entry.value) / safeIncome
                : 0.0,
    };
  }

  /// Menggeser nominal satu pos (tanpa lock) lalu merebalance pos lain.
  static PlanRebalanceResult rebalance({
    required int allocatableIncome,
    required Map<String, int> amounts,
    required Set<String> lockedCategories,
    required String changedCategory,
    required int requestedAmount,
    int? targetAmount,
    int? emergencyFundGap,
    Map<String, double>? weights,
  }) {
    final fineIncome = math.max(0, allocatableIncome);
    final locked = Set<String>.unmodifiable(lockedCategories);
    final current = _fitToTotal(amounts, fineIncome, locked: locked);
    var effectiveIncome = fineIncome;
    var isLimited = current.isLimited;
    String? message = current.message;

    if (!current.amounts.containsKey(changedCategory)) {
      return _buildResult(
        allocatableIncome: effectiveIncome,
        amounts: current.amounts,
        lockedCategories: locked,
        targetAmount: targetAmount,
        emergencyFundGap: emergencyFundGap,
        isLimited: true,
        message: lockMessage,
      );
    }

    if (locked.contains(changedCategory)) {
      return _buildResult(
        allocatableIncome: effectiveIncome,
        amounts: current.amounts,
        lockedCategories: locked,
        targetAmount: targetAmount,
        emergencyFundGap: emergencyFundGap,
        isLimited: true,
        message: 'Pos ${changedCategory.trim()} sedang dikunci.',
      );
    }

    final originalAmounts = Map<String, int>.from(current.amounts);
    final originalChanged = originalAmounts[changedCategory] ?? 0;
    final safeRequested = math.max(0, requestedAmount);
    final others =
        originalAmounts.keys
            .where((cat) => cat != changedCategory && !locked.contains(cat))
            .toList(growable: false);

    final lockedOthersSum = originalAmounts.entries
        .where(
          (entry) => entry.key != changedCategory && locked.contains(entry.key),
        )
        .fold<int>(0, (sum, entry) => sum + entry.value);

    if (fineIncome < lockedOthersSum) {
      effectiveIncome = lockedOthersSum;
      isLimited = true;
      message = lockMessage;
    }

    final maxChanged = math.max(0, effectiveIncome - lockedOthersSum);
    final clamped = safeRequested.clamp(0, maxChanged);

    if (others.isEmpty) {
      if (safeRequested != originalChanged) {
        return _buildResult(
          allocatableIncome: effectiveIncome,
          amounts: originalAmounts,
          lockedCategories: locked,
          targetAmount: targetAmount,
          emergencyFundGap: emergencyFundGap,
          isLimited: true,
          message: lockMessage,
        );
      }
      return _buildResult(
        allocatableIncome: effectiveIncome,
        amounts: originalAmounts,
        lockedCategories: locked,
        targetAmount: targetAmount,
        emergencyFundGap: emergencyFundGap,
        isLimited: isLimited,
        message: message,
      );
    }

    if (clamped != safeRequested) {
      isLimited = true;
      message ??= 'Perubahan dibatasi agar total alokasi tetap 100%.';
    }

    final next = <String, int>{};
    for (final entry in originalAmounts.entries) {
      if (locked.contains(entry.key) || entry.key == changedCategory) {
        next[entry.key] = entry.value;
      }
    }
    next[changedCategory] = clamped;

    final othersBaseSum = others.fold<int>(
      0,
      (sum, cat) => sum + (originalAmounts[cat] ?? 0),
    );
    if (othersBaseSum == 0 && safeRequested > originalChanged) {
      return _buildResult(
        allocatableIncome: effectiveIncome,
        amounts: originalAmounts,
        lockedCategories: locked,
        targetAmount: targetAmount,
        emergencyFundGap: emergencyFundGap,
        isLimited: true,
        message: lockMessage,
      );
    }
    final targetOthersTotal = effectiveIncome - clamped - lockedOthersSum;
    final distributed = _distributeProportional(
      keys: others,
      baseAmounts: originalAmounts,
      baseSum: othersBaseSum,
      total: math.max(0, targetOthersTotal),
    );
    next.addAll(distributed);

    return _buildResult(
      allocatableIncome: effectiveIncome,
      amounts: next,
      lockedCategories: locked,
      targetAmount: targetAmount,
      emergencyFundGap: emergencyFundGap,
      isLimited: isLimited,
      message: message,
    );
  }

  /// Menggeser bobot satu pos (0..1); dikonversi deterministik ke nominal.
  static PlanRebalanceResult rebalanceByWeight({
    required int allocatableIncome,
    required Map<String, int> amounts,
    required Set<String> lockedCategories,
    required String changedCategory,
    required double requestedWeight,
    int? targetAmount,
    int? emergencyFundGap,
    Map<String, double>? weights,
  }) {
    final safeIncome = math.max(0, allocatableIncome);
    final safeWeight =
        requestedWeight.isFinite ? requestedWeight.clamp(0.0, 1.0) : 0.0;
    final requested = (safeIncome * safeWeight).round();
    return rebalance(
      allocatableIncome: safeIncome,
      amounts: amounts,
      lockedCategories: lockedCategories,
      changedCategory: changedCategory,
      requestedAmount: requested,
      targetAmount: targetAmount,
      emergencyFundGap: emergencyFundGap,
      weights: weights,
    );
  }

  /// Menyesuaikan seluruh nominal saat pemasukan/allocatableIncome berubah.
  ///
  /// Pos terkunci dipertahankan persis; selisih total diserap proporsional
  /// oleh pos yang tidak terkunci.
  static PlanRebalanceResult rebalanceTotal({
    required int allocatableIncome,
    required Map<String, int> amounts,
    required Set<String> lockedCategories,
    int? targetAmount,
    int? emergencyFundGap,
  }) {
    final requestedIncome = math.max(0, allocatableIncome);
    final locked = Set<String>.unmodifiable(lockedCategories);
    final safeAmounts = _sanitizeAmounts(amounts);
    final currentTotal = safeAmounts.values.fold<int>(0, (a, b) => a + b);
    final lockedSum = safeAmounts.entries
        .where((entry) => locked.contains(entry.key))
        .fold<int>(0, (sum, entry) => sum + entry.value);

    var effectiveIncome = requestedIncome;
    var isLimited = false;
    String? message;
    if (effectiveIncome < lockedSum) {
      effectiveIncome = lockedSum;
      isLimited = true;
      message = lockMessage;
    }

    final unlocked =
        safeAmounts.keys
            .where((cat) => !locked.contains(cat))
            .toList(growable: false);

    if (unlocked.isEmpty) {
      if (effectiveIncome != currentTotal) {
        return _buildResult(
          allocatableIncome: currentTotal,
          amounts: safeAmounts,
          lockedCategories: locked,
          targetAmount: targetAmount,
          emergencyFundGap: emergencyFundGap,
          isLimited: true,
          message: lockMessage,
        );
      }
      return _buildResult(
        allocatableIncome: currentTotal,
        amounts: safeAmounts,
        lockedCategories: locked,
        targetAmount: targetAmount,
        emergencyFundGap: emergencyFundGap,
        isLimited: isLimited,
        message: message,
      );
    }

    final baseSum = unlocked.fold<int>(
      0,
      (sum, cat) => sum + (safeAmounts[cat] ?? 0),
    );
    final targetUnlocked = math.max(0, effectiveIncome - lockedSum);
    final next = <String, int>{};
    for (final entry in safeAmounts.entries) {
      if (locked.contains(entry.key)) next[entry.key] = entry.value;
    }
    next.addAll(
      _distributeProportional(
        keys: unlocked,
        baseAmounts: safeAmounts,
        baseSum: baseSum,
        total: targetUnlocked,
      ),
    );
    return _buildResult(
      allocatableIncome: effectiveIncome,
      amounts: next,
      lockedCategories: locked,
      targetAmount: targetAmount,
      emergencyFundGap: emergencyFundGap,
      isLimited: isLimited,
      message: message,
    );
  }

  /// Membangun hasil tanpa perubahan nominal (mis. untuk Reset ke Saran AI).
  static PlanRebalanceResult fromAmounts({
    required int allocatableIncome,
    required Map<String, int> amounts,
    Set<String> lockedCategories = const <String>{},
    int? targetAmount,
    int? emergencyFundGap,
  }) {
    final safeIncome = math.max(0, allocatableIncome);
    final fitted = _fitToTotal(amounts, safeIncome, locked: lockedCategories);
    return _buildResult(
      allocatableIncome: safeIncome,
      amounts: fitted.amounts,
      lockedCategories: Set<String>.unmodifiable(lockedCategories),
      targetAmount: targetAmount,
      emergencyFundGap: emergencyFundGap,
      isLimited: fitted.isLimited,
      message: fitted.message,
    );
  }

  /// Menerapkan hasil rebalancing ke opsi rencana (nominal & ETA deterministik).
  static FinancialPlanOption applyToOption({
    required FinancialPlanOption base,
    required PlanRebalanceResult result,
    required FinancialPlanCoreInput input,
  }) {
    final safeAmounts = result.amounts;
    final savingAmount =
        math.max(0, safeAmounts[savingCategory] ?? 0);
    final spendingAmount = safeAmounts.entries
        .where((entry) => entry.key != savingCategory)
        .fold<int>(0, (sum, entry) => sum + math.max(0, entry.value));

    final oldSpending = base.variableAmount + base.lifestyleAmount;
    int newVariable;
    int newLifestyle;
    if (spendingAmount <= 0) {
      newVariable = 0;
      newLifestyle = 0;
    } else if (oldSpending > 0) {
      newVariable =
          (spendingAmount * (base.variableAmount / oldSpending)).round();
      newVariable = newVariable.clamp(0, spendingAmount);
      newLifestyle = spendingAmount - newVariable;
    } else {
      newVariable = spendingAmount;
      newLifestyle = 0;
    }

    final categoryBudgets = <String, int>{
      for (final entry in safeAmounts.entries)
        if (entry.key != savingCategory) entry.key: math.max(0, entry.value),
    };
    final dailyAllowance = (spendingAmount / 30).round();
    final safeAlloc = math.max(0, result.allocatableIncome);
    final savingsRate = safeAlloc > 0 ? savingAmount / safeAlloc : 0.0;
    final targetEta = result.targetEtaMonths;
    final emergencyEta = result.emergencyFundEtaMonths;

    return FinancialPlanOption(
      id: base.id,
      name: base.name,
      tagline: base.tagline,
      isRecommended: base.isRecommended,
      fixedAmount: base.fixedAmount,
      variableAmount: newVariable,
      lifestyleAmount: newLifestyle,
      savingAmount: savingAmount,
      dailyAllowance: dailyAllowance,
      savingsRate: savingsRate,
      emergencyFundEtaMonths: emergencyEta,
      customGoalEtaMonths: targetEta,
      categoryBudgets: Map<String, int>.unmodifiable(categoryBudgets),
      rationale: base.rationale,
      actionSteps: base.actionSteps,
      framework: base.framework,
      tradeOff: base.tradeOff,
      categoryRationales: base.categoryRationales,
      lockedCategories: Set<String>.unmodifiable(result.lockedCategories),
    );
  }

  static PlanRebalanceResult _buildResult({
    required int allocatableIncome,
    required Map<String, int> amounts,
    required Set<String> lockedCategories,
    int? targetAmount,
    int? emergencyFundGap,
    bool isLimited = false,
    String? message,
  }) {
    final safeIncome = math.max(0, allocatableIncome);
    final sanitized = _sanitizeAmounts(amounts);
    final safeAmounts = Map<String, int>.unmodifiable(sanitized);
    final savingAmount = math.max(0, safeAmounts[savingCategory] ?? 0);
    final spendingAmount = safeAmounts.entries
        .where((entry) => entry.key != savingCategory)
        .fold<int>(0, (sum, entry) => sum + math.max(0, entry.value));
    final weights = Map<String, double>.unmodifiable(
      weightsForAmounts(safeAmounts, safeIncome),
    );
    final dailyAllowance = (spendingAmount / 30).round();
    final savingsRate = safeIncome > 0 ? savingAmount / safeIncome : 0.0;
    final savingsWeight =
        safeIncome > 0 ? savingAmount / safeIncome : 0.0;
    final targetEta =
        targetAmount == null
            ? null
            : (targetAmount <= 0
                ? 0
                : (savingAmount > 0
                    ? (targetAmount / savingAmount).ceil()
                    : null));
    final emergencyEta =
        emergencyFundGap == null
            ? null
            : (emergencyFundGap <= 0
                ? 0
                : (savingAmount > 0
                    ? (emergencyFundGap / savingAmount).ceil()
                    : null));
    return PlanRebalanceResult(
      allocatableIncome: safeIncome,
      amounts: safeAmounts,
      weights: weights,
      lockedCategories: Set<String>.unmodifiable(lockedCategories),
      spendingAmount: spendingAmount,
      savingAmount: savingAmount,
      dailyAllowance: dailyAllowance,
      savingsRate: savingsRate,
      savingsWeight: savingsWeight,
      emergencyFundEtaMonths: emergencyEta,
      targetEtaMonths: targetEta,
      isLimited: isLimited,
      message: message,
    );
  }

  static Map<String, int> _sanitizeAmounts(Map<String, int> amounts) {
    final result = <String, int>{};
    for (final entry in amounts.entries) {
      final key = entry.key.trim();
      if (key.isEmpty) continue;
      result[key] = math.max(0, entry.value);
    }
    return result;
  }

  static ({Map<String, int> amounts, bool isLimited, String? message})
  _fitToTotal(
    Map<String, int> amounts,
    int total, {
    Set<String> locked = const <String>{},
  }) {
    final safe = _sanitizeAmounts(amounts);
    final safeTotal = math.max(0, total);
    var sum = safe.values.fold<int>(0, (a, b) => a + b);
    if (sum == safeTotal) {
      return (amounts: safe, isLimited: false, message: null);
    }

    if (sum < safeTotal) {
      if (safe.isEmpty) {
        safe[savingCategory] = safeTotal;
      } else {
        final target =
            safe.keys.firstWhere(
              (key) => !locked.contains(key),
              orElse: () => safe.keys.last,
            );
        safe[target] = (safe[target] ?? 0) + (safeTotal - sum);
      }
      return (amounts: safe, isLimited: false, message: null);
    }

    // Total melebihi target: kurangi dari pos fleksibel terakhir lebih dulu.
    var excess = sum - safeTotal;
    final candidates =
        safe.keys.where((key) => !locked.contains(key)).toList().reversed;
    for (final key in candidates) {
      if (excess <= 0) break;
      final current = safe[key] ?? 0;
      final cut = math.min(current, excess);
      safe[key] = current - cut;
      excess -= cut;
    }
    if (excess > 0) {
      // Semua terkunci namun melebihi total: tetap jaga total dengan
      // membatasi pos terakhir secara deterministik.
      final fallback = safe.keys.last;
      final current = safe[fallback] ?? 0;
      safe[fallback] = math.max(0, current - excess);
      sum = safe.values.fold<int>(0, (a, b) => a + b);
      return (
        amounts: safe,
        isLimited: sum != safeTotal,
        message: lockMessage,
      );
    }
    return (amounts: safe, isLimited: false, message: null);
  }

  static Map<String, int> _distributeProportional({
    required List<String> keys,
    required Map<String, int> baseAmounts,
    required int baseSum,
    required int total,
  }) {
    final result = <String, int>{};
    if (keys.isEmpty) return result;
    final safeTotal = math.max(0, total);
    if (keys.length == 1) {
      result[keys.first] = safeTotal;
      return result;
    }
    var allocated = 0;
    if (baseSum > 0) {
      for (var i = 0; i < keys.length; i++) {
        final key = keys[i];
        if (i == keys.length - 1) {
          result[key] = math.max(0, safeTotal - allocated);
        } else {
          final base = math.max(0, baseAmounts[key] ?? 0);
          final share = ((safeTotal * base) / baseSum).floor().toInt();
          final clamped =
              share.clamp(0, math.max(0, safeTotal - allocated)).toInt();
          result[key] = clamped;
          allocated += clamped;
        }
      }
    } else {
      final baseShare = safeTotal ~/ keys.length;
      for (var i = 0; i < keys.length; i++) {
        final key = keys[i];
        if (i == keys.length - 1) {
          result[key] = math.max(0, safeTotal - allocated);
        } else {
          result[key] = baseShare;
          allocated += baseShare;
        }
      }
    }
    return result;
  }
}
