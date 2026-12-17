import '../models/receipt_ocr_result.dart';
import '../utils/receipt_parser.dart';
import 'ocr_service.dart';
import 'receipt_ocr_service.dart';

typedef OcrTextReader =
    Future<String> Function(String imagePath, {String? precomputedPass0Text});

/// OCR lokal: MLKit `OcrService.extractText` + `ReceiptParser`.
class LocalOcrService implements ReceiptOcrService {
  LocalOcrService({OcrTextReader? textReader})
    : _textReader = textReader ?? OcrService.extractText;

  final OcrTextReader _textReader;

  @override
  Future<ReceiptOcrResult> extractReceipt(
    String imagePath, {
    void Function(OcrProcessingUpdate update)? onProgress,
    Future<String?>? precomputedLocalText,
  }) async {
    String? pass0;
    if (precomputedLocalText != null) {
      try {
        pass0 = await precomputedLocalText;
      } catch (_) {
        pass0 = null;
      }
    }
    final rawText = await _textReader(imagePath, precomputedPass0Text: pass0);
    final total = ReceiptParser.parseFromRawText(rawText);
    if (!ReceiptParser.isLikelyReceiptText(rawText, total: total)) {
      throw const ReceiptOcrException(
        code: ReceiptOcrException.notReceiptCode,
        message: ReceiptOcrException.notReceiptMessage,
        fallbackReason: '',
        allowFallback: false,
      );
    }
    return ReceiptOcrResult(
      source: ReceiptOcrSource.local,
      merchant: _firstMeaningfulLine(rawText),
      total: total,
      rawOcrText: rawText,
    );
  }

  /// MLKit tidak menyediakan pembatalan; lifecycle recognizer ditutup lewat
  /// `OcrService.dispose()` saat layar scan dibuang.
  @override
  void cancel() {}

  static String? _firstMeaningfulLine(String text) {
    for (final line in text.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.length >= 3) {
        return trimmed.length > 40 ? trimmed.substring(0, 40) : trimmed;
      }
    }
    return null;
  }
}
