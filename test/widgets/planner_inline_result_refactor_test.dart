import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/features/planner/models/planner_revision.dart';
import 'package:money_tracker/features/planner/screens/financial_plan_result_screen.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/providers/financial_plan_provider.dart';
import 'package:money_tracker/services/financial_plan_storage_service.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';
import 'package:money_tracker/services/gateway_planner_service.dart';
import 'package:money_tracker/services/plan_rebalancer.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:provider/provider.dart';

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

  @override
  void cancel() {}

  @override
  Future<PlannerFollowUpResult> fetchFollowUp({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
  }) async {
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

FinancialPlanOption _optionWithExplainability() {
  final base = _beforeOption();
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
    actionSteps: const <String>[
      'Catat pengeluaran makan harian.',
      'Sisihkan tabungan di awal bulan.',
    ],
  );
}

FinancialPlanProfile _profileFrom(FinancialPlanOption option) {
  return FinancialPlanProfile(
    id: 'plan-inline-test',
    createdAt: DateTime(2026, 12, 18, 9),
    updatedAt: DateTime(2026, 12, 18, 9),
    input: _input,
    diagnosis: _diag,
    options: <FinancialPlanOption>[option],
    selectedOptionId: option.id,
    isAiPersonalized: true,
  );
}

AiPlannerOptionDraft _revisedDraft({required String id}) {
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

PlannerRevisionResult _successResult({required String optionId}) {
  return PlannerRevisionResult(
    revisedOption: _revisedDraft(id: optionId),
    revisionExplanation: const PlannerRevisionExplanation(
      acknowledgedFeedback: 'Sanggahan makan mepet sudah dipahami.',
      changesMade: <String>[
        'Porsi makan dinaikkan.',
        'Tabungan diturunkan sedikit.',
      ],
      tradeOffImpact: 'Target impian lebih lambat satu bulan.',
      constraintNote: 'Tagihan tetap dijaga karena dikunci.',
    ),
    respectedLockedCategories: const <String>{'Tagihan'},
    remainingQuota: 8,
    meta: const AiResponseMeta(
      modeUsed: AiChatMode.thinking,
      providerUsed: 'gemini',
    ),
  );
}

Widget _wrap({
  required Widget child,
  required FinancialPlanProvider planner,
  bool largeText = false,
}) {
  return ChangeNotifierProvider<FinancialPlanProvider>.value(
    value: planner,
    child: MaterialApp(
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
    ),
  );
}

String _descendantText(WidgetTester tester, Finder parent) {
  return tester
      .widgetList<Text>(
        find.descendant(of: parent, matching: find.byType(Text)),
      )
      .map((text) => text.data ?? '')
      .join('|');
}

Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    400,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'kartu detail inline informatif, tanpa Bedah AI, aman di 320px + TextScaler 2.0 dengan disableAnimations',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final option = _optionWithExplainability();
      final planner = FinancialPlanProvider(
        storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
        aiService: _FakeRevisionService(const <Object>[]),
      );

      await tester.pumpWidget(
        _wrap(
          child: FinancialPlanResultScreen(profile: _profileFrom(option)),
          planner: planner,
          largeText: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('planner_apply_button')), findsOneWidget);
      expect(find.byKey(const Key('planner_ask_ai_button')), findsNothing);
      expect(find.text('Bedah AI'), findsNothing);
      expect(find.text('Bedah Rencana dengan AI'), findsNothing);
      expect(find.text('Ubah Porsi Manual'), findsNothing);
      expect(find.text('Diskusi / Sanggah AI'), findsNothing);

      await _scrollTo(
        tester,
        find.byKey(const Key('planner_inline_edit_toggle')),
      );
      expect(find.byKey(const Key('planner_metric_daily')), findsOneWidget);
      expect(find.byKey(const Key('planner_metric_saving')), findsOneWidget);
      expect(find.byKey(const Key('planner_metric_fixed')), findsOneWidget);
      expect(find.byKey(const Key('planner_metric_target')), findsOneWidget);
      expect(find.byKey(const Key('planner_framework_card')), findsOneWidget);
      expect(find.byKey(const Key('planner_framework_basis')), findsOneWidget);
      expect(find.byKey(const Key('planner_framework_why')), findsOneWidget);
      expect(find.byKey(const Key('planner_tradeoff_box')), findsOneWidget);
      expect(find.byKey(const Key('planner_action_steps')), findsOneWidget);
      expect(find.text('Langkah Aksi'), findsOneWidget);
      expect(
        find.byKey(const Key('planner_category_rationale_Makanan')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('planner_inline_revision_section')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'kunci inline dan Atur Porsi memperbarui Jatah Hari Ini real-time tanpa modal, lalu Reset ke Saran AI',
    (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final option = _optionWithExplainability();
      final planner = FinancialPlanProvider(
        storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
        aiService: _FakeRevisionService(const <Object>[]),
      );
      final currency = NumberFormat.currency(
        locale: 'id_ID',
        symbol: 'Rp ',
        decimalDigits: 0,
      );
      final initialAmounts = PlanRebalancer.amountsFromOption(option);

      await tester.pumpWidget(
        _wrap(
          child: FinancialPlanResultScreen(profile: _profileFrom(option)),
          planner: planner,
        ),
      );
      await tester.pumpAndSettle();

      await _scrollTo(
        tester,
        find.byKey(const Key('planner_inline_edit_toggle')),
      );
      await tester.tap(find.byKey(const Key('planner_inline_edit_toggle')));
      await tester.pumpAndSettle();
      expect(find.text('Selesai'), findsOneWidget);
      expect(
        find.byKey(const Key('planner_inline_slider_Makanan')),
        findsOneWidget,
      );

      final beforeDaily = _descendantText(
        tester,
        find.byKey(const Key('planner_metric_daily')),
      );

      // Kunci Makanan agar porsi tidak ikut bergeser.
      final lockMakanan = find.byKey(const Key('planner_lock_Makanan'));
      await tester.ensureVisible(lockMakanan);
      await tester.pumpAndSettle();
      await tester.tap(lockMakanan);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('planner_category_row_Makanan')),
          matching: find.byIcon(Icons.lock),
        ),
        findsOneWidget,
      );

      final plusTransportasi = find.byKey(
        const Key('planner_inline_plus_Transportasi'),
      );
      await tester.ensureVisible(plusTransportasi);
      await tester.pumpAndSettle();
      await tester.tap(plusTransportasi);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('app_glass_sheet_surface')), findsNothing);
      expect(
        _descendantText(
          tester,
          find.byKey(const Key('planner_category_row_Makanan')),
        ),
        contains(currency.format(initialAmounts['Makanan']!)),
      );
      expect(
        _descendantText(
          tester,
          find.byKey(const Key('planner_category_row_Transportasi')),
        ),
        isNot(contains(currency.format(initialAmounts['Transportasi']!))),
      );
      expect(
        _descendantText(
          tester,
          find.byKey(const Key('planner_metric_daily')),
        ),
        isNot(beforeDaily),
      );
      expect(
        find.byKey(const Key('planner_inline_reset_button')),
        findsOneWidget,
      );

      // Kunci semua pos lain lalu coba geser Transportasi: pesan inline muncul.
      final categories = initialAmounts.keys
          .where((key) => key != 'Transportasi')
          .toList(growable: false);
      for (final category in categories) {
        final lock = find.byKey(Key('planner_lock_$category'));
        await tester.ensureVisible(lock);
        await tester.pumpAndSettle();
        final icon = tester.widget<IconButton>(lock).icon;
        if (icon is Icon && icon.icon == Icons.lock) continue;
        await tester.tap(lock);
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(plusTransportasi);
      await tester.pumpAndSettle();
      await tester.tap(plusTransportasi);
      await tester.pumpAndSettle();
      expect(find.text(PlanRebalancer.lockMessage), findsOneWidget);

      final reset = find.byKey(const Key('planner_inline_reset_button'));
      await tester.ensureVisible(reset);
      await tester.pumpAndSettle();
      await tester.tap(reset);
      await tester.pumpAndSettle();
      expect(find.text(PlanRebalancer.lockMessage), findsNothing);
      expect(
        _descendantText(
          tester,
          find.byKey(const Key('planner_category_row_Transportasi')),
        ),
        contains(currency.format(initialAmounts['Transportasi']!)),
      );
      expect(find.byKey(const Key('planner_inline_reset_button')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'validasi klien, 422 OFF_TOPIC tampil inline tanpa retry, lalu error transien Coba Lagi dan 422 tetap mempertahankan teks',
    (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final option = _beforeOption();
      final fake = _FakeRevisionService(<Object>[
        const PlannerOffTopicFeedbackException(
          message: 'Sanggahan di luar topik keuangan.',
        ),
        const PlannerRevisionException(
          code: 'UPSTREAM_ERROR',
          message: 'Server AI sedang bermasalah. Coba lagi.',
          retryable: true,
          statusCode: 503,
        ),
        _successResult(optionId: option.id),
      ]);
      final planner = FinancialPlanProvider(
        storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
        aiService: fake,
      );

      await tester.pumpWidget(
        _wrap(
          child: FinancialPlanResultScreen(profile: _profileFrom(option)),
          planner: planner,
        ),
      );
      await tester.pumpAndSettle();

      final inputFinder = find.byKey(const Key('planner_revision_input'));
      await _scrollTo(tester, inputFinder);

      Future<void> submitText(String text) async {
        await tester.enterText(inputFinder, text);
        await tester.pumpAndSettle();
        final submit = find.byKey(
          const Key('planner_revision_submit_button'),
        );
        await tester.ensureVisible(submit);
        await tester.pumpAndSettle();
        await tester.tap(submit);
        await tester.pumpAndSettle();
      }

      await submitText('ab');
      expect(
        find.byKey(const Key('planner_revision_validation_error')),
        findsOneWidget,
      );
      expect(fake.reviseCalls, 0);

      await submitText('x' * 501);
      expect(
        find.byKey(const Key('planner_revision_validation_error')),
        findsOneWidget,
      );
      expect(fake.reviseCalls, 0);

      await submitText('Pos makan terlalu mepet');
      expect(fake.reviseCalls, 1);
      expect(
        find.byKey(const Key('planner_revision_off_topic_banner')),
        findsOneWidget,
      );
      expect(find.text('Sanggahan di luar topik keuangan.'), findsOneWidget);
      expect(
        find.byKey(const Key('planner_revision_retry_button')),
        findsNothing,
      );
      expect(
        tester.widget<TextField>(inputFinder).controller!.text,
        'Pos makan terlalu mepet',
      );

      await submitText('Kurangi hiburan, tambah tabungan');
      expect(fake.reviseCalls, 2);
      expect(
        find.byKey(const Key('planner_revision_error_banner')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('planner_revision_retry_button')),
        findsOneWidget,
      );
      expect(
        tester.widget<TextField>(inputFinder).controller!.text,
        'Kurangi hiburan, tambah tabungan',
      );

      final retry = find.byKey(const Key('planner_revision_retry_button'));
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      await tester.tap(retry);
      await tester.pumpAndSettle();

      expect(fake.reviseCalls, 3);
      expect(find.byKey(const Key('planner_revision_result')), findsOneWidget);
      expect(
        find.text('Sanggahan makan mepet sudah dipahami.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('planner_revision_tradeoff')), findsOneWidget);
      expect(
        find.byKey(const Key('planner_revision_constraint_note')),
        findsOneWidget,
      );
      expect(
        tester.widget<TextField>(inputFinder).controller!.text,
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '200 OK memperbarui kartu di tempat, menampilkan delta dan Terjaga, lalu Urungkan Revisi mengembalikan opsi semula',
    (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final option = _optionWithExplainability();
      final fake = _FakeRevisionService(<Object>[
        _successResult(optionId: option.id),
      ]);
      final planner = FinancialPlanProvider(
        storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
        aiService: fake,
      );

      await tester.pumpWidget(
        _wrap(
          child: FinancialPlanResultScreen(profile: _profileFrom(option)),
          planner: planner,
        ),
      );
      await tester.pumpAndSettle();

      final inputFinder = find.byKey(const Key('planner_revision_input'));
      await _scrollTo(tester, inputFinder);
      expect(
        find.byKey(const Key('planner_inline_locked_chip')),
        findsOneWidget,
      );
      expect(find.text('Terkunci: Tagihan'), findsOneWidget);

      await tester.enterText(inputFinder, 'Pos makan terlalu mepet');
      await tester.pumpAndSettle();
      final submit = find.byKey(const Key('planner_revision_submit_button'));
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text('Detail Seimbang Revisi'), findsOneWidget);
      expect(find.byKey(const Key('planner_revision_result')), findsOneWidget);
      expect(
        find.byKey(const Key('planner_metric_daily_delta')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('planner_category_delta_Makanan')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('planner_category_locked_badge_Tagihan')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('planner_revision_undo_button')), findsOneWidget);

      final undo = find.byKey(const Key('planner_revision_undo_button'));
      await tester.ensureVisible(undo);
      await tester.pumpAndSettle();
      await tester.tap(undo);
      await tester.pumpAndSettle();

      expect(find.text('Detail ${option.name}'), findsOneWidget);
      expect(find.byKey(const Key('planner_revision_result')), findsNothing);
      expect(
        find.byKey(const Key('planner_category_delta_Makanan')),
        findsNothing,
      );
      expect(find.byKey(const Key('planner_metric_daily_delta')), findsNothing);
      expect(find.byKey(const Key('planner_inline_reset_button')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'tiga putaran revisi berhenti dengan keterangan batas dan Urungkan Revisi memulihkan input',
    (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final option = _beforeOption();
      final fake = _FakeRevisionService(<Object>[
        _successResult(optionId: option.id),
        _successResult(optionId: option.id),
        _successResult(optionId: option.id),
      ]);
      final planner = FinancialPlanProvider(
        storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
        aiService: fake,
      );

      await tester.pumpWidget(
        _wrap(
          child: FinancialPlanResultScreen(profile: _profileFrom(option)),
          planner: planner,
        ),
      );
      await tester.pumpAndSettle();

      final inputFinder = find.byKey(const Key('planner_revision_input'));
      await _scrollTo(tester, inputFinder);
      for (final feedback in <String>[
        'Pos makan terlalu mepet',
        'Kurangi hiburan, tambah tabungan',
        'Percepat target impian',
      ]) {
        await tester.enterText(inputFinder, feedback);
        await tester.pumpAndSettle();
        final submit = find.byKey(
          const Key('planner_revision_submit_button'),
        );
        await tester.ensureVisible(submit);
        await tester.pumpAndSettle();
        await tester.tap(submit);
        await tester.pumpAndSettle();
      }

      expect(fake.reviseCalls, 3);
      expect(
        find.byKey(const Key('planner_revision_turn_limit')),
        findsOneWidget,
      );
      final submit = find.byKey(const Key('planner_revision_submit_button'));
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);

      final undo = find.byKey(const Key('planner_revision_undo_button'));
      await tester.ensureVisible(undo);
      await tester.pumpAndSettle();
      await tester.tap(undo);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('planner_revision_turn_limit')),
        findsNothing,
      );
      expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
      expect(tester.takeException(), isNull);
    },
  );
}
