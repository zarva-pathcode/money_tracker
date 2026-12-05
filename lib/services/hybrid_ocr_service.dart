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
  }) : _gateway = gateway,
       _local = local;

  final ReceiptOcrService _gateway;
  final ReceiptOcrService _local;

  @override
  Future<ReceiptOcrResult> extractReceipt(String imagePath) async {
    try {
      return await _gateway.extractReceipt(imagePath);
    } on ReceiptOcrCancelled {
      rethrow;
    } on ReceiptOcrException catch (error) {
      final reason =
          error.fallbackReason.trim().isEmpty
              ? 'Mode offline/lokal'
              : error.fallbackReason;
      AppLogger.warn('OCR', 'Fallback lokal: ${error.code}');
      final localResult = await _local.extractReceipt(imagePath);
      return localResult.withFallbackReason(reason);
    } catch (error, stackTrace) {
      AppLogger.error(
        'OCR',
        'Gateway error tak terduga, fallback lokal',
        error,
        stackTrace,
      );
      final localResult = await _local.extractReceipt(imagePath);
      return localResult.withFallbackReason('Mode offline/lokal');
    }
  }

  @override
  void cancel() {
    _gateway.cancel();
    _local.cancel();
  }
}
