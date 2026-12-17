import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/ai/models/chat_action.dart';
import 'package:money_tracker/features/ai/screens/ai_assistant_screen.dart';
import 'package:money_tracker/features/planner/models/planner_revision.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/providers/ai_chat_provider.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/byok_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/financial_plan_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/providers/subscription_provider.dart';
import 'package:money_tracker/services/agentic_plan_executor.dart';
import 'package:money_tracker/services/byok_storage_service.dart';
import 'package:money_tracker/services/financial_plan_storage_service.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';
import 'package:money_tracker/services/gateway_planner_service.dart';
import 'package:money_tracker/services/notification_service.dart';
import 'package:money_tracker/services/subscription_reminder_service.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_ai_service.dart';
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

class _MemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<void> delete(String key) async => _values.remove(key);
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

DateTime _clock() => DateTime(2026, 12, 17, 10);

class _WidgetHarness {
  _WidgetHarness({
    required this.hive,
    required this.fakeAi,
    required this.chat,
    required this.planner,
    required this.budgetProvider,
    required this.planProvider,
    required this.subscriptionProvider,
    required this.expenseProvider,
    required this.settings,
  });

  final FakeHiveService hive;
  final FakeAiService fakeAi;
  final AiChatProvider chat;
  final FinancialPlanProvider planner;
  final BudgetProvider budgetProvider;
  final PlanProvider planProvider;
  final SubscriptionProvider subscriptionProvider;
  final ExpenseProvider expenseProvider;
  final SettingsProvider settings;
}

