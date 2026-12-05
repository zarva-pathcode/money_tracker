import '../models/receipt_ocr_result.dart';
import '../utils/receipt_parser.dart';
import 'ocr_service.dart';
import 'receipt_ocr_service.dart';

typedef OcrTextReader = Future<String> Function(String imagePath);

/// OCR lokal: MLKit `OcrService.extractText` + `ReceiptParser`.
class LocalOcrService implements ReceiptOcrService {
  LocalOcrService({OcrTextReader? textReader})
    : _textReader = textReader ?? OcrService.extractText;

  final OcrTextReader _textReader;

  @override
  Future<ReceiptOcrResult> extractReceipt(String imagePath) async {
    final rawText = await _textReader(imagePath);
    return ReceiptOcrResult(
      source: ReceiptOcrSource.local,
      merchant: _firstMeaningfulLine(rawText),
      total: ReceiptParser.parseFromRawText(rawText),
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
