/// Guardrail nominal uang di seluruh form dan input transaksi.
///
/// Batas atas mengikuti nominal maksimal yang aman ditampilkan dan dihitung
/// tanpa overflow: Rp 999.999.999.999.
class MoneyAmountValidator {
  const MoneyAmountValidator._();

  static const double maxAmount = 999999999999;
  static const String invalidMessage =
      'Nominal tidak valid. Masukkan angka yang benar.';
  static const String positiveMessage = 'Jumlah harus lebih dari 0';
  static const String tooLargeMessage =
      'Nominal terlalu besar. Maksimal Rp 999.999.999.999.';

  /// Validasi nominal yang wajib lebih dari nol.
  static String? validatePositive(double value, {String? emptyMessage}) {
    if (!value.isFinite) return invalidMessage;
    if (value <= 0) return emptyMessage ?? positiveMessage;
    if (value > maxAmount) return tooLargeMessage;
    return null;
  }

  /// Validasi nominal opsional yang boleh nol tetapi tidak boleh negatif.
  static String? validateNonNegative(double value) {
    if (!value.isFinite) return invalidMessage;
    if (value < 0) return positiveMessage;
    if (value > maxAmount) return tooLargeMessage;
    return null;
  }

  /// Validasi teks input (boleh berisi titik pemisah ribuan).
  ///
  /// Mengembalikan `null` bila kosong dan [requiredPositive] false agar field
  /// opsional tetap boleh kosong.
  static String? validateDigitsText(
    String raw, {
    bool requiredPositive = false,
    String? emptyMessage,
  }) {
    final text = raw.trim();
    if (text.startsWith('-')) {
      return requiredPositive ? (emptyMessage ?? positiveMessage) : invalidMessage;
    }
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return requiredPositive ? (emptyMessage ?? positiveMessage) : null;
    }
    final value = int.tryParse(digits);
    if (value == null || value > maxAmount.toInt()) return tooLargeMessage;
    if (requiredPositive && value <= 0) {
      return emptyMessage ?? positiveMessage;
    }
    return null;
  }
}
