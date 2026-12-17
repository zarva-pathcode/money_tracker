import 'dart:math' as math;

import '../models/financial_plan.dart';
import '../utils/constants.dart';

/// Mesin deterministik pengunci matematika untuk Hybrid Smart Financial Planner.
///
/// Seluruh perhitungan Rupiah, rasio utang, dana darurat, dan ETA dilakukan
/// murni di Dart agar tidak pernah ada selisih pembulatan atau pembagian nol.
class FinancialPlannerEngine {
  static FinancialDiagnosis calculateDiagnosis(FinancialPlanCoreInput input) {
    final basePrimary =
        input.incomeStability.hasVariableIncome && input.minimumMonthlyIncome > 0
            ? input.minimumMonthlyIncome
            : input.monthlyIncome;
    final effectiveBaseIncome =
        math.max<int>(0, basePrimary) + math.max<int>(0, input.sideIncome);

    final debtPayment =
        input.hasActiveDebt ? math.max<int>(0, input.monthlyDebtPayment) : 0;
    final totalFixedObligations =
        math.max<int>(0, input.housingCost) +
        math.max<int>(0, input.familySupportCost) +
        math.max<int>(0, input.otherFixedCost) +
        debtPayment;

    final disposableIncome = effectiveBaseIncome - totalFixedObligations;
    final isDeficit = effectiveBaseIncome <= 0 || disposableIncome <= 0;

    final debtToIncomeRatio =
        effectiveBaseIncome > 0 ? debtPayment / effectiveBaseIncome : 0.0;
    final fixedExpenseRatio =
        effectiveBaseIncome > 0
            ? totalFixedObligations / effectiveBaseIncome
            : 0.0;

    var emergencyMonths = switch (input.dependentStatus) {
      DependentStatus.single => 4,
      DependentStatus.married => 6,
      DependentStatus.supportingFamily => 6,
    };
    if (input.dependentCount >= 2) emergencyMonths += 1;
    if (input.incomeStability.hasVariableIncome) emergencyMonths += 2;
    emergencyMonths = emergencyMonths.clamp(4, 9);

    final monthlyBaseline =
        totalFixedObligations > 0
            ? totalFixedObligations
            : (effectiveBaseIncome * 0.6).round();
    final recommendedEmergencyFund = monthlyBaseline * emergencyMonths;
    final emergencyFundGap = math.max<int>(
      0,
      recommendedEmergencyFund - math.max<int>(0, input.currentEmergencyFund),
    );

    final warnings = <String>[];
    if (effectiveBaseIncome <= 0) {
      warnings.add('Pemasukan bulanan belum diisi.');
    } else if (disposableIncome <= 0) {
      warnings.add(
        'Kewajiban tetap melebihi atau menyamai pemasukan aman bulanan.',
      );
    }
    if (debtToIncomeRatio > 0.35) {
      warnings.add(
        'Rasio cicilan melebihi 35% dari pemasukan aman bulanan.',
      );
    }
    if (fixedExpenseRatio > 0.65 && !isDeficit) {
      warnings.add(
        'Kewajiban tetap cukup tinggi (> 65%), ruang fleksibel harian terbatas.',
      );
    }
    if (emergencyFundGap > 0 && input.currentEmergencyFund == 0) {
      warnings.add('Belum ada dana darurat yang tercatat.');
    }

    final healthScore = _computeHealthScore(
      effectiveBaseIncome: effectiveBaseIncome,
      disposableIncome: disposableIncome,
      debtToIncomeRatio: debtToIncomeRatio,
      fixedExpenseRatio: fixedExpenseRatio,
      currentEmergencyFund: input.currentEmergencyFund,
      recommendedEmergencyFund: recommendedEmergencyFund,
    );

    return FinancialDiagnosis(
      effectiveBaseIncome: effectiveBaseIncome,
      totalFixedObligations: totalFixedObligations,
      disposableIncome: disposableIncome,
      debtToIncomeRatio: debtToIncomeRatio,
      fixedExpenseRatio: fixedExpenseRatio,
      recommendedEmergencyFundMonths: emergencyMonths,
      recommendedEmergencyFund: recommendedEmergencyFund,
      emergencyFundGap: emergencyFundGap,
      healthScore: healthScore,
      isDeficit: isDeficit,
      warnings: List<String>.unmodifiable(warnings),
    );
  }

