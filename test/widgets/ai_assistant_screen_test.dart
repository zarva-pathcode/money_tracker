import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/ai/screens/ai_assistant_screen.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/providers/ai_chat_provider.dart';
import 'package:money_tracker/providers/byok_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/services/byok_storage_service.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_ai_service.dart';
import '../helpers/fake_hive_service.dart';

const _success = AiChatSuccess(
  reply:
      'Pengeluaran Minggu 3 naik karena 3 transaksi di luar pola rutin pada '
      'pos Makanan dan Transportasi.',
  insightCard: AiInsightCard(
    title: 'Pengeluaran Minggu 3',
    deltaLabel: '+24% vs rata-rata',
    value: 'Rp 520.000',
    subvalue: 'Rata-rata Rp 418.000',
    rows: [
      AiInsightRow(label: 'Makanan (3 transaksi)', value: '–Rp 210.000'),
      AiInsightRow(
        label: 'Target jatah harian baru',
        value: '+Rp 95.000/hr',
        tone: AiInsightTone.positive,
      ),
    ],
  ),
  suggestedActions: [
    AiSuggestedAction(
      id: 'copy',
      label: 'Salin',
      type: AiSuggestedActionType.copy,
    ),
    AiSuggestedAction(
      id: 'regenerate',
      label: 'Buat Ulang',
      type: AiSuggestedActionType.regenerate,
    ),
    AiSuggestedAction(
      id: 'open_statistics',
      label: 'Statistik',
      type: AiSuggestedActionType.openStatistics,
    ),
  ],
);

const _thinkingSuccess = AiChatSuccess(
  reply: 'Analisis mendalam selesai.',
  meta: AiResponseMeta(
    modeUsed: AiChatMode.thinking,
    providerUsed: 'openrouter',
    isFallback: true,
    isByok: true,
  ),
);

const _timeout = AiChatError(
  code: 'GATEWAY_TIMEOUT',
  message: 'Permintaan melewati batas waktu atau batas akses sementara.',
  retryable: true,
  retryAfterSeconds: 8,
);

class _MemoryStore implements SecureKeyValueStore {
  _MemoryStore({this.provider, this.apiKey});

  final String? provider;
  final String? apiKey;
  final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> read(String key) async {
    if (key == 'byok_provider' && provider != null) return provider;
    if (key == 'byok_api_key' && apiKey != null) return apiKey;
    return _values[key];
  }

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<void> delete(String key) async => _values.remove(key);
}

