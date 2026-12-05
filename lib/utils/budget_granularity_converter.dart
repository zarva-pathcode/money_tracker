/// Granularitas batas anggaran yang disimpan di [BudgetItem.granularity].
enum BudgetGranularity {
  daily,
  weekly,
  monthly;

  static BudgetGranularity parse(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'daily':
        return BudgetGranularity.daily;
      case 'weekly':
        return BudgetGranularity.weekly;
      default:
        return BudgetGranularity.monthly;
    }
  }

  String get value => name;
}

/// Konversi satu arah yang simetris antara nominal tampilan dan limit bulanan.
///
/// Semua perhitungan memakai basis 30 hari per bulan agar hasil
/// `fromMonthlyLimit(toMonthlyLimit(x))` tidak bergeser.
class BudgetGranularityConverter {
  static const double daysPerMonth = 30.0;
  static const double weeksPerMonth = daysPerMonth / 7.0;

  static double toMonthlyLimit(
    double inputAmount,
    BudgetGranularity granularity,
  ) {
    switch (granularity) {
      case BudgetGranularity.monthly:
        return inputAmount;
      case BudgetGranularity.weekly:
        return (inputAmount * weeksPerMonth).roundToDouble();
      case BudgetGranularity.daily:
        return (inputAmount * daysPerMonth).roundToDouble();
    }
  }

  static double fromMonthlyLimit(
    double monthlyLimit,
    BudgetGranularity granularity,
  ) {
    switch (granularity) {
      case BudgetGranularity.monthly:
        return monthlyLimit;
      case BudgetGranularity.weekly:
        return (monthlyLimit / weeksPerMonth).roundToDouble();
      case BudgetGranularity.daily:
        return (monthlyLimit / daysPerMonth).roundToDouble();
    }
  }

  /// Mempertahankan limit tersimpan saat form edit disimpan tanpa perubahan.
  ///
  /// Data lama bisa memiliki limit yang tidak persis sama dengan hasil
  /// konversi baru. Selama input dan granularitas tidak berubah, nilai lama
  /// dikembalikan apa adanya sehingga edit tidak menimbulkan drift.
  static double resolveMonthlyLimit({
    required double inputAmount,
    required BudgetGranularity granularity,
    double? originalMonthlyLimit,
    double? originalDisplayAmount,
    BudgetGranularity? originalGranularity,
  }) {
    if (originalMonthlyLimit != null &&
        originalDisplayAmount != null &&
        originalGranularity == granularity &&
        inputAmount == originalDisplayAmount) {
      return originalMonthlyLimit;
    }
    return toMonthlyLimit(inputAmount, granularity);
  }
}
