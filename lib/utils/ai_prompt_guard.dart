/// Guardrail client-side sebelum pertanyaan dikirim ke AI Gateway.
///
/// Penolakan di sini tidak memanggil gateway dan tidak mengurangi kuota.
class AiPromptGuard {
  const AiPromptGuard._();

  static const int maxLength = 1000;

  static const String emptyMessage =
      'Tulis pertanyaan tentang keuanganmu terlebih dahulu.';
  static const String shortMessage =
      'Pertanyaan terlalu pendek. Tulis pertanyaan yang jelas tentang '
      'keuanganmu, misalnya: "Kenapa pengeluaran minggu ini naik?".';
  static const String randomMessage =
      'Pertanyaan tidak dikenali. Coba tulis pertanyaan keuangan yang jelas, '
      'misalnya: "Berapa sisa anggaran makan bulan ini?".';
  static const String tooLongMessage =
      'Pertanyaan terlalu panjang. Maksimal 1.000 karakter agar tetap ringkas '
      'dan hemat kuota.';

  static String? validate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return emptyMessage;
    if (trimmed.length > maxLength) return tooLongMessage;

    final compact = trimmed.replaceAll(RegExp(r'\s+'), ' ');
    final letters = compact.replaceAll(RegExp(r'[^A-Za-z]'), '');
    if (letters.length < 2 || compact.length < 3) return shortMessage;

    final normalized = compact.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]'),
      '',
    );
    if (_isRepetitive(normalized) || _looksRandom(letters.toLowerCase())) {
      return randomMessage;
    }
    return null;
  }

  static bool _isRepetitive(String text) {
    if (text.length < 3) return false;
    if (RegExp(r'(.)\1{2,}').hasMatch(text)) return true;
    if (text.length >= 6 && RegExp(r'^(.{1,3})\1+$').hasMatch(text)) {
      return true;
    }
    if (text.length >= 8 && text.split('').toSet().length <= 2) return true;
    return false;
  }

  static bool _looksRandom(String letters) {
    if (letters.length < 4) return false;
    final vowels = RegExp(r'[aeiou]').allMatches(letters).length;
    if (vowels == 0) return true;
    if (letters.length >= 5 && vowels / letters.length < 0.2) return true;
    return false;
  }
}
