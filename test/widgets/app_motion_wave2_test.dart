import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:money_tracker/features/plan/screens/plan_screen.dart';
import 'package:money_tracker/features/plan/widgets/budget_tab.dart';
import 'package:money_tracker/features/planner/screens/financial_plan_result_screen.dart';
import 'package:money_tracker/features/planner/screens/financial_planner_wizard_screen.dart';
import 'package:money_tracker/features/planner/widgets/planner_ui_parts.dart';
import 'package:money_tracker/features/settings/screens/onboarding_screen.dart';
import 'package:money_tracker/features/transaction/widgets/numeric_keyboard.dart';
import 'package:money_tracker/features/transaction/widgets/transaction_options_card.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/byok_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/financial_plan_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/services/byok_storage_service.dart';
import 'package:money_tracker/services/financial_plan_storage_service.dart';
import 'package:money_tracker/services/gateway_planner_service.dart';
import 'package:money_tracker/shared/widgets/rolling_number_text.dart';
import 'package:money_tracker/shared/widgets/staggered_entrance.dart';
import 'package:money_tracker/shared/widgets/tactile_press.dart';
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

class _MemoryByokStore implements SecureKeyValueStore {
  @override
  Future<void> delete(String key) async {}

  @override
  Future<String?> read(String key) async => null;

  @override
  Future<void> write(String key, String value) async {}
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
      message: 'Offline test stub',
    );
  }
}

class _Wave2Harness {
  _Wave2Harness() : hive = FakeHiveService(), planStore = _MemoryPlanStore() {
    settings = SettingsProvider(
      hiveService: hive,
      notificationPermissionCheck: () async => true,
    );
    byok = ByokProvider(storage: ByokStorageService(store: _MemoryByokStore()));
    planner = FinancialPlanProvider(
      storage: FinancialPlanStorageService(store: planStore),
      aiService: _StubPlannerAiService(),
    );
    expenseProvider = ExpenseProvider(hiveService: hive);
    planProvider = PlanProvider(hiveService: hive);
    budgetProvider = BudgetProvider(
      hiveService: hive,
      expenseProvider: expenseProvider,
    );
  }

  final FakeHiveService hive;
  final _MemoryPlanStore planStore;
  late final SettingsProvider settings;
  late final ByokProvider byok;
  late final FinancialPlanProvider planner;
  late final ExpenseProvider expenseProvider;
  late final PlanProvider planProvider;
  late final BudgetProvider budgetProvider;

