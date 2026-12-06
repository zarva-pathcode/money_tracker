import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/planner/screens/financial_plan_result_screen.dart';
import 'package:money_tracker/features/planner/screens/financial_planner_wizard_screen.dart';
import 'package:money_tracker/features/settings/screens/settings_screen.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/byok_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/financial_plan_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/providers/subscription_provider.dart';
import 'package:money_tracker/services/byok_storage_service.dart';
import 'package:money_tracker/services/financial_plan_storage_service.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';
import 'package:money_tracker/services/gateway_planner_service.dart';
import 'package:money_tracker/services/notification_service.dart';
import 'package:money_tracker/services/savings_service.dart';
import 'package:money_tracker/services/subscription_reminder_service.dart';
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
  _FakePlannerAiService({this.quotaExhausted = false});

  final bool quotaExhausted;

  @override
  void cancel() {}

  @override
  Future<PlannerFollowUpResult> fetchFollowUp({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
  }) async {
    if (quotaExhausted) {
      return const PlannerFollowUpFailure(
        code: 'RATE_LIMITED',
        message: 'Kuota habis',
        isQuotaExhausted: true,
      );
    }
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

Widget _wrap({
  required Widget child,
  required FinancialPlanProvider planner,
  required SettingsProvider settings,
  bool largeText = false,
}) {
  final byok = ByokProvider(
    storage: ByokStorageService(store: _MemoryByokStore()),
  );
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsProvider>.value(value: settings),
      ChangeNotifierProvider<ByokProvider>.value(value: byok),
      ChangeNotifierProvider<FinancialPlanProvider>.value(value: planner),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
      builder:
          largeText
              ? (context, w) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(2.0)),
                child: w!,
              )
              : null,
    ),
  );
}

