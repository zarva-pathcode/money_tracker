import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/plan/screens/plan_screen.dart';
import 'package:money_tracker/features/planner/models/planner_revision.dart';
import 'package:money_tracker/features/planner/screens/financial_plan_result_screen.dart';
import 'package:money_tracker/features/planner/widgets/planner_revision_sheet.dart';
import 'package:money_tracker/models/ai_chat.dart';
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

class _FakeRevisionService implements PlannerAiService, PlannerRevisionService {
  _FakeRevisionService(this.outcomes);

  final List<Object> outcomes;
  int reviseCalls = 0;
  int followUpCalls = 0;
  int generateCalls = 0;
  String? lastFeedback;
  AiChatMode? lastMode;
  FinancialPlanOption? lastCurrentOption;
  final List<List<PlannerRevisionTurn>> histories =
      <List<PlannerRevisionTurn>>[];

  @override
  void cancel() {}

  @override
  Future<PlannerFollowUpResult> fetchFollowUp({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
  }) async {
    followUpCalls++;
    return const PlannerFollowUpSuccess(
      questions: <PlannerFollowUpQuestion>[],
    );
  }

  @override
  Future<PlannerGenerateResult> generatePlan({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
    required List<PlannerFollowUpAnswer> answers,
  }) async {
    generateCalls++;
    return const PlannerGenerateFailure(code: 'OFFLINE', message: 'Stub');
  }

  @override
  Future<PlannerRevisionResult> revisePlan({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
    required FinancialPlanOption currentOption,
    required String userFeedback,
    List<PlannerRevisionTurn> revisionHistory = const <PlannerRevisionTurn>[],
    AiChatMode mode = AiChatMode.fast,
  }) async {
    reviseCalls++;
    lastFeedback = userFeedback;
    lastMode = mode;
    lastCurrentOption = currentOption;
    histories.add(List<PlannerRevisionTurn>.from(revisionHistory));
    final index =
        reviseCalls - 1 < outcomes.length ? reviseCalls - 1 : outcomes.length - 1;
    final outcome = outcomes[index];
    if (outcome is PlannerRevisionException) throw outcome;
    if (outcome is Exception) throw outcome;
    return outcome as PlannerRevisionResult;
  }
}

const _input = FinancialPlanCoreInput(
  monthlyIncome: 10000000,
  housingCost: 2000000,
  primaryGoal: PrimaryFinancialGoal.specificTarget,
  customGoalName: 'Laptop',
  customGoalAmount: 12000000,
  customGoalMonths: 12,
);

final _diag = FinancialPlannerEngine.calculateDiagnosis(_input);

FinancialPlanOption _beforeOption() =>
    FinancialPlannerEngine.generateStandardPlan(_input).first.copyWith(
      lockedCategories: const <String>{'Tagihan'},
    );

AiPlannerOptionDraft _revisedDraft({String id = 'balanced'}) {
  return AiPlannerOptionDraft(
    id: id,
    name: 'Seimbang Revisi',
    tagline: 'Lebih lega untuk makan',
    variableWeight: 0.45,
    lifestyleWeight: 0.15,
    savingWeight: 0.40,
    categoryWeights: const <String, double>{
      'Makanan': 0.50,
      'Transportasi': 0.15,
      'Belanja': 0.10,
      'Hiburan': 0.07,
      'Tagihan': 0.08,
      'Kesehatan': 0.05,
      'Lainnya': 0.05,
    },
    rationale: 'Porsi makan disesuaikan.',
    actionSteps: const <String>['Catat makan harian'],
    framework: const PlanFrameworkReference(
      code: 'ADAPTIVE_50_30_20',
      name: 'Adaptive 50/30/20',
      basis: 'Prinsip pembagian arus kas.',
      whyItFits: 'Cocok dengan sanggahan makan mepet.',
    ),
    tradeOff: 'Tabungan sedikit lebih lambat.',
    categoryRationales: const <String, String>{
      'Makanan': 'Porsi makan dinaikkan.',
    },
    lockedCategories: const <String>{'Tagihan'},
  );
}

PlannerRevisionResult _successResult({
  String id = 'balanced',
  String? constraintNote = 'Tagihan tetap dijaga karena dikunci.',
}) {
  return PlannerRevisionResult(
    revisedOption: _revisedDraft(id: id),
    revisionExplanation: PlannerRevisionExplanation(
      acknowledgedFeedback: 'Sanggahan makan mepet sudah dipahami.',
      changesMade: const <String>[
        'Porsi makan dinaikkan.',
        'Tabungan diturunkan sedikit.',
      ],
      tradeOffImpact: 'Target impian lebih lambat satu bulan.',
      constraintNote: constraintNote,
    ),
    respectedLockedCategories: const <String>{'Tagihan'},
    remainingQuota: 8,
    meta: const AiResponseMeta(
      modeUsed: AiChatMode.thinking,
      providerUsed: 'gemini',
    ),
  );
}