  Widget wrap(
    Widget child, {
    bool largeText = false,
    bool disableAnimations = false,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
        ChangeNotifierProvider<ByokProvider>.value(value: byok),
        ChangeNotifierProvider<FinancialPlanProvider>.value(value: planner),
        ChangeNotifierProvider<ExpenseProvider>.value(value: expenseProvider),
        ChangeNotifierProvider<PlanProvider>.value(value: planProvider),
        ChangeNotifierProvider<BudgetProvider>.value(value: budgetProvider),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: child,
        builder: (context, widget) {
          var mq = MediaQuery.of(context);
          if (largeText) {
            mq = mq.copyWith(textScaler: const TextScaler.linear(2.0));
          }
          if (disableAnimations) {
            mq = mq.copyWith(disableAnimations: true);
          }
          return MediaQuery(data: mq, child: widget!);
        },
      ),
    );
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('Wave 2 — Onboarding Motion & Responsivitas', () {
    testWidgets(
      'transisi dock Slide 2 -> 3 mulus tanpa overflow di 320x568 + TextScaler 2.0 dan navigasi SharedAxis ke Planner',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final harness = _Wave2Harness();
        await tester.pumpWidget(
          harness.wrap(
            OnboardingScreen(
              showPlannerAfterOnboarding: true,
              homeBuilder: (_) => const Scaffold(body: Text('Beranda Dummy')),
            ),
            largeText: true,
          ),
        );
        await tester.pumpAndSettle();

        // Slide 1 -> Slide 2
        await tester.tap(find.byKey(const Key('onboarding_next_button')));
        await tester.pumpAndSettle();

        // Slide 2 -> Slide 3 (dock memunculkan CTA sekunder via AnimatedSize + FadeThroughSwitcher)
        await tester.tap(find.byKey(const Key('onboarding_next_button')));
        await tester.pump(const Duration(milliseconds: 90));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('onboarding_start_planner_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('onboarding_skip_to_home_button')),
          findsOneWidget,
        );

        // Buka Wizard Planner via SharedAxisPageRoute
        await tester.tap(
          find.byKey(const Key('onboarding_start_planner_button')),
        );
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pumpAndSettle();

        expect(find.byType(FinancialPlannerWizardScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Wave 2 — Financial Planner Wizard, Loading Guard, & Result', () {
    testWidgets(
      'perpindahan langkah maju & mundur memakai arah Shared-Axis Horizontal yang berlawanan',
      (tester) async {
        final harness = _Wave2Harness();
        await tester.pumpWidget(
          harness.wrap(const FinancialPlannerWizardScreen()),
        );
        await tester.pumpAndSettle();

        // Isi pemasukan agar bisa lanjut ke Step 2
        await tester.enterText(
          find.byKey(const Key('planner_monthly_income_field')),
          '6000000',
        );
        await tester.pump();

        // Maju ke Step 2
        await tester.tap(find.byKey(const Key('planner_next_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));

        // Ambil SlideTransition milik child incoming (Step 2)
        final forwardSlides =
            tester
                .widgetList<SlideTransition>(
                  find.descendant(
                    of: find.byKey(const Key('planner_step_switcher')),
                    matching: find.byType(SlideTransition),
                  ),
                )
                .toList();
        expect(forwardSlides, isNotEmpty);
        // Minimal satu slide bergerak dari kanan (> 0) menuju 0 (maju ke kiri)
        expect(
          forwardSlides.any((s) => s.position.value.dx > 0),
          isTrue,
        );
        await tester.pumpAndSettle();

        // Mundur ke Step 1
        await tester.tap(find.byKey(const Key('planner_prev_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));

        final backwardSlides =
            tester
                .widgetList<SlideTransition>(
                  find.descendant(
                    of: find.byKey(const Key('planner_step_switcher')),
                    matching: find.byType(SlideTransition),
                  ),
                )
                .toList();
        expect(backwardSlides, isNotEmpty);
        // Minimal satu slide bergerak dari kiri (< 0) menuju 0 (mundur ke kanan)
        expect(
          backwardSlides.any((s) => s.position.value.dx < 0),
          isTrue,
        );
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'seluruh 4 cabang kondisional Wizard aman di 320x568 + TextScaler 2.0 tanpa overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final harness = _Wave2Harness();
        await tester.pumpWidget(
          harness.wrap(const FinancialPlannerWizardScreen(), largeText: true),
        );
        await tester.pumpAndSettle();

        // Cabang 1: Freelancer -> bulan sepi muncul
        final freelancePill = find.byKey(const Key('planner_income_freelance'));
        await tester.ensureVisible(freelancePill);
        await tester.pumpAndSettle();
        await tester.tap(freelancePill);
        await tester.pumpAndSettle();
        final minIncomeField = find.byKey(
          const Key('planner_min_income_field'),
        );
        expect(minIncomeField, findsOneWidget);

        final monthlyField = find.byKey(
          const Key('planner_monthly_income_field'),
        );
        await tester.ensureVisible(monthlyField);
        await tester.pumpAndSettle();
        await tester.enterText(monthlyField, '7000000');
        await tester.tap(find.byKey(const Key('planner_next_button')));
        await tester.pumpAndSettle();

        // Cabang 2: Tanggungan -> jumlah tanggungan muncul
        final marriedPill = find.text(DependentStatus.married.label);
        await tester.ensureVisible(marriedPill);
        await tester.pumpAndSettle();
        await tester.tap(marriedPill);
        await tester.pumpAndSettle();
        expect(find.text('Jumlah Tanggungan (orang)'), findsOneWidget);

        // Cabang 3: Cicilan aktif -> field cicilan & tenor muncul
        final debtToggle = find.byKey(const Key('planner_debt_toggle'));
        await tester.ensureVisible(debtToggle);
        await tester.pumpAndSettle();
        await tester.tap(debtToggle);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('planner_debt_payment_field')),
          findsOneWidget,
        );

        // Lanjut Step 3
        await tester.tap(find.byKey(const Key('planner_next_button')));
        await tester.pumpAndSettle();

        // Cabang 4: Target khusus -> nama target muncul
        final specificGoal = find.byKey(
          const Key('planner_goal_specificTarget'),
        );
        await tester.ensureVisible(specificGoal);
        await tester.pumpAndSettle();
        await tester.tap(specificGoal);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('planner_custom_goal_name_field')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'PlannerAiLoadingCard lulus pumpAndSettle() saat disableAnimations: true',
      (tester) async {
        final harness = _Wave2Harness();
        await tester.pumpWidget(
          harness.wrap(
            Scaffold(
              body: PlannerAiLoadingCard(
                title: 'Menyusun strategi...',
                subtitle: 'Mohon tunggu sebentar.',
                onCancel: () {},
              ),
            ),
            disableAnimations: true,
          ),
        );
        // Jika .repeat() masih berjalan, pumpAndSettle() akan melempar timeout.
        await tester.pumpAndSettle();
        expect(find.text('Menyusun strategi...'), findsOneWidget);
      },
    );

    testWidgets(
      'FinancialPlanResultScreen merender skor via RollingNumberText & kartu via StaggeredEntrance',
      (tester) async {
        final harness = _Wave2Harness();
        const input = FinancialPlanCoreInput(
          monthlyIncome: 8000000,
          housingCost: 1500000,
        );
        final profile = harness.planner.generateStandardProfile(input);
        await tester.pumpWidget(
          harness.wrap(FinancialPlanResultScreen(profile: profile)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(RollingNumberText), findsOneWidget);
        expect(find.byType(StaggeredEntrance), findsWidgets);
        expect(
          find.text('${profile.diagnosis.healthScore}'),
          findsOneWidget,
        );
      },
    );
  });

  group('Wave 2 — Form Transaksi & Tab Rencana', () {
    testWidgets(
      'NumericKeyboard memakai TactilePress dan TransactionOptionsCard menganimasikan dropdown',
      (tester) async {
        var pressed = '';
        var backspaced = false;
        var payFromSavings = false;
        final plans = [
          PlanItem(
            id: 'p1',
            title: 'Dana Darurat',
            targetAmount: 10000000,
            currentAmount: 2500000,
            colorValue: 0xFF141824,
            iconCodePoint: 0xe047,
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: StatefulBuilder(
              builder: (context, setState) {
                return Scaffold(
                  body: Column(
                    children: [
                      TransactionOptionsCard(
                        plans: plans,
                        payFromSavings: payFromSavings,
                        selectedGoal: plans.first,
                        onPayFromSavingsChanged:
                            (v) => setState(() => payFromSavings = v),
                        onGoalChanged: (_) {},
                        isSubscription: false,
                        onSubscriptionChanged: (_) {},
                      ),
                      SizedBox(
                        height: 224,
                        child: NumericKeyboard(
                          showToolbar: false,
                          onKeyPressed: (k) => pressed += k,
                          onBackspace: () => backspaced = true,
                          onSubmit: () {},
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );

        expect(find.byType(TactilePress), findsNWidgets(12));
        await tester.tap(find.text('5'));
        await tester.tap(find.text('000'));
        await tester.pumpAndSettle();
        expect(pressed, '5.000');

        await tester.tap(find.text('Bayar dari Tabungan'));
        await tester.pumpAndSettle();
        expect(find.text('Pilih Tabungan'), findsOneWidget);
        expect(backspaced, isFalse);
      },
    );

    testWidgets(
      'Chaos: PlanScreen & BudgetTab dengan 25 item di-dispose dini tanpa pending timer',
      (tester) async {
        final harness = _Wave2Harness();
        for (var i = 0; i < 25; i++) {
          await harness.hive.addPlan(
            PlanItem(
              id: 'plan_$i',
              title: 'Target $i',
              targetAmount: 5000000,
              currentAmount: (i + 1) * 100000,
              colorValue: 0xFF141824,
              iconCodePoint: 0xe047,
            ),
          );
          await harness.hive.addBudget(
            BudgetItem(
              id: 'budget_$i',
              category: 'Kategori $i',
              limitAmount: 1000000,
            ),
          );
        }
        harness.planProvider.reload();
        harness.budgetProvider.reload();

        // Mount BudgetTab dengan 25 item lalu dispose di tengah animasi (30ms)
        await tester.pumpWidget(harness.wrap(const Scaffold(body: BudgetTab())));
        await tester.pump(const Duration(milliseconds: 30));
        expect(find.byType(StaggeredEntrance), findsWidgets);

        // Dispose mendadak sebelum animasi selesai
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        // Mount PlanScreen (tab Goals) dengan 25 item lalu dispose dini
        final planKey = GlobalKey<PlanScreenState>();
        await tester.pumpWidget(harness.wrap(PlanScreen(key: planKey)));
        await tester.pump();
        planKey.currentState?.switchToGoalsTab();
        await tester.pump(const Duration(milliseconds: 40));

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
