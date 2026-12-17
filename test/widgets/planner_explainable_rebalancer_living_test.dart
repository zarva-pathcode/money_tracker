import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/plan/screens/plan_screen.dart';
import 'package:money_tracker/features/planner/screens/financial_plan_result_screen.dart';
import 'package:money_tracker/features/planner/widgets/plan_allocation_editor_sheet.dart';
import 'package:money_tracker/features/planner/widgets/planner_ui_parts.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/financial_plan_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/services/financial_plan_storage_service.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';
import 'package:money_tracker/services/gateway_planner_service.dart';
import 'package:money_tracker/services/plan_rebalancer.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_hive_service.dart';

class _MemoryPlanStore implements FinancialPlanStore {
  final Map<String, dynamic> data = <String, dynamic>{};

  @override
  Future<void> delete(String key) async => data.remove(key);

  @override
  Future<dynamic> read(String key) async => data[key];

  @override
  Future<void> write(String key, Map<String, dynamic> value) async {
    data[key] = Map<String, dynamic>.from(value);
  }
}

class _StubPlannerAiService implements PlannerAiService {
  @override
  void cancel() {}

  @override
  Future<PlannerFollowUpResult> fetchFollowUp({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
  }) async {
    return const PlannerFollowUpSuccess(questions: <PlannerFollowUpQuestion>[]);
  }

  @override
  Future<PlannerGenerateResult> generatePlan({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
    required List<PlannerFollowUpAnswer> answers,
  }) async {
    return const PlannerGenerateFailure(
      code: 'OFFLINE',
      message: 'Stub',
    );
  }
}

const _baseInput = FinancialPlanCoreInput(
  monthlyIncome: 10000000,
  housingCost: 2000000,
  primaryGoal: PrimaryFinancialGoal.specificTarget,
  customGoalName: 'Laptop',
  customGoalAmount: 12000000,
  customGoalMonths: 12,
);

FinancialPlanOption _optionWithExplainability() {
  final base = FinancialPlannerEngine.generateStandardPlan(_baseInput).first;
  return base.copyWith(
    framework: const PlanFrameworkReference(
      code: 'ADAPTIVE_50_30_20',
      name: 'Adaptive 50/30/20',
      basis: 'Prinsip dasar pembagian arus kas 50/30/20.',
      whyItFits: 'Cocok dengan pemasukan tetap dan komitmen sewa.',
    ),
    tradeOff: 'Tabungan lebih lambat dibanding opsi agresif.',
    categoryRationales: const <String, String>{
      'Makanan': 'Porsi makan harian tetap terjaga.',
      'Transportasi': 'Biaya mobilitas rutin.',
    },
  );
}

FinancialPlanProfile _profileFrom(FinancialPlanOption option) {
  final diagnosis = FinancialPlannerEngine.calculateDiagnosis(_baseInput);
  return FinancialPlanProfile(
    id: 'plan-test',
    createdAt: DateTime(2026, 12, 17, 9),
    updatedAt: DateTime(2026, 12, 17, 9),
    input: _baseInput,
    diagnosis: diagnosis,
    options: [option],
    selectedOptionId: option.id,
    isAiPersonalized: true,
  );
}

Widget _wrap(
  Widget child, {
  FinancialPlanProvider? planner,
  PlanProvider? planProvider,
  BudgetProvider? budgetProvider,
  ExpenseProvider? expenseProvider,
  SettingsProvider? settings,
  bool largeText = true,
}) {
  final app = MaterialApp(
    theme: AppTheme.lightTheme,
    builder:
        (context, widget) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler:
                largeText
                    ? const TextScaler.linear(2.0)
                    : TextScaler.noScaling,
            disableAnimations: true,
          ),
          child: widget!,
        ),
    home: child,
  );
  if (expenseProvider == null &&
      budgetProvider == null &&
      planProvider == null &&
      settings == null &&
      planner == null) {
    return app;
  }
  return MultiProvider(
    providers: [
      if (expenseProvider != null)
        ChangeNotifierProvider<ExpenseProvider>.value(value: expenseProvider),
      if (budgetProvider != null)
        ChangeNotifierProvider<BudgetProvider>.value(value: budgetProvider),
      if (planProvider != null)
        ChangeNotifierProvider<PlanProvider>.value(value: planProvider),
      if (settings != null)
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
      if (planner != null)
        ChangeNotifierProvider<FinancialPlanProvider>.value(value: planner),
    ],
    child: app,
  );
}

