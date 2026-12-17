import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:money_tracker/features/shell/screens/main_screen.dart';
import 'package:money_tracker/features/shell/widgets/voice_fab.dart';
import 'package:money_tracker/main.dart' as app;
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/byok_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/financial_plan_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/providers/subscription_provider.dart';
import 'package:money_tracker/providers/widget_provider.dart';
import 'package:money_tracker/services/backup_restore_service.dart';
import 'package:money_tracker/services/byok_storage_service.dart';
import 'package:money_tracker/services/dictionary_service.dart';
import 'package:money_tracker/services/financial_plan_storage_service.dart';
import 'package:money_tracker/services/gateway_planner_service.dart';
import 'package:money_tracker/services/notification_service.dart';
import 'package:money_tracker/services/savings_service.dart';
import 'package:money_tracker/services/speech_service.dart';
import 'package:money_tracker/services/subscription_reminder_service.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_recognition_error.dart' as stt;

import '../helpers/fake_hive_service.dart';

class _MemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> data = <String, String>{};

  @override
  Future<void> delete(String key) async => data.remove(key);

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async => data[key] = value;
}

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

class _NoopPlannerAiService implements PlannerAiService {
  @override
  void cancel() {}

  @override
  Future<PlannerFollowUpResult> fetchFollowUp({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
  }) async {
    return const PlannerFollowUpSuccess(questions: []);
  }

  @override
  Future<PlannerGenerateResult> generatePlan({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
    required List<PlannerFollowUpAnswer> answers,
  }) async {
    return const PlannerGenerateSuccess(options: []);
  }
}

class _FakeSpeech {
  _FakeSpeech({this.autoTranscript});

  final String? autoTranscript;
  bool permissionGranted = true;
  bool initializeResult = true;
  Completer<bool>? initGate;

  late final SpeechService service = SpeechService.forTesting(
    permissionCheck: () async => permissionGranted,
    initializer: ({onError, onStatus}) async {
      pluginError = onError;
      if (initGate != null) return initGate!.future;
      return initializeResult;
    },
    localesLoader: () async => const ['en_US', 'id_ID'],
    listenStarter: ({
      required void Function(String text, bool isFinal) onResult,
      required String? localeId,
      required bool cancelOnError,
      required bool holdToTalk,
      void Function(double level)? onSoundLevel,
    }) async {
      listenCalls++;
      latestLocale = localeId;
      latestHoldToTalk = holdToTalk;
      emit = onResult;
      emitSoundLevel = onSoundLevel;
      final transcript = autoTranscript;
      if (transcript != null) {
        onResult(transcript, true);
      }
    },
    stopInvoker: () async {
      stopCalls++;
    },
    cancelInvoker: () async {
      cancelCalls++;
    },
  );

  void Function(stt.SpeechRecognitionError)? pluginError;
  void Function(String text, bool isFinal)? emit;
  void Function(double level)? emitSoundLevel;
  int listenCalls = 0;
  int stopCalls = 0;
  int cancelCalls = 0;
  String? latestLocale;
  bool? latestHoldToTalk;

  void emitPartial(String text) => emit?.call(text, false);

  void emitFinal(String text) => emit?.call(text, true);

  void emitLevel(double level) => emitSoundLevel?.call(level);

  void triggerPluginError(String code) {
    pluginError?.call(stt.SpeechRecognitionError(code, true));
  }
}

class _VoiceHarness {
  final FakeHiveService hive = FakeHiveService();
  late final SavingsService savings;
  late final SettingsProvider settings;
  late final ExpenseProvider expense;
  late final PlanProvider plan;
  late final AnalysisProvider analysis;
  late final BudgetProvider budget;
  late final SubscriptionProvider subscriptions;
  late final ByokProvider byok;
  late final FinancialPlanProvider planner;
  late final WidgetProvider widgetProvider;
  late final BackupRestoreService backup;

  Future<void> init({bool withIncome = true}) async {
    if (withIncome) {
      await hive.addExpense(
        Expense(
          id: 'income-seed',
          title: 'Saldo Awal',
          amount: 1000000,
          date: DateTime.now(),
          category: 'Gaji',
          type: 'income',
        ),
      );
    }
    savings = SavingsService(hiveService: hive);
    settings = SettingsProvider(
      hiveService: hive,
      notificationPermissionCheck: () async => true,
    );
    expense = ExpenseProvider(
      hiveService: hive,
      savingsService: savings,
      syncRecentWidget: false,
    );
    plan = PlanProvider(hiveService: hive, savingsService: savings);
    analysis = AnalysisProvider(expenseProvider: expense);
    budget = BudgetProvider(hiveService: hive, expenseProvider: expense);
    subscriptions = SubscriptionProvider(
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
    byok = ByokProvider(
      storage: ByokStorageService(store: _MemorySecureStore()),
    );
    planner = FinancialPlanProvider(
      storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
      aiService: _NoopPlannerAiService(),
    );
    widgetProvider = WidgetProvider(hiveService: hive);
    backup = BackupRestoreService(hiveService: hive);
  }

  Widget app(
    Widget home, {
    bool disableAnimations = true,
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    return MultiProvider(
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
        ChangeNotifierProvider<FinancialPlanProvider>.value(value: planner),
        ChangeNotifierProvider<WidgetProvider>.value(value: widgetProvider),
        Provider<BackupRestoreService>.value(value: backup),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(390, 844),
            disableAnimations: disableAnimations,
            textScaler: textScaler,
          ),
          child: home,
        ),
      ),
    );
  }
}

