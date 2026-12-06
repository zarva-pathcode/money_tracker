import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/ai_chat.dart';
import '../utils/app_logger.dart';
import 'ai_service.dart';

/// Implementasi HTTP asli AI Gateway (`POST /v1/chat`).
///
/// Memakai `AbortableRequest` dari package `http` agar [cancel] benar-benar
/// menghentikan request yang sedang berjalan. Error jaringan, timeout, dan
/// respons non-200 dipetakan ke [AiChatError] yang ramah untuk UI.
class GatewayAiService implements AiService {
  final String _baseUrl;
  final String _appToken;
  final Future<String> Function() _deviceIdProvider;
  final http.Client _client;
  final Duration _timeout;
  final void Function(int remainingQuota)? _onQuotaUpdated;

  Completer<void>? _abort;

  GatewayAiService({
    required String baseUrl,
    required String appToken,
    required Future<String> Function() deviceIdProvider,
    http.Client? client,
    Duration timeout = const Duration(seconds: 30),
    void Function(int remainingQuota)? onQuotaUpdated,
  }) : _baseUrl = baseUrl.trim(),
       _appToken = appToken.trim(),
       _deviceIdProvider = deviceIdProvider,
       _client = client ?? http.Client(),
       _timeout = timeout,
       _onQuotaUpdated = onQuotaUpdated;

  bool get _isConfigured => _baseUrl.isNotEmpty && _appToken.isNotEmpty;

  @override
  Future<AiChatResponse> send(AiChatRequest request) async {
    if (!_isConfigured) {
      AppLogger.error(
        'AI',
        'CONFIG_ERROR: AI_GATEWAY_BASE_URL/APP_TOKEN belum diisi',
      );
      return _configError;
    }

    cancel();
    final abort = Completer<void>();
    _abort = abort;

    try {
      final String deviceId;
      try {
        deviceId = await _deviceIdProvider();
      } catch (error, stackTrace) {
        AppLogger.error(
          'AI',
          'Gagal menyiapkan X-Device-Id',
          error,
          stackTrace,
        );
        throw const _DeviceIdException();
      }
      if (abort.isCompleted) return const AiChatCancelled();

      AppLogger.debug(
        'AI',
        'POST /v1/chat messageLength=${request.message.length} '
            'history=${request.history.length} '
            'contextKeys=${request.financialContext.length}',
      );

      final httpRequest =
          http.AbortableRequest('POST', _chatUri(), abortTrigger: abort.future)
            ..headers.addAll(<String, String>{
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'X-App-Token': _appToken,
              'X-Device-Id': deviceId,
            })
            ..body = jsonEncode(request.toJson());

      final streamed = await _client.send(httpRequest).timeout(_timeout);
      final response = await http.Response.fromStream(
        streamed,
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        return _parseSuccess(response.bodyBytes);
      }
      if (response.statusCode >= 400 && response.statusCode <= 599) {
        return _parseError(
          response.statusCode,
          response.bodyBytes,
          response.headers['retry-after'],
        );
      }
      AppLogger.warn(
        'AI',
        'Respons gateway tidak dikenali (HTTP ${response.statusCode})',
      );
      return _invalidResponse;
    } on http.RequestAbortedException {
      AppLogger.debug('AI', 'Request dibatalkan');
      return const AiChatCancelled();
    } on TimeoutException {
      _abortIfCurrent(abort);
      AppLogger.warn(
        'AI',
        'CLIENT_TIMEOUT setelah ${_timeout.inSeconds} detik',
      );
      return const AiChatError(
        code: 'CLIENT_TIMEOUT',
        message: 'Permintaan melewati batas waktu. Coba lagi.',
        retryable: true,
        retryAfterSeconds: 5,
      );
    } on SocketException catch (error, stackTrace) {
      AppLogger.error('AI', 'NETWORK_ERROR (socket)', error, stackTrace);
      return const AiChatError(
        code: 'NETWORK_ERROR',
        message:
            'Tidak ada koneksi ke server. Periksa internetmu lalu coba lagi.',
        retryable: true,
      );
    } on http.ClientException catch (error, stackTrace) {
      AppLogger.error('AI', 'NETWORK_ERROR (client)', error, stackTrace);
      return const AiChatError(
        code: 'NETWORK_ERROR',
        message: 'Koneksi ke server terputus. Coba lagi.',
        retryable: true,
      );
    } on JsonUnsupportedObjectError catch (error, stackTrace) {
      AppLogger.error(
        'AI',
        'INVALID_REQUEST: body tidak bisa di-encode',
        error,
      );
      AppLogger.debug('AI', stackTrace.toString());
      return const AiChatError(
        code: 'INVALID_REQUEST',
        message: 'Data percakapan tidak bisa dikirim. Coba lagi.',
        retryable: false,
      );
    } on FormatException catch (error, stackTrace) {
      AppLogger.error('AI', 'CONFIG_ERROR: URL gateway tidak valid', error);
      AppLogger.debug('AI', stackTrace.toString());
      return const AiChatError(
        code: 'CONFIG_ERROR',
        message: 'URL gateway tidak valid. Periksa AI_GATEWAY_BASE_URL.',
        retryable: false,
      );
    } on _DeviceIdException {
      return const AiChatError(
        code: 'DEVICE_ID_ERROR',
        message: 'Identitas perangkat belum siap. Coba lagi.',
        retryable: true,
      );
    } catch (error, stackTrace) {
      AppLogger.error('AI', 'Unhandled error saat request', error, stackTrace);
      return const AiChatError(
        code: 'NETWORK_ERROR',
        message: 'Asisten tidak bisa dihubungi. Coba lagi.',
        retryable: true,
      );
    } finally {
      if (identical(_abort, abort)) _abort = null;
    }
  }