void main() {
  testWidgets(
    'kartu rujukan, tradeOff, rationale tampil; data lama tanpa field baru tidak menampilkan blok kosong; aman di 320px + TextScaler 2.0',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final option = _optionWithExplainability();
      final planner = FinancialPlanProvider(
        storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
        aiService: _StubPlannerAiService(),
      );
      await tester.pumpWidget(
        _wrap(
          FinancialPlanResultScreen(
            key: UniqueKey(),
            profile: _profileFrom(option),
          ),
          planner: planner,
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('planner_manual_edit_button')),
        350,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('planner_framework_card')), findsOneWidget);
      expect(find.byKey(const Key('planner_framework_basis')), findsOneWidget);
      expect(find.byKey(const Key('planner_framework_why')), findsOneWidget);
      expect(find.byKey(const Key('planner_tradeoff_box')), findsOneWidget);
      expect(
        find.byKey(const Key('planner_category_rationale_Makanan')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Data lama: framework/tradeOff/rationales null/kosong harus tersembunyi.
      final oldOption = FinancialPlannerEngine.generateStandardPlan(
        _baseInput,
      ).first;
      await tester.pumpWidget(
        _wrap(
          FinancialPlanResultScreen(
            key: UniqueKey(),
            profile: _profileFrom(oldOption),
          ),
          planner: planner,
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('planner_manual_edit_button')),
        350,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('planner_framework_card')), findsNothing);
      expect(find.byKey(const Key('planner_tradeoff_box')), findsNothing);
      expect(
        find.byKey(const Key('planner_category_rationale_Makanan')),
        findsNothing,
      );
      expect(find.byKey(const Key('planner_manual_edit_button')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'editor Lock & Rebalance: semua pos lain terkunci memberi pesan, reset mengembalikan bobot awal, lock menjaga nominal, dan simpan menghasilkan opsi konsisten di 320px + TextScaler 2.0',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final option = _optionWithExplainability();
      final diagnosis = FinancialPlannerEngine.calculateDiagnosis(_baseInput);
      final initialAmounts = PlanRebalancer.amountsFromOption(option);
      PlanAllocationEditResult? result;

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder:
                (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      key: const Key('open_editor'),
                      onPressed: () async {
                        result = await showPlanAllocationEditorSheet(
                          context,
                          option: option,
                          input: _baseInput,
                          diagnosis: diagnosis,
                        );
                      },
                      child: const Text('Buka Editor'),
                    ),
                  ),
                ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('open_editor')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('planner_allocation_editor')), findsOneWidget);
      expect(find.byKey(const Key('planner_preview_daily')), findsOneWidget);
      expect(find.byKey(const Key('planner_preview_saving')), findsOneWidget);
      expect(find.byKey(const Key('planner_preview_target')), findsOneWidget);

      // Kunci semua pos lain lalu coba ubah Transportasi.
      final otherCategories =
          initialAmounts.keys.where((k) => k != 'Transportasi').toList();
      for (final category in otherCategories) {
        final lockFinder = find.byKey(Key('planner_lock_$category'));
        await tester.ensureVisible(lockFinder);
        await tester.pumpAndSettle();
        await tester.tap(lockFinder);
        await tester.pumpAndSettle();
      }
      final transportField = find.byKey(
        const Key('planner_amount_field_Transportasi'),
      );
      await tester.ensureVisible(transportField);
      await tester.pumpAndSettle();
      await tester.enterText(transportField, '5000000');
      await tester.pumpAndSettle();

      expect(find.text(PlanRebalancer.lockMessage), findsOneWidget);
      expect(
        tester.widget<TextField>(transportField).controller!.text,
        RupiahInputFormatter.formatDigits(initialAmounts['Transportasi']!),
      );

      // Reset ke saran AI.
      final resetFinder = find.byKey(
        const Key('planner_reset_allocation_button'),
      );
      await tester.ensureVisible(resetFinder);
      await tester.pumpAndSettle();
      await tester.tap(resetFinder);
      await tester.pumpAndSettle();
      expect(find.text(PlanRebalancer.lockMessage), findsNothing);
      expect(
        tester.widget<TextField>(transportField).controller!.text,
        RupiahInputFormatter.formatDigits(initialAmounts['Transportasi']!),
      );

      // Kunci Makanan, ubah Transportasi: preview live berubah dan Makanan tetap.
      final lockMakanan = find.byKey(const Key('planner_lock_Makanan'));
      await tester.ensureVisible(lockMakanan);
      await tester.pumpAndSettle();
      await tester.tap(lockMakanan);
      await tester.pumpAndSettle();

      String previewTargetText() {
        return tester
            .widgetList<Text>(
              find.descendant(
                of: find.byKey(const Key('planner_preview_target')),
                matching: find.byType(Text),
              ),
            )
            .map((t) => t.data ?? '')
            .join(' ');
      }

      final beforePreview = previewTargetText();
      await tester.ensureVisible(transportField);
      await tester.pumpAndSettle();
      await tester.enterText(transportField, '2000000');
      await tester.pumpAndSettle();

      expect(find.text(PlanRebalancer.lockMessage), findsNothing);
      expect(
        tester
            .widget<TextField>(
              find.byKey(const Key('planner_amount_field_Makanan')),
            )
            .controller!
            .text,
        RupiahInputFormatter.formatDigits(initialAmounts['Makanan']!),
      );
      expect(previewTargetText(), isNot(beforePreview));
      expect(
        tester.widget<TextField>(transportField).controller!.text,
        '2.000.000',
      );

      final saveFinder = find.byKey(const Key('planner_save_allocation_button'));
      await tester.ensureVisible(saveFinder);
      await tester.pumpAndSettle();
      await tester.tap(saveFinder);
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      final edited = result!;
      expect(edited.option.categoryBudgets['Transportasi'], 2000000);
      expect(edited.option.lockedCategories, contains('Makanan'));
      expect(edited.option.savingAmount, lessThan(option.savingAmount));
      expect(edited.rebalance.totalAllocated, 8000000);
      expect(
        edited.option.fixedAmount +
            edited.option.variableAmount +
            edited.option.lifestyleAmount +
            edited.option.savingAmount,
        10000000,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Living Plan dari halaman Rencana: Sesuaikan Rencana memperbarui activePlan, BudgetProvider, tanpa mengubah saldo tabungan/kas',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final hive = FakeHiveService();
      await hive.addExpense(
        Expense(
          id: 'tx-income-1',
          title: 'Gaji',
          amount: 10000000,
          date: DateTime(2026, 12, 1),
          category: 'Gaji',
          type: 'income',
        ),
      );
      await hive.addPlan(
        PlanItem(
          id: 'goal-laptop',
          title: 'Laptop',
          targetAmount: 5000000,
          currentAmount: 1500000,
          colorValue: 0xFF2563FF,
          iconCodePoint: 0xf109,
        ),
      );
      await hive.addBudget(
        BudgetItem(
          id: 'budget-makanan',
          category: 'Makanan',
          limitAmount: 1000000,
          threshold: 80,
        ),
      );

      final expenseProvider = ExpenseProvider(
        hiveService: hive,
        syncRecentWidget: false,
      );
      final budgetProvider = BudgetProvider(
        hiveService: hive,
        expenseProvider: expenseProvider,
        notify: ({required int id, required String title, required String body}) async {},
      );
      final planProvider = PlanProvider(hiveService: hive);
      final settings = SettingsProvider(
        hiveService: hive,
        notificationPermissionCheck: () async => true,
      );
      final planner = FinancialPlanProvider(
        storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
        aiService: _StubPlannerAiService(),
        onApplyCategoryBudgets: (budgets) async {
          for (final entry in budgets.entries) {
            if (entry.value <= 0) continue;
            final existing =
                budgetProvider.budgets
                    .where(
                      (b) =>
                          BudgetProvider.normalizeCategory(b.category) ==
                          BudgetProvider.normalizeCategory(entry.key),
                    )
                    .firstOrNull;
            if (existing != null) {
              await budgetProvider.updateBudget(
                BudgetItem(
                  id: existing.id,
                  category: existing.category,
                  limitAmount: entry.value.toDouble(),
                  threshold: existing.threshold,
                  granularity: 'monthly',
                ),
              );
            } else {
              await budgetProvider.addBudget(
                BudgetItem(
                  id: 'plan_${entry.key}_${DateTime.now().microsecondsSinceEpoch}',
                  category: entry.key,
                  limitAmount: entry.value.toDouble(),
                  threshold: 80,
                  granularity: 'monthly',
                ),
              );
            }
          }
        },
        onApplySavingsGoal: (input) async {
          await planProvider.syncFinancialPlannerGoal(input);
        },
      );

      final option = _optionWithExplainability();
      final profile = _profileFrom(option);
      await planner.applyPlan(profile, selectedOptionId: option.id);
      final beforeBudgetTotal = budgetProvider.totalBudget;
      final beforeAllowance = budgetProvider
          .getSmartDailyBudgetInfo(1)
          .globalDailyAllowance;
      final beforeExpenseCount = hive.getAllExpenses().length;
      final beforeCash = expenseProvider.availableCash;
      final beforeGoalCurrent = planProvider.plans.single.currentAmount;

      await tester.pumpWidget(
        _wrap(
          const PlanScreen(),
          expenseProvider: expenseProvider,
          budgetProvider: budgetProvider,
          planProvider: planProvider,
          settings: settings,
          planner: planner,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('planner_active_summary_card')), findsOneWidget);
      expect(find.byKey(const Key('planner_adjust_button')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('planner_adjust_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('planner_adjust_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('planner_allocation_editor')), findsOneWidget);
      expect(find.byKey(const Key('planner_comparison_card')), findsOneWidget);

      final incomeField = find.byKey(const Key('planner_income_field'));
      await tester.ensureVisible(incomeField);
      await tester.enterText(incomeField, '12000000');
      await tester.pumpAndSettle();
      expect(find.textContaining('Jatah Hari Ini:'), findsOneWidget);

      final transportField = find.byKey(
        const Key('planner_amount_field_Transportasi'),
      );
      await tester.ensureVisible(transportField);
      await tester.enterText(transportField, '2000000');
      await tester.pumpAndSettle();

      final saveFinder = find.byKey(const Key('planner_save_allocation_button'));
      await tester.ensureVisible(saveFinder);
      await tester.tap(saveFinder);
      await tester.pumpAndSettle();

      final active = planner.activePlan;
      expect(active, isNotNull);
      expect(active!.input.monthlyIncome, 12000000);
      final adjusted = active.selectedOption!;
      expect(adjusted.categoryBudgets['Transportasi'], 2000000);
      expect(budgetProvider.totalBudget, isNot(beforeBudgetTotal));
      expect(
        budgetProvider.budgets
            .firstWhere((b) => b.category == 'Transportasi')
            .limitAmount,
        2000000,
      );
      expect(
        budgetProvider.getSmartDailyBudgetInfo(1).globalDailyAllowance,
        isNot(beforeAllowance),
      );
      expect(hive.getAllExpenses().length, beforeExpenseCount);
      expect(expenseProvider.availableCash, beforeCash);
      expect(planProvider.plans.single.currentAmount, beforeGoalCurrent);
      expect(planProvider.plans.single.currentAmount, 1500000);
      expect(tester.takeException(), isNull);
    },
  );
}
