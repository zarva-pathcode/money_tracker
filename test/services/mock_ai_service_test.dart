import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/services/mock_ai_service.dart';

void main() {
  group('MockAiService', () {
    test('mengembalikan success lengkap dengan insight dan aksi', () async {
      final service = MockAiService(latency: const Duration(milliseconds: 1));
      addTearDown(service.cancel);

      final result = await service.send(
        const AiChatRequest(message: 'Kenapa pengeluaran minggu ini naik?'),
      );

      expect(result, isA<AiChatSuccess>());
      final success = result as AiChatSuccess;
      expect(success.reply, contains('Pengeluaran Minggu 3'));
      expect(success.insightCard, isNotNull);
      expect(success.insightCard!.title, 'Pengeluaran Minggu 3');
      expect(success.insightCard!.deltaLabel, '+24% vs rata-rata');
      expect(success.insightCard!.rows, hasLength(2));
      expect(success.suggestedActions.map((action) => action.type), [
        AiSuggestedActionType.copy,
        AiSuggestedActionType.regenerate,
        AiSuggestedActionType.openStatistics,
      ]);
    });

    test(
      'prompt error/timeout menghasilkan GATEWAY_TIMEOUT retryable',
      () async {
        final service = MockAiService(latency: const Duration(milliseconds: 1));
        addTearDown(service.cancel);

        final timeout = await service.send(
          const AiChatRequest(message: 'timeout dong'),
        );
        final error = await service.send(
          const AiChatRequest(message: 'ERROR jaringan'),
        );

        for (final result in [timeout, error]) {
          expect(result, isA<AiChatError>());
          final failure = result as AiChatError;
          expect(failure.code, 'GATEWAY_TIMEOUT');
          expect(failure.retryable, isTrue);
          expect(failure.retryAfterSeconds, 8);
          expect(failure.message, isNotEmpty);
        }
      },
    );

    test('cancel menyelesaikan request sebagai AiChatCancelled', () async {
      final service = MockAiService(latency: const Duration(seconds: 1));
      addTearDown(service.cancel);

      final pending = service.send(
        const AiChatRequest(message: 'pertanyaan lambat'),
      );
      service.cancel();

      expect(await pending, isA<AiChatCancelled>());
    });

    test('request baru setelah cancel tetap bisa sukses', () async {
      final service = MockAiService(latency: const Duration(milliseconds: 1));
      addTearDown(service.cancel);

      final first = service.send(
        const AiChatRequest(message: 'pertanyaan pertama'),
      );
      service.cancel();
      expect(await first, isA<AiChatCancelled>());

      final second = await service.send(
        const AiChatRequest(message: 'Berapa sisa jatah aman?'),
      );
      expect(second, isA<AiChatSuccess>());
      expect((second as AiChatSuccess).insightCard?.title, 'Sisa Jatah Aman');
    });
  });
}
