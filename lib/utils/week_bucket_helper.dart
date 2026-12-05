import '../models/expense.dart';

/// Satu bucket minggu operasional (5 bucket per periode).
class WeekBucketSummary {
  final int index;
  final String label;
  double expense = 0;
  double income = 0;

  WeekBucketSummary({required this.index, required this.label});

  double get total => income + expense;
}

/// Aturan tunggal pengelompokan minggu untuk seluruh layar laporan.
///
/// Bucket dihitung dari selisih hari terhadap awal periode:
/// hari 0..6 = Minggu 1, 7..13 = Minggu 2, 14..20 = Minggu 3,
/// 21..27 = Minggu 4, 28..akhir = Minggu 5.
class WeekBucketHelper {
  static const int bucketCount = 5;

  static int bucketIndex(DateTime date, DateTime periodStart) {
    final dateOnly = DateTime(date.year, date.month, date.day);
    final startOnly = DateTime(
      periodStart.year,
      periodStart.month,
      periodStart.day,
    );
    final dayOffset = dateOnly.difference(startOnly).inDays;
    if (dayOffset < 0) return 0;
    return (dayOffset ~/ 7).clamp(0, bucketCount - 1);
  }

  static List<WeekBucketSummary> summarize(
    List<Expense> expenses, {
    required DateTime periodStart,
  }) {
    final buckets = List<WeekBucketSummary>.generate(
      bucketCount,
      (i) => WeekBucketSummary(index: i, label: 'Minggu ${i + 1}'),
    );
    for (final expense in expenses) {
      if (expense.category == 'Tabungan') continue;
      if (expense.type != 'income' && expense.type != 'expense') continue;
      if (!expense.amount.isFinite || expense.amount <= 0) continue;
      final bucket = buckets[bucketIndex(expense.date, periodStart)];
      if (expense.type == 'income') {
        bucket.income += expense.amount;
      } else {
        bucket.expense += expense.amount;
      }
    }
    return buckets;
  }
}
