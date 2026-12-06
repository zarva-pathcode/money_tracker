import 'period_helper.dart';

/// Menyusun `financialContext` ringan untuk request AI.
///
/// Hanya memuat periode aktif, kas, arus operasional, dan maksimal lima
/// kategori pengeluaran teratas. Tidak mengirim transaksi mentah maupun
/// catatan pengguna.
Map<String, dynamic> buildAiFinancialContext({
  required int periodStartDay,
  required double availableCash,
  required double periodIncome,
  required double periodExpense,
  required Map<String, double> categoryTotals,
  Map<String, dynamic>? activePlanSummary,
  int maxCategories = 5,
}) {
  final topCategories = categoryTotals.entries
      .where((entry) => entry.value.isFinite && entry.value > 0)
      .toList(growable: false)
    ..sort((left, right) => right.value.compareTo(left.value));

  return <String, dynamic>{
    'periodStartDay': periodStartDay,
    'periodLabel': PeriodHelper.formatPeriodRange(
      periodStartDay,
    ).replaceFirst(' - ', ' – '),
    'availableCash': _money(availableCash),
    'periodIncome': _money(periodIncome),
    'periodExpense': _money(periodExpense),
    'topCategories': topCategories
        .take(maxCategories)
        .map(
          (entry) => <String, dynamic>{
            'category': entry.key,
            'amount': _money(entry.value),
          },
        )
        .toList(growable: false),
    if (activePlanSummary != null) 'activePlan': activePlanSummary,
  };
}

/// Rupiah tidak butuh desimal; angka tetap aman untuk JSON.
num _money(double value) => value.isFinite ? value.round() : 0;
