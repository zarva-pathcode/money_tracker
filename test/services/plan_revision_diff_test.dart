import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';
import 'package:money_tracker/services/plan_revision_diff.dart';

const _input = FinancialPlanCoreInput(
  monthlyIncome: 10000000,
  housingCost: 2000000,
  primaryGoal: PrimaryFinancialGoal.specificTarget,
  customGoalName: 'Laptop',
  customGoalAmount: 12000000,
  customGoalMonths: 12,
);

FinancialPlanOption _before() =>
    FinancialPlannerEngine.generateStandardPlan(_input).first;

AiPlannerOptionDraft _draft({
  double variableWeight = 0.45,
  double lifestyleWeight = 0.15,
  double savingWeight = 0.40,
  Map<String, double>? categoryWeights,
}) {
  return AiPlannerOptionDraft(
    id: 'balanced',
    name: 'Seimbang Revisi',
    tagline: 'Lebih lega untuk makan',
    variableWeight: variableWeight,
    lifestyleWeight: lifestyleWeight,
    savingWeight: savingWeight,
    categoryWeights:
        categoryWeights ??
        const <String, double>{
          'Makanan': 0.45,
          'Transportasi': 0.15,
          'Belanja': 0.12,
          'Hiburan': 0.08,
          'Tagihan': 0.08,
          'Kesehatan': 0.05,
          'Lainnya': 0.07,
        },
    rationale: 'Revisi.',
    actionSteps: const <String>['Langkah baru'],
    framework: const PlanFrameworkReference(
      code: 'ADAPTIVE_50_30_20',
      name: 'Adaptive 50/30/20',
      basis: 'Basis.',
      whyItFits: 'Cocok.',
    ),
    tradeOff: 'Tabungan lebih lambat.',
    categoryRationales: const <String, String>{'Makanan': 'Naik.'},
  );
}

