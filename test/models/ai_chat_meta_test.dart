import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/models/receipt_ocr_result.dart';

void main() {
  group('AiChatMode', () {
    test('request mengirim mode fast secara default', () {
      const request = AiChatRequest(message: 'halo');

      expect(request.toJson()['mode'], 'fast');
    });

    test('request thinking mengirim mode thinking', () {
      const request = AiChatRequest(message: 'halo', mode: AiChatMode.thinking);

      expect(request.toJson()['mode'], 'thinking');
    });
  });

  group('AiResponseMeta', () {
    test('parse meta lengkap', () {
      final meta = AiResponseMeta.fromJson(const {
        'modeUsed': 'thinking',
        'providerUsed': 'openrouter',
        'isFallback': true,
        'isByok': true,
      });

      expect(meta.modeUsed, AiChatMode.thinking);
      expect(meta.providerUsed, 'openrouter');
      expect(meta.isFallback, isTrue);
      expect(meta.isByok, isTrue);
    });

    test('meta kosong memakai nilai aman', () {
      final meta = AiResponseMeta.fromJson(const {});

      expect(meta.modeUsed, AiChatMode.fast);
      expect(meta.providerUsed, isNull);
      expect(meta.isFallback, isFalse);
      expect(meta.isByok, isFalse);
    });
  });

  test('AiChatSuccess membaca meta dari response', () {
    final success = AiChatSuccess.fromJson(const {
      'reply': 'Halo',
      'meta': {
        'modeUsed': 'fast',
        'providerUsed': 'gemini',
        'isFallback': false,
        'isByok': true,
      },
    });

    expect(success.meta?.providerUsed, 'gemini');
    expect(success.meta?.isByok, isTrue);
  });

  test('ReceiptOcrResult membawa meta dan mempertahankannya saat fallback', () {
    const meta = AiResponseMeta(
      modeUsed: AiChatMode.fast,
      providerUsed: 'gemini',
      isByok: true,
    );
    const result = ReceiptOcrResult(
      source: ReceiptOcrSource.gateway,
      merchant: 'Indomaret',
      meta: meta,
    );

    final fallback = result.withFallbackReason('Mode offline');

    expect(fallback.meta, meta);
    expect(fallback.fallbackReason, 'Mode offline');
  });
}
