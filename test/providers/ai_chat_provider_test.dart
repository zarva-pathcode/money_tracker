import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/models/ai_chat_session.dart';
import 'package:money_tracker/providers/ai_chat_provider.dart';
import 'package:money_tracker/services/ai_chat_history_service.dart';

import '../helpers/fake_ai_service.dart';

class _InMemorySessionStore implements AiChatSessionStore {
  final Map<String, Map<String, dynamic>> data =
      <String, Map<String, dynamic>>{};
  bool failOnPut = false;

  @override
  Future<void> clear() async => data.clear();

  @override
  Future<void> delete(String id) async => data.remove(id);

  @override
  Future<void> deleteAll(Iterable<String> ids) async {
    for (final id in ids) {
      data.remove(id);
    }
  }

  @override
  Future<Map<String, dynamic>> readAll() async =>
      Map<String, dynamic>.from(data);

  @override
  Future<void> put(String id, Map<String, dynamic> value) async {
    if (failOnPut) {
      throw StateError('Simulasi gagal simpan Hive');
    }
    data[id] = Map<String, dynamic>.from(value);
  }
}

const _success = AiChatSuccess(
  reply: 'Pengeluaran minggu ini naik karena tiga transaksi.',
  insightCard: AiInsightCard(
    title: 'Pengeluaran Minggu 3',
    value: 'Rp 520.000',
  ),
  suggestedActions: [
    AiSuggestedAction(
      id: 'copy',
      label: 'Salin',
      type: AiSuggestedActionType.copy,
    ),
  ],
);

const _timeout = AiChatError(
  code: 'GATEWAY_TIMEOUT',
  message: 'Permintaan melewati batas waktu.',
  retryable: true,
  retryAfterSeconds: 8,
);