void main() {
  group('PlannerRevisionDiffEngine', () {
    test(
      'bobot float 0.09999999999999998 dinormalisasi bersih dan total Rupiah 100% cocok dengan allocatableIncome',
      () {
        final input = _input;
        final diag = FinancialPlannerEngine.calculateDiagnosis(input);
        final before = _before();
        final hydrated = PlannerRevisionDiffEngine.hydrateRevision(
          input: input,
          diagnosis: diag,
          current: before,
          draft: _draft(
            variableWeight: 0.50,
            lifestyleWeight: 0.15,
            savingWeight: 0.35,
            categoryWeights: const <String, double>{
              'Makanan': 0.09999999999999998,
              'Transportasi': 0.2,
              'Belanja': 0.2,
              'Hiburan': 0.2,
              'Tagihan': 0.1,
              'Kesehatan': 0.1,
              'Lainnya': 0.10000000000000002,
            },
          ),
        );

        final spending = hydrated.categoryBudgets.values.fold<int>(
          0,
          (sum, value) => sum + value,
        );
        expect(spending, greaterThan(0));
        expect(spending + hydrated.savingAmount, 8000000);
        expect(hydrated.variableAmount + hydrated.lifestyleAmount, spending);
        expect(hydrated.savingAmount, 2800000);
        expect(hydrated.categoryBudgets['Makanan'], 520000);
        expect(hydrated.categoryBudgets.values, everyElement(greaterThanOrEqualTo(0)));
        expect(hydrated.dailyAllowance, (spending / 30).round());

        final diff = PlannerRevisionDiffEngine.compare(
          input: input,
          diagnosis: diag,
          before: before,
          after: hydrated,
        );
        expect(diff.allocatableIncome, 8000000);
        expect(diff.beforeTotal, 8000000);
        expect(diff.afterTotal, 8000000);
        expect(
          diff.categories.every((entry) => entry.afterAmount >= 0),
          isTrue,
        );
        expect(diff.afterDailyAllowance, hydrated.dailyAllowance);
        expect(diff.afterSavingAmount, 2800000);
      },
    );

    test(
      'pos terkunci Tagihan tetap identik dan ditandai isLocked true',
      () {
        final diag = FinancialPlannerEngine.calculateDiagnosis(_input);
        final before = _before().copyWith(
          lockedCategories: const <String>{'Tagihan'},
        );
        final beforeTagihan = before.categoryBudgets['Tagihan']!;
        final hydrated = PlannerRevisionDiffEngine.hydrateRevision(
          input: _input,
          diagnosis: diag,
          current: before,
          draft: _draft(
            categoryWeights: const <String, double>{
              'Makanan': 0.42,
              'Transportasi': 0.15,
              'Belanja': 0.12,
              'Hiburan': 0.08,
              'Tagihan': 0.30,
              'Kesehatan': 0.05,
              'Lainnya': 0.08,
            },
          ),
          lockedCategories: const <String>{'tagihan'},
        );
        expect(hydrated.categoryBudgets['Tagihan'], beforeTagihan);
        expect(hydrated.lockedCategories, contains('tagihan'));

        final diff = PlannerRevisionDiffEngine.compare(
          input: _input,
          diagnosis: diag,
          before: before,
          after: hydrated,
          respectedLockedCategories: const <String>{'Tagihan'},
        );
        final tagihan = diff.categoryFor('tagihan');
        expect(tagihan, isNotNull);
        expect(tagihan!.beforeAmount, beforeTagihan);
        expect(tagihan.afterAmount, beforeTagihan);
        expect(tagihan.deltaAmount, 0);
        expect(tagihan.isLocked, isTrue);
        expect(diff.afterTotal, 8000000);
        expect(diff.beforeTotal, 8000000);
      },
    );

    test(
      'perubahan tabungan/pengeluaran memperbarui delta Jatah Hari Ini dan estimasi bulan target presisi',
      () {
        final diag = FinancialPlannerEngine.calculateDiagnosis(_input);
        final before = _before();
        final hydrated = PlannerRevisionDiffEngine.hydrateRevision(
          input: _input,
          diagnosis: diag,
          current: before,
          draft: _draft(
            variableWeight: 0.35,
            lifestyleWeight: 0.20,
            savingWeight: 0.45,
          ),
        );
        final diff = PlannerRevisionDiffEngine.compare(
          input: _input,
          diagnosis: diag,
          before: before,
          after: hydrated,
        );

        // Sebelum: 30% tabungan dari 8 juta = 2.4 juta, target 12 juta = 5 bln.
        // Sesudah: 45% tabungan dari 8 juta = 3.6 juta, target 12 juta = 4 bln.
        expect(diff.beforeSavingAmount, 2400000);
        expect(diff.afterSavingAmount, 3600000);
        expect(diff.deltaSavingAmount, 1200000);
        expect(diff.beforeTargetMonths, 5);
        expect(diff.afterTargetMonths, 4);
        expect(diff.deltaTargetMonths, -1);
        expect(diff.beforeDailyAllowance, 186667);
        expect(diff.afterDailyAllowance, 146667);
        expect(diff.deltaDailyAllowance, -40000);
        expect(diff.afterTotal, 8000000);
      },
    );

    test('tanpa target aktif, estimasi bulan target null dan tidak memicu pembagian nol', () {
      const input = FinancialPlanCoreInput(
        monthlyIncome: 6000000,
        housingCost: 1500000,
        primaryGoal: PrimaryFinancialGoal.emergencyFund,
      );
      final diag = FinancialPlannerEngine.calculateDiagnosis(input);
      final before = FinancialPlannerEngine.generateStandardPlan(input).first;
      final zeroSaving = PlannerRevisionDiffEngine.hydrateRevision(
        input: input,
        diagnosis: diag,
        current: before,
        draft: _draft(
          variableWeight: 0.60,
          lifestyleWeight: 0.40,
          savingWeight: 0.0,
        ),
      );
      final diff = PlannerRevisionDiffEngine.compare(
        input: input,
        diagnosis: diag,
        before: before,
        after: zeroSaving,
      );
      expect(diff.afterSavingAmount, 0);
      expect(diff.beforeTargetMonths, isNull);
      expect(diff.afterTargetMonths, isNull);
      expect(diff.deltaTargetMonths, isNull);
      expect(diff.categories.every((e) => e.afterAmount.isFinite), isTrue);
    });
  });
}
