import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/ai_chat.dart';
import '../models/byok_config.dart';
import '../models/receipt_ocr_result.dart';
import '../utils/app_logger.dart';
import 'receipt_image_compressor.dart';
import 'receipt_ocr_service.dart';

typedef ReceiptImageLoader =
    Future<CompressedReceiptImage> Function(String imagePath);

/// Implementasi OCR struk lewat AI Gateway (`POST /v1/ocr`).
///
/// Gambar dikompres di isolate sebelum dikirim sebagai Base64. Request memakai
/// `AbortableRequest` agar [cancel] benar-benar menghentikan HTTP yang aktif.
class GatewayOcrService implements ReceiptOcrService {
  static const int _maxBodyBytes = 2 * 1024 * 1024;

  final String _baseUrl;
  final String _appToken;
  final Future<String> Function() _deviceIdProvider;
  final http.Client _client;
  final Duration _timeout;
  final ReceiptImageLoader _imageLoader;
  final ByokConfig Function()? _getByokConfig;
  final void Function(int remainingQuota)? _onQuotaUpdated;

  Completer<void>? _abort;

  GatewayOcrService({
    required String baseUrl,
    required String appToken,
    required Future<String> Function() deviceIdProvider,
    http.Client? client,
    Duration timeout = const Duration(seconds: 30),
    ReceiptImageLoader? imageLoader,
    ByokConfig Function()? getByokConfig,
    void Function(int remainingQuota)? onQuotaUpdated,
  }) : _baseUrl = baseUrl.trim(),
       _appToken = appToken.trim(),
       _deviceIdProvider = deviceIdProvider,
       _client = client ?? http.Client(),
       _timeout = timeout,
       _imageLoader = imageLoader ?? _loadAndCompress,
       _getByokConfig = getByokConfig,
       _onQuotaUpdated = onQuotaUpdated;

  bool get _isConfigured => _baseUrl.isNotEmpty && _appToken.isNotEmpty;

  @override
  Future<ReceiptOcrResult> extractReceipt(
    String imagePath, {
    void Function(OcrProcessingUpdate update)? onProgress,
    Future<String?>? precomputedLocalText,
  }) async {
    if (!_isConfigured) {
      AppLogger.warn('OCR', 'CONFIG_ERROR: gateway OCR belum dikonfigurasi');
      throw const ReceiptOcrException(
        code: 'CONFIG_ERROR',
        message: 'Gateway AI belum dikonfigurasi.',
        fallbackReason: 'Mode offline/lokal',
      );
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
          'OCR',
          'Gagal menyiapkan X-Device-Id',
          error,
          stackTrace,
        );
        throw const ReceiptOcrException(
          code: 'DEVICE_ID_ERROR',
          message: 'Identitas perangkat belum siap.',
          fallbackReason: 'Mode offline/lokal',
          retryable: true,
        );
      }
      if (abort.isCompleted) throw const ReceiptOcrCancelled();

      onProgress?.call(
        const OcrProcessingUpdate(stage: OcrProcessingStage.optimizing),
      );
      final image = await _imageLoader(imagePath);
      if (abort.isCompleted) throw const ReceiptOcrCancelled();

      onProgress?.call(
        OcrProcessingUpdate(
          stage: OcrProcessingStage.compressed,
          compressedBytes: image.sizeInBytes,
        ),
      );
      onProgress?.call(
        const OcrProcessingUpdate(stage: OcrProcessingStage.analyzingCloud),
      );

      final byok = _byokOrNone();
      AppLogger.debug(
        'OCR',
        'POST /v1/ocr imageBytes=${image.sizeInBytes} '
            'base64Length=${image.base64.length} '
            'byok=${byok.isActive ? byok.provider.name : "none"}',
      );

