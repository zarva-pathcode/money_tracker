import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:money_tracker/models/chart_data.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Donut chart tebal bergaya 60-30-10 Electric Cobalt.
class ExpenseChart extends StatelessWidget {
  final double totalAmount;
  final List<ChartData> chartData;
  final String period;

  const ExpenseChart({
    super.key,
    required this.totalAmount,
    required this.chartData,
    required this.period,
  });

  @override
  Widget build(BuildContext context) {
    final hasData =
        totalAmount > 0 &&
        chartData.isNotEmpty &&
        chartData[0].category != 'Tidak ada data';

    if (!hasData) return _buildEmptyState();

    return Stack(
      alignment: Alignment.center,
      children: [
        SfCircularChart(
          margin: EdgeInsets.zero,
          tooltipBehavior: TooltipBehavior(
            enable: true,
            color: AppTheme.deepInk,
            textStyle: const TextStyle(color: AppTheme.white),
          ),
          series: <CircularSeries>[
            DoughnutSeries<ChartData, String>(
              animationDuration: AppMotion.resolveChartAnimationMs(context),
              dataSource: chartData,
              xValueMapper: (ChartData data, _) => data.category,
              yValueMapper: (ChartData data, _) => data.amount,
              pointColorMapper:
                  (ChartData data, int idx) =>
                      AppTheme.chartPalette[idx % AppTheme.chartPalette.length],
              radius: '100%',
              innerRadius: '60%',
              startAngle: 0,
              endAngle: 360,
              strokeColor: AppTheme.white,
              strokeWidth: 3.5,
              cornerStyle: CornerStyle.bothFlat,
              explode: false,
              dataLabelSettings: const DataLabelSettings(isVisible: false),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  fontSize: 10,
                  color: AppTheme.mutedText,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _formatCompactCurrency(totalAmount),
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.deepInk,
                    letterSpacing: -0.4,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Container(
        width: 112,
        height: 112,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.trackNeutral, width: 14),
        ),
        child: const Center(
          child: Text(
            'Kosong',
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.mutedText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  String _formatCompactCurrency(double amount) {
    return NumberFormat.compactCurrency(
      locale: 'id_ID',
      symbol: '',
      decimalDigits: 2,
    ).format(amount);
  }
}
