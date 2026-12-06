import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';

void main() {
  group('FinancialPlannerEngine', () {
    test('menormalkan bobot AI tidak berjumlah 1.0 dan mengunci presisi Rupiah 100% pada Rp 3.333.333', () {
      const input = FinancialPlanCoreInput(
        incomeStability: IncomeStability.fixed,
        monthlyIncome: 3333333,
        housingCost: 777777,
        otherFixedCost: 222222,
        currentEmergencyFund: 500000,
      );

      final diag = FinancialPlannerEngine.calculateDiagnosis(input);
      expect(diag.isDeficit, isFalse);
      expect(diag.effectiveBaseIncome, 3333333);
      expect(diag.totalFixedObligations, 999999);
      expect(diag.disposableIncome, 2333334);

      const drafts = [
        AiPlannerOptionDraft(
          id: 'ai_1',
          name: 'Strategi A',
          tagline: 'Bobot total 1.3',
          isRecommended: true,
          variableWeight: 0.65,
          lifestyleWeight: 0.35,
          savingWeight: 0.30,
          categoryWeights: {'Makanan': 3, 'Transportasi': 1},
        ),
        AiPlannerOptionDraft(
          id: 'ai_2',
          name: 'Strategi B',
          tagline: 'Bobot nol/negatif fallback',
          variableWeight: -1,
          lifestyleWeight: double.nan,
          savingWeight: 0,
        ),
      ];

      final options = FinancialPlannerEngine.hydrateAiPlan(input, drafts);
      expect(options, hasLength(2));

      for (final opt in options) {
        final totalAllocated =
            opt.fixedAmount +
            opt.variableAmount +
            opt.lifestyleAmount +
            opt.savingAmount;
        expect(totalAllocated, diag.effectiveBaseIncome);

        final catSum = opt.categoryBudgets.values.fold<int>(0, (a, b) => a + b);
        expect(catSum, opt.variableAmount + opt.lifestyleAmount);
      }
    });

    test('freelancer memakai minimumMonthlyIncome saat bulan sepi jika diisi', () {
      const input = FinancialPlanCoreInput(
        incomeStability: IncomeStability.freelance,
        monthlyIncome: 10000000,
        minimumMonthlyIncome: 4000000,
        sideIncome: 500000,
        housingCost: 1500000,
      );

      final diag = FinancialPlannerEngine.calculateDiagnosis(input);
      expect(diag.effectiveBaseIncome, 4500000);
      expect(diag.disposableIncome, 3000000);
      expect(diag.recommendedEmergencyFundMonths, 6);
    });

    test('skenario defisit dan pembagian nol ETA tetap aman tanpa NaN/Infinity', () {
      const deficitInput = FinancialPlanCoreInput(
        monthlyIncome: 3000000,
        housingCost: 2000000,
        hasActiveDebt: true,
        monthlyDebtPayment: 1500000,
      );

      final diag = FinancialPlannerEngine.calculateDiagnosis(deficitInput);
      expect(diag.isDeficit, isTrue);
      expect(diag.disposableIncome, -500000);
      expect(diag.healthScore, 20);
      expect(
        FinancialPlannerEngine.generateStandardPlan(deficitInput),
        isEmpty,
      );

      const zeroIncome = FinancialPlanCoreInput(monthlyIncome: 0);
      final zeroDiag = FinancialPlannerEngine.calculateDiagnosis(zeroIncome);
      expect(zeroDiag.debtToIncomeRatio, 0.0);
      expect(zeroDiag.fixedExpenseRatio, 0.0);
    });
  });
}
