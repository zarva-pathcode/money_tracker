import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/ai_chat.dart';
import '../models/byok_config.dart';
import '../models/financial_plan.dart';
import '../utils/app_logger.dart';
import '../utils/constants.dart';

/// Hasil permintaan pertanyaan pendalaman AI.
sealed class PlannerFollowUpResult {
  const PlannerFollowUpResult();
}

class PlannerFollowUpSuccess extends PlannerFollowUpResult {
  const PlannerFollowUpSuccess({required this.questions, this.meta});
  final List<PlannerFollowUpQuestion> questions;
  final AiResponseMeta? meta;
}

class PlannerFollowUpFailure extends PlannerFollowUpResult {
  const PlannerFollowUpFailure({
    required this.code,
    required this.message,
    this.isQuotaExhausted = false,
    this.isNetworkError = false,
  });

  final String code;
  final String message;
  final bool isQuotaExhausted;
  final bool isNetworkError;
}

class PlannerFollowUpCancelled extends PlannerFollowUpResult {
  const PlannerFollowUpCancelled();
}

/// Hasil permintaan penyusunan strategi AI.
sealed class PlannerGenerateResult {
  const PlannerGenerateResult();
}

class PlannerGenerateSuccess extends PlannerGenerateResult {
  const PlannerGenerateSuccess({required this.options, this.meta});
  final List<AiPlannerOptionDraft> options;
  final AiResponseMeta? meta;
}

class PlannerGenerateFailure extends PlannerGenerateResult {
  const PlannerGenerateFailure({
    required this.code,
    required this.message,
    this.isQuotaExhausted = false,
    this.isNetworkError = false,
  });

  final String code;
  final String message;
  final bool isQuotaExhausted;
  final bool isNetworkError;
}

class PlannerGenerateCancelled extends PlannerGenerateResult {
  const PlannerGenerateCancelled();
}

/// Kontrak layanan AI untuk Hybrid Smart Financial Planner.
abstract interface class PlannerAiService {
  Future<PlannerFollowUpResult> fetchFollowUp({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
  });

  Future<PlannerGenerateResult> generatePlan({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
    required List<PlannerFollowUpAnswer> answers,
  });

  void cancel();
}

/// Implementasi HTTP asli AI Gateway untuk `/v1/planner/follow-up` dan `/v1/planner/generate`.
class GatewayPlannerService implements PlannerAiService {
  GatewayPlannerService({
    required String baseUrl,
    required String appToken,
    required Future<String> Function() deviceIdProvider,
    http.Client? client,
    Duration timeout = const Duration(seconds: 35),
    ByokConfig Function()? getByokConfig,
    void Function(int remainingQuota, int? quotaLimit)? onQuotaSnapshot,
  }) : _baseUrl = baseUrl.trim(),
       _appToken = appToken.trim(),
       _deviceIdProvider = deviceIdProvider,
       _client = client ?? http.Client(),
       _timeout = timeout,
       _getByokConfig = getByokConfig,
       _onQuotaSnapshot = onQuotaSnapshot;

  final String _baseUrl;
  final String _appToken;
  final Future<String> Function() _deviceIdProvider;
  final http.Client _client;
  final Duration _timeout;
  final ByokConfig Function()? _getByokConfig;
  final void Function(int remainingQuota, int? quotaLimit)? _onQuotaSnapshot;

  Completer<void>? _abort;

  bool get _isConfigured => _baseUrl.isNotEmpty && _appToken.isNotEmpty;

  @override
  void cancel() {
    final abort = _abort;
    if (abort != null && !abort.isCompleted) {
      abort.complete();
    }
    _abort = null;
  }