FinancialPlanProfile _profileFrom(FinancialPlanOption option) {
  return FinancialPlanProfile(
    id: 'plan-test',
    createdAt: DateTime(2026, 12, 17, 9),
    updatedAt: DateTime(2026, 12, 17, 9),
    input: _input,
    diagnosis: _diag,
    options: <FinancialPlanOption>[option],
    selectedOptionId: option.id,
    isAiPersonalized: true,
  );
}

Widget _wrap(
  Widget child, {
  required FinancialPlanProvider planner,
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
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<FinancialPlanProvider>.value(value: planner),
      if (planProvider != null)
        ChangeNotifierProvider<PlanProvider>.value(value: planProvider),
      if (budgetProvider != null)
        ChangeNotifierProvider<BudgetProvider>.value(value: budgetProvider),
      if (expenseProvider != null)
        ChangeNotifierProvider<ExpenseProvider>.value(value: expenseProvider),
      if (settings != null)
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
    ],
    child: app,
  );
}

class _RevisionHost extends StatelessWidget {
  const _RevisionHost({
    required this.option,
    required this.planner,
    required this.onResult,
  });

  final FinancialPlanOption option;
  final FinancialPlanProvider planner;
  final ValueChanged<PlannerRevisionSheetResult?> onResult;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Builder(
        builder:
            (ctx) => Center(
              child: ElevatedButton(
                key: const Key('open_revision'),
                onPressed: () async {
                  final result = await showPlannerRevisionSheet(
                    ctx,
                    option: option,
                    input: _input,
                    diagnosis: _diag,
                    planner: planner,
                    mode: AiChatMode.thinking,
                  );
                  onResult(result);
                },
                child: const Text('Buka Sanggahan'),
              ),
            ),
      ),
    );
  }
}

class _ResultHost extends StatelessWidget {
  const _ResultHost({required this.profile});

  final FinancialPlanProfile profile;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Builder(
        builder:
            (ctx) => Center(
              child: ElevatedButton(
                key: const Key('open_result_screen'),
                onPressed: () {
                  Navigator.of(ctx).push(
                    MaterialPageRoute<bool>(
                      builder:
                          (_) => FinancialPlanResultScreen(profile: profile),
                    ),
                  );
                },
                child: const Text('Buka Hasil'),
              ),
            ),
      ),
    );
  }
}

