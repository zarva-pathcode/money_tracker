import '../models/receipt_ocr_result.dart';

/// Kontrak ekstraksi struk, baik lewat AI Gateway maupun MLKit lokal.
abstract interface class ReceiptOcrService {
  /// Membaca satu gambar struk dan mengembalikan hasil terstruktur.
  Future<ReceiptOcrResult> extractReceipt(
    String imagePath, {
    void Function(OcrProcessingUpdate update)? onProgress,
    Future<String?>? precomputedLocalText,
  });

  /// Membatalkan request yang sedang berjalan, jika ada.
  void cancel();
}

/// Kegagalan yang aman dipetakan ke fallback lokal.
class ReceiptOcrException implements Exception {
  static const String notReceiptCode = 'NOT_A_RECEIPT';
  static const String notReceiptMessage =
      'Gambar ini tidak terlihat seperti struk belanja atau bukti '
      'pembayaran. Coba foto ulang struk dengan pencahayaan yang jelas.';

  const ReceiptOcrException({
    required this.code,
    required this.message,
    required this.fallbackReason,
    this.retryable = false,
    this.allowFallback = true,
  });

  final String code;
  final String message;
  final String fallbackReason;
  final bool retryable;

  /// False untuk kegagalan final yang tidak boleh memicu fallback lokal,
  /// misalnya gambar jelas bukan struk (`NOT_A_RECEIPT`).
  final bool allowFallback;

  @override
  String toString() => 'ReceiptOcrException($code)';
}

/// Penanda request dibatalkan pengguna; bukan kegagalan untuk fallback.
class ReceiptOcrCancelled implements Exception {
  const ReceiptOcrCancelled();

  @override
  String toString() => 'ReceiptOcrCancelled';
}