void main() {
  group('FinancialPlannerFlow', () {
    testWidgets(
      'kuota habis menampilkan 3 aksi eksplisit dan mode standar berlabel jujur',
      (tester) async {
        final hive = FakeHiveService();
        final settings = SettingsProvider(
          hiveService: hive,
          notificationPermissionCheck: () async => true,
        );
        await settings.recordChatQuota(0);

        final planner = FinancialPlanProvider(
          storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
          aiService: _FakePlannerAiService(quotaExhausted: true),
        );

        await tester.pumpWidget(
          _wrap(
            child: const FinancialPlannerWizardScreen(),
            planner: planner,
            settings: settings,
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('planner_monthly_income_field')),
          '6000000',
        );
        await tester.tap(find.byKey(const Key('planner_next_button')));
        await tester.pumpAndSettle();

        // Langkah 2
        await tester.tap(find.byKey(const Key('planner_next_button')));
        await tester.pumpAndSettle();

        // Langkah 3 -> cek kuota -> tampil peringatan eksplisit
        await tester.tap(find.byKey(const Key('planner_next_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('planner_warn_open_byok')), findsOneWidget);
        expect(
          find.byKey(const Key('planner_warn_save_draft')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('planner_warn_standard_mode')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('planner_warn_standard_mode')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('planner_standard_banner')),
          findsOneWidget,
        );
        expect(
          find.text('Mode Standar · Tanpa Personalisasi AI'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('planner_repersonalize_button')),
          findsOneWidget,
        );
      },
    );

    testWidgets('alur AI dinamis ke hasil surplus dan terapkan rencana', (
      tester,
    ) async {
      final hive = FakeHiveService();
      final settings = SettingsProvider(
        hiveService: hive,
        notificationPermissionCheck: () async => true,
      );
      Map<String, int>? appliedBudgets;
      final planner = FinancialPlanProvider(
        storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
        aiService: _FakePlannerAiService(),
        onApplyCategoryBudgets: (b) async => appliedBudgets = b,
      );

      await tester.pumpWidget(
        _wrap(
          child: const FinancialPlannerWizardScreen(),
          planner: planner,
          settings: settings,
        ),
      );
      await tester.pumpAndSettle();

      // Pilih Freelance -> muncul field bulan sepi
      await tester.tap(find.byKey(const Key('planner_income_freelance')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('planner_min_income_field')), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('planner_monthly_income_field')),
        '8000000',
      );
      await tester.enterText(
        find.byKey(const Key('planner_min_income_field')),
        '5000000',
      );

      await tester.tap(find.byKey(const Key('planner_next_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('planner_next_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('planner_next_button')));
      await tester.pumpAndSettle();

      expect(find.text('Pendalaman Singkat AI'), findsOneWidget);
      await tester.tap(find.text('Makanan'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('planner_generate_personal_button')),
      );
      await tester.tap(
        find.byKey(const Key('planner_generate_personal_button')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('planner_ai_badge')), findsOneWidget);
      expect(find.text('Paket AI Personal'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('planner_apply_button')));
      await tester.pumpAndSettle();

      expect(appliedBudgets, isNotNull);
      expect(planner.activePlan, isNotNull);
    });

    testWidgets('halaman hasil defisit aman di 320px + TextScaler 2.0', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const input = FinancialPlanCoreInput(
        monthlyIncome: 2500000,
        housingCost: 3000000,
      );
      final diag = FinancialPlannerEngine.calculateDiagnosis(input);
      final profile = FinancialPlanProfile(
        id: 'def_1',
        createdAt: DateTime(2026, 12, 6),
        updatedAt: DateTime(2026, 12, 6),
        input: input,
        diagnosis: diag,
        options: const [],
        selectedOptionId: '',
        isAiPersonalized: false,
      );

      final hive = FakeHiveService();
      final settings = SettingsProvider(
        hiveService: hive,
        notificationPermissionCheck: () async => true,
      );
      final planner = FinancialPlanProvider(
        storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
        aiService: _FakePlannerAiService(),
      );

      await tester.pumpWidget(
        _wrap(
          child: FinancialPlanResultScreen(profile: profile),
          planner: planner,
          settings: settings,
          largeText: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byKey(const Key('planner_deficit_card')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('planner_deficit_card')), findsOneWidget);
      expect(find.byKey(const Key('planner_ask_ai_button')), findsOneWidget);
    });

    testWidgets(
      'mengetuk Rencana Finansial di SettingsScreen membuka wizard tanpa error listen: false',
      (tester) async {
        final hive = FakeHiveService();
        final settings = SettingsProvider(
          hiveService: hive,
          notificationPermissionCheck: () async => true,
        );
        final savings = SavingsService(hiveService: hive);
        final expense = ExpenseProvider(
          hiveService: hive,
          savingsService: savings,
        );
        final plan = PlanProvider(hiveService: hive, savingsService: savings);
        final budget = BudgetProvider(
          hiveService: hive,
          expenseProvider: expense,
        );
        final analysis = AnalysisProvider(expenseProvider: expense);
        final planner = FinancialPlanProvider(
          storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
          aiService: _FakePlannerAiService(),
        );
        final byok = ByokProvider(
          storage: ByokStorageService(store: _MemoryByokStore()),
        );
        final subscriptions = SubscriptionProvider(
          hiveService: hive,
          reminderService: SubscriptionReminderService(
            hiveService: hive,
            scheduleOneShot:
                ({
                  required int id,
                  required String title,
                  required String body,
                  required DateTime dateTime,
                }) async => NotificationScheduleResult.success,
            cancelScheduled: (_) async {},
          ),
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<SettingsProvider>.value(value: settings),
              ChangeNotifierProvider<ByokProvider>.value(value: byok),
              ChangeNotifierProvider<ExpenseProvider>.value(value: expense),
              ChangeNotifierProvider<PlanProvider>.value(value: plan),
              ChangeNotifierProvider<BudgetProvider>.value(value: budget),
              ChangeNotifierProvider<AnalysisProvider>.value(value: analysis),
              ChangeNotifierProvider<SubscriptionProvider>.value(
                value: subscriptions,
              ),
              ChangeNotifierProvider<FinancialPlanProvider>.value(
                value: planner,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const SettingsScreen(gatewayConfiguredOverride: true),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('settings_financial_planner_tile')),
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(
          find.byKey(const Key('settings_financial_planner_tile')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('settings_financial_planner_tile')),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Profil Penghasilan'), findsOneWidget);
      },
    );

    testWidgets(
      'validasi pemasukan kosong, formatter ribuan, dan pratinjau arus kas live bekerja',
      (tester) async {
        final hive = FakeHiveService();
        final settings = SettingsProvider(
          hiveService: hive,
          notificationPermissionCheck: () async => true,
        );
        final planner = FinancialPlanProvider(
          storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
          aiService: _FakePlannerAiService(),
        );

        await tester.pumpWidget(
          _wrap(
            child: const FinancialPlannerWizardScreen(),
            planner: planner,
            settings: settings,
          ),
        );
        await tester.pumpAndSettle();

        // Tekan Lanjut tanpa isi pemasukan -> muncul error inline
        await tester.tap(find.byKey(const Key('planner_next_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('planner_step_error')), findsOneWidget);

        // Isi 6000000 -> otomatis terformat 6.000.000
        await tester.enterText(
          find.byKey(const Key('planner_monthly_income_field')),
          '6000000',
        );
        await tester.pumpAndSettle();
        final incomeField = tester.widget<TextField>(
          find.byKey(const Key('planner_monthly_income_field')),
        );
        expect(incomeField.controller?.text, '6.000.000');

        await tester.tap(find.byKey(const Key('planner_next_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('planner_live_cashflow_preview')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'result screen surplus aman di 320px + TextScaler 2.0 tanpa overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const input = FinancialPlanCoreInput(monthlyIncome: 8000000);
        final hive = FakeHiveService();
        final settings = SettingsProvider(
          hiveService: hive,
          notificationPermissionCheck: () async => true,
        );
        final planner = FinancialPlanProvider(
          storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
          aiService: _FakePlannerAiService(),
        );
        final profile = planner.generateStandardProfile(input);

        await tester.pumpWidget(
          _wrap(
            child: FinancialPlanResultScreen(profile: profile),
            planner: planner,
            settings: settings,
            largeText: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('planner_apply_button')), findsOneWidget);
        expect(find.byKey(const Key('planner_ask_ai_button')), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Jatah Harian'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        final jatahHarianText = tester.widget<Text>(
          find.text('Jatah Harian').first,
        );
        expect(jatahHarianText.style?.color, AppTheme.slateText);
      },
    );

    testWidgets(
      'wizard langkah 2 (Kembali + Lanjut) aman di 320px + TextScaler 2.0 dan menjaga input',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final hive = FakeHiveService();
        final settings = SettingsProvider(
          hiveService: hive,
          notificationPermissionCheck: () async => true,
        );
        final planner = FinancialPlanProvider(
          storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
          aiService: _FakePlannerAiService(),
        );

        await tester.pumpWidget(
          _wrap(
            child: const FinancialPlannerWizardScreen(),
            planner: planner,
            settings: settings,
            largeText: true,
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('planner_monthly_income_field')),
          '7000000',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('planner_next_button')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('planner_prev_button')), findsOneWidget);

        await tester.tap(find.byKey(const Key('planner_prev_button')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final incomeField = tester.widget<TextField>(
          find.byKey(const Key('planner_monthly_income_field')),
        );
        expect(incomeField.controller?.text, '7.000.000');
      },
    );
  });
}
