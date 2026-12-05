import '../models/receipt_ocr_result.dart';

/// Kontrak ekstraksi struk, baik lewat AI Gateway maupun MLKit lokal.
abstract interface class ReceiptOcrService {
  /// Membaca satu gambar struk dan mengembalikan hasil terstruktur.
  Future<ReceiptOcrResult> extractReceipt(String imagePath);

  /// Membatalkan request yang sedang berjalan, jika ada.
  void cancel();
}

/// Kegagalan yang aman dipetakan ke fallback lokal.
class ReceiptOcrException implements Exception {
  const ReceiptOcrException({
    required this.code,
    required this.message,
    required this.fallbackReason,
    this.retryable = false,
  });

  final String code;
  final String message;
  final String fallbackReason;
  final bool retryable;

  @override
  String toString() => 'ReceiptOcrException($code)';
}

/// Penanda request dibatalkan pengguna; bukan kegagalan untuk fallback.
class ReceiptOcrCancelled implements Exception {
  const ReceiptOcrCancelled();

  @override
  String toString() => 'ReceiptOcrCancelled';
}
