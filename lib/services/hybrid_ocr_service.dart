import '../models/receipt_ocr_result.dart';
import '../utils/app_logger.dart';
import 'receipt_ocr_service.dart';

/// Online-first: coba AI Gateway, lalu fallback ke MLKit lokal.
///
/// Pembatalan pengguna tidak pernah memicu fallback karena hasilnya sudah
/// tidak dibutuhkan layar.
class HybridOcrService implements ReceiptOcrService {
  HybridOcrService({
    required ReceiptOcrService gateway,
    required ReceiptOcrService local,
    bool Function()? isOfflineOnly,
  }) : _gateway = gateway,
       _local = local,
       _isOfflineOnly = isOfflineOnly;

  final ReceiptOcrService _gateway;
  final ReceiptOcrService _local;
  final bool Function()? _isOfflineOnly;

  @override
  Future<ReceiptOcrResult> extractReceipt(
    String imagePath, {
    void Function(OcrProcessingUpdate update)? onProgress,
    Future<String?>? precomputedLocalText,
  }) async {
    if (_isOfflineOnly?.call() == true) {
      onProgress?.call(
        const OcrProcessingUpdate(
          stage: OcrProcessingStage.fallbackLocal,
          isOfflineMode: true,
        ),
      );
      final localResult = await _local.extractReceipt(
        imagePath,
        onProgress: onProgress,
        precomputedLocalText: precomputedLocalText,
      );
      return localResult.withFallbackReason('Mode offline aktif');
    }

    try {
      return await _gateway.extractReceipt(
        imagePath,
        onProgress: onProgress,
        precomputedLocalText: precomputedLocalText,
      );
    } on ReceiptOcrCancelled {
      rethrow;
    } on ReceiptOcrException catch (error) {
      if (!error.allowFallback ||
          error.code == ReceiptOcrException.notReceiptCode) {
        rethrow;
      }
      final reason =
          error.fallbackReason.trim().isEmpty
              ? 'Mode offline/lokal'
              : error.fallbackReason;
      AppLogger.warn('OCR', 'Fallback lokal: ${error.code}');
      onProgress?.call(
        const OcrProcessingUpdate(stage: OcrProcessingStage.fallbackLocal),
      );
      final localResult = await _local.extractReceipt(
        imagePath,
        onProgress: onProgress,
        precomputedLocalText: precomputedLocalText,
      );
      return localResult.withFallbackReason(reason);
    } catch (error, stackTrace) {
      AppLogger.error(
        'OCR',
        'Gateway error tak terduga, fallback lokal',
        error,
        stackTrace,
      );
      onProgress?.call(
        const OcrProcessingUpdate(stage: OcrProcessingStage.fallbackLocal),
      );
      final localResult = await _local.extractReceipt(
        imagePath,
        onProgress: onProgress,
        precomputedLocalText: precomputedLocalText,
      );
      return localResult.withFallbackReason('Mode offline/lokal');
    }
  }

  @override
  void cancel() {
    _gateway.cancel();
    _local.cancel();
  }
}
