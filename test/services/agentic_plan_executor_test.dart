import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/ai/models/chat_action.dart';
import 'package:money_tracker/features/planner/models/planner_revision.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/models/subscription.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/financial_plan_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/subscription_provider.dart';
import 'package:money_tracker/services/agentic_plan_executor.dart';
import 'package:money_tracker/services/financial_plan_storage_service.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';
import 'package:money_tracker/services/gateway_planner_service.dart';
import 'package:money_tracker/services/notification_service.dart';
import 'package:money_tracker/services/subscription_reminder_service.dart';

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
    return const PlannerGenerateFailure(code: 'OFFLINE', message: 'Stub');
  }
}

class _Harness {
  _Harness({
    required this.hive,
    required this.expenseProvider,
    required this.budgetProvider,
    required this.planProvider,
    required this.subscriptionProvider,
    required this.planner,
    required this.executor,
    required this.clock,
  });

  final FakeHiveService hive;
  final ExpenseProvider expenseProvider;
  final BudgetProvider budgetProvider;
  final PlanProvider planProvider;
  final SubscriptionProvider subscriptionProvider;
  final FinancialPlanProvider planner;
  final AgenticPlanExecutor executor;
  final DateTime clock;
}

DateTime _clock() => DateTime(2026, 12, 17, 10);

Future<_Harness> _harness({
  bool addTransactions = true,
  bool addExistingKosSubscription = false,
}) async {
  final hive = FakeHiveService();
  if (addTransactions) {
    await hive.addExpense(
      Expense(
        id: 'income-1',
        title: 'Gaji',
        amount: 10000000,
        date: DateTime(2026, 12, 1, 8),
        category: 'Gaji',
        type: 'income',
      ),
    );
    await hive.addExpense(
      Expense(
        id: 'expense-1',
        title: 'Makan siang',
        amount: 25000,
        date: DateTime(2026, 12, 10, 12),
        category: 'Makanan',
        type: 'expense',
      ),
    );
  }
  if (addExistingKosSubscription) {
    await hive.saveSubscription(
      'sub-kos',
      Subscription(
        key: 'sub-kos',
        title: 'Kos',
        category: 'Tagihan',
        amount: 1000000,
        frequency: SubscriptionFrequency.monthly,
        nextDueDate: DateTime(2026, 12, 20),
        anchorDay: 1,
        anchorMonth: 12,
      ).toMap(),
    );
  }
  final expenseProvider = ExpenseProvider(
    hiveService: hive,
    syncRecentWidget: false,
  );
  final budgetProvider = BudgetProvider(
    hiveService: hive,
    expenseProvider: expenseProvider,
    now: _clock,
    notify:
        ({required int id, required String title, required String body}) async {},
  );
  final planProvider = PlanProvider(hiveService: hive);
  final reminder = SubscriptionReminderService(
    hiveService: hive,
    scheduleOneShot:
        ({
          required int id,
          required String title,
          required String body,
          required DateTime dateTime,
        }) async => NotificationScheduleResult.success,
    cancelScheduled: (_) async {},
    clock: _clock,
  );
  final subscriptionProvider = SubscriptionProvider(
    hiveService: hive,
    reminderService: reminder,
    clock: _clock,
  );
  await subscriptionProvider.load();
  final planner = FinancialPlanProvider(
    storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
    aiService: _StubPlannerAiService(),
    now: _clock,
  );
  await planner.ready;
  final executor = AgenticPlanExecutor(
    financialPlanProvider: planner,
    budgetProvider: budgetProvider,
    planProvider: planProvider,
    subscriptionProvider: subscriptionProvider,
    now: _clock,
  );
  return _Harness(
    hive: hive,
    expenseProvider: expenseProvider,
    budgetProvider: budgetProvider,
    planProvider: planProvider,
    subscriptionProvider: subscriptionProvider,
    planner: planner,
    executor: executor,
    clock: _clock(),
  );
}

