import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/planner/screens/financial_plan_result_screen.dart';
import 'package:money_tracker/features/planner/screens/financial_planner_wizard_screen.dart';
import 'package:money_tracker/features/settings/screens/onboarding_screen.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/providers/byok_provider.dart';
import 'package:money_tracker/providers/financial_plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/services/byok_storage_service.dart';
import 'package:money_tracker/services/financial_plan_storage_service.dart';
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

class _MemoryByokStore implements SecureKeyValueStore {
  @override
  Future<void> delete(String key) async {}

  @override
  Future<String?> read(String key) async => null;

  @override
  Future<void> write(String key, String value) async {}
}

class _FakePlannerAiService implements PlannerAiService {
  @override
  void cancel() {}

  @override
  Future<PlannerFollowUpResult> fetchFollowUp({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
  }) async {
    return const PlannerFollowUpSuccess(
      questions: [
        PlannerFollowUpQuestion(
          id: 'q1',
          question: 'Pos mana yang paling sering bocor?',
          options: ['Makanan', 'Belanja'],
        ),
      ],
    );
  }

  @override
  Future<PlannerGenerateResult> generatePlan({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
    required List<PlannerFollowUpAnswer> answers,
  }) async {
    return const PlannerGenerateSuccess(
      options: [
        AiPlannerOptionDraft(
          id: 'ai_rec',
          name: 'Paket AI Personal',
          tagline: 'Disesuaikan dengan kebiasaanmu',
          isRecommended: true,
          variableWeight: 0.45,
          lifestyleWeight: 0.25,
          savingWeight: 0.30,
        ),
      ],
    );
  }
}

Widget _homeRoot(BuildContext context) =>
    const Scaffold(body: Center(child: Text('MainScreen Root')));

Widget _fakeAi(BuildContext context) =>
    const Scaffold(body: Center(child: Text('Fake AI Screen')));

class _Harness {
  _Harness() : hive = FakeHiveService(), planStore = _MemoryPlanStore() {
    settings = SettingsProvider(
      hiveService: hive,
      notificationPermissionCheck: () async => true,
    );
    planner = FinancialPlanProvider(
      storage: FinancialPlanStorageService(store: planStore),
      aiService: _FakePlannerAiService(),
    );
    byok = ByokProvider(storage: ByokStorageService(store: _MemoryByokStore()));
  }

  final FakeHiveService hive;
  final _MemoryPlanStore planStore;
  late final SettingsProvider settings;
  late final FinancialPlanProvider planner;
  late final ByokProvider byok;

  Widget wrap(Widget child, {bool largeText = false}) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
        ChangeNotifierProvider<FinancialPlanProvider>.value(value: planner),
        ChangeNotifierProvider<ByokProvider>.value(value: byok),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: child,
        builder:
            largeText
                ? (context, widget) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(2.0)),
                  child: widget!,
                )
                : null,
      ),
    );
  }
}

