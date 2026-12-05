/// Sumber hasil OCR struk: AI Gateway atau MLKit lokal.
enum ReceiptOcrSource { gateway, local }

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
    );
  }
}
