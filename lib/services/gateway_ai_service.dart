import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/ai_chat.dart';
import '../models/byok_config.dart';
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
  final Duration _thinkingTimeout;
  final ByokConfig Function()? _getByokConfig;
  final void Function(int remainingQuota)? _onQuotaUpdated;
  final void Function(int remainingQuota, int? quotaLimit)? _onQuotaSnapshot;

  Completer<void>? _abort;

  GatewayAiService({
    required String baseUrl,
    required String appToken,
    required Future<String> Function() deviceIdProvider,
    http.Client? client,
    Duration timeout = const Duration(seconds: 30),
    Duration thinkingTimeout = const Duration(seconds: 50),
    ByokConfig Function()? getByokConfig,
    void Function(int remainingQuota)? onQuotaUpdated,
    void Function(int remainingQuota, int? quotaLimit)? onQuotaSnapshot,
  }) : _baseUrl = baseUrl.trim(),
       _appToken = appToken.trim(),
       _deviceIdProvider = deviceIdProvider,
       _client = client ?? http.Client(),
       _timeout = timeout,
       _thinkingTimeout = thinkingTimeout,
       _getByokConfig = getByokConfig,
       _onQuotaUpdated = onQuotaUpdated,
       _onQuotaSnapshot = onQuotaSnapshot;

  bool get _isConfigured => _baseUrl.isNotEmpty && _appToken.isNotEmpty;

  /// Batas waktu request sesuai mode. `thinking` lebih panjang karena worker
  /// memberi ruang penalaran upstream.
  Duration timeoutFor(AiChatMode mode) =>
      mode == AiChatMode.thinking ? _thinkingTimeout : _timeout;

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

      final byok = _byokOrNone();
      AppLogger.debug(
        'AI',
        'POST /v1/chat mode=${request.mode.name} '
            'messageLength=${request.message.length} '
            'history=${request.history.length} '
            'contextKeys=${request.financialContext.length} '
            'byok=${byok.isActive ? byok.provider.name : "none"} '
            'model=${byok.customModel.isEmpty ? "default" : byok.customModel}',
      );

      final effectiveTimeout = timeoutFor(request.mode);
      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'X-App-Token': _appToken,
        'X-Device-Id': deviceId,
      };
      _addByokHeaders(headers, byok);

      final httpRequest =
          http.AbortableRequest('POST', _chatUri(), abortTrigger: abort.future)
            ..headers.addAll(headers)
            ..body = jsonEncode(request.toJson());

      final streamed = await _client
          .send(httpRequest)
          .timeout(effectiveTimeout);
      final response = await http.Response.fromStream(
        streamed,
      ).timeout(effectiveTimeout);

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
        'CLIENT_TIMEOUT setelah ${timeoutFor(request.mode).inSeconds} detik',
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

  /// Memverifikasi kunci pribadi lewat `POST /v1/byok/verify`.
  ///
  /// Selalu mengembalikan hasil yang bisa ditampilkan UI; kegagalan jaringan
  /// atau kunci salah tidak dilempar sebagai exception.
  Future<ByokVerifyResult> verifyByok(ByokConfig config) async {
    if (!_isConfigured) {
      return const ByokVerifyResult(
        valid: false,
        message: 'Gateway AI belum dikonfigurasi.',
      );
    }
    if (!config.isActive) {
      return const ByokVerifyResult(
        valid: false,
        message: 'Pilih provider dan isi kunci API pribadi terlebih dahulu.',
      );
    }

    final String deviceId;
    try {
      deviceId = await _deviceIdProvider();
    } catch (error, stackTrace) {
      AppLogger.error(
        'BYOK',
        'Gagal menyiapkan X-Device-Id',
        error,
        stackTrace,
      );
      return const ByokVerifyResult(
        valid: false,
        message: 'Identitas perangkat belum siap. Coba lagi.',
      );
    }

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'X-App-Token': _appToken,
      'X-Device-Id': deviceId,
    };
    _addByokHeaders(headers, config);
    AppLogger.info(
      'BYOK',
      'POST /v1/byok/verify provider=${config.provider.name} '
          'model=${config.customModel.isEmpty ? "default" : config.customModel}',
    );

    try {
      final request =
          http.Request('POST', _byokVerifyUri())
            ..headers.addAll(headers)
            ..body = jsonEncode(<String, String>{});
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 15));
      final response = await http.Response.fromStream(
        streamed,
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return _parseVerifySuccess(response.bodyBytes);
      }
      return _parseVerifyError(response.statusCode, response.bodyBytes);
    } on TimeoutException {
      AppLogger.warn('BYOK', 'CLIENT_TIMEOUT verifikasi 15 detik');
      return const ByokVerifyResult(
        valid: false,
        message: 'Verifikasi melewati batas waktu. Coba lagi.',
      );
    } on SocketException catch (error, stackTrace) {
      AppLogger.error('BYOK', 'NETWORK_ERROR verifikasi', error, stackTrace);
      return const ByokVerifyResult(
        valid: false,
        message: 'Tidak ada koneksi ke server. Periksa internetmu.',
      );
    } on http.ClientException catch (error, stackTrace) {
      AppLogger.error('BYOK', 'NETWORK_ERROR verifikasi', error, stackTrace);
      return const ByokVerifyResult(
        valid: false,
        message: 'Koneksi ke server terputus. Coba lagi.',
      );
    } on FormatException {
      return const ByokVerifyResult(
        valid: false,
        message: 'URL gateway tidak valid.',
      );
    } catch (error, stackTrace) {
      AppLogger.error('BYOK', 'Verifikasi gagal', error, stackTrace);
      return const ByokVerifyResult(
        valid: false,
        message: 'Kunci tidak bisa diverifikasi. Coba lagi.',
      );
    }
  }

  ByokVerifyResult _parseVerifySuccess(List<int> bodyBytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bodyBytes, allowMalformed: true));
      if (decoded is! Map) {
        return const ByokVerifyResult(
          valid: false,
          message: 'Respons verifikasi tidak valid.',
        );
      }
      final map = Map<String, dynamic>.from(decoded);
      final valid = map['valid'] == true;
      if (!valid) {
        return const ByokVerifyResult(
          valid: false,
          message: 'Kunci ditolak provider. Periksa kembali kuncimu.',
        );
      }
      final provider = _nonEmptyString(map['provider']);
      final model = _nonEmptyString(map['model']);
      AppLogger.info(
        'BYOK',
        'Verifikasi valid provider=${provider ?? "?"} '
            'model=${model ?? "default"}',
      );
      return ByokVerifyResult(
        valid: true,
        message: 'Kunci valid dan siap dipakai.',
        provider: provider,
        model: model,
      );
    } catch (error, stackTrace) {
      AppLogger.error('BYOK', 'Respons verifikasi tidak valid', error);
      AppLogger.debug('BYOK', stackTrace.toString());
      return const ByokVerifyResult(
        valid: false,
        message: 'Respons verifikasi tidak valid.',
      );
    }
  }

  ByokVerifyResult _parseVerifyError(int statusCode, List<int> bodyBytes) {
    Map<String, dynamic>? decoded;
    try {
      final value = jsonDecode(utf8.decode(bodyBytes, allowMalformed: true));
      if (value is Map) decoded = Map<String, dynamic>.from(value);
    } catch (_) {
      decoded = null;
    }
    final code =
        _nonEmptyString(decoded?['code']) ??
        _nonEmptyString(decoded?['error']) ??
        _defaultCode(statusCode);
    final message =
        _nonEmptyString(decoded?['message']) ?? _defaultMessage(statusCode);
    AppLogger.warn(
      'BYOK',
      'HTTP $statusCode code=$code message="${_brief(message)}"',
    );
    if (code == 'INVALID_USER_API_KEY' || statusCode == 401) {
      return const ByokVerifyResult(
        valid: false,
        message:
            'Kunci API pribadi tidak valid. Periksa kembali kunci di '
            'Pengaturan > AI & Pemindai Struk.',
      );
    }
    if (code == 'USER_KEY_RATE_LIMITED' || statusCode == 429) {
      return const ByokVerifyResult(
        valid: false,
        message:
            'Kunci API pribadi dibatasi atau kuotanya habis. Cek kuota '
            'provider atau pakai Default Aplikasi.',
      );
    }
    return ByokVerifyResult(
      valid: false,
      message:
          statusCode >= 500
              ? 'Server verifikasi sedang bermasalah. Coba lagi.'
              : message,
    );
  }

  Uri _byokVerifyUri() {
    final normalized = _baseUrl.replaceFirst(RegExp(r'/+$'), '');
    return Uri.parse('$normalized/v1/byok/verify');
  }

  ByokConfig _byokOrNone() {
    try {
      return _getByokConfig?.call() ?? ByokConfig.none;
    } catch (error) {
      AppLogger.warn('BYOK', 'Gagal membaca konfigurasi', error);
      return ByokConfig.none;
    }
  }

  static void _addByokHeaders(Map<String, String> headers, ByokConfig config) {
    if (!config.isActive) return;
    headers['X-User-Provider'] = config.provider.name;
    headers['X-User-Api-Key'] = config.apiKey.trim();
    final model = config.customModel.trim();
    if (model.isNotEmpty) headers['X-User-Model'] = model;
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
            'actions=${success.suggestedActions.length} '
            'modeUsed=${success.meta?.modeUsed.name ?? "?"} '
            'fallback=${success.meta?.isFallback ?? false} '
            'byok=${success.meta?.isByok ?? false}',
      );
      if (success.remainingQuota != null) {
        _onQuotaUpdated?.call(success.remainingQuota!);
        _onQuotaSnapshot?.call(success.remainingQuota!, success.quotaLimit);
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

    final error = _normalizeByokError(AiChatError.fromJson(normalized));
    if (error.code == 'RATE_LIMITED') {
      _onQuotaUpdated?.call(0);
      _onQuotaSnapshot?.call(0, null);
    }
    AppLogger.warn(
      'AI',
      'HTTP $statusCode code=${error.code} retryable=${error.retryable} '
          'message="${_brief(error.message)}"',
    );
    return error;
  }

  static AiChatError _normalizeByokError(AiChatError error) {
    if (error.code == 'INVALID_USER_API_KEY') {
      return AiChatError(
        code: error.code,
        message:
            'Kunci API pribadi tidak valid. Periksa kembali kunci di '
            'Pengaturan > AI & Pemindai Struk.',
        retryable: false,
        retryAfterSeconds: error.retryAfterSeconds,
      );
    }
    if (error.code == 'USER_KEY_RATE_LIMITED') {
      return AiChatError(
        code: error.code,
        message:
            'Kuota kunci API pribadi habis atau dibatasi. Cek kuota '
            'provider atau pakai Default Aplikasi.',
        retryable: false,
        retryAfterSeconds: error.retryAfterSeconds,
      );
    }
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