AiPlannerOptionDraft _planDraft({String title = 'Rencana Seimbang'}) {
  return AiPlannerOptionDraft(
    id: 'balanced',
    name: title,
    tagline: 'Jaga arus kas dan tabungan',
    isRecommended: true,
    variableWeight: 0.45,
    lifestyleWeight: 0.15,
    savingWeight: 0.40,
    categoryWeights: const <String, double>{
      'Makanan': 0.50,
      'Transportasi': 0.25,
      'Lainnya': 0.25,
    },
    rationale: 'Seimbang untuk pemasukan tetap.',
    actionSteps: const <String>['Catat pengeluaran', 'Evaluasi mingguan'],
    framework: const PlanFrameworkReference(
      code: 'ADAPTIVE_50_30_20',
      name: 'Adaptasi Aturan 50/30/20',
      basis: 'Kebutuhan / Keinginan / Tabungan.',
      whyItFits: 'Cocok untuk arus kas positif.',
    ),
    tradeOff: 'Tabungan lebih lambat dibanding opsi agresif.',
    categoryRationales: const <String, String>{
      'Makanan': 'Porsi makan dominan.',
      'Transportasi': 'Biaya mobilitas rutin.',
      'Lainnya': 'Penyerap kebutuhan tak terduga.',
    },
  );
}

ChatProposePlanAction _planAction({
  String goalName = 'Beli Laptop',
  List<ChatRecurringSuggestion>? recurring,
}) {
  return ChatProposePlanAction(
    summary: 'Rencana keuangan untuk ${goalName.toLowerCase()}.',
    inferredProfile: ChatInferredProfile(
      monthlyIncome: 5000000,
      incomeType: 'fixed',
      fixedObligations: 1600000,
      customGoal: ChatCustomGoal(
        name: goalName,
        targetAmount: 10000000,
        targetMonths: 24,
      ),
      recurringSuggestions:
          recurring ??
          const <ChatRecurringSuggestion>[
            ChatRecurringSuggestion(name: 'Kos', amount: 1000000, billingDay: 1),
            ChatRecurringSuggestion(
              name: 'Cicilan motor',
              amount: 600000,
              billingDay: 5,
            ),
            ChatRecurringSuggestion(
              name: 'Spotify',
              amount: 54990,
              billingDay: 20,
            ),
          ],
    ),
    planOption: _planDraft(),
    assumptions: const <String>['Pengeluaran makan diasumsikan wajar.'],
  );
}

const _revisionInput = FinancialPlanCoreInput(
  monthlyIncome: 8000000,
  housingCost: 2000000,
  primaryGoal: PrimaryFinancialGoal.specificTarget,
  customGoalName: 'Laptop',
  customGoalAmount: 10000000,
  customGoalMonths: 12,
);

FinancialPlanProfile _activeRevisionProfile() {
  final option = FinancialPlannerEngine.generateStandardPlan(_revisionInput)
      .first
      .copyWith(lockedCategories: const <String>{'Tagihan'});
  return FinancialPlanProfile(
    id: 'plan-existing',
    createdAt: DateTime(2026, 12, 10, 9),
    updatedAt: DateTime(2026, 12, 10, 9),
    input: _revisionInput,
    diagnosis: FinancialPlannerEngine.calculateDiagnosis(_revisionInput),
    options: <FinancialPlanOption>[option],
    selectedOptionId: option.id,
    isAiPersonalized: true,
    lockedCategories: const <String>{'Tagihan'},
  );
}

AiPlannerOptionDraft _revisionDraft({
  double hiburanWeight = 0.05,
  double makananWeight = 0.50,
}) {
  return AiPlannerOptionDraft(
    id: 'balanced',
    name: 'Rencana Seimbang Revisi',
    tagline: 'Hiburan lebih hemat untuk makan.',
    variableWeight: 0.55,
    lifestyleWeight: 0.20,
    savingWeight: 0.25,
    categoryWeights: <String, double>{
      'Makanan': makananWeight,
      'Transportasi': 0.18,
      'Belanja': 0.10,
      'Hiburan': hiburanWeight,
      'Tagihan': 0.08,
      'Kesehatan': 0.04,
      'Lainnya': 0.05,
    },
    rationale: 'Menyesuaikan sanggahan.',
    actionSteps: const <String>['Kurangi hiburan', 'Catat makan harian'],
    framework: const PlanFrameworkReference(
      code: 'ADAPTIVE_50_30_20',
      name: 'Adaptasi Aturan 50/30/20',
      basis: 'Kebutuhan / Keinginan / Tabungan.',
      whyItFits: 'Cocok untuk sanggahan hiburan.',
    ),
    tradeOff: 'Ruang hiburan lebih sempit.',
    categoryRationales: const <String, String>{
      'Makanan': 'Porsi makan dinaikkan.',
      'Hiburan': 'Hiburan dikurangi.',
    },
  );
}

