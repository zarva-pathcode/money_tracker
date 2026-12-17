import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/receipt_ocr_result.dart';
import 'package:money_tracker/services/hybrid_ocr_service.dart';
import 'package:money_tracker/services/local_ocr_service.dart';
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

  @override
  Future<ReceiptOcrResult> extractReceipt(
    String imagePath, {
    void Function(OcrProcessingUpdate update)? onProgress,
    Future<String?>? precomputedLocalText,
  }) {
    calls++;
    return onExtract!(
      imagePath,
      onProgress: onProgress,
      precomputedLocalText: precomputedLocalText,
    );
  }

  @override
  void cancel() {}
}

const _localResult = ReceiptOcrResult(
  source: ReceiptOcrSource.local,
  merchant: 'Warung Lokal',
  total: 20000,
  rawOcrText: 'TOTAL 20.000',
);

void main() {
  group('LocalOcrService guardrail struk', () {
    test('menolak teks kosong dan teks non-struk sebagai NOT_A_RECEIPT', () async {
      const samples = <String>[
        '',
        '   ',
        'Bab 2 halaman 14 tahun 2026',
        '14:30',
        '12',
      ];

      for (final raw in samples) {
        final local = LocalOcrService(
          textReader: (_, {String? precomputedPass0Text}) async => raw,
        );

        await expectLater(
          local.extractReceipt('bukan-struk.jpg'),
          throwsA(
            isA<ReceiptOcrException>()
                .having((e) => e.code, 'code', 'NOT_A_RECEIPT')
                .having(
                  (e) => e.message,
                  'message',
                  contains('tidak terlihat seperti struk'),
                ),
          ),
          reason: 'Sample: "$raw"',
        );
      }
    });

    test('tetap menerima teks struk wajar', () async {
      final local = LocalOcrService(
        textReader: (_, {String? precomputedPass0Text}) async =>
            'INDOMARET\nSusu 10.000\nRoti 5.000\nTOTAL 25.000',
      );

      final result = await local.extractReceipt('struk.jpg');

      expect(result.source, ReceiptOcrSource.local);
      expect(result.merchant, 'INDOMARET');
      expect(result.total, 25000);
    });
  });

  group('HybridOcrService guardrail NOT_A_RECEIPT', () {
    test('tidak fallback ke MLKit lokal saat gateway membalas NOT_A_RECEIPT', () async {
      final gateway = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async =>
                throw const ReceiptOcrException(
                  code: 'NOT_A_RECEIPT',
                  message:
                      'Gambar ini tidak terlihat seperti struk belanja atau '
                      'bukti pembayaran. Coba foto ulang struk dengan '
                      'pencahayaan yang jelas.',
                  fallbackReason: '',
                ),
      );
      final local = _FakeOcrService(
        onExtract:
            (_, {onProgress, precomputedLocalText}) async => _localResult,
      );

      await expectLater(
        HybridOcrService(
          gateway: gateway,
          local: local,
        ).extractReceipt('bukan-struk.jpg'),
        throwsA(
          isA<ReceiptOcrException>().having(
            (e) => e.code,
            'code',
            'NOT_A_RECEIPT',
          ),
        ),
      );
      expect(local.calls, 0);
    });
  });
}