  @override
  void cancel() {
    final abort = _abort;
    if (abort != null && !abort.isCompleted) {
      AppLogger.debug('AI', 'Cancel diminta');
      abort.complete();
    }
  }

  Uri _chatUri() {
    final normalized = _baseUrl.replaceFirst(RegExp(r'/+$'), '');
    return Uri.parse('$normalized/v1/chat');
  }

  AiChatResponse _parseSuccess(List<int> bodyBytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bodyBytes, allowMalformed: true));
      if (decoded is! Map) {
        AppLogger.warn('AI', 'INVALID_RESPONSE: body bukan object');
        return _invalidResponse;
      }

      final success = AiChatSuccess.fromJson(
        Map<String, dynamic>.from(decoded),
      );
      if (success.reply.trim().isEmpty) {
        AppLogger.warn('AI', 'INVALID_RESPONSE: reply kosong');
        return _invalidResponse;
      }
      AppLogger.info(
        'AI',
        'HTTP 200 replyLength=${success.reply.length} '
            'insight=${success.insightCard != null} '
            'actions=${success.suggestedActions.length}',
      );
      if (success.remainingQuota != null) {
        _onQuotaUpdated?.call(success.remainingQuota!);
      }
      return success;
    } catch (error, stackTrace) {
      AppLogger.error('AI', 'INVALID_RESPONSE: gagal parse body', error);
      AppLogger.debug('AI', stackTrace.toString());
      return _invalidResponse;
    }
  }

  AiChatError _parseError(
    int statusCode,
    List<int> bodyBytes,
    String? retryAfterHeader,
  ) {
    Map<String, dynamic>? decoded;
    try {
      final value = jsonDecode(utf8.decode(bodyBytes, allowMalformed: true));
      if (value is Map) decoded = Map<String, dynamic>.from(value);
    } catch (_) {
      decoded = null;
    }

    final normalized = <String, dynamic>{};
    if (decoded != null) normalized.addAll(decoded);

    normalized['code'] =
        _nonEmptyString(normalized['code']) ??
        _nonEmptyString(normalized['error']) ??
        _defaultCode(statusCode);
    normalized['message'] =
        _nonEmptyString(normalized['message']) ?? _defaultMessage(statusCode);
    normalized['retryable'] =
        normalized['retryable'] is bool
            ? normalized['retryable']
            : _defaultRetryable(statusCode);

    final headerRetry = int.tryParse(retryAfterHeader?.trim() ?? '');
    if (normalized['retry_after_seconds'] == null && headerRetry != null) {
      normalized['retry_after_seconds'] = headerRetry;
    } else if (normalized['retry_after_seconds'] is String) {
      final parsed = int.tryParse(normalized['retry_after_seconds'] as String);
      if (parsed != null) normalized['retry_after_seconds'] = parsed;
    }

    final error = AiChatError.fromJson(normalized);
    if (statusCode == 429 || error.code == 'RATE_LIMITED') {
      _onQuotaUpdated?.call(0);
    }
    AppLogger.warn(
      'AI',
      'HTTP $statusCode code=${error.code} retryable=${error.retryable} '
          'message="${_brief(error.message)}"',
    );
    return error;
  }

  void _abortIfCurrent(Completer<void> abort) {
    if (identical(_abort, abort) && !abort.isCompleted) abort.complete();
  }

  static String? _nonEmptyString(dynamic value) {
    if (value is String && value.trim().isNotEmpty) return value;
    return null;
  }

  static String _brief(String value) {
    final singleLine = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    return singleLine.length <= 200
        ? singleLine
        : '${singleLine.substring(0, 200)}...';
  }

  static String _defaultCode(int statusCode) {
    return switch (statusCode) {
      400 => 'INVALID_REQUEST',
      401 || 403 => 'UNAUTHORIZED',
      413 => 'PAYLOAD_TOO_LARGE',
      429 => 'RATE_LIMITED',
      504 => 'GATEWAY_TIMEOUT',
      >= 500 => 'SERVER_ERROR',
      _ => 'HTTP_$statusCode',
    };
  }

  static bool _defaultRetryable(int statusCode) {
    if (statusCode == 429) return false;
    return statusCode >= 500;
  }

  static String _defaultMessage(int statusCode) {
    return switch (statusCode) {
      400 => 'Permintaan tidak valid. Coba ubah pertanyaanmu.',
      401 || 403 => 'Akses asisten ditolak. Periksa konfigurasi aplikasi.',
      413 => 'Permintaan terlalu besar. Coba pertanyaan yang lebih singkat.',
      429 => 'Batas permintaan tercapai. Coba lagi nanti.',
      504 => 'Permintaan melewati batas waktu atau batas akses sementara.',
      >= 500 => 'Server asisten sedang bermasalah. Coba lagi.',
      _ => 'Permintaan tidak dapat diproses. Coba lagi.',
    };
  }

  static const AiChatError _configError = AiChatError(
    code: 'CONFIG_ERROR',
    message:
        'Gateway AI belum dikonfigurasi. Jalankan aplikasi dengan '
        'AI_GATEWAY_BASE_URL dan AI_GATEWAY_APP_TOKEN.',
    retryable: false,
  );

  static const AiChatError _invalidResponse = AiChatError(
    code: 'INVALID_RESPONSE',
    message: 'Gateway mengembalikan respons yang tidak valid. Coba lagi.',
    retryable: true,
  );
}

/// Penanda kegagalan lokal saat menyiapkan `X-Device-Id`.
class _DeviceIdException implements Exception {
  const _DeviceIdException();
}