void main() {
  group('Alur first-launch Financial Planner (anti black screen)', () {
    testWidgets('selesai onboarding langsung membuka wizard planner', (
      tester,
    ) async {
      final harness = _Harness();
      await tester.pumpWidget(
        harness.wrap(
          OnboardingScreen(
            showPlannerAfterOnboarding: true,
            homeBuilder: _homeRoot,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('onboarding_skip_top_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('onboarding_start_planner_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('planner_skip_button')), findsOneWidget);
      expect(find.byTooltip('Kembali'), findsNothing);
      expect(harness.settings.hasCompletedInitialPlannerFlow, isFalse);
    });

    testWidgets('Lewati di AppBar mendarat di root MainScreen', (tester) async {
      final harness = _Harness();
      await tester.pumpWidget(
        harness.wrap(
          FinancialPlannerWizardScreen(
            isOnboardingFlow: true,
            onboardingHomeBuilder: _homeRoot,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('planner_skip_button')));
      await tester.pumpAndSettle();

      expect(find.text('MainScreen Root'), findsOneWidget);
      expect(harness.settings.hasCompletedInitialPlannerFlow, isTrue);
      expect(find.byKey(const Key('planner_skip_button')), findsNothing);
    });

    testWidgets('Back fisik di Step 1 menampilkan dialog, bukan layar kosong', (
      tester,
    ) async {
      final harness = _Harness();
      await tester.pumpWidget(
        harness.wrap(
          FinancialPlannerWizardScreen(
            isOnboardingFlow: true,
            onboardingHomeBuilder: _homeRoot,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Lewati penyusunan rencana?'), findsOneWidget);

      await tester.tap(
        find.byKey(const Key('planner_onboarding_skip_confirm')),
      );
      await tester.pumpAndSettle();

      expect(find.text('MainScreen Root'), findsOneWidget);
      expect(harness.settings.hasCompletedInitialPlannerFlow, isTrue);
    });

    testWidgets('draf tersimpan otomatis dilanjutkan tanpa banner resume', (
      tester,
    ) async {
      final harness = _Harness();
      await harness.planner.ready;
      await harness.planner.saveDraft(
        FinancialPlanDraft(
          currentStep: 1,
          input: const FinancialPlanCoreInput(monthlyIncome: 7000000),
          updatedAt: DateTime(2026, 12, 13),
        ),
      );

      await tester.pumpWidget(
        harness.wrap(
          FinancialPlannerWizardScreen(
            isOnboardingFlow: true,
            onboardingHomeBuilder: _homeRoot,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Langkah 2 dari 4'), findsOneWidget);
      expect(find.byKey(const Key('planner_draft_banner')), findsNothing);
      expect(
        find.byKey(const Key('planner_live_cashflow_preview')),
        findsOneWidget,
      );
    });

    testWidgets('Simpan Draf & Lanjut Nanti mendarat di root MainScreen', (
      tester,
    ) async {
      final harness = _Harness();
      await harness.settings.recordChatQuota(0);
      await harness.planner.ready;

      await tester.pumpWidget(
        harness.wrap(
          FinancialPlannerWizardScreen(
            isOnboardingFlow: true,
            onboardingHomeBuilder: _homeRoot,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('planner_monthly_income_field')),
        '6000000',
      );
      await tester.tap(find.byKey(const Key('planner_next_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('planner_next_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('planner_next_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('planner_warn_save_draft')), findsOneWidget);
      await tester.tap(find.byKey(const Key('planner_warn_save_draft')));
      await tester.pumpAndSettle();

      expect(find.text('MainScreen Root'), findsOneWidget);
      expect(harness.settings.hasCompletedInitialPlannerFlow, isTrue);
      expect(harness.planner.draft, isNotNull);
    });

    testWidgets('Terapkan Rencana Ini mendarat di root MainScreen', (
      tester,
    ) async {
      final harness = _Harness();
      const input = FinancialPlanCoreInput(monthlyIncome: 9000000);
      final profile = harness.planner.generateStandardProfile(input);

      await tester.pumpWidget(
        harness.wrap(
          FinancialPlanResultScreen(
            profile: profile,
            isOnboardingFlow: true,
            onboardingHomeBuilder: _homeRoot,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('planner_apply_button')));
      await tester.pumpAndSettle();

      expect(find.text('MainScreen Root'), findsOneWidget);
      expect(harness.settings.hasCompletedInitialPlannerFlow, isTrue);
      expect(harness.planner.activePlan, isNotNull);
    });

    testWidgets(
      'Bedah Solusi dengan AI pada hasil defisit lalu Back kembali ke MainScreen',
      (tester) async {
        final harness = _Harness();
        const input = FinancialPlanCoreInput(
          monthlyIncome: 2500000,
          housingCost: 3000000,
        );
        final profile = harness.planner.generateStandardProfile(input);
        expect(profile.diagnosis.isDeficit, isTrue);

        await tester.pumpWidget(
          harness.wrap(
            FinancialPlanResultScreen(
              profile: profile,
              isOnboardingFlow: true,
              onboardingHomeBuilder: _homeRoot,
              aiDeepDiveBuilder: _fakeAi,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('planner_ask_ai_button')));
        await tester.pumpAndSettle();

        expect(find.text('Fake AI Screen'), findsOneWidget);
        expect(harness.settings.hasCompletedInitialPlannerFlow, isTrue);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('MainScreen Root'), findsOneWidget);
        expect(find.text('Fake AI Screen'), findsNothing);
      },
    );

    testWidgets('Wizard onboarding aman di 320px + TextScaler 2.0', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final harness = _Harness();
      await tester.pumpWidget(
        harness.wrap(
          FinancialPlannerWizardScreen(
            isOnboardingFlow: true,
            onboardingHomeBuilder: _homeRoot,
          ),
          largeText: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('planner_skip_button')), findsOneWidget);
      expect(find.byKey(const Key('planner_next_button')), findsOneWidget);
    });
  });
}
