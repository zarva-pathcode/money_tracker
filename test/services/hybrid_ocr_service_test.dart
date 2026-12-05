import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/receipt_ocr_result.dart';
import 'package:money_tracker/services/hybrid_ocr_service.dart';
import 'package:money_tracker/services/receipt_ocr_service.dart';

class _FakeOcrService implements ReceiptOcrService {
  _FakeOcrService({this.onExtract});

  final Future<ReceiptOcrResult> Function(String path)? onExtract;
  int calls = 0;
  int cancels = 0;

  @override
  Future<ReceiptOcrResult> extractReceipt(String imagePath) {
    calls++;
    return onExtract!(imagePath);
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
      final gateway = _FakeOcrService(onExtract: (_) async => _gatewayResult());
      final local = _FakeOcrService(onExtract: (_) async => _localResult);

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
            (_) async =>
                throw const ReceiptOcrException(
                  code: 'RATE_LIMITED',
                  message: 'Kuota habis',
                  fallbackReason: 'Kuota AI harian habis, memakai scan lokal',
                ),
      );
      final local = _FakeOcrService(onExtract: (_) async => _localResult);

      final result = await HybridOcrService(
        gateway: gateway,
        local: local,
      ).extractReceipt('struk.jpg');

      expect(result.source, ReceiptOcrSource.local);
      expect(result.fallbackReason, contains('Kuota AI harian habis'));
      expect(local.calls, 1);
    });

    test('fallback ke lokal saat 502', () async {
      final gateway = _FakeOcrService(
        onExtract:
            (_) async =>
                throw const ReceiptOcrException(
                  code: 'UPSTREAM_ERROR',
                  message: 'Gagal',
                  fallbackReason:
                      'Layanan AI sedang bermasalah, memakai scan lokal',
                ),
      );
      final local = _FakeOcrService(onExtract: (_) async => _localResult);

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
            (_) async =>
                throw const ReceiptOcrException(
                  code: 'NETWORK_ERROR',
                  message: 'Offline',
                  fallbackReason: 'Mode offline/lokal',
                ),
      );
      final local = _FakeOcrService(onExtract: (_) async => _localResult);

      final result = await HybridOcrService(
        gateway: gateway,
        local: local,
      ).extractReceipt('struk.jpg');

      expect(result.source, ReceiptOcrSource.local);
      expect(result.fallbackReason, 'Mode offline/lokal');
    });

    test('tidak fallback saat user membatalkan', () async {
      final gateway = _FakeOcrService(
        onExtract: (_) async => throw const ReceiptOcrCancelled(),
      );
      final local = _FakeOcrService(onExtract: (_) async => _localResult);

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
      final gateway = _FakeOcrService(onExtract: (_) async => _localResult);
      final local = _FakeOcrService(onExtract: (_) async => _localResult);

      HybridOcrService(gateway: gateway, local: local).cancel();

      expect(gateway.cancels, 1);
      expect(local.cancels, 1);
    });
  });
}
