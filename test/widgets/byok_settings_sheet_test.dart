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
import 'package:money_tracker/services/byok_storage_service.dart';
import 'package:money_tracker/services/savings_service.dart';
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

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsProvider>.value(value: settings),
      ChangeNotifierProvider<ByokProvider>.value(value: byok),
      ChangeNotifierProvider<ExpenseProvider>.value(value: expense),
      ChangeNotifierProvider<PlanProvider>.value(value: plan),
      ChangeNotifierProvider<BudgetProvider>.value(value: budget),
      ChangeNotifierProvider<AnalysisProvider>.value(value: analysis),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: Builder(
        builder: (context) {
          final child = const SettingsScreen(gatewayConfiguredOverride: true);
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

void main() {
  testWidgets('form BYOK menyimpan provider dan kunci lewat secure storage', (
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

    await tester.scrollUntilVisible(
      find.byKey(const Key('settings_byok_tile')),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('settings_byok_tile')));
    await tester.pumpAndSettle();
    expect(find.text('Kunci API Pribadi'), findsOneWidget);
    for (final provider in const [
      'none',
      'gemini',
      'openrouter',
      'openai',
      'deepseek',
      'groq',
    ]) {
      expect(find.byKey(Key('byok_provider_$provider')), findsOneWidget);
    }

    await tester.tap(find.byKey(const Key('byok_provider_gemini')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('byok_api_key_field')),
      'kunci-pribadi',
    );
    await tester.ensureVisible(find.byKey(const Key('byok_verify_button')));
    await tester.tap(find.byKey(const Key('byok_verify_button')));
    await tester.pumpAndSettle();
    expect(find.text('Kunci valid dan siap dipakai.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('byok_save_button')));
    await tester.tap(find.byKey(const Key('byok_save_button')));
    await tester.pumpAndSettle();

    expect(byok.config.provider, ByokProviderType.gemini);
    expect(byok.config.apiKey, 'kunci-pribadi');
    expect(store.values['byok_api_key'], 'kunci-pribadi');
    expect(find.text('Kunci API Pribadi'), findsNothing);
  });

  testWidgets('berpindah provider memperbarui hint dan mempertahankan aksi', (
    tester,
  ) async {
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

    await tester.scrollUntilVisible(
      find.byKey(const Key('settings_byok_tile')),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('settings_byok_tile')));
    await tester.pumpAndSettle();

    for (final pair in const [
      ('openai', 'contoh: gpt-4o-mini'),
      ('deepseek', 'contoh: deepseek-chat'),
      ('groq', 'contoh: llama-3.3-70b-versatile'),
    ]) {
      final pill = find.byKey(Key('byok_provider_${pair.$1}'));
      await tester.ensureVisible(pill);
      await tester.tap(pill);
      await tester.pumpAndSettle();

      expect(find.text(pair.$2), findsOneWidget);
      expect(find.byKey(const Key('byok_verify_button')), findsOneWidget);
      expect(find.byKey(const Key('byok_save_button')), findsOneWidget);
      expect(find.byKey(const Key('byok_clear_button')), findsOneWidget);
    }

    final openai = find.byKey(const Key('byok_provider_openai'));
    await tester.ensureVisible(openai);
    await tester.tap(openai);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('byok_api_key_field')),
      'kunci-openai',
    );
    await tester.ensureVisible(find.byKey(const Key('byok_verify_button')));
    await tester.tap(find.byKey(const Key('byok_verify_button')));
    await tester.pumpAndSettle();
    expect(verified?.provider, ByokProviderType.openai);

    await tester.ensureVisible(find.byKey(const Key('byok_save_button')));
    await tester.tap(find.byKey(const Key('byok_save_button')));
    await tester.pumpAndSettle();
    expect(byok.config.provider, ByokProviderType.openai);
  });

  testWidgets('form BYOK aman di 320px dan TextScaler 2.0', (tester) async {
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

    expect(tester.takeException(), isNull);
    expect(find.text('Kunci API Pribadi'), findsOneWidget);
    for (final provider in const [
      'none',
      'gemini',
      'openrouter',
      'openai',
      'deepseek',
      'groq',
    ]) {
      expect(find.byKey(Key('byok_provider_$provider')), findsOneWidget);
    }
  });
}