  @override
  Future<PlannerFollowUpResult> fetchFollowUp({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
  }) async {
    final res = await _postJson(
      path: '/v1/planner/follow-up',
      body: <String, dynamic>{
        'profile': <String, dynamic>{
          ...input.toApiJson(),
          'diagnosis': diagnosis.toStorageMap(),
        },
        'mode': 'fast',
      },
    );

    switch (res) {
      case _GatewayCancelled():
        return const PlannerFollowUpCancelled();
      case _GatewayFailure(:final code, :final message, :final isQuota, :final isNet):
        return PlannerFollowUpFailure(
          code: code,
          message: message,
          isQuotaExhausted: isQuota,
          isNetworkError: isNet,
        );
      case _GatewayOk(:final json):
        final rawQuestions = json['questions'];
        if (rawQuestions is! List) {
          return const PlannerFollowUpFailure(
            code: 'INVALID_RESPONSE',
            message: 'Format pertanyaan AI tidak valid.',
          );
        }
        final questions = <PlannerFollowUpQuestion>[];
        for (final item in rawQuestions) {
          if (item is Map) {
            try {
              questions.add(PlannerFollowUpQuestion.fromJson(item));
            } catch (_) {}
          }
        }
        if (questions.isEmpty) {
          return const PlannerFollowUpFailure(
            code: 'INVALID_RESPONSE',
            message: 'Pertanyaan pendalaman AI kosong.',
          );
        }
        final meta =
            json['meta'] is Map
                ? AiResponseMeta.fromJson(
                  Map<String, dynamic>.from(json['meta'] as Map),
                )
                : null;
        return PlannerFollowUpSuccess(questions: questions, meta: meta);
    }
  }

  @override
  Future<PlannerGenerateResult> generatePlan({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
    required List<PlannerFollowUpAnswer> answers,
  }) async {
    final formattedAnswers = <Map<String, dynamic>>[];
    for (final item in answers) {
      final id = item.questionId.trim();
      final question = item.question.trim();
      final parts = <String>[
        if (item.selectedOption != null &&
            item.selectedOption!.trim().isNotEmpty)
          item.selectedOption!.trim(),
        if (item.freeText.trim().isNotEmpty) item.freeText.trim(),
      ];
      final combined = parts.join(' · ');
      if (id.isEmpty || question.isEmpty || combined.isEmpty) {
        continue;
      }
      formattedAnswers.add(<String, dynamic>{
        'id': id,
        'question': question,
        'answer': combined,
      });
    }

    final res = await _postJson(
      path: '/v1/planner/generate',
      body: <String, dynamic>{
        'profile': <String, dynamic>{
          ...input.toApiJson(),
          'diagnosis': diagnosis.toStorageMap(),
        },
        'followUpAnswers': formattedAnswers,
        'categories': Constants.manualExpenseCategories,
        'mode': 'fast',
      },
    );

    switch (res) {
      case _GatewayCancelled():
        return const PlannerGenerateCancelled();
      case _GatewayFailure(:final code, :final message, :final isQuota, :final isNet):
        return PlannerGenerateFailure(
          code: code,
          message: message,
          isQuotaExhausted: isQuota,
          isNetworkError: isNet,
        );
      case _GatewayOk(:final json):
        final rawOptions = json['options'];
        if (rawOptions is! List) {
          return const PlannerGenerateFailure(
            code: 'INVALID_RESPONSE',
            message: 'Format opsi rencana AI tidak valid.',
          );
        }
        final options = rawOptions
            .whereType<Map>()
            .map(AiPlannerOptionDraft.fromJson)
            .toList(growable: false);
        if (options.isEmpty) {
          return const PlannerGenerateFailure(
            code: 'INVALID_RESPONSE',
            message: 'Opsi rencana AI kosong.',
          );
        }
        final meta =
            json['meta'] is Map
                ? AiResponseMeta.fromJson(
                  Map<String, dynamic>.from(json['meta'] as Map),
                )
                : null;
        return PlannerGenerateSuccess(options: options, meta: meta);
    }
  }

