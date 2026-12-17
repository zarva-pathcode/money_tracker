import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../features/planner/models/planner_revision.dart';
import '../models/ai_chat.dart';
import '../models/byok_config.dart';
import '../models/financial_plan.dart';
import '../utils/app_logger.dart';
import '../utils/constants.dart';
import '../utils/planner_revision_feedback_guard.dart';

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

/// Error terstruktur untuk alur sanggahan rencana.
class PlannerRevisionException implements Exception {
  const PlannerRevisionException({
    required this.code,
    required this.message,
    required this.retryable,
    this.statusCode,
  });

  final String code;
  final String message;
  final bool retryable;
  final int? statusCode;

  @override
  String toString() =>
      'PlannerRevisionException($code, retryable: $retryable): $message';
}

/// Sanggahan di luar domain perencanaan keuangan; tidak boleh di-retry otomatis.
class PlannerOffTopicFeedbackException extends PlannerRevisionException {
  const PlannerOffTopicFeedbackException({
    super.message = defaultMessage,
    super.statusCode = 422,
  }) : super(code: 'OFF_TOPIC_FEEDBACK', retryable: false);

  static const String defaultMessage =
      'Maaf, sanggahan ini di luar perencanaan keuangan. Coba sampaikan '
      'penyesuaian pada pos anggaran, tabungan, atau prioritas keuanganmu.';
}