void main() {
  group('AiChatProvider', () {
    test('transisi idle -> loading -> success dan menyimpan riwayat', () async {
      final fake = FakeAiService();
      final provider = AiChatProvider(aiService: fake);
      addTearDown(provider.dispose);

      final future = provider.ask('Kenapa pengeluaran naik?');

      expect(provider.status, AiChatStatus.loading);
      expect(provider.isLoading, isTrue);
      expect(provider.lastPrompt, 'Kenapa pengeluaran naik?');
      expect(fake.requests.single.message, 'Kenapa pengeluaran naik?');

      fake.completeLast(_success);
      await future;

      expect(provider.status, AiChatStatus.success);
      expect(provider.success?.reply, _success.reply);
      expect(provider.error, isNull);
      expect(provider.history, hasLength(2));
      expect(provider.history.first.role, 'user');
      expect(provider.history.last.role, 'model');
    });

    test(
      'error menampilkan failure dan retry memakai prompt terakhir',
      () async {
        final fake = FakeAiService();
        final provider = AiChatProvider(aiService: fake);
        addTearDown(provider.dispose);

        final first = provider.ask('timeout');
        fake.completeLast(_timeout);
        await first;

        expect(provider.status, AiChatStatus.error);
        expect(provider.error?.code, 'GATEWAY_TIMEOUT');
        expect(provider.error?.retryable, isTrue);
        expect(provider.history, isEmpty);

        final retry = provider.retry();
        expect(fake.requests, hasLength(2));
        expect(fake.requests.last.message, 'timeout');
        expect(provider.status, AiChatStatus.loading);

        fake.completeLast(_success);
        await retry;

        expect(provider.status, AiChatStatus.success);
        expect(provider.history, hasLength(2));
      },
    );

    test('Stop membatalkan request dan hasil terlambat diabaikan', () async {
      final fake = FakeAiService();
      final provider = AiChatProvider(aiService: fake);
      addTearDown(provider.dispose);

      final pending = provider.ask('pertanyaan pertama');
      provider.cancel();

      expect(fake.cancelCalled, isTrue);
      expect(provider.status, AiChatStatus.idle);
      expect(provider.success, isNull);
      expect(provider.error, isNull);

      // Simulasikan respons yang telat datang setelah Stop.
      fake.completeLast(_success);
      await pending;

      expect(provider.status, AiChatStatus.idle);
      expect(provider.success, isNull);
    });

    test('prompt kosong tidak memanggil service', () async {
      final fake = FakeAiService();
      final provider = AiChatProvider(aiService: fake);
      addTearDown(provider.dispose);

      await provider.ask('   ');

      expect(fake.requests, isEmpty);
      expect(provider.status, AiChatStatus.idle);
    });

    test(
      'dispose saat request berjalan tidak melempar setelah respons telat',
      () async {
        final fake = FakeAiService();
        final provider = AiChatProvider(aiService: fake);

        final pending = provider.ask('pertanyaan');
        provider.dispose();

        fake.completeLast(_success);
        await pending;
      },
    );

    test('retry setelah sukses tidak menduplikasi riwayat', () async {
      final fake = FakeAiService();
      final provider = AiChatProvider(aiService: fake);
      addTearDown(provider.dispose);

      final first = provider.ask('pertanyaan');
      fake.completeLast(_success);
      await first;
      expect(provider.history, hasLength(2));

      final second = provider.retry();
      fake.completeLast(_success);
      await second;

      expect(provider.history, hasLength(2));
    });

    test('mode fast default dan thinking diteruskan ke request', () async {
      final fake = FakeAiService();
      final provider = AiChatProvider(aiService: fake);
      addTearDown(provider.dispose);

      final first = provider.ask('cepat');
      expect(fake.requests.single.mode, AiChatMode.fast);
      fake.completeLast(_success);
      await first;

      provider.setMode(AiChatMode.thinking);
      final second = provider.ask('dalam');
      expect(fake.requests.last.mode, AiChatMode.thinking);
      fake.completeLast(_success);
      await second;
    });

    test('financialContext disusun ulang setiap kali mengirim pesan', () async {
      final fake = FakeAiService();
      var calls = 0;
      final provider = AiChatProvider(
        aiService: fake,
        financialContextBuilder:
            () => <String, dynamic>{'call': ++calls, 'availableCash': 1000},
      );
      addTearDown(provider.dispose);

      final first = provider.ask('pertama');
      fake.completeLast(_success);
      await first;

      final second = provider.ask('kedua');
      fake.completeLast(_success);
      await second;

      expect(calls, 2);
      expect(fake.requests[0].financialContext['call'], 1);
      expect(fake.requests[1].financialContext['call'], 2);
      expect(fake.requests[1].financialContext['availableCash'], 1000);
    });

    test(
      'builder gagal tetap mengirim request dengan konteks kosong',
      () async {
        final fake = FakeAiService();
        final provider = AiChatProvider(
          aiService: fake,
          financialContextBuilder: () => throw StateError('gagal'),
        );
        addTearDown(provider.dispose);

        final future = provider.ask('halo');
        expect(fake.requests.single.financialContext, isEmpty);

        fake.completeLast(_success);
        await future;

        expect(provider.status, AiChatStatus.success);
      },
    );

    test(
      'guard client menolak input tidak bermakna/terlalu panjang tanpa request atau potong kuota',
      () async {
        final fake = FakeAiService();
        final quotaUpdates = <int>[];
        final quotaSnapshots = <String>[];
        final provider = AiChatProvider(
          aiService: fake,
          onQuotaUpdated: quotaUpdates.add,
          onQuotaSnapshot:
              (remaining, limit) =>
                  quotaSnapshots.add('$remaining:$limit'),
        );
        addTearDown(provider.dispose);

        final badPrompts = <String>[
          '   ',
          '?',
          '...',
          '!!!',
          '???',
          'asdfghjkl',
          'aaaaaaa',
          List<String>.filled(1001, 'a').join(),
        ];

        for (final prompt in badPrompts) {
          final future = provider.ask(prompt);
          await Future<void>.delayed(Duration.zero);
          if (fake.requests.isNotEmpty) {
            fake.completeLast(_success);
            await future;
          }
          expect(fake.requests, isEmpty, reason: 'Harus ditolak: "$prompt"');
          expect(
            provider.status,
            AiChatStatus.idle,
            reason: 'Status tidak boleh berubah untuk: "$prompt"',
          );
          expect(quotaUpdates, isEmpty);
          expect(quotaSnapshots, isEmpty);
        }

        final valid = provider.ask('Kenapa pengeluaran naik?');
        expect(fake.requests, hasLength(1));
        fake.completeLast(_success);
        await valid;
        expect(provider.status, AiChatStatus.success);
      },
    );
  });

  group('AiChatProvider — Riwayat Sesi', () {
    test('auto-save saat pesan user dikirim dan setelah balasan AI', () async {
      final store = _InMemorySessionStore();
      final history = AiChatHistoryService(store: store);
      final fake = FakeAiService();
      var tick = DateTime(2026, 12, 6, 9, 0);
      final provider = AiChatProvider(
        aiService: fake,
        historyService: history,
        now: () {
          tick = tick.add(const Duration(minutes: 1));
          return tick;
        },
      );
      addTearDown(provider.dispose);
      await provider.loadSessions();

      final pending = provider.ask('Kenapa pengeluaran bulan ini naik?');
      await Future<void>.delayed(Duration.zero);

      expect(provider.activeSessionId, isNotNull);
      expect(provider.sessions, hasLength(1));
      expect(provider.sessions.single.messages, hasLength(1));
      expect(store.data, hasLength(1));

      fake.completeLast(_success);
      await pending;

      expect(provider.sessions.single.messages, hasLength(2));
      final saved = AiChatSession.fromStorageMap(
        store.data[provider.activeSessionId!]!,
      );
      expect(saved.messages, hasLength(2));
      expect(saved.messages.last.insightCard?.value, 'Rp 520.000');
    });

    test('openSession memulihkan insightCard, actions, dan startNewSession mereset', () async {
      final store = _InMemorySessionStore();
      final history = AiChatHistoryService(store: store);
      await history.saveSession(
        AiChatSession(
          id: 'lama_1',
          title: 'Sesi Lama',
          createdAt: DateTime(2026, 12, 5, 10, 0),
          updatedAt: DateTime(2026, 12, 5, 10, 5),
          messages: const [
            AiChatMessage(role: 'user', text: 'Pertanyaan lama'),
            AiChatMessage(
              role: 'model',
              text: 'Jawaban lama',
              insightCard: AiInsightCard(title: 'Total', value: 'Rp 250.000'),
              meta: AiResponseMeta(
                modeUsed: AiChatMode.thinking,
                isByok: true,
              ),
            ),
          ],
        ),
      );

      final fake = FakeAiService();
      final provider = AiChatProvider(aiService: fake, historyService: history);
      addTearDown(provider.dispose);
      await provider.loadSessions();

      provider.openSession('lama_1');
      expect(provider.activeSessionId, 'lama_1');
      expect(provider.status, AiChatStatus.success);
      expect(provider.lastPrompt, 'Pertanyaan lama');
      expect(provider.success?.reply, 'Jawaban lama');
      expect(provider.success?.insightCard?.value, 'Rp 250.000');
      expect(provider.success?.meta?.modeUsed, AiChatMode.thinking);

      provider.startNewSession();
      expect(provider.activeSessionId, isNull);
      expect(provider.status, AiChatStatus.idle);
      expect(provider.history, isEmpty);
    });

    test('deleteSession aktif mereset state ke idle bersih', () async {
      final store = _InMemorySessionStore();
      final history = AiChatHistoryService(store: store);
      final fake = FakeAiService();
      final provider = AiChatProvider(aiService: fake, historyService: history);
      addTearDown(provider.dispose);

      final future = provider.ask('Cek tabungan');
      fake.completeLast(_success);
      await future;

      final activeId = provider.activeSessionId!;
      await provider.deleteSession(activeId);

      expect(provider.activeSessionId, isNull);
      expect(provider.status, AiChatStatus.idle);
      expect(provider.sessions, isEmpty);
      expect(store.data, isEmpty);
    });

    test(
      'chaos: pindah sesi atau chat baru saat request in-flight membatalkan respons telat',
      () async {
        final store = _InMemorySessionStore();
        final history = AiChatHistoryService(store: store);
        await history.saveSession(
          AiChatSession(
            id: 'sesi_target',
            title: 'Target',
            createdAt: DateTime(2026, 12, 5, 8, 0),
            updatedAt: DateTime(2026, 12, 5, 8, 0),
            messages: const [
              AiChatMessage(role: 'user', text: 'Halo target'),
              AiChatMessage(role: 'model', text: 'Balasan target'),
            ],
          ),
        );

        final fake = FakeAiService();
        final provider = AiChatProvider(
          aiService: fake,
          historyService: history,
        );
        addTearDown(provider.dispose);
        await provider.loadSessions();

        final inFlight = provider.ask('Pertanyaan tertunda');
        provider.openSession('sesi_target');

        expect(fake.cancelCalled, isTrue);
        expect(provider.activeSessionId, 'sesi_target');
        expect(provider.success?.reply, 'Balasan target');

        fake.completeLast(_success);
        await inFlight;

        expect(provider.activeSessionId, 'sesi_target');
        expect(provider.success?.reply, 'Balasan target');
      },
    );

    test(
      'chaos: gagal menulis ke Hive tidak membuat chat crash',
      () async {
        final store = _InMemorySessionStore()..failOnPut = true;
        final history = AiChatHistoryService(store: store);
        final fake = FakeAiService();
        final provider = AiChatProvider(
          aiService: fake,
          historyService: history,
        );
        addTearDown(provider.dispose);

        final future = provider.ask('Tetap jalan meski Hive error');
        fake.completeLast(_success);
        await future;

        expect(provider.status, AiChatStatus.success);
        expect(provider.success?.reply, _success.reply);
      },
    );

    test(
      'lastThinkingDuration dan isFreshReply terukur saat ask() dan direset saat startNewSession/openSession',
      () async {
        final store = _InMemorySessionStore();
        final history = AiChatHistoryService(store: store);
        final fake = FakeAiService();
        var clock = DateTime(2026, 12, 6, 10, 0, 0);
        final provider = AiChatProvider(
          aiService: fake,
          historyService: history,
          now: () => clock,
        );
        addTearDown(provider.dispose);

        final future = provider.ask('Hitung durasi berpikir');
        clock = clock.add(const Duration(seconds: 3));
        fake.completeLast(_success);
        await future;

        expect(provider.lastThinkingDuration, const Duration(seconds: 3));
        expect(provider.isFreshReply, isTrue);
        expect(provider.replySequence, 1);

        final savedId = provider.activeSessionId!;
        provider.startNewSession();
        expect(provider.lastThinkingDuration, isNull);
        expect(provider.isFreshReply, isFalse);

        provider.openSession(savedId);
        expect(provider.lastThinkingDuration, isNull);
        expect(provider.isFreshReply, isFalse);
      },
    );
  });
}
