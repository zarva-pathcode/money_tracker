import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/receipt_ocr_result.dart';
import 'package:money_tracker/services/hybrid_ocr_service.dart';
import 'package:money_tracker/services/receipt_ocr_service.dart';

class _FakeOcrService implements ReceiptOcrService {
  _FakeOcrService({this.onExtract});

  final Future<ReceiptOcrResult> Function(
    String path, {
    void Function(OcrProcessingUpdate update)? onProgress,
    Future<String?>? precomputedLocalText,
  })?
  onExtract;
  int calls = 0;
  int cancels = 0;
  Future<String?>? lastPrecomputedLocalText;

  @override
  Future<ReceiptOcrResult> extractReceipt(
    String imagePath, {
    void Function(OcrProcessingUpdate update)? onProgress,
    Future<String?>? precomputedLocalText,
  }) {
    calls++;
    lastPrecomputedLocalText = precomputedLocalText;
    return onExtract!(
      imagePath,
      onProgress: onProgress,
      precomputedLocalText: precomputedLocalText,
    );
  }

  @override
  void cancel() {
    cancels++;
  }
}

const _localResult = ReceiptOcrResult(
  source: ReceiptOcrSource.local,
  merchant: 'Warung Lokal',
  total: 20000,
  rawOcrText: 'TOTAL 20.000',
);

ReceiptOcrResult _gatewayResult() => const ReceiptOcrResult(
  source: ReceiptOcrSource.gateway,
  merchant: 'Indomaret',
  total: 47500,
);

void main() {
  group('HybridOcrService', () {
    test('memakai hasil gateway jika sukses', () async {
      final gateway = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async => _gatewayResult(),
      );
      final local = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async => _localResult,
      );

      final result = await HybridOcrService(
        gateway: gateway,
        local: local,
      ).extractReceipt('struk.jpg');

      expect(result.source, ReceiptOcrSource.gateway);
      expect(result.merchant, 'Indomaret');
      expect(result.fallbackReason, isNull);
      expect(local.calls, 0);
    });

    test('fallback ke lokal saat kuota 429', () async {
      final gateway = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async =>
                throw const ReceiptOcrException(
                  code: 'RATE_LIMITED',
                  message: 'Kuota habis',
                  fallbackReason: 'Kuota AI harian habis, memakai scan lokal',
                ),
      );
      final local = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async => _localResult,
      );

      final result = await HybridOcrService(
        gateway: gateway,
        local: local,
      ).extractReceipt('struk.jpg');

      expect(result.source, ReceiptOcrSource.local);
      expect(result.fallbackReason, contains('Kuota AI harian habis'));
      expect(local.calls, 1);
    });

    test('fallback ke lokal saat BYOK OpenRouter ditolak 422', () async {
      final gateway = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async =>
                throw const ReceiptOcrException(
                  code: 'UPSTREAM_REJECTED',
                  message: 'Provider menolak OCR',
                  fallbackReason: 'OCR BYOK khusus Gemini, memakai scan lokal',
                ),
      );
      final local = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async => _localResult,
      );

      final result = await HybridOcrService(
        gateway: gateway,
        local: local,
      ).extractReceipt('struk.jpg');

      expect(result.source, ReceiptOcrSource.local);
      expect(result.fallbackReason, contains('khusus Gemini'));
      expect(local.calls, 1);
    });

    test('fallback ke lokal saat BYOK OpenAI ditolak 422', () async {
      final gateway = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async =>
                throw const ReceiptOcrException(
                  code: 'UPSTREAM_REJECTED',
                  message: 'Provider menolak OCR',
                  fallbackReason: 'OCR BYOK khusus Gemini, memakai scan lokal',
                ),
      );
      final local = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async => _localResult,
      );

      final result = await HybridOcrService(
        gateway: gateway,
        local: local,
      ).extractReceipt('struk.jpg');

      expect(result.source, ReceiptOcrSource.local);
      expect(result.fallbackReason, contains('khusus Gemini'));
      expect(local.calls, 1);
    });

    test('fallback ke lokal saat 502', () async {
      final gateway = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async =>
                throw const ReceiptOcrException(
                  code: 'UPSTREAM_ERROR',
                  message: 'Gagal',
                  fallbackReason:
                      'Layanan AI sedang bermasalah, memakai scan lokal',
                ),
      );
      final local = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async => _localResult,
      );

      final result = await HybridOcrService(
        gateway: gateway,
        local: local,
      ).extractReceipt('struk.jpg');

      expect(result.source, ReceiptOcrSource.local);
      expect(result.fallbackReason, contains('bermasalah'));
    });

    test('fallback ke lokal saat offline', () async {
      final gateway = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async =>
                throw const ReceiptOcrException(
                  code: 'NETWORK_ERROR',
                  message: 'Offline',
                  fallbackReason: 'Mode offline/lokal',
                ),
      );
      final local = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async => _localResult,
      );

      final result = await HybridOcrService(
        gateway: gateway,
        local: local,
      ).extractReceipt('struk.jpg');

      expect(result.source, ReceiptOcrSource.local);
      expect(result.fallbackReason, 'Mode offline/lokal');
    });

    test('tidak fallback saat user membatalkan', () async {
      final gateway = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async =>
                throw const ReceiptOcrCancelled(),
      );
      final local = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async => _localResult,
      );

      await expectLater(
        HybridOcrService(
          gateway: gateway,
          local: local,
        ).extractReceipt('struk.jpg'),
        throwsA(isA<ReceiptOcrCancelled>()),
      );
      expect(local.calls, 0);
    });

    test('cancel diteruskan ke gateway dan lokal', () {
      final gateway = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async => _localResult,
      );
      final local = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async => _localResult,
      );

      HybridOcrService(gateway: gateway, local: local).cancel();

      expect(gateway.cancels, 1);
      expect(local.cancels, 1);
    });

    test(
      'mode ocrOfflineOnly=true melewati gateway sepenuhnya dan emit fallbackLocal',
      () async {
        final gateway = _FakeOcrService(
          onExtract:
              (_, {onProgress, precomputedLocalText}) async => _gatewayResult(),
        );
        final local = _FakeOcrService(
          onExtract:
              (_, {onProgress, precomputedLocalText}) async => _localResult,
        );
        final stages = <OcrProcessingUpdate>[];
        final precomputed = Future<String?>.value('TOTAL 20.000');

        final result = await HybridOcrService(
          gateway: gateway,
          local: local,
          isOfflineOnly: () => true,
        ).extractReceipt(
          'struk.jpg',
          onProgress: stages.add,
          precomputedLocalText: precomputed,
        );

        expect(gateway.calls, 0);
        expect(local.calls, 1);
        expect(local.lastPrecomputedLocalText, same(precomputed));
        expect(result.source, ReceiptOcrSource.local);
        expect(result.fallbackReason, 'Mode offline aktif');
        expect(
          stages.any(
            (s) =>
                s.stage == OcrProcessingStage.fallbackLocal && s.isOfflineMode,
          ),
          isTrue,
        );
      },
    );
  });
}
