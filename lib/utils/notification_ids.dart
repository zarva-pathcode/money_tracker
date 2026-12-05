/// Registry namespace ID notifikasi.
///
/// Rentang yang dipesan:
/// - 1000..1999: pengingat harian (`reminderBase`)
/// - 2000..2999: peringatan anggaran (`budgetAlertBase`)
///
/// ID 100..199 dan 200..299 adalah warisan versi lama. Jangan memakai rentang
/// tersebut untuk fitur baru; pembersihan legacy hanya boleh menyentuh
/// 100..199.
class NotificationIds {
  static const int reminderBase = 1000;
  static const int budgetAlertBase = 2000;
  static const int rangeSize = 1000;

  static const int legacyReminderBase = 100;
  static const int legacyReminderEnd = 199;

  static int reminderId(int slot) => reminderBase + (slot.abs() % rangeSize);

  static int budgetAlertId(String budgetId) {
    // FNV-1a 32-bit; stabil lintas proses dan tidak bergantung hashCode String.
    var hash = 0x811c9dc5;
    for (final codeUnit in budgetId.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return budgetAlertBase + (hash % rangeSize);
  }

  static bool isReminderId(int id) =>
      id >= reminderBase && id < budgetAlertBase;

  static bool isBudgetAlertId(int id) =>
      id >= budgetAlertBase && id < budgetAlertBase + rangeSize;

  static int resolveBudgetAlertId(int id) =>
      isBudgetAlertId(id) ? id : budgetAlertId('legacy_$id');

  /// ID pengingat versi lama (100..199) yang perlu dibersihkan, atau null.
  ///
  /// Tidak pernah mengembalikan ID 200+ agar budget alert tidak ikut
  /// dibatalkan saat migrasi reminder.
  static int? legacyReminderId(int id) {
    final legacy =
        (id >= legacyReminderBase && id <= legacyReminderEnd)
            ? id
            : legacyReminderBase + id.abs();
    if (legacy < legacyReminderBase || legacy > legacyReminderEnd) return null;
    return legacy;
  }
}