ChatProposeRevisionAction _revisionAction({
  String goalName = 'Laptop',
  int targetAmount = 12000000,
  int? targetMonths = 18,
  bool includeCustomGoalUpdate = true,
  List<ChatRecurringSuggestion> recurring = const <ChatRecurringSuggestion>[],
}) {
  return ChatProposeRevisionAction(
    summary: 'Mengurangi hiburan untuk menambah makan.',
    revisedOption: _revisionDraft(),
    revisionExplanation: const PlannerRevisionExplanation(
      acknowledgedFeedback: 'Sanggahan hiburan dipahami.',
      changesMade: <String>['Hiburan diturunkan.', 'Makanan dinaikkan.'],
      tradeOffImpact: 'Ruang hiburan lebih sempit.',
      constraintNote: 'Tagihan tetap dijaga.',
    ),
    respectedLockedCategories: const <String>{'Tagihan'},
    customGoalUpdate:
        includeCustomGoalUpdate
            ? ChatCustomGoal(
              name: goalName,
              targetAmount: targetAmount,
              targetMonths: targetMonths,
            )
            : null,
    recurringSuggestions: recurring,
  );
}

void main() {
  group('AgenticPlanExecutor — propose_plan', () {
    test(
      'eksekusi atomik: activePlan, budget/Jatah Hari Ini, target baru saldo 0, recurring terpilih saja, anti-duplikat, kas & transaksi utuh',
      () async {
        final h = await _harness(addExistingKosSubscription: true);
        await h.budgetProvider.addBudget(
          BudgetItemLike.make(
            id: 'budget-makanan',
            category: 'Makanan',
            limit: 500000,
          ),
        );
        final beforeDaily =
            h.budgetProvider.getSmartDailyBudgetInfo(1).globalDailyAllowance;
        final beforeExpenses = h.expenseProvider.allExpenses.length;
        final beforeCash = h.expenseProvider.availableCash;

        final action = _planAction();
        final result = await h.executor.executeProposal(
          action: action,
          selectedRecurringSuggestions: const <ChatRecurringSuggestion>[
            ChatRecurringSuggestion(name: 'Kos', amount: 1000000, billingDay: 1),
            ChatRecurringSuggestion(
              name: 'Cicilan motor',
              amount: 600000,
              billingDay: 5,
            ),
          ],
        );

        final active = h.planner.activePlan;
        expect(active, isNotNull);
        final option = active!.selectedOption!;
        expect(option.name, 'Rencana Seimbang');
        expect(option.fixedAmount, 1600000);
        expect(option.savingAmount, 1360000);
        expect(option.dailyAllowance, 68000);
        expect(option.categoryBudgets['Makanan'], 1020000);
        expect(option.framework?.name, 'Adaptasi Aturan 50/30/20');
        expect(option.tradeOff, isNotEmpty);
        expect(option.categoryRationales['Makanan'], 'Porsi makan dominan.');
        expect(option.actionSteps, isNotEmpty);

        final budgetMakanan = h.budgetProvider.budgets.firstWhere(
          (b) => b.category == 'Makanan',
        );
        expect(budgetMakanan.id, 'budget-makanan');
        expect(budgetMakanan.limitAmount, 1020000);
        expect(
          h.budgetProvider.budgets.firstWhere((b) => b.category == 'Transportasi').limitAmount,
          510000,
        );
        expect(
          h.budgetProvider.budgets.firstWhere((b) => b.category == 'Lainnya').limitAmount,
          510000,
        );
        final afterDaily =
            h.budgetProvider.getSmartDailyBudgetInfo(1).globalDailyAllowance;
        expect(afterDaily, isNot(beforeDaily));
        expect(afterDaily, greaterThan(beforeDaily));

        final goals = h.planProvider.plans;
        expect(goals, hasLength(1));
        expect(goals.single.title, 'Beli Laptop');
        expect(goals.single.targetAmount, 10000000);
        expect(goals.single.currentAmount, 0);
        expect(goals.single.targetDate, isNotNull);

        final subscriptions = h.subscriptionProvider.subscriptions;
        expect(subscriptions.map((s) => s.title), ['Kos', 'Cicilan motor']);
        expect(
          subscriptions.any((s) => s.title == 'Spotify'),
          isFalse,
        );
        expect(result.createdRecurringIds, hasLength(1));
        expect(result.duplicateRecurringTitles, contains('Kos'));
        expect(result.dailyAllowance, 68000);
        expect(result.summaryLines.join('\n'), contains('Beli Laptop'));
        expect(result.summaryLines.join('\n'), contains('Rp 0'));

        expect(h.expenseProvider.allExpenses.length, beforeExpenses);
        expect(h.expenseProvider.availableCash, beforeCash);
        expect(h.hive.getAllExpenses().length, beforeExpenses);
        expect(
          h.hive.getAllPlans().every((p) => p.currentAmount == 0),
          isTrue,
        );

        // Eksekusi ulang: target tidak duplikat, langganan yang sudah ada dilewati.
        final second = await h.executor.executeProposal(
          action: action,
          selectedRecurringSuggestions: const <ChatRecurringSuggestion>[
            ChatRecurringSuggestion(
              name: 'Cicilan motor',
              amount: 600000,
              billingDay: 5,
            ),
          ],
        );
        expect(h.planProvider.plans, hasLength(1));
        expect(h.subscriptionProvider.subscriptions, hasLength(2));
        expect(second.createdGoalId, isNull);
        expect(second.createdRecurringIds, isEmpty);
        expect(second.duplicateRecurringTitles, contains('Cicilan motor'));
        expect(h.expenseProvider.allExpenses.length, beforeExpenses);
        expect(h.expenseProvider.availableCash, beforeCash);
      },
    );
  });

  group('AgenticPlanExecutor — propose_revision', () {
    test(
      'mempertahankan lockedCategories, memperbarui activePlan + budget, dan memperbarui target tanpa menyentuh saldo',
      () async {
        final h = await _harness();
        final existingProfile = _activeRevisionProfile();
        await h.planner.saveActiveProfile(existingProfile);
        final beforeOption = existingProfile.selectedOption!;
        final beforeTagihan = beforeOption.categoryBudgets['Tagihan']!;
        final beforeExpenses = h.expenseProvider.allExpenses.length;
        final beforeCash = h.expenseProvider.availableCash;
        await h.budgetProvider.addBudget(
          BudgetItemLike.make(
            id: 'budget-tagihan',
            category: 'Tagihan',
            limit: beforeTagihan.toDouble(),
          ),
        );
        await h.planProvider.addPlan(
          PlanItem(
            id: 'goal-laptop',
            title: 'Laptop',
            targetAmount: 10000000,
            currentAmount: 1500000,
            colorValue: 0xFF2563FF,
            iconCodePoint: 0xf109,
            targetDate: DateTime(2027, 12, 17),
          ),
        );

        final hydration = AgenticPlanExecutor.hydrateProposal(
          _revisionAction(),
          activePlan: existingProfile,
        );
        expect(hydration.diff, isNotNull);
        final tagihanDiff = hydration.diff!.categoryFor('Tagihan');
        expect(tagihanDiff?.isLocked, isTrue);
        expect(tagihanDiff?.deltaAmount, 0);

        final result = await h.executor.executeProposal(
          action: _revisionAction(),
        );

        final active = h.planner.activePlan!;
        final revised = active.selectedOption!;
        expect(active.id, 'plan-existing');
        expect(revised.name, 'Rencana Seimbang Revisi');
        expect(revised.categoryBudgets['Tagihan'], beforeTagihan);
        expect(revised.lockedCategories, contains('Tagihan'));
        expect(revised.savingAmount, lessThan(beforeOption.savingAmount));
        expect(active.input.customGoalAmount, 12000000);
        expect(active.diagnosis.disposableIncome, 6000000);

        final tagihanBudget = h.budgetProvider.budgets.firstWhere(
          (b) => b.category == 'Tagihan',
        );
        expect(tagihanBudget.limitAmount, beforeTagihan.toDouble());
        final makananBudget = h.budgetProvider.budgets.firstWhere(
          (b) => b.category == 'Makanan',
        );
        expect(
          makananBudget.limitAmount,
          revised.categoryBudgets['Makanan']!.toDouble(),
        );

        final goals = h.planProvider.plans;
        expect(goals, hasLength(1));
        expect(goals.single.title, 'Laptop');
        expect(goals.single.targetAmount, 12000000);
        expect(goals.single.currentAmount, 1500000);
        expect(goals.single.targetDate, isNotNull);
        expect(result.createdGoalId, isNull);
        expect(h.expenseProvider.allExpenses.length, beforeExpenses);
        expect(h.expenseProvider.availableCash, beforeCash);
      },
    );
  });

  group('AgenticPlanExecutor — propose_revision (lanjutan)', () {
    test(
      'revisi tanpa customGoalUpdate tidak membuat/mengubah target tabungan',
      () async {
        final h = await _harness();
        final profile = _activeRevisionProfile();
        await h.planner.saveActiveProfile(profile);
        final beforeExpenses = h.expenseProvider.allExpenses.length;
        final beforeCash = h.expenseProvider.availableCash;

        final receipt = await h.executor.executeProposal(
          action: _revisionAction(includeCustomGoalUpdate: false),
        );

        expect(h.planProvider.plans, isEmpty);
        expect(receipt.createdGoalId, isNull);
        expect(receipt.previousGoalState, isNull);
        expect(h.planner.activePlan?.input.customGoalAmount, 10000000);
        expect(
          h.planner.activePlan?.selectedOption?.lockedCategories,
          contains('Tagihan'),
        );
        expect(h.expenseProvider.allExpenses.length, beforeExpenses);
        expect(h.expenseProvider.availableCash, beforeCash);
      },
    );
  });

  group('AgenticPlanExecutor — rollback', () {
    test(
      'rollback normal mengembalikan activePlan, budget, menghapus target baru saldo 0 dan hanya recurring baru',
      () async {
        final h = await _harness(addExistingKosSubscription: true);
        final previousProfile = _activeRevisionProfile();
        await h.planner.saveActiveProfile(previousProfile);
        await h.budgetProvider.addBudget(
          BudgetItemLike.make(
            id: 'old-budget',
            category: 'Makanan',
            limit: 400000,
          ),
        );
        await h.budgetProvider.addBudget(
          BudgetItemLike.make(
            id: 'old-budget-2',
            category: 'Hiburan',
            limit: 100000,
          ),
        );
        await h.planProvider.addPlan(
          PlanItem(
            id: 'goal-darurat',
            title: 'Dana Darurat',
            targetAmount: 6000000,
            currentAmount: 500000,
            colorValue: 0xFF10B981,
            iconCodePoint: 0xf109,
          ),
        );
        final beforeExpenses = h.expenseProvider.allExpenses.length;
        final beforeCash = h.expenseProvider.availableCash;
        final beforeBudgets = h.budgetProvider.budgets
            .map((b) => '${b.id}:${b.category}:${b.limitAmount}')
            .toList();

        final receipt = await h.executor.executeProposal(
          action: _planAction(),
          selectedRecurringSuggestions: const <ChatRecurringSuggestion>[
            ChatRecurringSuggestion(
              name: 'Cicilan motor',
              amount: 600000,
              billingDay: 5,
            ),
          ],
        );
        expect(h.planner.activePlan?.id, isNot('plan-existing'));
        expect(h.planProvider.plans, hasLength(2));
        expect(h.subscriptionProvider.subscriptions, hasLength(2));

        final rolledBack = await h.executor.rollbackExecution(receipt);

        expect(rolledBack.rollbackNotes, isEmpty);
        expect(h.planner.activePlan?.id, 'plan-existing');
        expect(
          h.planner.activePlan?.selectedOption?.name,
          previousProfile.selectedOption?.name,
        );
        expect(
          h.budgetProvider.budgets
              .map((b) => '${b.id}:${b.category}:${b.limitAmount}')
              .toList(),
          beforeBudgets,
        );
        expect(
          h.budgetProvider.getSmartDailyBudgetInfo(1).globalDailyAllowance,
          greaterThan(0),
        );
        final goals = h.planProvider.plans;
        expect(goals, hasLength(1));
        expect(goals.single.id, 'goal-darurat');
        expect(goals.single.currentAmount, 500000);
        expect(
          h.subscriptionProvider.subscriptions.map((s) => s.title),
          ['Kos'],
        );
        expect(h.expenseProvider.allExpenses.length, beforeExpenses);
        expect(h.expenseProvider.availableCash, beforeCash);
      },
    );

    test(
      'pengaman saldo: target baru yang sudah berisi setoran dipertahankan saat rollback disertai catatan',
      () async {
        final h = await _harness();
        final beforeBudgets = h.budgetProvider.budgets
            .map((b) => '${b.id}:${b.category}:${b.limitAmount}')
            .toList();
        final receipt = await h.executor.executeProposal(
          action: _planAction(),
          selectedRecurringSuggestions: const <ChatRecurringSuggestion>[],
        );
        expect(h.planner.activePlan, isNotNull);
        final goal = h.planProvider.plans.single;
        expect(goal.title, 'Beli Laptop');
        expect(goal.currentAmount, 0);

        await h.planProvider.depositToPlan(
          goal.id,
          250000,
          expenseProvider: h.expenseProvider,
        );
        final afterDepositGoal = h.planProvider.plans.single;
        expect(afterDepositGoal.currentAmount, 250000);

        final rolledBack = await h.executor.rollbackExecution(receipt);

        expect(h.planner.activePlan, isNull);
        expect(
          h.budgetProvider.budgets
              .map((b) => '${b.id}:${b.category}:${b.limitAmount}')
              .toList(),
          beforeBudgets,
        );
        expect(rolledBack.rollbackNotes, isNotEmpty);
        expect(rolledBack.rollbackNotes.join(' '), contains('Beli Laptop'));
        final retained = h.planProvider.plans.single;
        expect(retained.title, 'Beli Laptop');
        expect(retained.currentAmount, 250000);
        expect(h.expenseProvider.availableCash, lessThan(10000000));
      },
    );

    test(
      'rollback revisi mengembalikan targetAmount/deadline target lama tanpa menyentuh currentAmount',
      () async {
        final h = await _harness();
        final profile = _activeRevisionProfile();
        await h.planner.saveActiveProfile(profile);
        await h.planProvider.addPlan(
          PlanItem(
            id: 'goal-laptop',
            title: 'Laptop',
            targetAmount: 10000000,
            currentAmount: 1500000,
            colorValue: 0xFF2563FF,
            iconCodePoint: 0xf109,
            targetDate: DateTime(2027, 12, 17),
          ),
        );
        final originalTargetDate = h.planProvider.plans.single.targetDate;

        final receipt = await h.executor.executeProposal(
          action: _revisionAction(),
        );
        expect(h.planProvider.plans.single.targetAmount, 12000000);
        expect(h.planProvider.plans.single.currentAmount, 1500000);

        await h.executor.rollbackExecution(receipt);

        final restored = h.planProvider.plans.single;
        expect(restored.targetAmount, 10000000);
        expect(restored.currentAmount, 1500000);
        expect(restored.targetDate, originalTargetDate);
        expect(h.planner.activePlan?.id, 'plan-existing');
        expect(h.planner.activePlan?.input.customGoalAmount, 10000000);
      },
    );
  });
}

class BudgetItemLike {
  static BudgetItem make({
    required String id,
    required String category,
    required double limit,
  }) {
    return BudgetItem(
      id: id,
      category: category,
      limitAmount: limit,
      threshold: 80,
      granularity: 'monthly',
    );
  }
}
