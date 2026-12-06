import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/providers/ai_chat_provider.dart';

import '../helpers/fake_ai_service.dart';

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
  });
}
