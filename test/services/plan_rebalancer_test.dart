import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';
import 'package:money_tracker/services/plan_rebalancer.dart';

void main() {
  const input = FinancialPlanCoreInput(
    monthlyIncome: 10000000,
    housingCost: 2000000,
    currentEmergencyFund: 1000000,
    primaryGoal: PrimaryFinancialGoal.specificTarget,
    customGoalName: 'Laptop',
    customGoalAmount: 12000000,
    customGoalMonths: 12,
  );
  final diagnosis = FinancialPlannerEngine.calculateDiagnosis(input);
  final baseOption = FinancialPlannerEngine.generateStandardPlan(input).first;

  test('mengunci satu kategori saat pos lain digeser: nominal/bobot tetap, total 100%, tanpa negatif/NaN', () {
    final allocatable = PlanRebalancer.allocatableIncomeFor(baseOption);
    final amounts = PlanRebalancer.amountsFromOption(baseOption);
    final initial = PlanRebalancer.fromAmounts(
      allocatableIncome: allocatable,
      amounts: amounts,
      targetAmount: input.customGoalAmount,
    );
    expect(initial.totalAllocated, allocatable);
    expect(
      initial.weights.values.fold<double>(0, (a, b) => a + b),
      closeTo(1.0, 1e-9),
    );

    final lockedMakanan = initial.amounts['Makanan']!;
    final lockedWeight = initial.weights['Makanan']!;
    final result = PlanRebalancer.rebalance(
      allocatableIncome: allocatable,
      amounts: initial.amounts,
      lockedCategories: const {'Makanan'},
      changedCategory: 'Transportasi',
      requestedAmount: (initial.amounts['Transportasi'] ?? 0) + 250000,
      targetAmount: input.customGoalAmount,
    );

    expect(result.isLimited, isFalse);
    expect(result.amounts['Makanan'], lockedMakanan);
    expect(result.weights['Makanan'], lockedWeight);
    expect(result.totalAllocated, allocatable);
    expect(result.amounts.values.every((v) => v >= 0 && v.isFinite), isTrue);
    expect(
      result.weights.values.fold<double>(0, (a, b) => a + b),
      closeTo(1.0, 1e-9),
    );
    expect(
      result.weights.values.every((v) => v.isFinite && !v.isNaN && v >= 0),
      isTrue,
    );
  });

  test('semua pos lain terkunci membatasi perubahan dan mengembalikan pesan lock', () {
    final allocatable = PlanRebalancer.allocatableIncomeFor(baseOption);
    final amounts = PlanRebalancer.amountsFromOption(baseOption);
    final lockedOthers = amounts.keys.where((k) => k != 'Makanan').toSet();
    final original = PlanRebalancer.fromAmounts(
      allocatableIncome: allocatable,
      amounts: amounts,
      lockedCategories: lockedOthers,
    );
    final result = PlanRebalancer.rebalance(
      allocatableIncome: allocatable,
      amounts: original.amounts,
      lockedCategories: lockedOthers,
      changedCategory: 'Makanan',
      requestedAmount: 10000,
    );

    expect(result.isLimited, isTrue);
    expect(result.message, PlanRebalancer.lockMessage);
    expect(result.amounts, original.amounts);
    expect(result.totalAllocated, allocatable);
  });

  test('semua pos lain di batas minimum nol juga mengembalikan pesan lock', () {
    final allocatable = PlanRebalancer.allocatableIncomeFor(baseOption);
    final amounts = PlanRebalancer.amountsFromOption(baseOption);
    final zeroed = <String, int>{
      for (final entry in amounts.entries)
        entry.key: entry.key == 'Makanan' ? allocatable : 0,
    };
    final result = PlanRebalancer.rebalance(
      allocatableIncome: allocatable,
      amounts: zeroed,
      lockedCategories: const {},
      changedCategory: 'Makanan',
      requestedAmount: allocatable + 500000,
    );
    expect(result.isLimited, isTrue);
    expect(result.message, PlanRebalancer.lockMessage);
    expect(result.amounts, zeroed);
  });

  test('mengubah porsi tabungan memperbarui Jatah Hari Ini dan estimasi target', () {
    final allocatable = PlanRebalancer.allocatableIncomeFor(baseOption);
    final amounts = PlanRebalancer.amountsFromOption(baseOption);
    final initial = PlanRebalancer.fromAmounts(
      allocatableIncome: allocatable,
      amounts: amounts,
      targetAmount: input.customGoalAmount,
    );
    expect(initial.targetEtaMonths, 5);
    final initialDaily = initial.dailyAllowance;

    final result = PlanRebalancer.rebalance(
      allocatableIncome: allocatable,
      amounts: initial.amounts,
      lockedCategories: const {},
      changedCategory: PlanRebalancer.savingCategory,
      requestedAmount: 4000000,
      targetAmount: input.customGoalAmount,
    );

    expect(result.savingAmount, 4000000);
    expect(result.targetEtaMonths, 3);
    expect(result.dailyAllowance, lessThan(initialDaily));
    expect(result.dailyAllowance, ((allocatable - 4000000) / 30).round());
    expect(result.totalAllocated, allocatable);

    final editedOption = PlanRebalancer.applyToOption(
      base: baseOption,
      result: result,
      input: input,
    );
    expect(editedOption.savingAmount, 4000000);
    expect(editedOption.dailyAllowance, result.dailyAllowance);
    expect(editedOption.customGoalEtaMonths, 3);
    expect(
      editedOption.categoryBudgets.values.fold<int>(0, (a, b) => a + b),
      result.spendingAmount,
    );
    expect(
      editedOption.fixedAmount +
          editedOption.variableAmount +
          editedOption.lifestyleAmount +
          editedOption.savingAmount,
      diagnosis.effectiveBaseIncome,
    );
  });

  test('reset ke saran AI mengembalikan seluruh bobot awal', () {
    final allocatable = PlanRebalancer.allocatableIncomeFor(baseOption);
    final initial = PlanRebalancer.fromAmounts(
      allocatableIncome: allocatable,
      amounts: PlanRebalancer.amountsFromOption(baseOption),
      targetAmount: input.customGoalAmount,
    );
    final changed = PlanRebalancer.rebalance(
      allocatableIncome: allocatable,
      amounts: initial.amounts,
      lockedCategories: const {},
      changedCategory: PlanRebalancer.savingCategory,
      requestedAmount: 4000000,
      targetAmount: input.customGoalAmount,
    );
    expect(changed.weights, isNot(initial.weights));

    final reset = PlanRebalancer.fromAmounts(
      allocatableIncome: allocatable,
      amounts: PlanRebalancer.amountsFromOption(baseOption),
      targetAmount: input.customGoalAmount,
    );
    expect(reset.amounts, initial.amounts);
    expect(reset.weights, initial.weights);
    expect(reset.dailyAllowance, initial.dailyAllowance);
    expect(reset.targetEtaMonths, initial.targetEtaMonths);
  });

  test('pembulatan Rupiah selalu pas tanpa selisih 1-100 dan rebalance bobot aman', () {
    const allocatable = 1000003;
    final amounts = <String, int>{
      'Makanan': 300001,
      'Transportasi': 250000,
      'Belanja': 200002,
      PlanRebalancer.savingCategory: 250000,
    };
    final result = PlanRebalancer.rebalanceByWeight(
      allocatableIncome: allocatable,
      amounts: amounts,
      lockedCategories: const {'Belanja'},
      changedCategory: 'Makanan',
      requestedWeight: 0.4,
      targetAmount: 5000000,
    );
    expect(result.totalAllocated, allocatable);
    expect(result.amounts['Belanja'], 200002);
    expect(result.amounts.values.every((value) => value >= 0), isTrue);
    expect(result.isLimited, isFalse);
  });

  test('rebalanceTotal mempertahankan pos terkunci dan total pemasukan baru', () {
    final allocatable = PlanRebalancer.allocatableIncomeFor(baseOption);
    final amounts = PlanRebalancer.amountsFromOption(baseOption);
    final lockedMakanan = amounts['Makanan']!;
    final result = PlanRebalancer.rebalanceTotal(
      allocatableIncome: allocatable + 2000000,
      amounts: amounts,
      lockedCategories: const {'Makanan'},
      targetAmount: input.customGoalAmount,
    );
    expect(result.amounts['Makanan'], lockedMakanan);
    expect(result.totalAllocated, allocatable + 2000000);
    expect(result.allocatableIncome, allocatable + 2000000);
    expect(result.isLimited, isFalse);
  });
}