  Future<_GatewayPostResult> _postJson({
    required String path,
    required Map<String, dynamic> body,
  }) async {
    if (!_isConfigured) {
      return const _GatewayFailure(
        code: 'CONFIG_ERROR',
        message: 'Layanan AI belum dikonfigurasi.',
        isNet: true,
      );
    }

    cancel();
    final abort = Completer<void>();
    _abort = abort;

    try {
      final deviceId = await _deviceIdProvider();
      if (abort.isCompleted) return const _GatewayCancelled();

      final normalizedBase =
          _baseUrl.endsWith('/')
              ? _baseUrl.substring(0, _baseUrl.length - 1)
              : _baseUrl;
      final uri = Uri.parse('$normalizedBase$path');

      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'X-App-Token': _appToken,
        'X-Device-Id': deviceId,
      };
      final byok = _getByokConfig?.call() ?? ByokConfig.none;
      if (byok.isActive) {
        headers['X-User-Provider'] = byok.wireName;
        headers['X-User-Api-Key'] = byok.apiKey.trim();
        if (byok.customModel.trim().isNotEmpty) {
          headers['X-User-Model'] = byok.customModel.trim();
        }
      }

      final request =
          http.AbortableRequest('POST', uri, abortTrigger: abort.future)
            ..headers.addAll(headers)
            ..body = jsonEncode(body);

      final streamed = await _client.send(request).timeout(_timeout);
      final response = await http.Response.fromStream(
        streamed,
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is! Map) {
          return const _GatewayFailure(
            code: 'INVALID_RESPONSE',
            message: 'Respons server tidak valid.',
          );
        }
        final map = Map<String, dynamic>.from(decoded);
        final quota = _parseQuota(
          map['remainingQuota'] ?? map['remaining_quota'],
        );
        final limit = _parseQuota(
          map['quotaLimit'] ??
              map['quota_limit'] ??
              map['dailyLimit'] ??
              map['daily_limit'],
        );
        if (quota != null) {
          _onQuotaSnapshot?.call(quota, limit);
        }
        return _GatewayOk(map);
      }

      final decodedErr = _tryDecodeMap(response.bodyBytes);
      final code =
          (decodedErr?['code'] ?? 'HTTP_${response.statusCode}').toString();
      AppLogger.warn(
        'PLANNER',
        'POST $path status=${response.statusCode} code=$code',
      );
      final isQuota = response.statusCode == 429 || code == 'RATE_LIMITED';
      if (code == 'RATE_LIMITED') {
        _onQuotaSnapshot?.call(0, null);
      }
      final msg =
          decodedErr?['message']?.toString() ??
          (isQuota
              ? 'Kuota harian AI habis.'
              : 'Layanan AI sedang bermasalah. Coba lagi sebentar.');
      return _GatewayFailure(
        code: code,
        message: msg,
        isQuota: isQuota,
      );
    } on http.RequestAbortedException {
      return const _GatewayCancelled();
    } on TimeoutException {
      return const _GatewayFailure(
        code: 'CLIENT_TIMEOUT',
        message: 'Permintaan melewati batas waktu.',
        isNet: true,
      );
    } on SocketException {
      return const _GatewayFailure(
        code: 'NETWORK_ERROR',
        message: 'Tidak ada koneksi internet.',
        isNet: true,
      );
    } on http.ClientException {
      return const _GatewayFailure(
        code: 'NETWORK_ERROR',
        message: 'Koneksi ke server terputus.',
        isNet: true,
      );
    } catch (error, stackTrace) {
      AppLogger.warn('PLANNER', 'Gateway planner error', error);
      AppLogger.debug('PLANNER', stackTrace.toString());
      return const _GatewayFailure(
        code: 'UNKNOWN_ERROR',
        message: 'Gagal menghubungi layanan AI.',
        isNet: true,
      );
    } finally {
      if (identical(_abort, abort)) _abort = null;
    }
  }

  Map<String, dynamic>? _tryDecodeMap(List<int> bytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  int? _parseQuota(dynamic raw) {
    if (raw is num && raw.isFinite && raw >= 0) return raw.toInt();
    return null;
  }
}

sealed class _GatewayPostResult {
  const _GatewayPostResult();
}

class _GatewayOk extends _GatewayPostResult {
  const _GatewayOk(this.json);
  final Map<String, dynamic> json;
}

class _GatewayFailure extends _GatewayPostResult {
  const _GatewayFailure({
    required this.code,
    required this.message,
    this.isQuota = false,
    this.isNet = false,
  });

  final String code;
  final String message;
  final bool isQuota;
  final bool isNet;
}

class _GatewayCancelled extends _GatewayPostResult {
  const _GatewayCancelled();
}