  /// Mengunci bobot strategi AI menjadi nominal Rupiah presisi 100%.
  static List<FinancialPlanOption> hydrateAiPlan(
    FinancialPlanCoreInput input,
    List<AiPlannerOptionDraft> drafts, {
    List<String> categories = Constants.manualExpenseCategories,
  }) {
    final diagnosis = calculateDiagnosis(input);
    final safeCategories =
        categories.isEmpty ? Constants.manualExpenseCategories : categories;

    if (diagnosis.isDeficit) {
      return const <FinancialPlanOption>[];
    }

    final effectiveDrafts =
        drafts.isEmpty ? _defaultStandardDrafts() : drafts;

    return effectiveDrafts
        .map(
          (draft) => _hydrateSingleOption(
            input: input,
            diagnosis: diagnosis,
            draft: draft,
            categories: safeCategories,
          ),
        )
        .toList(growable: false);
  }

  /// Menghasilkan 3 opsi standar secara offline saat mode non-AI dipilih.
  static List<FinancialPlanOption> generateStandardPlan(
    FinancialPlanCoreInput input, {
    List<String> categories = Constants.manualExpenseCategories,
  }) {
    return hydrateAiPlan(
      input,
      _defaultStandardDrafts(),
      categories: categories,
    );
  }

  static FinancialPlanOption _hydrateSingleOption({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
    required AiPlannerOptionDraft draft,
    required List<String> categories,
  }) {
    final disposable = diagnosis.disposableIncome;
    final normalized = _normalizeThreeWeights(
      draft.variableWeight,
      draft.lifestyleWeight,
      draft.savingWeight,
    );

    var variableAmount = (disposable * normalized.$1).round();
    final lifestyleAmount = (disposable * normalized.$2).round();
    final savingAmount = (disposable * normalized.$3).round();

    // Kunci presisi 100%: selisih pembulatan masuk ke variableAmount.
    final diff = disposable - (variableAmount + lifestyleAmount + savingAmount);
    variableAmount += diff;

    final spendingBudget = math.max(0, variableAmount + lifestyleAmount);
    final categoryBudgets = _distributeCategoryBudgets(
      spendingBudget: spendingBudget,
      categories: categories,
      rawWeights: draft.categoryWeights,
    );

    final dailyAllowance = (spendingBudget / 30).round();
    final savingsRate =
        diagnosis.effectiveBaseIncome > 0
            ? savingAmount / diagnosis.effectiveBaseIncome
            : 0.0;

    final emergencyEta =
        diagnosis.emergencyFundGap == 0
            ? 0
            : (savingAmount > 0
                ? (diagnosis.emergencyFundGap / savingAmount).ceil()
                : null);

    int? customGoalEta;
    if (input.primaryGoal == PrimaryFinancialGoal.specificTarget &&
        input.customGoalAmount > 0) {
      customGoalEta =
          savingAmount > 0 ? (input.customGoalAmount / savingAmount).ceil() : null;
    }

    return FinancialPlanOption(
      id: draft.id,
      name: draft.name,
      tagline: draft.tagline,
      isRecommended: draft.isRecommended,
      fixedAmount: diagnosis.totalFixedObligations,
      variableAmount: variableAmount,
      lifestyleAmount: lifestyleAmount,
      savingAmount: savingAmount,
      dailyAllowance: dailyAllowance,
      savingsRate: savingsRate,
      emergencyFundEtaMonths: emergencyEta,
      customGoalEtaMonths: customGoalEta,
      categoryBudgets: categoryBudgets,
      rationale: draft.rationale,
      actionSteps: draft.actionSteps,
      framework: draft.framework,
      tradeOff: draft.tradeOff,
      categoryRationales: draft.categoryRationales,
      lockedCategories: draft.lockedCategories,
    );
  }

  static (double, double, double) _normalizeThreeWeights(
    double w1,
    double w2,
    double w3,
  ) {
    final a = (w1.isFinite && w1 > 0) ? w1 : 0.0;
    final b = (w2.isFinite && w2 > 0) ? w2 : 0.0;
    final c = (w3.isFinite && w3 > 0) ? w3 : 0.0;
    final sum = a + b + c;
    if (sum <= 0) {
      return (0.45, 0.25, 0.30);
    }
    return (a / sum, b / sum, c / sum);
  }

