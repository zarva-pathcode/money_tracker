import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:money_tracker/models/byok_config.dart';
import 'package:money_tracker/models/receipt_ocr_result.dart';
import 'package:money_tracker/services/gateway_ocr_service.dart';
import 'package:money_tracker/services/receipt_image_compressor.dart';
import 'package:money_tracker/services/receipt_ocr_service.dart';

class _FakeClient extends http.BaseClient {
  _FakeClient(this.handler);

  final Future<http.StreamedResponse> Function(http.BaseRequest request)
  handler;
  final List<http.BaseRequest> requests = <http.BaseRequest>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests.add(request);
    return handler(request);
  }
}

http.StreamedResponse _jsonResponse(int statusCode, String body) {
  return http.StreamedResponse(
    Stream<List<int>>.value(utf8.encode(body)),
    statusCode,
    headers: <String, String>{
      'content-type': 'application/json; charset=utf-8',
    },
  );
}

final _payload = CompressedReceiptImage(
  bytes: Uint8List.fromList(<int>[1, 2, 3]),
  base64: 'AQID',
  mimeType: 'image/jpeg',
);

GatewayOcrService _service(
  http.Client client, {
  String baseUrl = 'https://worker.example.com/',
  String appToken = 'app-token',
  Duration timeout = const Duration(seconds: 5),
  ByokConfig Function()? getByokConfig,
}) {
  return GatewayOcrService(
    baseUrl: baseUrl,
    appToken: appToken,
    deviceIdProvider: () async => 'device-12345678',
    client: client,
    timeout: timeout,
    imageLoader: (_) async => _payload,
    getByokConfig: getByokConfig,
  );
}

const _successJson = '''
{
  "merchant": "Indomaret",
  "date": "2026-12-06",
  "total": 47500,
  "category": "Belanja",
  "items": [
    {"name": "Susu", "qty": 1, "price": 25000},
    {"name": "Roti", "qty": 2, "price": 11250}
  ],
  "confidence": "high",
  "remainingQuota": 4,
  "meta": {
    "modeUsed": "fast",
    "providerUsed": "gemini",
    "isFallback": false,
    "isByok": true
  }
}
''';

