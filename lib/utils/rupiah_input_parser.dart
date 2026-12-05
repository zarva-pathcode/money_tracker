/// Parser nominal Rupiah untuk input manual.
///
/// Format ribuan Indonesia memakai titik (`12.500`) sehingga tidak boleh
/// dibaca sebagai desimal oleh [double.tryParse].
class RupiahInputParser {
  RupiahInputParser._();

  static final _currencyPrefix = RegExp(
    r'^(?:rp|idr)[\s.]*',
    caseSensitive: false,
  );
  static final _thousandDot = RegExp(r'^\d{1,3}(?:\.\d{3})+$');
  static final _thousandComma = RegExp(r'^\d{1,3}(?:,\d{3})+$');
  static final _decimalDot = RegExp(r'^\d+\.\d{1,2}$');
  static final _decimalComma = RegExp(r'^\d+,\d{1,2}$');
  static final _mixedDecimal = RegExp(r'^\d{1,3}(?:\.\d{3})+,\d{1,2}$');
  static final _plainDigits = RegExp(r'^\d+$');
  static final _allowed = RegExp(r'^[\d.,]+$');

  /// Mengembalikan nilai nominal atau `null` bila input tidak valid.
  static double? parse(String raw) {
    var text = raw.trim();
    if (text.isEmpty || text.startsWith('-')) return null;

    text = text.replaceFirst(_currencyPrefix, '').trim();
    text = text.replaceAll(RegExp(r'\s+'), '');
    text = text.replaceAll(RegExp(r'^[.,]+|[.,]+$'), '');

    if (text.isEmpty || !_allowed.hasMatch(text)) return null;
    if (!RegExp(r'\d').hasMatch(text)) return null;

    if (_thousandDot.hasMatch(text)) {
      return double.tryParse(text.replaceAll('.', ''));
    }
    if (_thousandComma.hasMatch(text)) {
      return double.tryParse(text.replaceAll(',', ''));
    }
    if (_mixedDecimal.hasMatch(text)) {
      return double.tryParse(text.replaceAll('.', '').replaceAll(',', '.'));
    }
    if (_plainDigits.hasMatch(text)) {
      return double.tryParse(text);
    }
    if (_decimalDot.hasMatch(text) || _decimalComma.hasMatch(text)) {
      return double.tryParse(text.replaceAll(',', '.'));
    }

    return null;
  }
}