Future<_WidgetHarness> _createHarness({
  bool addTransactions = true,
  bool withActivePlan = false,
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
  if (withActivePlan) {
    final option = FinancialPlannerEngine.generateStandardPlan(
      _revisionInput,
    ).first.copyWith(lockedCategories: const <String>{'Tagihan'});
    await planner.saveActiveProfile(
      FinancialPlanProfile(
        id: 'plan-existing',
        createdAt: DateTime(2026, 12, 10, 9),
        updatedAt: DateTime(2026, 12, 10, 9),
        input: _revisionInput,
        diagnosis: FinancialPlannerEngine.calculateDiagnosis(_revisionInput),
        options: <FinancialPlanOption>[option],
        selectedOptionId: option.id,
        isAiPersonalized: true,
        lockedCategories: const <String>{'Tagihan'},
      ),
    );
  }
  final fakeAi = FakeAiService();
  final chat = AiChatProvider(aiService: fakeAi);
  final settings = SettingsProvider(hiveService: hive);
  return _WidgetHarness(
    hive: hive,
    fakeAi: fakeAi,
    chat: chat,
    planner: planner,
    budgetProvider: budgetProvider,
    planProvider: planProvider,
    subscriptionProvider: subscriptionProvider,
    expenseProvider: expenseProvider,
    settings: settings,
  );
}

Widget _buildApp(_WidgetHarness h) {
  final executor = AgenticPlanExecutor(
    financialPlanProvider: h.planner,
    budgetProvider: h.budgetProvider,
    planProvider: h.planProvider,
    subscriptionProvider: h.subscriptionProvider,
    now: _clock,
  );
  final byok = ByokProvider(
    storage: ByokStorageService(store: _MemorySecureStore()),
  );
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsProvider>.value(value: h.settings),
      ChangeNotifierProvider<ByokProvider>.value(value: byok),
      ChangeNotifierProvider<AiChatProvider>.value(value: h.chat),
      ChangeNotifierProvider<FinancialPlanProvider>.value(value: h.planner),
      ChangeNotifierProvider<BudgetProvider>.value(value: h.budgetProvider),
      ChangeNotifierProvider<PlanProvider>.value(value: h.planProvider),
      ChangeNotifierProvider<SubscriptionProvider>.value(
        value: h.subscriptionProvider,
      ),
      ChangeNotifierProvider<ExpenseProvider>.value(value: h.expenseProvider),
      Provider<AgenticPlanExecutor>.value(value: executor),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: const AiAssistantScreen(),
      builder:
          (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2.0),
              disableAnimations: true,
            ),
            child: child!,
          ),
    ),
  );
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _sendPrompt(WidgetTester tester, String prompt) async {
  final input = find.byKey(const Key('ai_input_field'));
  await tester.ensureVisible(input);
  await tester.pumpAndSettle();
  await tester.enterText(input, prompt);
  await tester.pump();
  await tester.tap(find.byKey(const Key('ai_send_button')));
  await tester.pump();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Map<String, dynamic> _planOptionJson() => <String, dynamic>{
  'id': 'balanced',
  'title': 'Rencana Seimbang',
  'subtitle': 'Jaga arus kas dan tabungan',
  'isRecommended': true,
  'rationale': 'Pilihan seimbang untuk pemasukan tetap.',
  'framework': <String, dynamic>{
    'code': 'ADAPTIVE_50_30_20',
    'name': 'Adaptasi Aturan 50/30/20',
    'basis': 'Kebutuhan / Keinginan / Tabungan.',
    'whyItFits': 'Cocok untuk arus kas positif.',
  },
  'tradeOff': 'Target tabungan lebih lambat dibanding opsi agresif.',
  'categoryRationales': <String, String>{
    'Makanan': 'Porsi makan dominan.',
    'Transportasi': 'Biaya mobilitas rutin.',
    'Lainnya': 'Penyerap kebutuhan tak terduga.',
  },
  'variableWeight': 0.45,
  'lifestyleWeight': 0.15,
  'savingWeight': 0.40,
  'categoryWeights': <String, double>{
    'Makanan': 0.50,
    'Transportasi': 0.25,
    'Lainnya': 0.25,
  },
  'actionSteps': <String>['Catat pengeluaran', 'Evaluasi mingguan'],
};

ChatAction _planAction({String goalName = 'Beli Laptop'}) {
  return ChatProposePlanAction(
    summary: 'Rencana menabung laptop 10 juta.',
    inferredProfile: ChatInferredProfile(
      monthlyIncome: 5000000,
      incomeType: 'fixed',
      fixedObligations: 1600000,
      customGoal: ChatCustomGoal(
        name: goalName,
        targetAmount: 10000000,
        targetMonths: 24,
      ),
      recurringSuggestions: const <ChatRecurringSuggestion>[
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
    planOption: AiPlannerOptionDraft.fromJson(_planOptionJson()),
    assumptions: const <String>['Pengeluaran makan diasumsikan wajar.'],
  );
}

ChatAction _askUserAction() {
  return ChatAction.fromJson(<String, dynamic>{
    'type': 'ask_user',
    'questions': <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'q1',
        'question': 'Berapa perkiraan pemasukan bulananmu?',
        'type': 'single_choice',
        'options': <String>[
          'Di bawah Rp 3 juta',
          'Rp 3-5 juta',
          'Rp 5-10 juta',
        ],
        'allowOther': true,
        'helperText': 'Pilih kisaran terdekat.',
      },
    ],
  });
}

const _revisionInput = FinancialPlanCoreInput(
  monthlyIncome: 8000000,
  housingCost: 2000000,
  primaryGoal: PrimaryFinancialGoal.specificTarget,
  customGoalName: 'Laptop',
  customGoalAmount: 10000000,
  customGoalMonths: 12,
);

ChatAction _revisionAction() {
  final draft = AiPlannerOptionDraft(
    id: 'balanced',
    name: 'Rencana Seimbang Revisi',
    tagline: 'Hiburan lebih hemat untuk makan.',
    variableWeight: 0.55,
    lifestyleWeight: 0.20,
    savingWeight: 0.25,
    categoryWeights: const <String, double>{
      'Makanan': 0.48,
      'Transportasi': 0.18,
      'Belanja': 0.12,
      'Hiburan': 0.05,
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
  return ChatProposeRevisionAction(
    summary: 'Mengurangi hiburan untuk menambah makan.',
    revisedOption: draft,
    revisionExplanation: const PlannerRevisionExplanation(
      acknowledgedFeedback: 'Sanggahan hiburan dipahami.',
      changesMade: <String>['Hiburan diturunkan.', 'Makanan dinaikkan.'],
      tradeOffImpact: 'Ruang hiburan lebih sempit.',
      constraintNote: 'Tagihan tetap dijaga karena dikunci.',
    ),
    respectedLockedCategories: const <String>{'Tagihan'},
    customGoalUpdate: const ChatCustomGoal(
      name: 'Laptop',
      targetAmount: 12000000,
      targetMonths: 18,
    ),
  );
}

AiChatSuccess _successWith(ChatAction action, {String reply = 'Baik.'}) {
  return AiChatSuccess(reply: reply, action: action);
}

void main() {
  group('AiAssistantScreen agentic', () {
    testWidgets(
      'ask_user: render chip, pilih opsi, Kirim Jawaban mengirim chat dan menandai kartu terjawab (320px + TextScaler 2.0)',
      (tester) async {
        _setViewport(tester, const Size(320, 900));
        final h = await _createHarness();
        await tester.pumpWidget(_buildApp(h));
        await tester.pumpAndSettle();

        await _sendPrompt(tester, 'Aturin keuangan aku buat beli laptop 10 juta');
        h.fakeAi.completeLast(
          _successWith(
            _askUserAction(),
            reply: 'Kira-kira berapa pemasukan bulananmu?',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('ai_ask_user_card')), findsOneWidget);
        expect(
          find.text('Berapa perkiraan pemasukan bulananmu?'),
          findsOneWidget,
        );
        expect(find.text('Pilih kisaran terdekat.'), findsOneWidget);
        expect(find.byKey(const Key('ai_ask_option_q1_Rp 5-10 juta')), findsOneWidget);
        expect(tester.takeException(), isNull);

        await _tapVisible(
          tester,
          find.byKey(const Key('ai_ask_option_q1_Rp 5-10 juta')),
        );
        await _tapVisible(tester, find.byKey(const Key('ai_ask_submit_button')));

        expect(h.fakeAi.requests, hasLength(2));
        expect(h.fakeAi.requests.last.message, contains('Rp 5-10 juta'));
        final askMessage = h.chat.history.firstWhere(
          (m) => m.action is ChatAskUserAction,
        );
        expect(askMessage.answeredQuestions, isTrue);
        expect(
          find.byKey(const Key('ai_ask_user_answered')),
          findsOneWidget,
        );

        h.fakeAi.completeLast(
          const AiChatSuccess(
            reply: 'Siap, pemasukanmu Rp 5-10 juta.',
            action: ChatAnswerOnlyAction(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('ai_ask_user_answered')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'propose_plan: nominal deterministik, uncheck recurring, Ubah Manual, Setujui & Jalankan, lalu Batalkan Perubahan (320px + TextScaler 2.0)',
      (tester) async {
        _setViewport(tester, const Size(320, 900));
        final h = await _createHarness();
        await h.budgetProvider.addBudget(
          BudgetItem(
            id: 'budget-makanan',
            category: 'Makanan',
            limitAmount: 500000,
            threshold: 80,
            granularity: 'monthly',
          ),
        );
        final beforeDaily =
            h.budgetProvider.getSmartDailyBudgetInfo(1).globalDailyAllowance;
        final beforeExpenses = h.expenseProvider.allExpenses.length;
        final beforeCash = h.expenseProvider.availableCash;

        await tester.pumpWidget(_buildApp(h));
        await tester.pumpAndSettle();

        await _sendPrompt(
          tester,
          'Gaji saya 5 juta, kos 1 juta, cicilan motor 600 ribu, mau nabung beli laptop 10 juta.',
        );
        h.fakeAi.completeLast(
          _successWith(
            _planAction(),
            reply:
                'Tinjau pratinjau rencana lalu tekan Setujui & Jalankan.',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('ai_proposal_card')), findsOneWidget);
        expect(find.text('Menunggu Persetujuan'), findsOneWidget);
        expect(find.text('Rencana menabung laptop 10 juta.'), findsOneWidget);
        expect(find.text('Rp 68.000/hari'), findsOneWidget);
        expect(find.text('Rp 1.360.000/bulan'), findsOneWidget);
        expect(find.text('8 bulan'), findsOneWidget);
        // Nominal Rupiah deterministik tanpa double-count fixed obligations.
        expect(find.text('Rp 1.020.000'), findsOneWidget);
        expect(find.text('Rp 510.000'), findsNWidgets(2));
        expect(find.text('Rp 0 / Rp 10.000.000'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Uncheck satu tagihan rutin (Cicilan motor).
        final recurring1 = find.byKey(const Key('ai_recurring_1'));
        await tester.ensureVisible(recurring1);
        await tester.pumpAndSettle();
        expect(tester.widget<Checkbox>(recurring1).value, isTrue);
        await tester.tap(recurring1);
        await tester.pump();
        expect(tester.widget<Checkbox>(recurring1).value, isFalse);

        // Ubah Manual -> ubah Makanan menjadi Rp 1.200.000 -> simpan.
        await _tapVisible(
          tester,
          find.byKey(const Key('ai_proposal_manual_button')),
        );
        expect(find.byKey(const Key('planner_allocation_editor')), findsOneWidget);
        final amountField = find.byKey(
          const Key('planner_amount_field_Makanan'),
        );
        await tester.ensureVisible(amountField);
        await tester.pumpAndSettle();
        await tester.enterText(amountField, '1200000');
        await tester.pumpAndSettle();
        await _tapVisible(
          tester,
          find.byKey(const Key('planner_save_allocation_button')),
        );
        expect(find.byKey(const Key('planner_allocation_editor')), findsNothing);
        expect(find.text('Rp 1.200.000'), findsWidgets);

        // Setujui & Jalankan.
        await _tapVisible(
          tester,
          find.byKey(const Key('ai_proposal_approve_button')),
        );
        expect(find.text('Sudah Diterapkan'), findsOneWidget);
        expect(find.byKey(const Key('ai_proposal_receipt')), findsOneWidget);
        expect(h.planner.activePlan, isNotNull);
        expect(h.planner.activePlan!.selectedOption!.categoryBudgets['Makanan'], 1200000);
        final goal = h.planProvider.plans.single;
        expect(goal.title, 'Beli Laptop');
        expect(goal.currentAmount, 0);
        expect(
          h.subscriptionProvider.subscriptions.map((s) => s.title),
          containsAll(<String>['Kos', 'Spotify']),
        );
        expect(
          h.subscriptionProvider.subscriptions.any(
            (s) => s.title == 'Cicilan motor',
          ),
          isFalse,
        );
        expect(h.expenseProvider.allExpenses.length, beforeExpenses);
        expect(h.expenseProvider.availableCash, beforeCash);
        expect(
          h.budgetProvider.getSmartDailyBudgetInfo(1).globalDailyAllowance,
          isNot(beforeDaily),
        );

        // Batalkan Perubahan dengan konfirmasi.
        await _tapVisible(
          tester,
          find.byKey(const Key('ai_proposal_rollback_button')),
        );
        expect(find.text('Batalkan Perubahan?'), findsOneWidget);
        await _tapVisible(
          tester,
          find.byKey(const Key('ai_rollback_confirm_button')),
        );

        expect(find.text('Dibatalkan'), findsOneWidget);
        expect(find.byKey(const Key('ai_proposal_rollback_receipt')), findsOneWidget);
        expect(h.planner.activePlan, isNull);
        expect(h.planProvider.plans, isEmpty);
        expect(h.subscriptionProvider.subscriptions, isEmpty);
        expect(h.budgetProvider.budgets, hasLength(1));
        expect(h.budgetProvider.budgets.single.category, 'Makanan');
        expect(h.budgetProvider.budgets.single.limitAmount, 500000);
        expect(
          h.budgetProvider.getSmartDailyBudgetInfo(1).globalDailyAllowance,
          beforeDaily,
        );
        expect(h.expenseProvider.allExpenses.length, beforeExpenses);
        expect(h.expenseProvider.availableCash, beforeCash);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'propose_revision: menampilkan diff Sebelum vs Sesudah dan badge pos terkunci Terjaga (320px + TextScaler 2.0)',
      (tester) async {
        _setViewport(tester, const Size(320, 900));
        final h = await _createHarness(withActivePlan: true);
        await tester.pumpWidget(_buildApp(h));
        await tester.pumpAndSettle();

        await _sendPrompt(tester, 'Kurangi jatah hiburan, pindahin ke makan.');
        h.fakeAi.completeLast(
          _successWith(
            _revisionAction(),
            reply: 'Tinjau revisi rencana lalu tekan Setujui & Jalankan.',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('ai_proposal_card')), findsOneWidget);
        expect(find.text('Usulan Revisi Rencana'), findsOneWidget);
        expect(find.byKey(const Key('ai_proposal_diff')), findsOneWidget);
        expect(find.byKey(const Key('ai_proposal_diff_daily')), findsOneWidget);
        expect(
          find.byKey(const Key('ai_proposal_diff_category_Tagihan')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('ai_proposal_locked_Tagihan')), findsOneWidget);
        expect(find.text('Terjaga'), findsOneWidget);
        expect(
          find.byKey(const Key('ai_proposal_constraint_note')),
          findsOneWidget,
        );
        expect(find.text('Rp 0 / Rp 12.000.000'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'proposal baru menandai proposal pending lama menjadi Digantikan Revisi Baru dan tidak bisa dieksekusi',
      (tester) async {
        _setViewport(tester, const Size(320, 900));
        final h = await _createHarness();
        await tester.pumpWidget(_buildApp(h));
        await tester.pumpAndSettle();

        await _sendPrompt(tester, 'Buat rencana keuangan A');
        h.fakeAi.completeLast(
          _successWith(_planAction(goalName: 'Beli Laptop'), reply: 'Proposal A.'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Menunggu Persetujuan'), findsOneWidget);

        await _sendPrompt(tester, 'Buat rencana keuangan B');
        h.fakeAi.completeLast(
          _successWith(_planAction(goalName: 'Dana Darurat'), reply: 'Proposal B.'),
        );
        await tester.pumpAndSettle();

        final modelMessages =
            h.chat.history.where((m) => m.role == 'model').toList();
        expect(modelMessages, hasLength(2));
        expect(modelMessages.first.actionStatus, ChatActionStatus.superseded);
        expect(modelMessages.last.actionStatus, ChatActionStatus.pending);
        expect(find.text('Digantikan Revisi Baru'), findsOneWidget);
        expect(find.text('Menunggu Persetujuan'), findsOneWidget);
        expect(find.byKey(const Key('ai_proposal_card')), findsNWidgets(2));
        // Hanya proposal terbaru yang memiliki tombol eksekusi.
        expect(find.byKey(const Key('ai_proposal_approve_button')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