void main() {
  group('GatewayOcrService', () {
    test('HTTP 200 memetakan hasil dan mengirim Base64 tanpa prefix', () async {
      final client = _FakeClient((_) async => _jsonResponse(200, _successJson));
      final service = _service(client);

      final result = await service.extractReceipt('struk.jpg');

      expect(result.merchant, 'Indomaret');
      expect(result.date, DateTime(2026, 12, 6));
      expect(result.total, 47500);
      expect(result.category, 'Belanja');
      expect(result.items, hasLength(2));
      expect(result.items.first.name, 'Susu');
      expect(result.items.last.qty, 2);
      expect(result.confidence, 'high');
      expect(result.source, ReceiptOcrSource.gateway);
      expect(result.rawOcrText, isNull);
      expect(result.meta?.providerUsed, 'gemini');
      expect(result.meta?.isByok, isTrue);

      final sent = client.requests.single as http.Request;
      expect(sent.method, 'POST');
      expect(sent.url.toString(), 'https://worker.example.com/v1/ocr');
      expect(sent.headers['Content-Type'], 'application/json');
      expect(sent.headers['Accept'], 'application/json');
      expect(sent.headers['X-App-Token'], 'app-token');
      expect(sent.headers['X-Device-Id'], 'device-12345678');

      final body = jsonDecode(sent.body) as Map<String, dynamic>;
      expect(body['imageBase64'], 'AQID');
      expect(body['mimeType'], 'image/jpeg');
      expect(sent.body, isNot(contains('data:image')));
    });

    test('BYOK aktif mengirim header pribadi ke OCR', () async {
      final client = _FakeClient((_) async => _jsonResponse(200, _successJson));
      final service = _service(
        client,
        getByokConfig:
            () => const ByokConfig(
              provider: ByokProviderType.gemini,
              apiKey: 'kunci-ocr',
              customModel: 'gemini-2.5-flash',
            ),
      );

      await service.extractReceipt('struk.jpg');

      final sent = client.requests.single;
      expect(sent.headers['X-User-Provider'], 'gemini');
      expect(sent.headers['X-User-Api-Key'], 'kunci-ocr');
      expect(sent.headers['X-User-Model'], 'gemini-2.5-flash');
    });

    test(
      '422 semua provider non-Gemini memakai alasan fallback khusus',
      () async {
        for (final provider in const [
          ByokProviderType.openrouter,
          ByokProviderType.openai,
          ByokProviderType.deepseek,
          ByokProviderType.groq,
        ]) {
          final client = _FakeClient(
            (_) async => _jsonResponse(
              422,
              '{"code":"UPSTREAM_REJECTED","message":"Provider menolak OCR",'
              '"retryable":false}',
            ),
          );
          final service = _service(
            client,
            getByokConfig:
                () => ByokConfig(
                  provider: provider,
                  apiKey: 'kunci-${provider.name}',
                ),
          );

          await expectLater(
            service.extractReceipt('struk.jpg'),
            throwsA(
              isA<ReceiptOcrException>()
                  .having((e) => e.code, 'code', 'UPSTREAM_REJECTED')
                  .having(
                    (e) => e.fallbackReason,
                    'fallbackReason',
                    contains('khusus Gemini'),
                  ),
            ),
            reason: provider.name,
          );
        }
      },
    );

    test('HTTP 429 menjadi RATE_LIMITED dengan alasan kuota', () async {
      final client = _FakeClient(
        (_) async => _jsonResponse(
          429,
          '{"error":"RATE_LIMITED","code":"RATE_LIMITED",'
          '"message":"Kuota harian tercapai.","retryable":false,'
          '"retry_after_seconds":null,"limit":5,"remaining":0}',
        ),
      );

      await expectLater(
        _service(client).extractReceipt('struk.jpg'),
        throwsA(
          isA<ReceiptOcrException>()
              .having((e) => e.code, 'code', 'RATE_LIMITED')
              .having((e) => e.retryable, 'retryable', isFalse)
              .having((e) => e.fallbackReason, 'reason', contains('Kuota')),
        ),
      );
    });

    test('HTTP 504 menjadi UPSTREAM_TIMEOUT retryable', () async {
      final client = _FakeClient(
        (_) async => _jsonResponse(
          504,
          '{"error":"UPSTREAM_TIMEOUT","code":"UPSTREAM_TIMEOUT",'
          '"message":"Permintaan melewati batas waktu.",'
          '"retryable":true,"retry_after_seconds":5}',
        ),
      );

      await expectLater(
        _service(client).extractReceipt('struk.jpg'),
        throwsA(
          isA<ReceiptOcrException>()
              .having((e) => e.code, 'code', 'UPSTREAM_TIMEOUT')
              .having((e) => e.retryable, 'retryable', isTrue),
        ),
      );
    });

    test('cancel menghentikan request yang sedang berjalan', () async {
      final started = Completer<void>();
      final pending = Completer<http.StreamedResponse>();
      final client = _FakeClient((request) {
        final abortTrigger = (request as http.Abortable).abortTrigger;
        abortTrigger?.then((_) {
          if (!pending.isCompleted) {
            pending.completeError(http.RequestAbortedException(request.url));
          }
        });
        started.complete();
        return pending.future;
      });
      final service = _service(client);

      final future = service.extractReceipt('struk.jpg');
      await started.future;
      service.cancel();

      await expectLater(future, throwsA(isA<ReceiptOcrCancelled>()));
    });

    test('konfigurasi kosong tidak memanggil HTTP', () async {
      final client = _FakeClient((_) async => _jsonResponse(200, _successJson));
      final service = _service(client, baseUrl: '', appToken: '');

      await expectLater(
        service.extractReceipt('struk.jpg'),
        throwsA(isA<ReceiptOcrException>()),
      );
      expect(client.requests, isEmpty);
    });

    test('200 tanpa total dan merchant dianggap respons tidak valid', () async {
      final client = _FakeClient(
        (_) async => _jsonResponse(
          200,
          '{"merchant":"","total":0,"category":"Lainnya","items":[]}',
        ),
      );

      await expectLater(
        _service(client).extractReceipt('struk.jpg'),
        throwsA(
          isA<ReceiptOcrException>().having(
            (e) => e.code,
            'code',
            'INVALID_RESPONSE',
          ),
        ),
      );
    });

    test('HTTP 200 memetakan remainingQuota dan HTTP 429 melapor 0', () async {
      final captured = <int>[];
      var call = 0;
      final client = _FakeClient((_) async {
        call++;
        if (call == 1) return _jsonResponse(200, _successJson);
        return _jsonResponse(429, '{"code":"RATE_LIMITED","message":"Habis"}');
      });
      final service = GatewayOcrService(
        baseUrl: 'https://worker.example.com/',
        appToken: 'app-token',
        deviceIdProvider: () async => 'device-12345678',
        client: client,
        imageLoader: (_) async => _payload,
        onQuotaUpdated: captured.add,
      );

      final ok = await service.extractReceipt('struk.jpg');
      expect(ok.remainingQuota, 4);

      await expectLater(
        service.extractReceipt('struk.jpg'),
        throwsA(isA<ReceiptOcrException>()),
      );
      expect(captured, [4, 0]);
    });

    test('NOT_A_RECEIPT memakai pesan ramah dan bukan fallback lokal', () async {
      final client = _FakeClient(
        (_) async => _jsonResponse(
          422,
          '{"error":"NOT_A_RECEIPT","code":"NOT_A_RECEIPT",'
          '"message":"Gambar tidak mengandung struk","retryable":false}',
        ),
      );

      await expectLater(
        _service(client).extractReceipt('bukan-struk.jpg'),
        throwsA(
          isA<ReceiptOcrException>()
              .having((e) => e.code, 'code', 'NOT_A_RECEIPT')
              .having(
                (e) => e.message,
                'message',
                'Gambar ini tidak terlihat seperti struk belanja atau '
                    'bukti pembayaran. Coba foto ulang struk dengan '
                    'pencahayaan yang jelas.',
              ),
        ),
      );
    });
  });
}