      final requestBody = jsonEncode(<String, String>{
        'imageBase64': image.base64,
        'mimeType': image.mimeType,
      });
      final requestBytes = utf8.encode(requestBody);
      if (requestBytes.length > _maxBodyBytes) {
        AppLogger.warn(
          'OCR',
          'PAYLOAD_TOO_LARGE bodyBytes=${requestBytes.length}',
        );
        throw const ReceiptOcrException(
          code: 'PAYLOAD_TOO_LARGE',
          message: 'Gambar struk terlalu besar.',
          fallbackReason: 'Gambar terlalu besar, memakai scan lokal',
        );
      }

      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'X-App-Token': _appToken,
        'X-Device-Id': deviceId,
      };
      _addByokHeaders(headers, byok);
      final request =
          http.AbortableRequest('POST', _ocrUri(), abortTrigger: abort.future)
            ..headers.addAll(headers)
            ..bodyBytes = requestBytes;

      final streamed = await _client.send(request).timeout(_timeout);
      final response = await http.Response.fromStream(
        streamed,
      ).timeout(_timeout);

      if (abort.isCompleted) throw const ReceiptOcrCancelled();

      if (response.statusCode == 200) {
        return _parseSuccess(response.bodyBytes);
      }
      if (response.statusCode >= 400 && response.statusCode <= 599) {
        throw _parseError(response.statusCode, response.bodyBytes);
      }
      AppLogger.warn(
        'OCR',
        'Respons OCR tidak dikenali (HTTP ${response.statusCode})',
      );
      throw _invalidResponse;
    } on ReceiptOcrCancelled {
      rethrow;
    } on ReceiptOcrException {
      rethrow;
    } on http.RequestAbortedException {
      AppLogger.debug('OCR', 'Request dibatalkan');
      throw const ReceiptOcrCancelled();
    } on TimeoutException {
      _abortIfCurrent(abort);
      AppLogger.warn(
        'OCR',
        'CLIENT_TIMEOUT setelah ${_timeout.inSeconds} detik',
      );
      throw const ReceiptOcrException(
        code: 'CLIENT_TIMEOUT',
        message: 'Permintaan melewati batas waktu.',
        fallbackReason: 'Mode offline/lokal',
        retryable: true,
      );
    } on SocketException catch (error, stackTrace) {
      AppLogger.error('OCR', 'NETWORK_ERROR (socket)', error, stackTrace);
      throw const ReceiptOcrException(
        code: 'NETWORK_ERROR',
        message: 'Tidak ada koneksi ke server.',
        fallbackReason: 'Mode offline/lokal',
        retryable: true,
      );
    } on http.ClientException catch (error, stackTrace) {
      AppLogger.error('OCR', 'NETWORK_ERROR (client)', error, stackTrace);
      throw const ReceiptOcrException(
        code: 'NETWORK_ERROR',
        message: 'Koneksi ke server terputus.',
        fallbackReason: 'Mode offline/lokal',
        retryable: true,
      );
    } on ReceiptImageCompressionException catch (error) {
      AppLogger.warn('OCR', 'Gambar tidak bisa dikompres: ${error.message}');
      throw const ReceiptOcrException(
        code: 'INVALID_IMAGE',
        message: 'Gambar struk tidak bisa diproses.',
        fallbackReason: 'Gambar tidak bisa diproses, memakai scan lokal',
      );
    } on FormatException {
      AppLogger.error('OCR', 'CONFIG_ERROR: URL gateway tidak valid');
      throw const ReceiptOcrException(
        code: 'CONFIG_ERROR',
        message: 'URL gateway tidak valid.',
        fallbackReason: 'Mode offline/lokal',
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'OCR',
        'Unhandled error saat request OCR',
        error,
        stackTrace,
      );
      throw const ReceiptOcrException(
        code: 'NETWORK_ERROR',
        message: 'Layanan OCR tidak bisa dihubungi.',
        fallbackReason: 'Mode offline/lokal',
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
      AppLogger.debug('OCR', 'Cancel diminta');
      abort.complete();
    }
  }

  Uri _ocrUri() {
    final normalized = _baseUrl.replaceFirst(RegExp(r'/+$'), '');
    return Uri.parse('$normalized/v1/ocr');
  }

  ReceiptOcrResult _parseSuccess(List<int> bodyBytes) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(bodyBytes));
    } catch (_) {
      throw _invalidResponse;
    }
    if (decoded is! Map) throw _invalidResponse;

    final merchant = _nonEmptyString(decoded['merchant']);
    final rawTotal = decoded['total'];
    final total = rawTotal is num && rawTotal > 0 ? rawTotal.toDouble() : null;
    if (total == null && merchant == null) {
      throw _invalidResponse;
    }

    final remainingQuota = _parseQuota(
      decoded['remainingQuota'] ?? decoded['remaining_quota'],
    );
    if (remainingQuota != null) {
      _onQuotaUpdated?.call(remainingQuota);
    }

    return ReceiptOcrResult(
      source: ReceiptOcrSource.gateway,
      merchant: merchant,
      date: _parseDate(decoded['date']),
      total: total,
      category: _nonEmptyString(decoded['category']),
      items: _parseItems(decoded['items']),
      confidence: _nonEmptyString(decoded['confidence']),
      remainingQuota: remainingQuota,
      meta:
          decoded['meta'] is Map
              ? AiResponseMeta.fromJson(
                Map<String, dynamic>.from(decoded['meta'] as Map),
              )
              : null,
    );
  }

  ReceiptOcrException _parseError(int statusCode, List<int> bodyBytes) {
    dynamic body;
    try {
      body = jsonDecode(utf8.decode(bodyBytes));
    } catch (_) {
      body = null;
    }
    final map = body is Map ? body : const <String, dynamic>{};
    final code =
        _nonEmptyString(map['code']) ??
        _nonEmptyString(map['error']) ??
        _defaultCode(statusCode);
    final message =
        _nonEmptyString(map['message']) ?? _defaultMessage(statusCode);
    final retryable =
        map['retryable'] is bool
            ? map['retryable'] as bool
            : statusCode >= 500 || statusCode == 408;

    AppLogger.warn('OCR', 'HTTP $statusCode code=$code retryable=$retryable');
    if (code == ReceiptOcrException.notReceiptCode) {
      return const ReceiptOcrException(
        code: ReceiptOcrException.notReceiptCode,
        message: ReceiptOcrException.notReceiptMessage,
        fallbackReason: '',
        retryable: false,
        allowFallback: false,
      );
    }
    if (code == 'RATE_LIMITED') {
      _onQuotaUpdated?.call(0);
    }

    return ReceiptOcrException(
      code: code,
      message: message,
      retryable: retryable,
      fallbackReason: _fallbackReason(statusCode, code),
    );
  }

  static List<ReceiptOcrItem> _parseItems(dynamic value) {
    if (value is! List) return const <ReceiptOcrItem>[];
    final items = <ReceiptOcrItem>[];
    for (final raw in value) {
      if (raw is! Map) continue;
      final name = _nonEmptyString(raw['name']);
      if (name == null) continue;
      final qtyRaw = raw['qty'];
      final priceRaw = raw['price'];
      final qty = qtyRaw is num && qtyRaw > 0 ? qtyRaw.toInt() : 1;
      final price =
          priceRaw is num && priceRaw >= 0 ? priceRaw.toDouble() : 0.0;
      items.add(ReceiptOcrItem(name: name, qty: qty, price: price));
    }
    return items;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is! String) return null;
    final raw = value.trim();
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(raw)) return null;
    return DateTime.tryParse(raw);
  }

  static String? _nonEmptyString(dynamic value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static int? _parseQuota(dynamic value) {
    if (value is num && value.isFinite && value >= 0) {
      return value.toInt();
    }
    return null;
  }

  String _fallbackReason(int statusCode, String code) {
    final byok = _byokOrNone();
    if (statusCode == 422 &&
        byok.isActive &&
        byok.provider != ByokProviderType.gemini) {
      return 'OCR BYOK khusus Gemini, memakai scan lokal';
    }
    if (code == 'INVALID_USER_API_KEY' ||
        (statusCode == 401 && byok.isActive)) {
      return 'Kunci API pribadi tidak valid, memakai scan lokal';
    }
    if (code == 'USER_KEY_RATE_LIMITED') {
      return 'Kuota kunci pribadi habis, memakai scan lokal';
    }
    if (statusCode == 429) {
      return 'Kuota AI harian habis, memakai scan lokal';
    }
    if (statusCode == 413) {
      return 'Gambar terlalu besar, memakai scan lokal';
    }
    if (statusCode == 401 || statusCode == 403) {
      return 'Sesi AI tidak valid, memakai scan lokal';
    }
    if (statusCode >= 500) {
      return 'Layanan AI sedang bermasalah, memakai scan lokal';
    }
    return 'Permintaan OCR ditolak, memakai scan lokal';
  }

  ByokConfig _byokOrNone() {
    try {
      return _getByokConfig?.call() ?? ByokConfig.none;
    } catch (error) {
      AppLogger.warn('BYOK', 'Gagal membaca konfigurasi OCR', error);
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

  static String _defaultCode(int statusCode) {
    if (statusCode == 401) return 'UNAUTHORIZED';
    if (statusCode == 413) return 'PAYLOAD_TOO_LARGE';
    if (statusCode == 429) return 'RATE_LIMITED';
    if (statusCode == 504) return 'GATEWAY_TIMEOUT';
    if (statusCode >= 500) return 'UPSTREAM_ERROR';
    return 'HTTP_ERROR';
  }

  static String _defaultMessage(int statusCode) {
    if (statusCode == 413) return 'Gambar struk terlalu besar.';
    if (statusCode == 429) return 'Kuota harian tercapai.';
    if (statusCode >= 500) return 'Layanan AI gagal diproses.';
    return 'Permintaan OCR gagal.';
  }

  void _abortIfCurrent(Completer<void> abort) {
    if (identical(_abort, abort) && !abort.isCompleted) abort.complete();
  }

  static Future<CompressedReceiptImage> _loadAndCompress(String imagePath) {
    return File(
      imagePath,
    ).readAsBytes().then((bytes) => compressReceiptImage(bytes));
  }

  static const ReceiptOcrException _invalidResponse = ReceiptOcrException(
    code: 'INVALID_RESPONSE',
    message: 'Gateway mengembalikan respons OCR yang tidak valid.',
    fallbackReason: 'Hasil AI tidak valid, memakai scan lokal',
    retryable: true,
  );
}