Widget _buildApp({
  required FakeAiService ai,
  VoidCallback? onOpenStatistics,
  bool largeText = false,
  bool byokActive = false,
  int? remainingQuota,
  int? quotaLimit,
}) {
  final hive = FakeHiveService();
  final settings = SettingsProvider(hiveService: hive);
  if (remainingQuota != null) {
    settings.recordChatQuota(remainingQuota, quotaLimit: quotaLimit);
  }
  final byok = ByokProvider(
    storage: ByokStorageService(
      store: _MemoryStore(
        provider: byokActive ? 'gemini' : null,
        apiKey: byokActive ? 'kunci-pribadi' : null,
      ),
    ),
  );
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsProvider>.value(value: settings),
      ChangeNotifierProvider<ByokProvider>.value(value: byok),
      ChangeNotifierProvider<AiChatProvider>(
        create: (_) => AiChatProvider(aiService: ai),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: AiAssistantScreen(onOpenStatistics: onOpenStatistics),
      builder:
          largeText
              ? (context, child) {
                final media = MediaQuery.of(context);
                return MediaQuery(
                  data: media.copyWith(
                    textScaler: const TextScaler.linear(2.0),
                  ),
                  child: child!,
                );
              }
              : null,
    ),
  );
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('AiAssistantScreen — empat state', () {
    testWidgets('idle menampilkan quick prompt dan memicu loading', (
      tester,
    ) async {
      _setViewport(tester, const Size(390, 844));
      final ai = FakeAiService();
      await tester.pumpWidget(_buildApp(ai: ai));
      await tester.pumpAndSettle();

      expect(find.text('Ada yang ingin dicek hari ini?'), findsOneWidget);
      expect(find.byKey(const Key('ai_prompt_0')), findsOneWidget);

      await tester.tap(find.byKey(const Key('ai_prompt_0')));
      await tester.pump();

      expect(
        find.text('Menganalisis transaksi periode ini...'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('ai_stop_button')), findsOneWidget);
      expect(ai.requests, hasLength(1));
      expect(ai.requests.single.message, 'Kenapa pengeluaran minggu ini naik?');
    });

    testWidgets('hasil merender teks, insight card, dan aksi', (tester) async {
      _setViewport(tester, const Size(390, 844));
      final ai = FakeAiService();
      await tester.pumpWidget(_buildApp(ai: ai));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('ai_prompt_0')));
      await tester.pump();
      ai.completeLast(_success);
      await tester.pumpAndSettle();

      expect(find.text(_success.reply), findsOneWidget);
      expect(find.text('Pengeluaran Minggu 3'), findsOneWidget);
      expect(find.text('Rp 520.000'), findsOneWidget);
      expect(find.text('Salin'), findsOneWidget);
      expect(find.text('Buat Ulang'), findsOneWidget);
      expect(find.text('Statistik'), findsOneWidget);
    });

    testWidgets('selector Thinking mengirim mode thinking dan caption meta', (
      tester,
    ) async {
      _setViewport(tester, const Size(390, 844));
      final ai = FakeAiService();
      await tester.pumpWidget(_buildApp(ai: ai, byokActive: true));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ai_mode_status')), findsOneWidget);
      expect(find.text('BYOK'), findsOneWidget);
      await tester.tap(find.byKey(const Key('ai_mode_status')));
      await tester.pumpAndSettle();
      expect(find.text('API Key Pribadi aktif'), findsOneWidget);
      expect(find.byKey(const Key('ai_quota_linear_bar')), findsOneWidget);
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('ai_mode_thinking')));
      await tester.pump();

      await tester.tap(find.byKey(const Key('ai_prompt_0')));
      await tester.pump();
      expect(ai.requests.single.mode, AiChatMode.thinking);

      ai.completeLast(_thinkingSuccess);
      await tester.pumpAndSettle();

      expect(
        find.text('Mode Thinking · Server Cadangan · API Key Pribadi'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('ai_meta_caption')), findsOneWidget);
    });

    testWidgets('Buat Ulang mengirim ulang prompt terakhir', (tester) async {
      _setViewport(tester, const Size(390, 844));
      final ai = FakeAiService();
      await tester.pumpWidget(_buildApp(ai: ai));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('ai_prompt_0')));
      await tester.pump();
      ai.completeLast(_success);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buat Ulang'));
      await tester.pump();

      expect(ai.requests, hasLength(2));
      expect(ai.requests.last.message, ai.requests.first.message);
      expect(
        find.text('Menganalisis transaksi periode ini...'),
        findsOneWidget,
      );
    });

    testWidgets('Salin menyalin jawaban ke clipboard', (tester) async {
      _setViewport(tester, const Size(390, 844));
      final clipboard = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') clipboard.add(call);
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      final ai = FakeAiService();
      await tester.pumpWidget(_buildApp(ai: ai));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('ai_prompt_0')));
      await tester.pump();
      ai.completeLast(_success);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Salin'));
      await tester.pump();

      expect(clipboard, isNotEmpty);
      expect((clipboard.last.arguments as Map)['text'], _success.reply);
    });

    testWidgets('Stop kembali ke idle dan respons telat tidak dirender', (
      tester,
    ) async {
      _setViewport(tester, const Size(390, 844));
      final ai = FakeAiService();
      await tester.pumpWidget(_buildApp(ai: ai));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('ai_prompt_0')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('ai_stop_button')));
      await tester.pumpAndSettle();

      expect(find.text('Ada yang ingin dicek hari ini?'), findsOneWidget);
      expect(ai.cancelCalled, isTrue);

      ai.completeLast(_success);
      await tester.pumpAndSettle();

      expect(find.text('Ada yang ingin dicek hari ini?'), findsOneWidget);
      expect(find.text('Salin'), findsNothing);
    });

    testWidgets('error menampilkan Coba Lagi dan mengulang prompt', (
      tester,
    ) async {
      _setViewport(tester, const Size(390, 844));
      final ai = FakeAiService();
      await tester.pumpWidget(_buildApp(ai: ai));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('ai_prompt_0')));
      await tester.pump();
      ai.completeLast(_timeout);
      await tester.pumpAndSettle();

      expect(find.text('Asisten sedang padat'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
      expect(find.text('Buka Statistik'), findsOneWidget);

      await tester.tap(find.byKey(const Key('ai_retry_button')));
      await tester.pump();

      expect(ai.requests, hasLength(2));
      expect(ai.requests.last.message, ai.requests.first.message);
    });

    testWidgets('Buka Statistik menutup layar dan memanggil callback', (
      tester,
    ) async {
      _setViewport(tester, const Size(390, 844));
      var openedStatistics = false;
      final ai = FakeAiService();
      await tester.pumpWidget(
        _buildApp(ai: ai, onOpenStatistics: () => openedStatistics = true),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('ai_prompt_0')));
      await tester.pump();
      ai.completeLast(_timeout);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('ai_open_statistics_button')));
      await tester.pumpAndSettle();

      expect(openedStatistics, isTrue);
    });

    testWidgets('Percakapan baru mereset hasil ke idle', (tester) async {
      _setViewport(tester, const Size(390, 844));
      final ai = FakeAiService();
      await tester.pumpWidget(_buildApp(ai: ai));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('ai_prompt_0')));
      await tester.pump();
      ai.completeLast(_success);
      await tester.pumpAndSettle();
      expect(find.text('Salin'), findsOneWidget);

      await tester.tap(find.byTooltip('Percakapan baru'));
      await tester.pumpAndSettle();

      expect(find.text('Ada yang ingin dicek hari ini?'), findsOneWidget);
      expect(find.text('Salin'), findsNothing);
    });

    testWidgets('320px dan text scale 2.0 tidak overflow pada result', (
      tester,
    ) async {
      _setViewport(tester, const Size(320, 640));
      final ai = FakeAiService();
      await tester.pumpWidget(_buildApp(ai: ai, largeText: true));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      final prompt = find.byKey(const Key('ai_prompt_0'));
      await tester.ensureVisible(prompt);
      await tester.pumpAndSettle();
      await tester.tap(prompt);
      await tester.pump();
      ai.completeLast(_success);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Salin'), findsOneWidget);
    });

    testWidgets('320px dan text scale 2.0 tidak overflow pada error', (
      tester,
    ) async {
      _setViewport(tester, const Size(320, 640));
      final ai = FakeAiService();
      await tester.pumpWidget(_buildApp(ai: ai, largeText: true));
      await tester.pumpAndSettle();

      final prompt = find.byKey(const Key('ai_prompt_0'));
      await tester.ensureVisible(prompt);
      await tester.pumpAndSettle();
      await tester.tap(prompt);
      await tester.pump();
      ai.completeLast(_timeout);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Coba Lagi'), findsOneWidget);
    });

    testWidgets(
      'chaos: TextField di composer tidak mewarisi border kotak dari AppTheme.lightTheme',
      (tester) async {
        _setViewport(tester, const Size(390, 844));
        final ai = FakeAiService();
        await tester.pumpWidget(_buildApp(ai: ai));
        await tester.pumpAndSettle();

        final fieldFinder = find.byKey(const Key('ai_input_field'));
        expect(fieldFinder, findsOneWidget);

        TextField field = tester.widget<TextField>(fieldFinder);
        expect(field.decoration?.filled, isFalse);
        expect(field.decoration?.border, InputBorder.none);
        expect(field.decoration?.enabledBorder, InputBorder.none);
        expect(field.decoration?.focusedBorder, InputBorder.none);

        await tester.tap(fieldFinder);
        await tester.pump();
        field = tester.widget<TextField>(fieldFinder);
        expect(field.decoration?.filled, isFalse);
        expect(field.decoration?.focusedBorder, InputBorder.none);
      },
    );

    testWidgets(
      'kuota circular ring & sheet linear bebas overflow pada 320px dan text scale 2.0',
      (tester) async {
        _setViewport(tester, const Size(320, 640));
        final ai = FakeAiService();
        await tester.pumpWidget(
          _buildApp(
            ai: ai,
            largeText: true,
            remainingQuota: 6,
            quotaLimit: 20,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('6/20'), findsOneWidget);

        await tester.tap(find.byKey(const Key('ai_mode_status')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('ai_quota_linear_bar')), findsOneWidget);
        expect(find.text('Sisa kuota hari ini: 6 dari 20'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
