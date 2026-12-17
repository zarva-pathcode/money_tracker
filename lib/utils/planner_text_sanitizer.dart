/// Sanitasi teks bebas Financial Planner sebelum disimpan atau dikirim.
class PlannerTextSanitizer {
  const PlannerTextSanitizer._();

  static const int customGoalNameMaxLength = 80;
  static const int personalNotesMaxLength = 500;

  static String sanitize(String raw, {required int maxLength}) {
    final collapsed = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (collapsed.isEmpty) return '';
    final runes = collapsed.runes.toList(growable: false);
    if (runes.length <= maxLength) return collapsed;
    return String.fromCharCodes(runes.take(maxLength)).trimRight();
  }

  static String customGoalName(String raw) => sanitize(
    raw,
    maxLength: customGoalNameMaxLength,
  );

  static String personalNotes(String raw) => sanitize(
    raw,
    maxLength: personalNotesMaxLength,
  );
}
