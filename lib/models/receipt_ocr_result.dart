import 'dart:ui';

import 'ai_chat.dart';

/// Sumber hasil OCR struk: AI Gateway atau MLKit lokal.
enum ReceiptOcrSource { gateway, local }

/// Tahapan nyata dalam pipeline OCR untuk ditampilkan di Optical Processing UI.
enum OcrProcessingStage {
  optimizing,
  compressed,
  detectingText,
  analyzingCloud,
  fallbackLocal,
}

/// Event progres pipeline OCR.
class OcrProcessingUpdate {
  const OcrProcessingUpdate({
    required this.stage,
    this.compressedBytes,
    this.detectedBlockCount,
    this.isOfflineMode = false,
  });

  final OcrProcessingStage stage;
  final int? compressedBytes;
  final int? detectedBlockCount;
  final bool isOfflineMode;
}

/// Kotak area teks terdeteksi hasil Quick-Pass MLKit dalam koordinat normalisasi `[0, 1]`.
class OcrDetectedBox {
  const OcrDetectedBox({
    required this.normalizedRect,
    this.isMonetaryCandidate = false,
  });

  final Rect normalizedRect;
  final bool isMonetaryCandidate;
}

/// Hasil Quick-Pass MLKit: kotak teks + teks mentah pass-0 untuk reuse lokal.
class ReceiptOcrPreview {
  const ReceiptOcrPreview({
    required this.imageWidth,
    required this.imageHeight,
    required this.boxes,
    required this.rawText,
  });

  final int imageWidth;
  final int imageHeight;
  final List<OcrDetectedBox> boxes;
  final String rawText;
}

/// Satu item yang terbaca dari struk.
class ReceiptOcrItem {
  const ReceiptOcrItem({
    required this.name,
    required this.qty,
    required this.price,
  });

  final String name;
  final int qty;
  final double price;
}

/// Hasil terpadu OCR struk dari gateway maupun MLKit lokal.
class ReceiptOcrResult {
  const ReceiptOcrResult({
    required this.source,
    this.merchant,
    this.date,
    this.total,
    this.category,
    this.items = const <ReceiptOcrItem>[],
    this.confidence,
    this.rawOcrText,
    this.fallbackReason,
    this.remainingQuota,
    this.meta,
  });

  final String? merchant;
  final DateTime? date;
  final double? total;
  final String? category;
  final List<ReceiptOcrItem> items;
  final String? confidence;
  final ReceiptOcrSource source;
  final String? rawOcrText;
  final String? fallbackReason;
  final int? remainingQuota;
  final AiResponseMeta? meta;

  ReceiptOcrResult withFallbackReason(String reason) {
    return ReceiptOcrResult(
      source: source,
      merchant: merchant,
      date: date,
      total: total,
      category: category,
      items: items,
      confidence: confidence,
      rawOcrText: rawOcrText,
      fallbackReason: reason,
      remainingQuota: remainingQuota,
      meta: meta,
    );
  }
}
