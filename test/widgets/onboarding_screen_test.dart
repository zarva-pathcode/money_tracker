import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

Widget _dummyHome(BuildContext context) {
  return const Scaffold(body: Center(child: Text('Beranda Root Test')));
}

class _OnboardingHarness {
  _OnboardingHarness()
    : hive = FakeHiveService(),
      planStore = _MemoryPlanStore() {
    settings = SettingsProvider(
      hiveService: hive,
      notificationPermissionCheck: () async => true,
    );
    byok = ByokProvider(storage: ByokStorageService(store: _MemoryByokStore()));
    planner = FinancialPlanProvider(
      storage: FinancialPlanStorageService(store: planStore),
      aiService: _StubPlannerAiService(),
    );
  }

  final FakeHiveService hive;
  final _MemoryPlanStore planStore;
  late final SettingsProvider settings;
  late final ByokProvider byok;
  late final FinancialPlanProvider planner;

  Widget wrap(Widget child, {bool largeText = false}) {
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
  group('OnboardingScreen (First-Launch Redesain)', () {
    testWidgets(
      'alur 3 slide lengkap menavigasi ke Wizard Planner tanpa tombol back di Step 1',
      (tester) async {
        final harness = _OnboardingHarness();
        await tester.pumpWidget(
          harness.wrap(
            OnboardingScreen(
              showPlannerAfterOnboarding: true,
              homeBuilder: _dummyHome,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Slide 1: Catat & Scan Instan
        expect(find.text('Monera'), findsOneWidget);
        expect(
          find.text('Catat pengeluaran dalam hitungan detik'),
          findsOneWidget,
        );
        expect(find.text('1 / 3'), findsOneWidget);
        await tester.tap(find.byKey(const Key('onboarding_next_button')));
        await tester.pumpAndSettle();

        // Slide 2: Asisten Keuangan AI
        expect(
          find.text('Tanya kondisi keuanganmu kapan saja'),
          findsOneWidget,
        );
        expect(find.text('2 / 3'), findsOneWidget);
        await tester.tap(find.byKey(const Key('onboarding_next_button')));
        await tester.pumpAndSettle();

        // Slide 3: Jembatan Smart Financial Planner
        expect(
          find.text('Susun rencana finansial yang pas untukmu'),
          findsOneWidget,
        );
        expect(find.text('3 / 3'), findsOneWidget);
        expect(find.byKey(const Key('onboarding_skip_top_button')), findsNothing);
        expect(
          find.byKey(const Key('onboarding_start_planner_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('onboarding_skip_to_home_button')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const Key('onboarding_start_planner_button')),
        );
        await tester.pumpAndSettle();

        // Masuk ke Wizard Step 1 mode onboarding: tombol Lewati ada, tombol Back tidak ada
        expect(find.byKey(const Key('planner_skip_button')), findsOneWidget);
        expect(find.byTooltip('Kembali'), findsNothing);
        expect(harness.hive.isFirstTime(), isFalse);
      },
    );

    testWidgets(
      'aksi Lewati dulu langsung ke Beranda menandai onboarding & planner selesai',
      (tester) async {
        final harness = _OnboardingHarness();
        await tester.pumpWidget(
          harness.wrap(
            OnboardingScreen(
              showPlannerAfterOnboarding: true,
              homeBuilder: _dummyHome,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('onboarding_skip_top_button')));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('onboarding_skip_to_home_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Beranda Root Test'), findsOneWidget);
        expect(harness.hive.isFirstTime(), isFalse);
        expect(harness.settings.hasCompletedInitialPlannerFlow, isTrue);
      },
    );

    testWidgets('tautan Kebijakan Privasi membuka dan menutup sheet kaca', (
      tester,
    ) async {
      final harness = _OnboardingHarness();
      await tester.pumpWidget(
        harness.wrap(
          OnboardingScreen(
            showPlannerAfterOnboarding: true,
            homeBuilder: _dummyHome,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('onboarding_skip_top_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('onboarding_privacy_link')));
      await tester.pumpAndSettle();

      expect(find.text('1. Penyimpanan Lokal Utama'), findsOneWidget);
      await tester.tap(find.text('Saya Mengerti'));
      await tester.pumpAndSettle();

      expect(find.text('1. Penyimpanan Lokal Utama'), findsNothing);
    });

    testWidgets(
      'chaos: gagal menulis Hive saat keluar onboarding tidak menjebak pengguna',
      (tester) async {
        final harness = _OnboardingHarness();
        await tester.pumpWidget(
          harness.wrap(
            OnboardingScreen(
              showPlannerAfterOnboarding: true,
              homeBuilder: _dummyHome,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('onboarding_skip_top_button')));
        await tester.pumpAndSettle();

        // Paksa semua penulisan Hive gagal
        harness.hive.failAfterWrites = 0;

        await tester.tap(
          find.byKey(const Key('onboarding_skip_to_home_button')),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Beranda Root Test'), findsOneWidget);
      },
    );

    testWidgets(
      'chaos: seluruh 3 slide onboarding aman bebas overflow di 320x568 + TextScaler 2.0',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final harness = _OnboardingHarness();
        await tester.pumpWidget(
          harness.wrap(
            OnboardingScreen(
              showPlannerAfterOnboarding: true,
              homeBuilder: _dummyHome,
            ),
            largeText: true,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('onboarding_next_button')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('onboarding_next_button')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
