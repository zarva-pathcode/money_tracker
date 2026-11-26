import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Titik data mingguan untuk [MonthlySplineCard].
class WeeklySplinePoint {
  final String label;
  final double amount;

  const WeeklySplinePoint({required this.label, required this.amount});
}

/// Grafik Spline Area Cashflow Bulanan (60-30-10 Electric Cobalt):
/// mengelompokkan pengeluaran operasional periode ke 4 minggu (Mg 1..Mg 4),
/// menampilkan kurva bezier halus + gradient + tooltip gelap #141824.
class MonthlySplineCard extends StatelessWidget {
  final double netFlow;
  final double expenseTotal;
  final List<Expense> expenses;

  const MonthlySplineCard({
    super.key,
    required this.netFlow,
    required this.expenseTotal,
    required this.expenses,
  });

  /// Mengelompokkan transaksi pengeluaran operasional (non-Tabungan) ke Mg 1..Mg 4.
  static List<WeeklySplinePoint> bucketWeeklyExpenses(List<Expense> expenses) {
    final buckets = <double>[0, 0, 0, 0];
    for (final e in expenses) {
      if (e.type != 'expense' || e.category == 'Tabungan') continue;
      if (e.amount.isNaN || e.amount.isInfinite || e.amount <= 0) continue;
      final weekIndex = ((e.date.day - 1) ~/ 7).clamp(0, 3);
      buckets[weekIndex] += e.amount;
    }
    return List.generate(
      4,
      (i) => WeeklySplinePoint(label: 'Mg ${i + 1}', amount: buckets[i]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final points = bucketWeeklyExpenses(expenses);
    final hasAny = points.any((p) => p.amount > 0);
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final isSurplus = netFlow >= 0;

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
      borderRadius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Arus Kas Operasional',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.slateText,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isSurplus ? AppTheme.emeraldTint : AppTheme.redTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isSurplus ? 'Surplus' : 'Defisit',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: isSurplus
                        ? AppTheme.emeraldPositive
                        : AppTheme.redDanger,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${isSurplus ? '+' : ''}${currency.format(netFlow)}',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: isSurplus ? AppTheme.deepInk : AppTheme.redDanger,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 138,
            child: !hasAny
                ? const Center(
                    child: Text(
                      'Belum ada arus kas di periode ini',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.mutedText,
                      ),
                    ),
                  )
                : SfCartesianChart(
                    margin: EdgeInsets.zero,
                    plotAreaBorderWidth: 0,
                    primaryXAxis: const CategoryAxis(
                      majorGridLines: MajorGridLines(width: 0),
                      axisLine: AxisLine(width: 0),
                      labelStyle: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.mutedText,
                      ),
                    ),
                    primaryYAxis: NumericAxis(
                      isVisible: false,
                      minimum: 0,
                      majorGridLines: MajorGridLines(
                        width: 0.8,
                        color: AppTheme.trackNeutral.withValues(alpha: 0.6),
                      ),
                    ),
                    tooltipBehavior: TooltipBehavior(
                      enable: true,
                      color: AppTheme.deepInk,
                      textStyle: const TextStyle(
                        color: AppTheme.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                      header: '',
                    ),
                    series: <CartesianSeries<WeeklySplinePoint, String>>[
                      SplineAreaSeries<WeeklySplinePoint, String>(
                        dataSource: points,
                        xValueMapper: (p, _) => p.label,
                        yValueMapper: (p, _) => p.amount,
                        color: AppTheme.electricCobalt,
                        borderColor: AppTheme.electricCobalt,
                        borderWidth: 3,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppTheme.electricCobalt.withValues(alpha: 0.28),
                            AppTheme.electricCobalt.withValues(alpha: 0.0),
                          ],
                        ),
                        markerSettings: const MarkerSettings(
                          isVisible: true,
                          color: AppTheme.electricCobalt,
                          borderColor: AppTheme.white,
                          borderWidth: 2,
                          width: 8,
                          height: 8,
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
