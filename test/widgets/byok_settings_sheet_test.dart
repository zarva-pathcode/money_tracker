import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/settings/screens/settings_screen.dart';
import 'package:money_tracker/features/settings/widgets/byok_settings_sheet.dart';
import 'package:money_tracker/models/byok_config.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/byok_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/providers/subscription_provider.dart';
import 'package:money_tracker/services/byok_storage_service.dart';
import 'package:money_tracker/services/notification_service.dart';
import 'package:money_tracker/services/savings_service.dart';
import 'package:money_tracker/services/subscription_reminder_service.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_hive_service.dart';

class _MemoryStore implements SecureKeyValueStore {
  final Map<String, String> values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

Widget _buildApp({required ByokProvider byok, bool largeText = false}) {
  final hive = FakeHiveService();
  final settings = SettingsProvider(
    hiveService: hive,
    notificationPermissionCheck: () async => true,
  );
  final savings = SavingsService(hiveService: hive);
  final expense = ExpenseProvider(hiveService: hive, savingsService: savings);
  final plan = PlanProvider(hiveService: hive, savingsService: savings);
  final budget = BudgetProvider(hiveService: hive, expenseProvider: expense);
  final analysis = AnalysisProvider(expenseProvider: expense);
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

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsProvider>.value(value: settings),
      ChangeNotifierProvider<ByokProvider>.value(value: byok),
      ChangeNotifierProvider<ExpenseProvider>.value(value: expense),
      ChangeNotifierProvider<PlanProvider>.value(value: plan),
      ChangeNotifierProvider<BudgetProvider>.value(value: budget),
      ChangeNotifierProvider<AnalysisProvider>.value(value: analysis),
      ChangeNotifierProvider<SubscriptionProvider>.value(value: subscriptions),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: Builder(
        builder: (context) {
          const child = SettingsScreen(gatewayConfiguredOverride: true);
          if (!largeText) return child;
          return MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2.0)),
            child: child,
          );
        },
      ),
    ),
  );
}

Future<void> _openByokSheet(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(const Key('settings_byok_tile')),
    240,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.byKey(const Key('settings_byok_tile')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('paste AIza auto-detect Gemini, verifikasi, dan simpan', (
    tester,
  ) async {
    final store = _MemoryStore();
    final byok = ByokProvider(
      storage: ByokStorageService(store: store),
      verifier:
          (_) async => const ByokVerifyResult(
            valid: true,
            message: 'Kunci valid dan siap dipakai.',
            provider: 'gemini',
          ),
    );
    await byok.load();
    await tester.pumpWidget(_buildApp(byok: byok));
    await tester.pumpAndSettle();

    await _openByokSheet(tester);
    expect(find.text('Kunci API Pribadi'), findsOneWidget);
    expect(find.byKey(const Key('byok_api_key_field')), findsOneWidget);
    // Selector manual tertutup sebelum ada input.
    expect(find.byKey(const Key('byok_provider_gemini')), findsNothing);

    await tester.enterText(
      find.byKey(const Key('byok_api_key_field')),
      'AIzaSyTestGeminiKey123',
    );
    await tester.pumpAndSettle();

    expect(find.text('Terdeteksi: Gemini Pribadi'), findsOneWidget);
    expect(find.text('contoh: gemini-2.5-flash'), findsOneWidget);
    expect(find.byKey(const Key('byok_provider_gemini')), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('byok_verify_button')));
    await tester.tap(find.byKey(const Key('byok_verify_button')));
    await tester.pumpAndSettle();
    expect(find.text('Kunci valid dan siap dipakai.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('byok_save_button')));
    await tester.tap(find.byKey(const Key('byok_save_button')));
    await tester.pumpAndSettle();

    expect(byok.config.provider, ByokProviderType.gemini);
    expect(byok.config.apiKey, 'AIzaSyTestGeminiKey123');
    expect(store.values['byok_api_key'], 'AIzaSyTestGeminiKey123');
    expect(find.text('Kunci API Pribadi'), findsNothing);
  });

  testWidgets(
    'klik Ubah meng-override manual tanpa tertimpa edit minor dan ganti total mendeteksi ulang',
    (tester) async {
      ByokConfig? verified;
      final byok = ByokProvider(
        storage: ByokStorageService(store: _MemoryStore()),
        verifier: (config) async {
          verified = config;
          return const ByokVerifyResult(valid: true, message: 'Kunci valid.');
        },
      );
      await byok.load();
      await tester.pumpWidget(_buildApp(byok: byok));
      await tester.pumpAndSettle();

      await _openByokSheet(tester);

      await tester.enterText(
        find.byKey(const Key('byok_api_key_field')),
        'AIzaSyDemo1234',
      );
      await tester.pumpAndSettle();
      expect(find.text('Terdeteksi: Gemini Pribadi'), findsOneWidget);

      await tester.tap(find.byKey(const Key('byok_change_provider_button')));
      await tester.pumpAndSettle();
      for (final provider in const [
        'gemini',
        'openrouter',
        'openai',
        'deepseek',
        'groq',
      ]) {
        expect(find.byKey(Key('byok_provider_$provider')), findsOneWidget);
      }

      await tester.tap(find.byKey(const Key('byok_provider_openai')));
      await tester.pumpAndSettle();
      expect(find.text('Provider: OpenAI Pribadi'), findsOneWidget);
      expect(find.text('contoh: gpt-4o-mini'), findsOneWidget);

      // Edit minor mempertahankan pilihan manual.
      await tester.enterText(
        find.byKey(const Key('byok_api_key_field')),
        'AIzaSyDemo12345',
      );
      await tester.pumpAndSettle();
      expect(find.text('Provider: OpenAI Pribadi'), findsOneWidget);

      // Ganti total key ke Groq mendeteksi ulang otomatis.
      await tester.enterText(
        find.byKey(const Key('byok_api_key_field')),
        'gsk_groqBaru123456',
      );
      await tester.pumpAndSettle();
      expect(find.text('Terdeteksi: Groq Pribadi'), findsOneWidget);
      expect(find.text('contoh: llama-3.3-70b-versatile'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('byok_verify_button')));
      await tester.tap(find.byKey(const Key('byok_verify_button')));
      await tester.pumpAndSettle();
      expect(verified?.provider, ByokProviderType.groq);

      await tester.ensureVisible(find.byKey(const Key('byok_save_button')));
      await tester.tap(find.byKey(const Key('byok_save_button')));
      await tester.pumpAndSettle();
      expect(byok.config.provider, ByokProviderType.groq);
    },
  );

  testWidgets(
    'key ambigu atau asing membuka selector 5 provider otomatis dan aman di 320px + TextScaler 2.0',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final byok = ByokProvider(
        storage: ByokStorageService(store: _MemoryStore()),
        verifier:
            (_) async =>
                const ByokVerifyResult(valid: false, message: 'Kunci ditolak.'),
      );
      await byok.load();
      await tester.pumpWidget(_buildApp(byok: byok, largeText: true));
      await tester.pumpAndSettle();

      showByokSettingsSheet(tester.element(find.byType(SettingsScreen)));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('byok_api_key_field')),
        'sk-0123456789abcdef0123456789abcdef',
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.textContaining('Pilih provider secara manual'),
        findsOneWidget,
      );
      for (final provider in const [
        'gemini',
        'openrouter',
        'openai',
        'deepseek',
        'groq',
      ]) {
        expect(find.byKey(Key('byok_provider_$provider')), findsOneWidget);
      }
      expect(find.byKey(const Key('byok_clear_button')), findsOneWidget);
    },
  );
}