  static Map<String, int> _distributeCategoryBudgets({
    required int spendingBudget,
    required List<String> categories,
    required Map<String, double> rawWeights,
  }) {
    if (spendingBudget <= 0) {
      return <String, int>{for (final cat in categories) cat: 0};
    }

    const defaultRatios = <String, double>{
      'Makanan': 0.40,
      'Transportasi': 0.18,
      'Belanja': 0.14,
      'Hiburan': 0.10,
      'Tagihan': 0.08,
      'Kesehatan': 0.05,
      'Lainnya': 0.05,
    };

    final weights = <String, double>{};
    var totalWeight = 0.0;
    for (final cat in categories) {
      final candidate = rawWeights[cat];
      final w =
          (candidate != null && candidate.isFinite && candidate > 0)
              ? candidate
              : (defaultRatios[cat] ?? 0.05);
      weights[cat] = w;
      totalWeight += w;
    }

    if (totalWeight <= 0) {
      totalWeight = categories.length.toDouble();
      for (final cat in categories) {
        weights[cat] = 1.0;
      }
    }

    final result = <String, int>{};
    var allocated = 0;
    for (final cat in categories) {
      final amt = (spendingBudget * (weights[cat]! / totalWeight)).round();
      result[cat] = amt;
      allocated += amt;
    }

    final primaryCategory =
        result.containsKey('Makanan') ? 'Makanan' : categories.first;
    result[primaryCategory] = (result[primaryCategory] ?? 0) + (spendingBudget - allocated);
    return Map<String, int>.unmodifiable(result);
  }

  static int _computeHealthScore({
    required int effectiveBaseIncome,
    required int disposableIncome,
    required double debtToIncomeRatio,
    required double fixedExpenseRatio,
    required int currentEmergencyFund,
    required int recommendedEmergencyFund,
  }) {
    if (effectiveBaseIncome <= 0 || disposableIncome <= 0) return 20;
    var score = 100.0;
    if (fixedExpenseRatio > 0.5) {
      score -= (fixedExpenseRatio - 0.5) * 60;
    }
    if (debtToIncomeRatio > 0.2) {
      score -= (debtToIncomeRatio - 0.2) * 80;
    }
    if (recommendedEmergencyFund > 0) {
      final efRatio = (currentEmergencyFund / recommendedEmergencyFund).clamp(
        0.0,
        1.0,
      );
      score -= (1.0 - efRatio) * 20;
    }
    return score.round().clamp(15, 100);
  }

  static List<AiPlannerOptionDraft> _defaultStandardDrafts() {
    return const <AiPlannerOptionDraft>[
      AiPlannerOptionDraft(
        id: 'standard_balanced',
        name: 'Seimbang',
        tagline: 'Ritme stabil antara kebutuhan harian dan tabungan',
        isRecommended: true,
        variableWeight: 0.45,
        lifestyleWeight: 0.25,
        savingWeight: 0.30,
        rationale:
            'Pola alokasi standar yang menjaga jatah harian tetap nyaman sambil menyisihkan 30% sisa dana.',
        actionSteps: [
          'Pisahkan dana tabungan di awal periode gajian.',
          'Pantau jatah harian agar pengeluaran rutin tetap terkendali.',
        ],
      ),
      AiPlannerOptionDraft(
        id: 'standard_saving',
        name: 'Fokus Tabungan',
        tagline: 'Percepat dana darurat dan target utama',
        isRecommended: false,
        variableWeight: 0.38,
        lifestyleWeight: 0.17,
        savingWeight: 0.45,
        rationale:
            'Memangkas pos gaya hidup agar target dana darurat atau pelunasan tercapai lebih cepat.',
        actionSteps: [
          'Kurangi belanja impulsif selama 30 hari pertama.',
          'Alihkan sisa anggaran mingguan langsung ke tabungan.',
        ],
      ),
      AiPlannerOptionDraft(
        id: 'standard_flexible',
        name: 'Fleksibel Harian',
        tagline: 'Ruang gerak lebih longgar untuk kebutuhan dinamis',
        isRecommended: false,
        variableWeight: 0.50,
        lifestyleWeight: 0.30,
        savingWeight: 0.20,
        rationale:
            'Cocok saat ada banyak kebutuhan variabel bulan ini tanpa menghentikan kebiasaan menabung.',
        actionSteps: [
          'Tetap kunci tabungan minimal 20% dari sisa dana.',
          'Evaluasi ulang kategori terbesar di akhir periode.',
        ],
      ),
    ];
  }
}
