import 'planner_text_sanitizer.dart';

/// Guardrail client-side untuk sanggahan Financial Planner sebelum ke Worker.
///
/// Penolakan di sini tidak memanggil gateway dan tidak memotong kuota.
class PlannerRevisionFeedbackGuard {
  const PlannerRevisionFeedbackGuard._();

  static const int minLength = 3;
  static const int maxLength = 500;

  static const String emptyMessage =
      'Tulis sanggahan atau penyesuaian rencana terlebih dahulu.';
  static const String shortMessage =
      'Sanggahan terlalu pendek. Tulis minimal 3 karakter, misalnya: '
      '"Pos makan terlalu mepet".';
  static const String tooLongMessage =
      'Sanggahan terlalu panjang. Maksimal 500 karakter agar tetap ringkas.';
  static const String randomMessage =
      'Sanggahan tidak dikenali. Coba tulis penyesuaian keuangan yang jelas, '
      'misalnya: "Kurangi hiburan, tambah tabungan".';

  static String? validate(String raw) {
    final collapsed = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (collapsed.isEmpty) return emptyMessage;
    if (collapsed.length > maxLength) return tooLongMessage;
    if (collapsed.length < minLength) return shortMessage;

    final letters = collapsed.replaceAll(RegExp(r'[^A-Za-z]'), '');
    if (letters.length < 2) return shortMessage;

    final normalized = collapsed.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]'),
      '',
    );
    if (_isRepetitive(normalized) || _looksRandom(letters.toLowerCase())) {
      return randomMessage;
    }
    return null;
  }

  static String sanitize(String raw) {
    return PlannerTextSanitizer.sanitize(raw, maxLength: maxLength);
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