void main() {
  group('PlannerRevisionSheet', () {
    testWidgets(
      'validasi klien memblokir input tidak layak tanpa memanggil gateway, lalu 422 OFF_TOPIC tampil inline tanpa tombol retry',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fake = _FakeRevisionService(<Object>[
          const PlannerOffTopicFeedbackException(
            message: 'Sanggahan di luar topik keuangan.',
          ),
        ]);
        final planner = FinancialPlanProvider(
          storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
          aiService: fake,
        );
        PlannerRevisionSheetResult? sheetResult;

        await tester.pumpWidget(
          _wrap(
            _RevisionHost(
              option: _beforeOption(),
              planner: planner,
              onResult: (result) => sheetResult = result,
            ),
            planner: planner,
          ),
        );
        await tester.tap(find.byKey(const Key('open_revision')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('planner_revision_title')), findsOneWidget);
        expect(find.text('Putaran 1/3'), findsOneWidget);
        expect(find.text('0/500'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('planner_revision_inspiration_0')),
        );
        await tester.tap(find.byKey(const Key('planner_revision_inspiration_0')));
        await tester.pump();
        expect(
          tester
              .widget<TextField>(
                find.byKey(const Key('planner_revision_input')),
              )
              .controller!
              .text,
          'Pos makan terlalu mepet',
        );

        Future<void> trySubmit(String text) async {
          await tester.enterText(
            find.byKey(const Key('planner_revision_input')),
            text,
          );
          await tester.pumpAndSettle();
          final submit = find.byKey(
            const Key('planner_revision_submit_button'),
          );
          await tester.ensureVisible(submit);
          await tester.pumpAndSettle();
          await tester.tap(submit);
          await tester.pump();
        }

        await trySubmit('   ');
        expect(
          find.byKey(const Key('planner_revision_validation_error')),
          findsOneWidget,
        );
        await trySubmit('ab');
        expect(fake.reviseCalls, 0);
        await trySubmit('?');
        expect(fake.reviseCalls, 0);
        await trySubmit('asdfghjkl');
        expect(fake.reviseCalls, 0);
        await trySubmit('x' * 501);
        expect(fake.reviseCalls, 0);

        await trySubmit('Pos makan terlalu mepet');
        await tester.pumpAndSettle();
        expect(fake.reviseCalls, 1);
        expect(fake.lastMode, AiChatMode.thinking);
        expect(
          find.byKey(const Key('planner_revision_off_topic_banner')),
          findsOneWidget,
        );
        expect(find.text('Sanggahan di luar topik keuangan.'), findsOneWidget);
        expect(
          find.byKey(const Key('planner_revision_retry_button')),
          findsNothing,
        );
        expect(find.byKey(const Key('planner_revision_sheet')), findsOneWidget);
        expect(
          tester
              .widget<TextField>(
                find.byKey(const Key('planner_revision_input')),
              )
              .controller!
              .text,
          'Pos makan terlalu mepet',
        );
        expect(sheetResult, isNull);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'error transien menampilkan Coba Lagi dan mengirim ulang tanpa menghapus teks; 200 OK menampilkan penjelasan dan perbandingan',
      (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fake = _FakeRevisionService(<Object>[
          const PlannerRevisionException(
            code: 'UPSTREAM_ERROR',
            message: 'Server AI sedang bermasalah. Coba lagi.',
            retryable: true,
            statusCode: 503,
          ),
          _successResult(),
        ]);
        final planner = FinancialPlanProvider(
          storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
          aiService: fake,
        );
        PlannerRevisionSheetResult? sheetResult;

        await tester.pumpWidget(
          _wrap(
            _RevisionHost(
              option: _beforeOption(),
              planner: planner,
              onResult: (result) => sheetResult = result,
            ),
            planner: planner,
          ),
        );
        await tester.tap(find.byKey(const Key('open_revision')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('planner_revision_input')),
          'Pos makan terlalu mepet',
        );
        await tester.pump();
        final submit = find.byKey(const Key('planner_revision_submit_button'));
        await tester.ensureVisible(submit);
        await tester.pumpAndSettle();
        await tester.tap(submit);
        await tester.pumpAndSettle();

        expect(fake.reviseCalls, 1);
        expect(
          find.byKey(const Key('planner_revision_error_banner')),
          findsOneWidget,
        );
        final retry = find.byKey(const Key('planner_revision_retry_button'));
        expect(retry, findsOneWidget);
        expect(
          tester
              .widget<TextField>(
                find.byKey(const Key('planner_revision_input')),
              )
              .controller!
              .text,
          'Pos makan terlalu mepet',
        );

        await tester.ensureVisible(retry);
        await tester.tap(retry);
        await tester.pumpAndSettle();

        expect(fake.reviseCalls, 2);
        expect(fake.lastFeedback, 'Pos makan terlalu mepet');
        expect(
          find.byKey(const Key('planner_revision_result')),
          findsOneWidget,
        );
        expect(
          find.text('Sanggahan makan mepet sudah dipahami.'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('planner_revision_tradeoff')), findsOneWidget);
        expect(
          find.byKey(const Key('planner_revision_constraint_note')),
          findsOneWidget,
        );
        final framework = find.byKey(
          const Key('planner_revision_framework_card'),
        );
        await tester.ensureVisible(framework);
        expect(framework, findsOneWidget);
        final comparison = find.byKey(
          const Key('planner_revision_comparison'),
        );
        await tester.ensureVisible(comparison);
        expect(comparison, findsOneWidget);
        expect(
          find.byKey(const Key('planner_revision_daily_comparison')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('planner_revision_target_comparison')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('planner_revision_category_Makanan')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('planner_revision_locked_Tagihan')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        expect(sheetResult, isNull);
      },
    );

    testWidgets(
      'Sanggah Lagi dibatasi 3 putaran dan Pakai Revisi Ini mengembalikan hasil akhir',
      (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fake = _FakeRevisionService(<Object>[
          _successResult(),
          _successResult(id: 'balanced'),
          _successResult(id: 'balanced'),
        ]);
        final planner = FinancialPlanProvider(
          storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
          aiService: fake,
        );
        PlannerRevisionSheetResult? sheetResult;

        await tester.pumpWidget(
          _wrap(
            _RevisionHost(
              option: _beforeOption(),
              planner: planner,
              onResult: (result) => sheetResult = result,
            ),
            planner: planner,
          ),
        );
        await tester.tap(find.byKey(const Key('open_revision')));
        await tester.pumpAndSettle();

        Future<void> sendFeedback(String text) async {
          await tester.enterText(
            find.byKey(const Key('planner_revision_input')),
            text,
          );
          await tester.pump();
          final submit = find.byKey(
            const Key('planner_revision_submit_button'),
          );
          await tester.ensureVisible(submit);
          await tester.pumpAndSettle();
          await tester.tap(submit);
          await tester.pumpAndSettle();
        }

        Future<void> tapReviseAgain() async {
          final again = find.byKey(
            const Key('planner_revision_revise_again_button'),
          );
          await tester.ensureVisible(again);
          await tester.pumpAndSettle();
          await tester.tap(again);
          await tester.pumpAndSettle();
        }

        await sendFeedback('Pos makan terlalu mepet');
        await tapReviseAgain();
        expect(find.text('Putaran 2/3'), findsOneWidget);
        await sendFeedback('Kurangi hiburan, tambah tabungan');
        await tapReviseAgain();
        expect(find.text('Putaran 3/3'), findsOneWidget);
        await sendFeedback('Percepat target impian');

        expect(fake.reviseCalls, 3);
        expect(fake.histories[1], hasLength(1));
        expect(fake.histories[1].single.feedback, 'Pos makan terlalu mepet');
        expect(fake.histories[2], hasLength(2));
        expect(
          fake.histories[2].last.feedback,
          'Kurangi hiburan, tambah tabungan',
        );
        expect(
          fake.histories[2].last.summary,
          'Sanggahan makan mepet sudah dipahami.',
        );

        final again = find.byKey(
          const Key('planner_revision_revise_again_button'),
        );
        await tester.ensureVisible(again);
        expect(tester.widget<OutlinedButton>(again).onPressed, isNull);
        expect(
          find.byKey(const Key('planner_revision_turn_limit')),
          findsOneWidget,
        );

        final apply = find.byKey(const Key('planner_revision_apply_button'));
        await tester.ensureVisible(apply);
        await tester.pumpAndSettle();
        await tester.tap(apply);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('planner_revision_sheet')), findsNothing);
        expect(sheetResult, isNotNull);
        expect(sheetResult!.lastTurn, 3);
        expect(sheetResult!.sourceOptionId, _beforeOption().id);
        expect(sheetResult!.revisedOption.name, 'Seimbang Revisi');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'permukaan sheet revisi opaque dan bebas overflow di 320px + TextScaler 2.0',
      (tester) async {
        tester.view.physicalSize = const Size(320, 700);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fake = _FakeRevisionService(<Object>[_successResult()]);
        final planner = FinancialPlanProvider(
          storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
          aiService: fake,
        );

        await tester.pumpWidget(
          _wrap(
            _RevisionHost(
              option: _beforeOption(),
              planner: planner,
              onResult: (_) {},
            ),
            planner: planner,
          ),
        );
        await tester.tap(find.byKey(const Key('open_revision')));
        await tester.pumpAndSettle();

        final surfaceFinder = find.byKey(
          const Key('app_glass_sheet_surface'),
        );
        expect(surfaceFinder, findsOneWidget);
        final surface = tester.widget<Material>(surfaceFinder);
        expect(surface.color, AppTheme.sheetSurface);
        expect(surface.color!.a, 1.0);
        expect(surface.clipBehavior, Clip.antiAlias);
        expect(find.byKey(const Key('planner_revision_sheet')), findsOneWidget);
        expect(find.byKey(const Key('app_glass_sheet_handle')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Integrasi Revisi AI', () {
    testWidgets(
      'Sanggah inline di layar hasil wizard memperbarui opsi di tempat lalu Terapkan Rencana menyimpan opsi revisi',
      (tester) async {
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fake = _FakeRevisionService(<Object>[_successResult()]);
        final planner = FinancialPlanProvider(
          storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
          aiService: fake,
        );
        final profile = _profileFrom(_beforeOption());

        await tester.pumpWidget(
          _wrap(
            _ResultHost(profile: profile),
            planner: planner,
          ),
        );
        await tester.tap(find.byKey(const Key('open_result_screen')));
        await tester.pumpAndSettle();

        final input = find.byKey(const Key('planner_revision_input'));
        await tester.scrollUntilVisible(
          input,
          400,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('planner_revision_sheet')), findsNothing);
        await tester.enterText(input, 'Pos makan terlalu mepet');
        await tester.pumpAndSettle();
        final submit = find.byKey(const Key('planner_revision_submit_button'));
        await tester.ensureVisible(submit);
        await tester.pumpAndSettle();
        await tester.tap(submit);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('planner_revision_result')), findsOneWidget);
        expect(
          find.byKey(const Key('planner_revision_undo_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('app_glass_sheet_surface')), findsNothing);
        expect(find.text('Detail Seimbang Revisi'), findsOneWidget);

        final applyPlan = find.byKey(const Key('planner_apply_button'));
        await tester.ensureVisible(applyPlan);
        await tester.pumpAndSettle();
        await tester.tap(applyPlan);
        await tester.pumpAndSettle();

        final active = planner.activePlan;
        expect(active, isNotNull);
        expect(active!.selectedOption, isNotNull);
        expect(active.selectedOption!.name, 'Seimbang Revisi');
        expect(active.selectedOption!.savingAmount, 3200000);
        expect(active.selectedOption!.framework?.name, 'Adaptive 50/30/20');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Pakai Revisi Ini di Living Plan memperbarui activePlan dan BudgetProvider tanpa mengubah transaksi, saldo kas, atau currentAmount tabungan',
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
            targetAmount: 12000000,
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
          notify:
              ({required int id, required String title, required String body}) async {},
        );
        final planProvider = PlanProvider(hiveService: hive);
        final settings = SettingsProvider(
          hiveService: hive,
          notificationPermissionCheck: () async => true,
        );
        final fake = _FakeRevisionService(<Object>[_successResult()]);
        final planner = FinancialPlanProvider(
          storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
          aiService: fake,
          onApplyCategoryBudgets: (budgets) async {
            for (final entry in budgets.entries) {
              final existing =
                  budgetProvider.budgets
                      .where(
                        (budget) =>
                            BudgetProvider.normalizeCategory(budget.category) ==
                            BudgetProvider.normalizeCategory(entry.key),
                      )
                      .firstOrNull;
              if (entry.value <= 0) {
                if (existing != null) {
                  await budgetProvider.deleteBudget(existing.id);
                }
                continue;
              }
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
                    id:
                        'plan_${entry.key}_${DateTime.now().microsecondsSinceEpoch}',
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

        final option = _beforeOption();
        final profile = _profileFrom(option);
        await planner.applyPlan(profile, selectedOptionId: option.id);
        final beforeExpenseCount = hive.getAllExpenses().length;
        final beforeCash = expenseProvider.availableCash;
        final beforeGoalCurrent = planProvider.plans.single.currentAmount;
        final beforeDailyAllowance =
            budgetProvider.getSmartDailyBudgetInfo(1).globalDailyAllowance;

        await tester.pumpWidget(
          _wrap(
            const PlanScreen(),
            planner: planner,
            expenseProvider: expenseProvider,
            budgetProvider: budgetProvider,
            planProvider: planProvider,
            settings: settings,
          ),
        );
        await tester.pumpAndSettle();

        final reviseButton = find.byKey(
          const Key('planner_ai_revision_button'),
        );
        await tester.ensureVisible(reviseButton);
        await tester.pumpAndSettle();
        await tester.tap(reviseButton);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('planner_revision_input')),
          'Kurangi hiburan, tambah tabungan',
        );
        final submit = find.byKey(const Key('planner_revision_submit_button'));
        await tester.ensureVisible(submit);
        await tester.pumpAndSettle();
        await tester.tap(submit);
        await tester.pumpAndSettle();

        final applyRevision = find.byKey(
          const Key('planner_revision_apply_button'),
        );
        await tester.ensureVisible(applyRevision);
        await tester.pumpAndSettle();
        await tester.tap(applyRevision);
        await tester.pumpAndSettle();

        final active = planner.activePlan!;
        final revised = active.selectedOption!;
        expect(revised.name, 'Seimbang Revisi');
        expect(revised.savingAmount, 3200000);
        expect(active.lockedCategories, contains('Tagihan'));
        final makananBudget = budgetProvider.budgets.firstWhere(
          (budget) => budget.category == 'Makanan',
        );
        expect(
          makananBudget.limitAmount,
          revised.categoryBudgets['Makanan']!.toDouble(),
        );
        expect(
          budgetProvider.getSmartDailyBudgetInfo(1).globalDailyAllowance,
          isNot(beforeDailyAllowance),
        );
        expect(hive.getAllExpenses().length, beforeExpenseCount);
        expect(expenseProvider.availableCash, beforeCash);
        expect(planProvider.plans.single.currentAmount, beforeGoalCurrent);
        expect(planProvider.plans.single.currentAmount, 1500000);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
