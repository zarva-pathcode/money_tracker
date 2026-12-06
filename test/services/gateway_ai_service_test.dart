import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/services/gateway_ai_service.dart';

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

http.StreamedResponse _jsonResponse(
  int statusCode,
  String body, {
  Map<String, String> headers = const <String, String>{},
}) {
  return http.StreamedResponse(
    Stream<List<int>>.value(utf8.encode(body)),
    statusCode,
    headers: <String, String>{
      'content-type': 'application/json; charset=utf-8',
      ...headers,
    },
  );
}

GatewayAiService _service(
  http.Client client, {
  String baseUrl = 'https://worker.example.com/',
  String appToken = 'app-token',
  Duration timeout = const Duration(seconds: 5),
}) {
  return GatewayAiService(
    baseUrl: baseUrl,
    appToken: appToken,
    deviceIdProvider: () async => 'device-12345678',
    client: client,
    timeout: timeout,
  );
}

const _request = AiChatRequest(
  message: 'Kenapa pengeluaran minggu ini naik?',
  history: [
    AiChatMessage(role: 'user', text: 'Halo'),
    AiChatMessage(role: 'model', text: 'Halo, ada yang bisa dibantu?'),
  ],
  financialContext: {'periodStartDay': 25, 'availableCash': 4850000},
);

const _successJson = '''
{
  "reply": "Pengeluaran Minggu 3 naik karena 3 transaksi di luar pola rutin.",
  "insight_card": {
    "title": "Pengeluaran Minggu 3",
    "delta_label": "+24% vs rata-rata",
    "delta_tone": "negative",
    "value": "Rp 520.000",
    "subvalue": "Rata-rata Rp 418.000",
    "rows": [
      {"label": "Makanan (3 transaksi)", "value": "–Rp 210.000", "tone": "neutral"}
    ]
  },
  "suggested_actions": [
    {"id": "copy", "label": "Salin", "type": "copy"},
    {"id": "open_statistics", "label": "Statistik", "type": "open_statistics"}
  ]
}
''';