Future<TestGesture> _holdVoiceFab(WidgetTester tester) async {
  final gesture = await tester.startGesture(
    tester.getCenter(find.byType(VoiceFab)),
  );
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump();
  await tester.pump();
  return gesture;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('id_ID', null);
    await DictionaryService.instance.init();
  });

  tearDown(() {
    app.pendingWidgetUri = null;
    app.onWidgetVoiceTrigger = null;
  });

  testWidgets('Voice valid -> evaluasi overspend -> simpan transaksi', (
    tester,
  ) async {
    final harness = _VoiceHarness();
    await harness.init();
    final speech = _FakeSpeech(autoTranscript: 'beli makan siang 25 ribu');

    await tester.pumpWidget(
      harness.app(MainScreen(speechService: speech.service)),
    );
    await tester.pumpAndSettle();

    final gesture = await _holdVoiceFab(tester);
    expect(find.text('Mendengarkan...'), findsOneWidget);
    expect(speech.latestLocale, 'id_ID');
    expect(speech.latestHoldToTalk, isTrue);
    // Overlay tidak boleh menggantung pumpAndSettle saat disableAnimations.
    await tester.pumpAndSettle();
    expect(find.text('Mendengarkan...'), findsOneWidget);

    await gesture.up();
    await tester.pumpAndSettle();

    final saved =
        harness.expense.expenses
            .where((e) => e.type == 'expense' && e.amount == 25000)
            .toList();
    expect(saved, hasLength(1));
    expect(saved.single.category, 'Makanan');
    expect(speech.stopCalls, 1);
    expect(find.text('Mendengarkan...'), findsNothing);
  });

  testWidgets('geser ke atas membatalkan rekaman tanpa menyimpan transaksi', (
    tester,
  ) async {
    final harness = _VoiceHarness();
    await harness.init();
    final speech = _FakeSpeech(autoTranscript: 'beli kopi 25 ribu');

    await tester.pumpWidget(
      harness.app(MainScreen(speechService: speech.service)),
    );
    await tester.pumpAndSettle();

    final gesture = await _holdVoiceFab(tester);
    expect(find.text('Mendengarkan...'), findsOneWidget);

    await gesture.moveBy(const Offset(0, -100));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(speech.cancelCalls, greaterThanOrEqualTo(1));
    expect(harness.expense.expenses.where((e) => e.amount == 25000), isEmpty);
    expect(find.text('Mendengarkan...'), findsNothing);
  });

  testWidgets('error STT menampilkan pesan ramah, bukan crash', (tester) async {
    final harness = _VoiceHarness();
    await harness.init();
    final speech = _FakeSpeech();

    await tester.pumpWidget(
      harness.app(MainScreen(speechService: speech.service)),
    );
    await tester.pumpAndSettle();

    final gesture = await _holdVoiceFab(tester);
    expect(find.text('Mendengarkan...'), findsOneWidget);

    speech.triggerPluginError('error_no_match');
    await tester.pumpAndSettle();

    expect(find.textContaining('Suara tidak terdeteksi'), findsOneWidget);
    expect(find.text('Mendengarkan...'), findsNothing);
    expect(harness.expense.expenses.where((e) => e.type == 'expense'), isEmpty);

    await gesture.up();
    await tester.pump();
  });

  testWidgets('izin mikrofon ditolak menampilkan pesan jelas tanpa crash', (
    tester,
  ) async {
    final harness = _VoiceHarness();
    await harness.init();
    final speech =
        _FakeSpeech()
          ..permissionGranted = false
          ..initializeResult = false;

    await tester.pumpWidget(
      harness.app(MainScreen(speechService: speech.service)),
    );
    await tester.pumpAndSettle();

    final gesture = await _holdVoiceFab(tester);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Izin mikrofon belum diberikan'),
      findsOneWidget,
    );
    expect(find.text('Mendengarkan...'), findsNothing);
    expect(speech.listenCalls, 0);

    await gesture.up();
    await tester.pump();
  });

  testWidgets('lepas jari saat inisialisasi belum selesai tidak mulai rekam', (
    tester,
  ) async {
    final harness = _VoiceHarness();
    await harness.init();
    final speech = _FakeSpeech()..initGate = Completer<bool>();

    await tester.pumpWidget(
      harness.app(MainScreen(speechService: speech.service)),
    );
    await tester.pumpAndSettle();

    final gesture = await _holdVoiceFab(tester);
    await gesture.up();
    await tester.pump();

    speech.initGate!.complete(true);
    await tester.pumpAndSettle();

    expect(speech.listenCalls, 0);
    expect(find.text('Mendengarkan...'), findsNothing);
    expect(harness.expense.expenses.where((e) => e.type == 'expense'), isEmpty);
  });

  testWidgets(
    'deep link voice membuka alur rekam lalu simpan tanpa black screen',
    (tester) async {
      final harness = _VoiceHarness();
      await harness.init();
      final speech = _FakeSpeech(autoTranscript: 'gaji 5 juta');
      app.pendingWidgetUri = Uri.parse('expenseTracker://add?voice=true');

      await tester.pumpWidget(
        harness.app(MainScreen(speechService: speech.service)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mendengarkan...'), findsOneWidget);
      expect(find.text('Selesai & Simpan'), findsOneWidget);

      await tester.tap(find.text('Selesai & Simpan'));
      await tester.pumpAndSettle();

      expect(
        harness.expense.expenses.where(
          (e) => e.type == 'income' && e.amount == 5000000,
        ),
        hasLength(1),
      );
      expect(find.byType(MainScreen), findsOneWidget);
      expect(find.text('Mendengarkan...'), findsNothing);
    },
  );

  testWidgets('overlay rekaman aman di 320px + TextScaler 2.0', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final harness = _VoiceHarness();
    await harness.init();
    final speech = _FakeSpeech();

    await tester.pumpWidget(
      harness.app(
        MainScreen(speechService: speech.service),
        textScaler: const TextScaler.linear(2.0),
      ),
    );
    await tester.pumpAndSettle();

    final gesture = await _holdVoiceFab(tester);
    speech.emitPartial('beli makan siang dua puluh lima ribu');
    await tester.pumpAndSettle();

    expect(find.text('Mendengarkan...'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await gesture.moveBy(const Offset(0, -100));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('partial live dan indikator suara tampil lalu final menyimpan', (
    tester,
  ) async {
    final harness = _VoiceHarness();
    await harness.init();
    final speech = _FakeSpeech();

    await tester.pumpWidget(
      harness.app(MainScreen(speechService: speech.service)),
    );
    await tester.pumpAndSettle();

    final gesture = await _holdVoiceFab(tester);
    speech.emitPartial('beli makan');
    speech.emitLevel(8.0);
    await tester.pump();

    expect(find.text('"beli makan"'), findsOneWidget);
    expect(find.byKey(const Key('voice_sound_level')), findsOneWidget);
    expect(speech.latestHoldToTalk, isTrue);

    speech.emitFinal('beli makan siang 25 ribu');
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    final saved =
        harness.expense.expenses
            .where((e) => e.type == 'expense' && e.amount == 25000)
            .toList();
    expect(saved, hasLength(1));
    expect(saved.single.category, 'Makanan');
  });

  testWidgets('fast-finish memakai partial saat final tidak kunjung datang', (
    tester,
  ) async {
    final harness = _VoiceHarness();
    await harness.init();
    final speech = _FakeSpeech();

    await tester.pumpWidget(
      harness.app(MainScreen(speechService: speech.service)),
    );
    await tester.pumpAndSettle();

    final gesture = await _holdVoiceFab(tester);
    speech.emitPartial('beli kopi 25 ribu');
    await tester.pump();
    await gesture.up();

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    final saved =
        harness.expense.expenses
            .where((e) => e.type == 'expense' && e.amount == 25000)
            .toList();
    expect(saved, hasLength(1));
    expect(saved.single.category, 'Makanan');
    expect(find.text('Mendengarkan...'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('deep link memakai mode non-tahan', (tester) async {
    final harness = _VoiceHarness();
    await harness.init();
    final speech = _FakeSpeech(autoTranscript: 'gaji 5 juta');
    app.pendingWidgetUri = Uri.parse('expenseTracker://add?voice=true');

    await tester.pumpWidget(
      harness.app(MainScreen(speechService: speech.service)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mendengarkan...'), findsOneWidget);
    expect(speech.latestHoldToTalk, isFalse);

    await tester.tap(find.text('Selesai & Simpan'));
    await tester.pumpAndSettle();
  });

  testWidgets(
    'ucapan non-transaksi ditolak dengan pesan contoh format di 320px + TextScaler 2.0',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final harness = _VoiceHarness();
      await harness.init();
      final speech = _FakeSpeech(autoTranscript: 'halo tes satu dua tiga');
      final initialCount = harness.expense.expenses.length;

      await tester.pumpWidget(
        harness.app(
          MainScreen(speechService: speech.service),
          textScaler: const TextScaler.linear(2.0),
        ),
      );
      await tester.pumpAndSettle();

      final gesture = await _holdVoiceFab(tester);
      expect(find.text('Mendengarkan...'), findsOneWidget);

      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text(
          'Ucapan tidak dikenali sebagai transaksi. Coba ucapkan seperti: '
          "'beli makan siang 25 ribu' atau 'gaji 5 juta'.",
        ),
        findsOneWidget,
      );
      expect(harness.expense.expenses.length, initialCount);
      expect(find.text('Mendengarkan...'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