/// Kontrak khusus revisi rencana agar layanan lain tidak terdampak.
abstract interface class PlannerRevisionService {
  Future<PlannerRevisionResult> revisePlan({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
    required FinancialPlanOption currentOption,
    required String userFeedback,
    List<PlannerRevisionTurn> revisionHistory = const <PlannerRevisionTurn>[],
    AiChatMode mode = AiChatMode.fast,
  });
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

/// Implementasi HTTP asli AI Gateway untuk `/v1/planner/follow-up`, `/v1/planner/generate`, dan `/v1/planner/revise`.
class GatewayPlannerService
    implements PlannerAiService, PlannerRevisionService {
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
      final selected = item.effectiveSelectedOptions;
      final combined = item.combinedAnswer;
      if (id.isEmpty || question.isEmpty || combined.isEmpty) {
        continue;
      }
      formattedAnswers.add(<String, dynamic>{
        'id': id,
        'question': question,
        'answer': combined,
        if (selected.isNotEmpty) 'selectedOptions': selected,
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

  @override
  Future<PlannerRevisionResult> revisePlan({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
    required FinancialPlanOption currentOption,
    required String userFeedback,
    List<PlannerRevisionTurn> revisionHistory = const <PlannerRevisionTurn>[],
    AiChatMode mode = AiChatMode.fast,
  }) async {
    final rawFeedback = userFeedback.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (rawFeedback.length < PlannerRevisionFeedbackGuard.minLength ||
        rawFeedback.length > PlannerRevisionFeedbackGuard.maxLength) {
      throw const PlannerRevisionException(
        code: 'INVALID_FEEDBACK',
        message: 'Sanggahan harus 3–500 karakter.',
        retryable: false,
      );
    }
    final feedback = PlannerRevisionFeedbackGuard.sanitize(userFeedback);
    final history =
        revisionHistory.length > 3
            ? revisionHistory.sublist(revisionHistory.length - 3)
            : revisionHistory;

    final res = await _postJson(
      path: '/v1/planner/revise',
      body: <String, dynamic>{
        'mode': mode.name,
        'coreInput': <String, dynamic>{
          ...input.toApiJson(),
          'diagnosis': diagnosis.toStorageMap(),
        },
        'currentOption': _currentOptionPayload(currentOption),
        'userFeedback': feedback,
        'revisionHistory':
            history.map((entry) => entry.toJson()).toList(growable: false),
      },
    );

    switch (res) {
      case _GatewayCancelled():
        throw const PlannerRevisionException(
          code: 'CANCELLED',
          message: 'Permintaan revisi dibatalkan.',
          retryable: false,
        );
      case _GatewayFailure(
        :final code,
        :final message,
        :final status,
        :final isNet,
      ):
        if (code == 'OFF_TOPIC_FEEDBACK' || status == 422) {
          final text = message.trim();
          throw PlannerOffTopicFeedbackException(
            message:
                text.isEmpty
                    ? PlannerOffTopicFeedbackException.defaultMessage
                    : text,
            statusCode: status ?? 422,
          );
        }
        final retryable =
            isNet ||
            status == 429 ||
            status == 502 ||
            status == 503 ||
            status == 504 ||
            (status != null && status >= 500) ||
            code == 'CLIENT_TIMEOUT' ||
            code == 'NETWORK_ERROR' ||
            code == 'UNKNOWN_ERROR';
        throw PlannerRevisionException(
          code: code,
          message: _friendlyRevisionErrorMessage(code, message),
          retryable: retryable,
          statusCode: status,
        );
      case _GatewayOk(:final json):
        final rawOption = json['revisedOption'];
        if (rawOption is! Map) {
          throw const PlannerRevisionException(
            code: 'INVALID_RESPONSE',
            message: 'Format revisi rencana tidak valid.',
            retryable: true,
          );
        }
        final rawExplanation = json['revisionExplanation'];
        if (rawExplanation is! Map) {
          throw const PlannerRevisionException(
            code: 'INVALID_RESPONSE',
            message: 'Penjelasan revisi rencana tidak valid.',
            retryable: true,
          );
        }
        final rawOptionMap = Map<String, dynamic>.from(rawOption);
        rawOptionMap.putIfAbsent(
          'lockedCategories',
          () => currentOption.lockedCategories.toList(growable: false),
        );
        final revisedOption = AiPlannerOptionDraft.fromJson(rawOptionMap);
        final explanation = PlannerRevisionExplanation.fromJson(
          Map<String, dynamic>.from(rawExplanation),
        );
        final respected = _parseStringList(
          json['respectedLockedCategories'],
        );
        final remainingQuota = _parseQuota(
          json['remainingQuota'] ?? json['remaining_quota'],
        );
        final meta =
            json['meta'] is Map
                ? AiResponseMeta.fromJson(
                  Map<String, dynamic>.from(json['meta'] as Map),
                )
                : null;
        return PlannerRevisionResult(
          revisedOption: revisedOption,
          revisionExplanation: explanation,
          respectedLockedCategories: respected,
          remainingQuota: remainingQuota,
          meta: meta,
        );
    }
  }

  Map<String, dynamic> _currentOptionPayload(FinancialPlanOption option) {
    final wireId = _wireOptionIdFor(option);
    final allocatable =
        _nonNegative(option.variableAmount) +
        _nonNegative(option.lifestyleAmount) +
        _nonNegative(option.savingAmount);
    final defaults = switch (wireId) {
      'protective' => (0.30, 0.20, 0.50),
      'accelerated' => (0.60, 0.10, 0.30),
      _ => (0.45, 0.15, 0.40),
    };
    final variableWeight =
        allocatable > 0
            ? _cleanWeight(option.variableAmount / allocatable)
            : defaults.$1;
    final lifestyleWeight =
        allocatable > 0
            ? _cleanWeight(option.lifestyleAmount / allocatable)
            : defaults.$2;
    final savingWeight =
        allocatable > 0
            ? _cleanWeight(option.savingAmount / allocatable)
            : defaults.$3;

    final rawBudgets = option.categoryBudgets;
    var categories =
        rawBudgets.keys
            .map((key) => key.trim())
            .where((key) => key.isNotEmpty)
            .toList(growable: false);
    if (categories.isEmpty) {
      categories = Constants.manualExpenseCategories;
    }
    final spending = categories.fold<int>(
      0,
      (sum, category) => sum + _nonNegative(rawBudgets[category] ?? 0),
    );
    final categoryWeights = <String, double>{};
    for (final category in categories) {
      final amount = _nonNegative(rawBudgets[category] ?? 0);
      categoryWeights[category] =
          spending > 0
              ? _cleanWeight(amount / spending)
              : _cleanWeight(1 / categories.length);
    }

    final canonicalByLower = <String, String>{
      for (final key in categoryWeights.keys) key.toLowerCase(): key,
    };
    final locked = <String>[];
    for (final raw in option.lockedCategories) {
      final canonical = canonicalByLower[raw.trim().toLowerCase()];
      if (canonical != null && !locked.contains(canonical)) {
        locked.add(canonical);
      }
    }

    return <String, dynamic>{
      'id': wireId,
      'title': option.name.trim().isEmpty ? 'Rencana $wireId' : option.name.trim(),
      'subtitle': option.tagline.trim(),
      'isRecommended': option.isRecommended,
      'rationale': option.rationale.trim(),
      'framework': option.framework?.toStorageMap(),
      'tradeOff': option.tradeOff.trim(),
      'categoryRationales': option.categoryRationales,
      'variableWeight': variableWeight,
      'lifestyleWeight': lifestyleWeight,
      'savingWeight': savingWeight,
      'categoryWeights': categoryWeights,
      'actionSteps': option.actionSteps,
      'lockedCategories': locked,
    };
  }

  String _wireOptionIdFor(FinancialPlanOption option) {
    final id = option.id.trim().toLowerCase();
    if (id == 'protective' || id == 'balanced' || id == 'accelerated') {
      return id;
    }
    final name = option.name.trim().toLowerCase();
    if (id.contains('protect') ||
        id.contains('proteksi') ||
        name.contains('proteksi') ||
        name.contains('konservatif')) {
      return 'protective';
    }
    if (id.contains('acceler') ||
        id.contains('agres') ||
        name.contains('akselerasi') ||
        name.contains('agresif')) {
      return 'accelerated';
    }
    if (id.contains('saving') ||
        id.contains('tabung') ||
        name.contains('tabungan')) {
      return 'protective';
    }
    if (id.contains('flex') ||
        id.contains('fleksibel') ||
        name.contains('fleksibel')) {
      return 'accelerated';
    }
    if (id.contains('balanc') ||
        id.contains('seimbang') ||
        name.contains('seimbang')) {
      return 'balanced';
    }
    final total =
        _nonNegative(option.variableAmount) +
        _nonNegative(option.lifestyleAmount) +
        _nonNegative(option.savingAmount);
    if (total > 0) {
      final savingRatio = option.savingAmount / total;
      if (savingRatio >= 0.4) return 'protective';
      if (savingRatio <= 0.25) return 'accelerated';
    }
    return 'balanced';
  }

  String _friendlyRevisionErrorMessage(String code, String message) {
    switch (code) {
      case 'INVALID_USER_API_KEY':
        return 'Kunci API pribadi tidak valid. Periksa di Pengaturan > '
            'AI & Pemindai Struk.';
      case 'USER_KEY_RATE_LIMITED':
        return 'Kunci API pribadi sedang dibatasi provider. Coba lagi '
            'beberapa saat lagi.';
      case 'RATE_LIMITED':
        return 'Kuota harian AI habis.';
    }
    final trimmed = message.trim();
    if (trimmed.isNotEmpty) return trimmed;
    return 'Layanan AI sedang bermasalah. Coba lagi sebentar.';
  }

  Set<String> _parseStringList(dynamic raw) {
    if (raw is! List) return const <String>{};
    return Set<String>.unmodifiable(
      raw
          .map((entry) => entry.toString().trim())
          .where((entry) => entry.isNotEmpty),
    );
  }

  int _nonNegative(int value) => value < 0 ? 0 : value;

  double _cleanWeight(double raw) {
    if (!raw.isFinite) return 0;
    final clamped = raw < 0 ? 0.0 : (raw > 1 ? 1.0 : raw);
    return double.parse(clamped.toStringAsFixed(12));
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
        status: response.statusCode,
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
    this.status,
  });

  final String code;
  final String message;
  final bool isQuota;
  final bool isNet;
  final int? status;
}

class _GatewayCancelled extends _GatewayPostResult {
  const _GatewayCancelled();
}