void main() {
  group('GatewayAiService', () {
    test('HTTP 200 memakai header, body, dan hasil yang benar', () async {
      final client = _FakeClient((_) async => _jsonResponse(200, _successJson));
      final service = _service(client);

      final result = await service.send(_request);

      expect(result, isA<AiChatSuccess>());
      final success = result as AiChatSuccess;
      expect(success.reply, contains('Pengeluaran Minggu 3'));
      expect(success.insightCard?.rows, hasLength(1));
      expect(success.suggestedActions.map((action) => action.type), [
        AiSuggestedActionType.copy,
        AiSuggestedActionType.openStatistics,
      ]);

      final sent = client.requests.single;
      expect(sent.method, 'POST');
      expect(sent.url.toString(), 'https://worker.example.com/v1/chat');
      expect(sent.headers['Content-Type'], 'application/json');
      expect(sent.headers['X-App-Token'], 'app-token');
      expect(sent.headers['X-Device-Id'], 'device-12345678');

      final body = jsonDecode((sent as http.Request).body);
      expect(body, _request.toJson());
    });

    test('HTTP 200 dengan reply kosong menjadi INVALID_RESPONSE', () async {
      final client = _FakeClient(
        (_) async => _jsonResponse(200, '{"reply":"   "}'),
      );

      final result = await _service(client).send(_request);

      expect(result, isA<AiChatError>());
      final error = result as AiChatError;
      expect(error.code, 'INVALID_RESPONSE');
      expect(error.retryable, isTrue);
    });

    test('HTTP 504 timeout menjadi GATEWAY_TIMEOUT retryable', () async {
      final client = _FakeClient(
        (_) async => _jsonResponse(
          504,
          '{"error":"GATEWAY_TIMEOUT","message":"Permintaan melewati batas waktu."}',
          headers: const {'retry-after': '8'},
        ),
      );

      final result = await _service(client).send(_request);

      expect(result, isA<AiChatError>());
      final error = result as AiChatError;
      expect(error.code, 'GATEWAY_TIMEOUT');
      expect(error.retryable, isTrue);
      expect(error.retryAfterSeconds, 8);
    });

    test('HTTP 429 rate limit menjadi retryable: false', () async {
      final client = _FakeClient(
        (_) async => _jsonResponse(
          429,
          '{"error":"RATE_LIMITED","message":"Kuota harian tercapai.","limit":15,"remaining":0}',
        ),
      );

      final result = await _service(client).send(_request);

      expect(result, isA<AiChatError>());
      final error = result as AiChatError;
      expect(error.code, 'RATE_LIMITED');
      expect(error.retryable, isFalse);
      expect(error.message, 'Kuota harian tercapai.');
      expect(error.retryAfterSeconds, isNull);
    });

    test('cancel menghentikan request yang sedang berjalan', () async {
      final pending = Completer<http.StreamedResponse>();
      final client = _FakeClient((request) {
        final abortTrigger = (request as http.Abortable).abortTrigger;
        abortTrigger?.then((_) {
          if (!pending.isCompleted) {
            pending.completeError(http.RequestAbortedException(request.url));
          }
        });
        return pending.future;
      });
      final service = _service(client);

      final future = service.send(_request);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(client.requests, hasLength(1));

      service.cancel();
      expect(await future, isA<AiChatCancelled>());
    });

    test('network error menjadi NETWORK_ERROR retryable', () async {
      final client = _FakeClient((request) async {
        throw http.ClientException('network down', request.url);
      });

      final result = await _service(client).send(_request);

      expect(result, isA<AiChatError>());
      final error = result as AiChatError;
      expect(error.code, 'NETWORK_ERROR');
      expect(error.retryable, isTrue);
    });

    test('timeout client menjadi CLIENT_TIMEOUT retryable', () async {
      final client = _FakeClient(
        (_) => Completer<http.StreamedResponse>().future,
      );
      final service = _service(
        client,
        timeout: const Duration(milliseconds: 20),
      );

      final result = await service.send(_request);

      expect(result, isA<AiChatError>());
      final error = result as AiChatError;
      expect(error.code, 'CLIENT_TIMEOUT');
      expect(error.retryable, isTrue);
      expect(error.retryAfterSeconds, 5);
    });

    test('HTTP 502 UPSTREAM_ERROR tercatat di log debug', () async {
      final logs = <String>[];
      final original = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) logs.add(message);
      };
      addTearDown(() => debugPrint = original);

      final client = _FakeClient(
        (_) async => _jsonResponse(
          502,
          '{"error":"UPSTREAM_ERROR","code":"UPSTREAM_ERROR",'
          '"message":"Layanan AI gagal diproses.","retryable":true}',
        ),
      );

      final result = await _service(client).send(_request);

      expect(result, isA<AiChatError>());
      expect((result as AiChatError).code, 'UPSTREAM_ERROR');
      final joined = logs.join('\n');
      expect(joined, contains('code=UPSTREAM_ERROR'));
      expect(joined, contains('Layanan AI gagal diproses'));
    });

    test('konfigurasi kosong tidak memanggil HTTP', () async {
      final client = _FakeClient((_) async => _jsonResponse(200, _successJson));
      final service = _service(client, baseUrl: '', appToken: '');

      final result = await service.send(_request);

      expect(result, isA<AiChatError>());
      final error = result as AiChatError;
      expect(error.code, 'CONFIG_ERROR');
      expect(error.retryable, isFalse);
      expect(client.requests, isEmpty);
    });

    test('HTTP 200 memetakan remainingQuota dan memanggil onQuotaUpdated', () async {
      final captured = <int>[];
      final client = _FakeClient(
        (_) async => _jsonResponse(
          200,
          '{"reply":"Halo","remainingQuota":7}',
        ),
      );
      final service = GatewayAiService(
        baseUrl: 'https://worker.example.com/',
        appToken: 'app-token',
        deviceIdProvider: () async => 'device-12345678',
        client: client,
        onQuotaUpdated: captured.add,
      );

      final result = await service.send(_request);

      expect(result, isA<AiChatSuccess>());
      expect((result as AiChatSuccess).remainingQuota, 7);
      expect(captured, [7]);
    });

    test('remainingQuota negatif atau string diabaikan (null) dan HTTP 429 melapor 0', () async {
      final captured = <int>[];
      var call = 0;
      final client = _FakeClient((_) async {
        call++;
        if (call == 1) {
          return _jsonResponse(200, '{"reply":"Ok","remainingQuota":"lima"}');
        }
        return _jsonResponse(429, '{"code":"RATE_LIMITED","message":"Habis"}');
      });
      final service = GatewayAiService(
        baseUrl: 'https://worker.example.com/',
        appToken: 'app-token',
        deviceIdProvider: () async => 'device-12345678',
        client: client,
        onQuotaUpdated: captured.add,
      );

      final first = await service.send(_request);
      final second = await service.send(_request);

      expect((first as AiChatSuccess).remainingQuota, isNull);
      expect((second as AiChatError).code, 'RATE_LIMITED');
      expect(captured, [0]);
    });
  });
}
